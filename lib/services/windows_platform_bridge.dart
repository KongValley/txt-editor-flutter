import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'platform_bridge.dart';

class WindowsPlatformBridge implements PlatformBridge {
  WindowsPlatformBridge({
    this.initialArgs = const [],
    MethodChannel? methodChannel,
    EventChannel? intentChannel,
    this.appStorageDirOverride,
    this.maxFileBytes = defaultMaxFileBytes,
  })  : _methodChannel = methodChannel ??
            const MethodChannel('com.txteditor.txt_editor/platform'),
        _intentChannel = intentChannel ??
            const EventChannel('com.txteditor.txt_editor/intents');

  static const int defaultMaxFileBytes = 20 * 1024 * 1024;

  final List<String> initialArgs;
  final MethodChannel _methodChannel;
  final EventChannel _intentChannel;
  final Directory? appStorageDirOverride;
  @visibleForTesting
  final int maxFileBytes;
  bool _consumedInitialArgs = false;
  Stream<IncomingIntentPayload>? _cachedIntentStream;

  @override
  bool get supportsRevealInFolder => true;

  @override
  bool get supportsFileShare => false;

  @override
  String? get shareTextFeedback => '已复制到剪贴板';

  @override
  Future<PlatformFilePayload?> openDocument() async {
    try {
      final path = await _methodChannel.invokeMethod<String>('pickOpenFile');
      if (path == null || path.isEmpty) return null;
      return await _readLocalFilePayload(path);
    } on PlatformException catch (e) {
      throw PlatformBridgeException(e.code, e.message ?? '打开文件失败');
    } on MissingPluginException {
      throw const PlatformBridgeException(
        'UNSUPPORTED_PLATFORM',
        '当前平台不支持原生文件对话框',
      );
    }
  }

  @override
  Future<PlatformSaveResult?> createDocument(
    String suggestedName,
    Uint8List bytes,
  ) async {
    try {
      final path = await _methodChannel.invokeMethod<String>(
        'pickSaveFile',
        <String, Object?>{'suggestedName': suggestedName},
      );
      if (path == null || path.isEmpty) return null;
      return await saveDocument(path, bytes);
    } on PlatformException catch (e) {
      throw PlatformBridgeException(e.code, e.message ?? '另存为失败');
    } on MissingPluginException {
      throw const PlatformBridgeException(
        'UNSUPPORTED_PLATFORM',
        '当前平台不支持原生保存对话框',
      );
    }
  }

  @override
  Future<PlatformSaveResult> saveDocument(String uri, Uint8List bytes) async {
    final file = File(uri);
    final tempFile = File(
      '${file.parent.path}${Platform.pathSeparator}'
      '.${_basename(file.path)}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    try {
      await tempFile.writeAsBytes(bytes, flush: true);
      try {
        await tempFile.rename(file.path);
      } on FileSystemException {
        await file.writeAsBytes(bytes, flush: true);
      }
      return PlatformSaveResult(
        uri: file.path,
        name: _basename(file.path),
        size: bytes.length,
        isWritable: true,
      );
    } on PathAccessException catch (e) {
      throw PlatformBridgeException(
        'PERMISSION_DENIED',
        e.message,
      );
    } on FileSystemException catch (e) {
      throw PlatformBridgeException(
        'SAVE_FAILED',
        e.osError?.message ?? e.message,
      );
    } finally {
      try {
        if (await tempFile.exists()) {
          await tempFile.delete();
        }
      } on FileSystemException {
        // Ignore leftover temp cleanup failures.
      }
    }
  }

  @override
  Future<PlatformFilePayload> readDocument(String uri) async {
    return _readLocalFilePayload(uri);
  }

  @override
  Future<String> decodeBytes(
    Uint8List bytes,
    String charset, {
    bool reportErrors = false,
  }) async {
    try {
      final decoded = await _methodChannel.invokeMethod<String>(
        'decodeBytes',
        <String, Object?>{
          'bytes': bytes,
          'charset': charset,
          'reportErrors': reportErrors,
        },
      );
      return decoded ?? '';
    } on PlatformException catch (e) {
      throw PlatformBridgeException(e.code, e.message ?? '解码失败');
    }
  }

  @override
  Future<Uint8List> encodeText(
    String text,
    String charset, {
    bool reportErrors = false,
  }) async {
    try {
      final encoded = await _methodChannel.invokeMethod<Uint8List>(
        'encodeText',
        <String, Object?>{
          'text': text,
          'charset': charset,
          'reportErrors': reportErrors,
        },
      );
      return encoded ?? Uint8List(0);
    } on PlatformException catch (e) {
      throw PlatformBridgeException(e.code, e.message ?? '编码失败');
    }
  }

  @override
  Future<IncomingIntentPayload?> getInitialIntent() async {
    if (!_consumedInitialArgs) {
      _consumedInitialArgs = true;
      for (final rawArg in initialArgs) {
        final candidate = rawArg.trim();
        if (candidate.isEmpty || candidate.startsWith('-')) continue;
        final file = File(candidate);
        if (await file.exists()) {
          try {
            final payload = await _readLocalFilePayload(file.path);
            return IncomingIntentPayload(
              kind: IncomingIntentKind.file,
              file: payload,
            );
          } on PlatformBridgeException catch (e) {
            return IncomingIntentPayload(
              kind: IncomingIntentKind.error,
              errorMessage: e.message,
            );
          }
        }
      }
    }

    try {
      final droppedPath =
          await _methodChannel.invokeMethod<String>('consumePendingDrop');
      if (droppedPath != null && droppedPath.isNotEmpty) {
        final payload = await _readLocalFilePayload(droppedPath);
        return IncomingIntentPayload(
          kind: IncomingIntentKind.file,
          file: payload,
        );
      }
    } on MissingPluginException {
      return null;
    } on PlatformBridgeException catch (e) {
      return IncomingIntentPayload(
        kind: IncomingIntentKind.error,
        errorMessage: e.message,
      );
    } on PlatformException {
      return null;
    }

    return null;
  }

  @override
  Stream<IncomingIntentPayload> get intentStream {
    return _cachedIntentStream ??= _intentChannel
        .receiveBroadcastStream()
        .asyncMap((event) async {
          if (event is! Map<Object?, Object?>) return null;
          if (event['kind'] == 'dropped_file') {
            final path = event['path'] as String?;
            if (path == null || path.isEmpty) return null;
            try {
              final payload = await _readLocalFilePayload(path);
              return IncomingIntentPayload(
                kind: IncomingIntentKind.file,
                file: payload,
              );
            } on PlatformBridgeException catch (e) {
              return IncomingIntentPayload(
                kind: IncomingIntentKind.error,
                errorMessage: e.message,
              );
            }
          }
          return IncomingIntentPayload.fromMap(event);
        })
        .where((payload) => payload != null)
        .cast<IncomingIntentPayload>();
  }

  @override
  Future<void> shareText(String text, {String? subject}) async {
    await Clipboard.setData(ClipboardData(text: text));
  }

  @override
  Future<void> shareFile(String fileName, Uint8List bytes) async {
    // PC uses revealInExplorer / Save As instead of mobile ACTION_SEND sheet.
  }

  @override
  Future<bool> revealFile(String uri) async {
    if (uri.isEmpty) return false;
    try {
      final result = await _methodChannel.invokeMethod<bool>(
        'revealInExplorer',
        <String, Object?>{'path': uri},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> setKeepScreenOn(bool enabled) async {
    // No-op on desktop PC.
  }

  @override
  Future<void> writeAppFile(String name, String content) async {
    try {
      final dir = await _getAutosaveDir();
      final file = File('${dir.path}${Platform.pathSeparator}${_basename(name)}');
      await file.writeAsString(content, flush: true);
    } on FileSystemException {
      // Best-effort autosave
    }
  }

  @override
  Future<String?> readAppFile(String name) async {
    try {
      final dir = await _getAutosaveDir();
      final file = File('${dir.path}${Platform.pathSeparator}${_basename(name)}');
      if (!await file.exists()) return null;
      return await file.readAsString();
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<void> deleteAppFile(String name) async {
    try {
      final dir = await _getAutosaveDir();
      final file = File('${dir.path}${Platform.pathSeparator}${_basename(name)}');
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException {
      // Ignore delete error
    }
  }

  Future<Directory> _getAutosaveDir() async {
    if (appStorageDirOverride != null) {
      if (!await appStorageDirOverride!.exists()) {
        await appStorageDirOverride!.create(recursive: true);
      }
      return appStorageDirOverride!;
    }
    final localAppData = Platform.environment['LOCALAPPDATA'];
    final basePath = (localAppData != null && localAppData.isNotEmpty)
        ? '$localAppData${Platform.pathSeparator}txt_editor'
        : '${Directory.systemTemp.path}${Platform.pathSeparator}txt_editor';
    final dir = Directory('$basePath${Platform.pathSeparator}autosave');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<PlatformFilePayload> _readLocalFilePayload(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      throw const PlatformBridgeException('NOT_FOUND', '文件不存在或已被移动');
    }
    try {
      final stat = await file.stat();
      if (stat.size > maxFileBytes) {
        throw const PlatformBridgeException(
          'FILE_TOO_LARGE',
          '文件大小超过 20 MB 限制，暂不支持直接编辑',
        );
      }
      final isWritable = (stat.mode & 0x80) != 0;
      final bytes = await file.readAsBytes();
      return PlatformFilePayload(
        uri: file.path,
        name: _basename(file.path),
        size: bytes.length,
        isWritable: isWritable,
        bytes: bytes,
      );
    } on PathAccessException catch (e) {
      throw PlatformBridgeException('PERMISSION_DENIED', e.message);
    } on FileSystemException catch (e) {
      throw PlatformBridgeException(
        'READ_FAILED',
        e.osError?.message ?? e.message,
      );
    }
  }

  static String _basename(String path) {
    final normalized = path.replaceAll('\\', '/');
    final idx = normalized.lastIndexOf('/');
    final name = idx >= 0 ? normalized.substring(idx + 1) : normalized;
    return name.isEmpty ? 'untitled.txt' : name;
  }
}
