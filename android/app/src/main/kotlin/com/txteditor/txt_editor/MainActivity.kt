package com.txteditor.txt_editor

import android.app.Activity
import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import android.view.WindowManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.nio.ByteBuffer
import java.nio.CharBuffer
import java.nio.charset.Charset
import java.nio.charset.CodingErrorAction
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    companion object {
        private const val METHOD_CHANNEL = "com.txteditor.txt_editor/platform"
        private const val INTENT_EVENT_CHANNEL = "com.txteditor.txt_editor/intents"
        private const val REQUEST_OPEN_DOCUMENT = 4001
        private const val REQUEST_CREATE_DOCUMENT = 4002
        private const val MAX_FILE_BYTES = 20 * 1024 * 1024 // 20 MB guard
    }

    private val ioExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    private var pendingPickerResult: MethodChannel.Result? = null
    private var pendingPickerMode: Int = 0
    private var pendingWriteBytes: ByteArray? = null

    private var intentEventSink: EventChannel.EventSink? = null
    private var pendingIncomingIntent: Intent? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (isIncomingActionIntent(intent)) {
            pendingIncomingIntent = Intent(intent)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (!isIncomingActionIntent(intent)) return
        val incomingCopy = Intent(intent)
        val sink = intentEventSink
        if (sink != null) {
            ioExecutor.execute {
                val payload = extractIncomingIntent(incomingCopy) ?: return@execute
                mainHandler.post { sink.success(payload) }
            }
        } else {
            pendingIncomingIntent = incomingCopy
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                handleMethodCall(call, result)
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, INTENT_EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    intentEventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    intentEventSink = null
                }
            })
    }

    override fun onDestroy() {
        ioExecutor.shutdown()
        super.onDestroy()
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "openDocument" -> launchOpenDocument(result)
            "createDocument" -> {
                val suggestedName = call.argument<String>("suggestedName") ?: "untitled.txt"
                val bytes = call.argument<ByteArray>("bytes") ?: ByteArray(0)
                launchCreateDocument(suggestedName, bytes, result)
            }
            "saveDocument" -> {
                val uriStr = call.argument<String>("uri")
                val bytes = call.argument<ByteArray>("bytes")
                if (uriStr.isNullOrEmpty() || bytes == null) {
                    result.error("INVALID_ARGS", "Missing uri or bytes", null)
                    return
                }
                ioExecutor.execute {
                    try {
                        val uri = Uri.parse(uriStr)
                        writeBytesToUri(uri, bytes)
                        val info = queryUriMeta(uri)
                        mainHandler.post {
                            result.success(
                                mapOf(
                                    "uri" to uriStr,
                                    "name" to info.first,
                                    "size" to bytes.size
                                )
                            )
                        }
                    } catch (e: SecurityException) {
                        mainHandler.post {
                            result.error("PERMISSION_DENIED", e.message ?: "No write permission", null)
                        }
                    } catch (e: Exception) {
                        mainHandler.post {
                            result.error("SAVE_FAILED", e.message ?: "Failed to save document", null)
                        }
                    }
                }
            }
            "readDocument" -> {
                val uriStr = call.argument<String>("uri")
                if (uriStr.isNullOrEmpty()) {
                    result.error("INVALID_ARGS", "Missing uri", null)
                    return
                }
                ioExecutor.execute {
                    try {
                        val payload = readDocumentPayload(Uri.parse(uriStr), isExternalTemp = false)
                        mainHandler.post { result.success(payload) }
                    } catch (e: SecurityException) {
                        mainHandler.post {
                            result.error("PERMISSION_DENIED", e.message ?: "Permission expired", null)
                        }
                    } catch (e: FileTooLargeException) {
                        mainHandler.post {
                            result.error("FILE_TOO_LARGE", e.message, null)
                        }
                    } catch (e: Exception) {
                        mainHandler.post {
                            result.error("READ_FAILED", e.message ?: "Failed to read document", null)
                        }
                    }
                }
            }
            "decodeBytes" -> {
                val bytes = call.argument<ByteArray>("bytes") ?: ByteArray(0)
                val charsetName = call.argument<String>("charset") ?: "UTF-8"
                val reportErrors = call.argument<Boolean>("reportErrors") ?: false
                try {
                    val action = if (reportErrors) CodingErrorAction.REPORT else CodingErrorAction.REPLACE
                    val decoder = Charset.forName(charsetName).newDecoder()
                        .onMalformedInput(action)
                        .onUnmappableCharacter(action)
                    val decoded = decoder.decode(ByteBuffer.wrap(bytes)).toString()
                    result.success(decoded)
                } catch (e: Exception) {
                    result.error("DECODE_ERROR", e.message ?: "Decode failed", null)
                }
            }
            "encodeText" -> {
                val text = call.argument<String>("text") ?: ""
                val charsetName = call.argument<String>("charset") ?: "UTF-8"
                val reportErrors = call.argument<Boolean>("reportErrors") ?: false
                try {
                    val action = if (reportErrors) CodingErrorAction.REPORT else CodingErrorAction.REPLACE
                    val encoder = Charset.forName(charsetName).newEncoder()
                        .onMalformedInput(action)
                        .onUnmappableCharacter(action)
                    val byteBuffer = encoder.encode(CharBuffer.wrap(text))
                    val out = ByteArray(byteBuffer.remaining())
                    byteBuffer.get(out)
                    result.success(out)
                } catch (e: Exception) {
                    result.error("ENCODE_ERROR", e.message ?: "Encode failed", null)
                }
            }
            "getInitialIntent" -> {
                val pending = pendingIncomingIntent
                pendingIncomingIntent = null
                if (pending == null) {
                    result.success(null)
                } else {
                    ioExecutor.execute {
                        val payload = extractIncomingIntent(pending)
                        mainHandler.post { result.success(payload) }
                    }
                }
            }
            "shareText" -> {
                val text = call.argument<String>("text") ?: ""
                val subject = call.argument<String>("subject")
                shareText(text, subject)
                result.success(true)
            }
            "shareFile" -> {
                val fileName = call.argument<String>("fileName") ?: "document.txt"
                val bytes = call.argument<ByteArray>("bytes") ?: ByteArray(0)
                try {
                    shareFile(fileName, bytes)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("SHARE_FAILED", e.message ?: "Failed to share file", null)
                }
            }
            "setKeepScreenOn" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                if (enabled) {
                    window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                } else {
                    window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                }
                result.success(true)
            }
            "writeAppFile" -> {
                val name = call.argument<String>("name")
                val content = call.argument<String>("content")
                if (name.isNullOrEmpty() || content == null) {
                    result.error("INVALID_ARGS", "Missing name or content", null)
                    return
                }
                ioExecutor.execute {
                    try {
                        val dir = File(filesDir, "autosave").apply { mkdirs() }
                        val safeName = File(name).name
                        val file = File(dir, safeName)
                        file.writeText(content, Charsets.UTF_8)
                        mainHandler.post { result.success(true) }
                    } catch (e: Exception) {
                        mainHandler.post {
                            result.error("WRITE_APP_FILE_FAILED", e.message, null)
                        }
                    }
                }
            }
            "readAppFile" -> {
                val name = call.argument<String>("name")
                if (name.isNullOrEmpty()) {
                    result.error("INVALID_ARGS", "Missing name", null)
                    return
                }
                ioExecutor.execute {
                    try {
                        val dir = File(filesDir, "autosave")
                        val safeName = File(name).name
                        val file = File(dir, safeName)
                        val content = if (file.exists()) file.readText(Charsets.UTF_8) else null
                        mainHandler.post { result.success(content) }
                    } catch (e: Exception) {
                        mainHandler.post {
                            result.error("READ_APP_FILE_FAILED", e.message, null)
                        }
                    }
                }
            }
            "deleteAppFile" -> {
                val name = call.argument<String>("name")
                if (name.isNullOrEmpty()) {
                    result.error("INVALID_ARGS", "Missing name", null)
                    return
                }
                ioExecutor.execute {
                    try {
                        val dir = File(filesDir, "autosave")
                        val safeName = File(name).name
                        val file = File(dir, safeName)
                        if (file.exists()) {
                            file.delete()
                        }
                        mainHandler.post { result.success(true) }
                    } catch (e: Exception) {
                        mainHandler.post {
                            result.error("DELETE_APP_FILE_FAILED", e.message, null)
                        }
                    }
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun launchOpenDocument(result: MethodChannel.Result) {
        if (pendingPickerResult != null) {
            result.error("CONCURRENT_PICKER", "Another file picker is already active", null)
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
            )
        }
        pendingPickerResult = result
        pendingPickerMode = REQUEST_OPEN_DOCUMENT
        @Suppress("DEPRECATION")
        startActivityForResult(intent, REQUEST_OPEN_DOCUMENT)
    }

    private fun launchCreateDocument(
        suggestedName: String,
        bytes: ByteArray,
        result: MethodChannel.Result
    ) {
        if (pendingPickerResult != null) {
            result.error("CONCURRENT_PICKER", "Another file picker is already active", null)
            return
        }
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "text/plain"
            putExtra(Intent.EXTRA_TITLE, suggestedName)
            addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
            )
        }
        pendingPickerResult = result
        pendingPickerMode = REQUEST_CREATE_DOCUMENT
        pendingWriteBytes = bytes
        @Suppress("DEPRECATION")
        startActivityForResult(intent, REQUEST_CREATE_DOCUMENT)
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_OPEN_DOCUMENT && requestCode != REQUEST_CREATE_DOCUMENT) {
            return
        }
        val callback = pendingPickerResult ?: return
        val mode = pendingPickerMode
        val bytesToWrite = pendingWriteBytes
        pendingPickerResult = null
        pendingPickerMode = 0
        pendingWriteBytes = null

        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            callback.success(null)
            return
        }

        val uri = data.data!!
        val grantedFlags = data.flags and (
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
            )
        takePersistablePermissionGracefully(uri, grantedFlags)

        if (mode == REQUEST_OPEN_DOCUMENT) {
            ioExecutor.execute {
                try {
                    val payload = readDocumentPayload(uri, isExternalTemp = false)
                    mainHandler.post { callback.success(payload) }
                } catch (e: FileTooLargeException) {
                    mainHandler.post { callback.error("FILE_TOO_LARGE", e.message, null) }
                } catch (e: Exception) {
                    mainHandler.post {
                        callback.error("READ_FAILED", e.message ?: "Failed to read selected file", null)
                    }
                }
            }
        } else if (mode == REQUEST_CREATE_DOCUMENT) {
            val payloadBytes = bytesToWrite ?: ByteArray(0)
            ioExecutor.execute {
                try {
                    writeBytesToUri(uri, payloadBytes)
                    val meta = queryUriMeta(uri)
                    mainHandler.post {
                        callback.success(
                            mapOf(
                                "uri" to uri.toString(),
                                "name" to meta.first,
                                "size" to payloadBytes.size,
                                "isWritable" to true
                            )
                        )
                    }
                } catch (e: Exception) {
                    mainHandler.post {
                        callback.error("CREATE_FAILED", e.message ?: "Failed to create document", null)
                    }
                }
            }
        }
    }

    private fun takePersistablePermissionGracefully(uri: Uri, grantedFlags: Int) {
        val rwFlags = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
        val preferred = if (grantedFlags != 0) grantedFlags else rwFlags
        try {
            contentResolver.takePersistableUriPermission(uri, preferred)
        } catch (_: SecurityException) {
            try {
                contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
            } catch (_: SecurityException) {
                // Provider does not support persistable permissions; transient grant still works for current session.
            }
        }
    }

    private fun writeBytesToUri(uri: Uri, bytes: ByteArray) {
        try {
            contentResolver.openOutputStream(uri, "wt")?.use { out ->
                out.write(bytes)
                out.flush()
                return
            }
        } catch (e: Exception) {
            if (e is SecurityException) throw e
            // Some third-party DocumentProviders don't accept "wt"; fallback to ParcelFileDescriptor truncation.
        }

        contentResolver.openFileDescriptor(uri, "rw")?.use { pfd ->
            FileOutputStream(pfd.fileDescriptor).use { fos ->
                fos.channel.truncate(0)
                fos.write(bytes)
                fos.flush()
                return
            }
        } ?: throw IllegalStateException("Unable to open output stream for $uri")
    }

    private fun readDocumentPayload(uri: Uri, isExternalTemp: Boolean): Map<String, Any?> {
        val (displayName, reportedSize) = queryUriMeta(uri)
        if (reportedSize != null && reportedSize > MAX_FILE_BYTES) {
            throw FileTooLargeException("文件大小超过 20 MB 限制，暂不支持直接编辑")
        }

        val bytes = contentResolver.openInputStream(uri)?.use { input ->
            val buffer = ByteArray(16 * 1024)
            val baos = ByteArrayOutputStream()
            var total = 0
            while (true) {
                val read = input.read(buffer)
                if (read <= 0) break
                total += read
                if (total > MAX_FILE_BYTES) {
                    throw FileTooLargeException("文件大小超过 20 MB 限制，暂不支持直接编辑")
                }
                baos.write(buffer, 0, read)
            }
            baos.toByteArray()
        } ?: throw IllegalStateException("无法读取文件流")

        val isWritable = !isExternalTemp && checkUriWritable(uri)

        return mapOf(
            "uri" to uri.toString(),
            "name" to displayName,
            "size" to bytes.size,
            "isWritable" to isWritable,
            "bytes" to bytes
        )
    }

    private fun queryUriMeta(uri: Uri): Pair<String, Long?> {
        if (uri.scheme == "file") {
            val file = File(uri.path ?: "")
            return Pair(file.name.ifEmpty { "untitled.txt" }, if (file.exists()) file.length() else null)
        }
        var name: String? = null
        var size: Long? = null
        var cursor: Cursor? = null
        try {
            cursor = contentResolver.query(
                uri,
                arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE),
                null,
                null,
                null
            )
            if (cursor != null && cursor.moveToFirst()) {
                val nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (nameIndex >= 0 && !cursor.isNull(nameIndex)) {
                    name = cursor.getString(nameIndex)
                }
                val sizeIndex = cursor.getColumnIndex(OpenableColumns.SIZE)
                if (sizeIndex >= 0 && !cursor.isNull(sizeIndex)) {
                    size = cursor.getLong(sizeIndex)
                }
            }
        } catch (_: Exception) {
            // Fall back to URI last path segment
        } finally {
            cursor?.close()
        }
        val fallbackName = uri.lastPathSegment?.substringAfterLast('/')?.ifEmpty { null } ?: "untitled.txt"
        return Pair(name?.ifEmpty { null } ?: fallbackName, size)
    }

    private fun checkUriWritable(uri: Uri): Boolean {
        if (uri.scheme == "file") {
            val path = uri.path ?: return false
            return File(path).canWrite()
        }
        // Check persisted write permission
        val persisted = contentResolver.persistedUriPermissions.any {
            it.uri == uri && it.isWritePermission
        }
        if (persisted) return true

        // Check DocumentContract flags
        if (DocumentsContract.isDocumentUri(this, uri)) {
            try {
                contentResolver.query(
                    uri,
                    arrayOf(DocumentsContract.Document.COLUMN_FLAGS),
                    null,
                    null,
                    null
                )?.use { cursor ->
                    if (cursor.moveToFirst()) {
                        val idx = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_FLAGS)
                        if (idx >= 0 && !cursor.isNull(idx)) {
                            val flags = cursor.getInt(idx)
                            return (flags and DocumentsContract.Document.FLAG_SUPPORTS_WRITE) != 0
                        }
                    }
                }
            } catch (_: Exception) {
                return false
            }
        }
        return false
    }

    private fun isIncomingActionIntent(intent: Intent?): Boolean {
        val action = intent?.action ?: return false
        return action == Intent.ACTION_VIEW ||
            action == Intent.ACTION_EDIT ||
            action == Intent.ACTION_SEND
    }

    private fun extractIncomingIntent(intent: Intent?): Map<String, Any?>? {
        if (intent == null) return null
        val action = intent.action ?: return null
        if (action == Intent.ACTION_VIEW || action == Intent.ACTION_EDIT) {
            val uri = intent.data ?: return null
            return try {
                val canWriteByIntent = (intent.flags and Intent.FLAG_GRANT_WRITE_URI_PERMISSION) != 0
                val payload = readDocumentPayload(uri, isExternalTemp = !canWriteByIntent)
                HashMap(payload).apply {
                    put("kind", "file")
                }
            } catch (e: Exception) {
                mapOf(
                    "kind" to "error",
                    "error" to (e.message ?: "无法读取外部打开的文件")
                )
            }
        } else if (action == Intent.ACTION_SEND) {
            val sharedText = intent.getStringExtra(Intent.EXTRA_TEXT)
            if (!sharedText.isNullOrEmpty()) {
                return mapOf(
                    "kind" to "shared_text",
                    "text" to sharedText
                )
            }
            @Suppress("DEPRECATION")
            val streamUri = intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
            if (streamUri != null) {
                return try {
                    val payload = readDocumentPayload(streamUri, isExternalTemp = true)
                    HashMap(payload).apply {
                        put("kind", "file")
                    }
                } catch (e: Exception) {
                    mapOf(
                        "kind" to "error",
                        "error" to (e.message ?: "无法读取分享的文件")
                    )
                }
            }
        }
        return null
    }

    private fun shareText(text: String, subject: String?) {
        val sendIntent = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_TEXT, text)
            if (!subject.isNullOrEmpty()) {
                putExtra(Intent.EXTRA_SUBJECT, subject)
            }
        }
        startActivity(Intent.createChooser(sendIntent, "分享文本"))
    }

    private fun shareFile(fileName: String, bytes: ByteArray) {
        val sharedDir = File(cacheDir, "shared").apply { mkdirs() }
        sharedDir.listFiles()?.forEach { it.delete() }
        val safeName = File(fileName).name.ifEmpty { "document.txt" }
        val file = File(sharedDir, safeName)
        file.writeBytes(bytes)

        val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
        val sendIntent = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_STREAM, uri)
            putExtra(Intent.EXTRA_SUBJECT, safeName)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        startActivity(Intent.createChooser(sendIntent, "分享 TXT 文件"))
    }

    private class FileTooLargeException(message: String) : Exception(message)
}
