import 'dart:async';
import 'package:flutter/services.dart';

class PlatformFilePayload {
  const PlatformFilePayload({
    required this.uri,
    required this.name,
    required this.size,
    required this.isWritable,
    required this.bytes,
  });

  final String uri;
  final String name;
  final int size;
  final bool isWritable;
  final Uint8List bytes;

  factory PlatformFilePayload.fromMap(Map<Object?, Object?> map) {
    final rawBytes = map['bytes'];
    return PlatformFilePayload(
      uri: (map['uri'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'untitled.txt',
      size: (map['size'] as num?)?.toInt() ?? 0,
      isWritable: (map['isWritable'] as bool?) ?? false,
      bytes: rawBytes is Uint8List ? rawBytes : Uint8List(0),
    );
  }
}

class PlatformSaveResult {
  const PlatformSaveResult({
    required this.uri,
    required this.name,
    required this.size,
    this.isWritable = true,
  });

  final String uri;
  final String name;
  final int size;
  final bool isWritable;

  factory PlatformSaveResult.fromMap(Map<Object?, Object?> map) {
    return PlatformSaveResult(
      uri: (map['uri'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'untitled.txt',
      size: (map['size'] as num?)?.toInt() ?? 0,
      isWritable: (map['isWritable'] as bool?) ?? true,
    );
  }
}

enum IncomingIntentKind {
  file,
  sharedText,
  error,
}

class IncomingIntentPayload {
  const IncomingIntentPayload({
    required this.kind,
    this.file,
    this.sharedText,
    this.errorMessage,
  });

  final IncomingIntentKind kind;
  final PlatformFilePayload? file;
  final String? sharedText;
  final String? errorMessage;

  static IncomingIntentPayload? fromMap(Map<Object?, Object?>? map) {
    if (map == null) return null;
    final kindRaw = map['kind'] as String?;
    switch (kindRaw) {
      case 'file':
        return IncomingIntentPayload(
          kind: IncomingIntentKind.file,
          file: PlatformFilePayload.fromMap(map),
        );
      case 'shared_text':
        return IncomingIntentPayload(
          kind: IncomingIntentKind.sharedText,
          sharedText: (map['text'] as String?) ?? '',
        );
      case 'error':
        return IncomingIntentPayload(
          kind: IncomingIntentKind.error,
          errorMessage: (map['error'] as String?) ?? '无法打开外部文件',
        );
      default:
        return null;
    }
  }
}

class PlatformBridgeException implements Exception {
  const PlatformBridgeException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'PlatformBridgeException($code): $message';
}

abstract class PlatformBridge {
  Future<PlatformFilePayload?> openDocument();
  Future<PlatformSaveResult?> createDocument(
    String suggestedName,
    Uint8List bytes,
  );
  Future<PlatformSaveResult> saveDocument(String uri, Uint8List bytes);
  Future<PlatformFilePayload> readDocument(String uri);
  Future<String> decodeBytes(
    Uint8List bytes,
    String charset, {
    bool reportErrors = false,
  });
  Future<Uint8List> encodeText(
    String text,
    String charset, {
    bool reportErrors = false,
  });
  Future<IncomingIntentPayload?> getInitialIntent();
  Stream<IncomingIntentPayload> get intentStream;
  Future<void> shareText(String text, {String? subject});
  Future<void> shareFile(String fileName, Uint8List bytes);
  Future<bool> revealFile(String uri);
  bool get supportsRevealInFolder;
  bool get supportsFileShare;
  String? get shareTextFeedback;
  Future<void> setKeepScreenOn(bool enabled);
  Future<void> writeAppFile(String name, String content);
  Future<String?> readAppFile(String name);
  Future<void> deleteAppFile(String name);
}

class AndroidPlatformBridge implements PlatformBridge {
  AndroidPlatformBridge({
    MethodChannel? methodChannel,
    EventChannel? intentChannel,
  })  : _methodChannel = methodChannel ??
            const MethodChannel('com.txteditor.txt_editor/platform'),
        _intentChannel = intentChannel ??
            const EventChannel('com.txteditor.txt_editor/intents');

  final MethodChannel _methodChannel;
  final EventChannel _intentChannel;
  Stream<IncomingIntentPayload>? _cachedIntentStream;

  @override
  Future<PlatformFilePayload?> openDocument() async {
    try {
      final result =
          await _methodChannel.invokeMapMethod<Object?, Object?>('openDocument');
      if (result == null) return null;
      return PlatformFilePayload.fromMap(result);
    } on PlatformException catch (e) {
      throw PlatformBridgeException(e.code, e.message ?? '打开文件失败');
    } on MissingPluginException {
      throw const PlatformBridgeException(
        'UNSUPPORTED_PLATFORM',
        '当前平台不支持原生文件选择器',
      );
    }
  }

  @override
  Future<PlatformSaveResult?> createDocument(
    String suggestedName,
    Uint8List bytes,
  ) async {
    try {
      final result = await _methodChannel.invokeMapMethod<Object?, Object?>(
        'createDocument',
        <String, Object?>{
          'suggestedName': suggestedName,
          'bytes': bytes,
        },
      );
      if (result == null) return null;
      return PlatformSaveResult.fromMap(result);
    } on PlatformException catch (e) {
      throw PlatformBridgeException(e.code, e.message ?? '创建文件失败');
    } on MissingPluginException {
      throw const PlatformBridgeException(
        'UNSUPPORTED_PLATFORM',
        '当前平台不支持原生文件保存',
      );
    }
  }

  @override
  Future<PlatformSaveResult> saveDocument(String uri, Uint8List bytes) async {
    try {
      final result = await _methodChannel.invokeMapMethod<Object?, Object?>(
        'saveDocument',
        <String, Object?>{
          'uri': uri,
          'bytes': bytes,
        },
      );
      if (result == null) {
        throw const PlatformBridgeException('SAVE_FAILED', '保存返回空结果');
      }
      return PlatformSaveResult.fromMap(result);
    } on PlatformException catch (e) {
      throw PlatformBridgeException(e.code, e.message ?? '保存文件失败');
    } on MissingPluginException {
      throw const PlatformBridgeException(
        'UNSUPPORTED_PLATFORM',
        '当前平台不支持写入文件',
      );
    }
  }

  @override
  Future<PlatformFilePayload> readDocument(String uri) async {
    try {
      final result = await _methodChannel.invokeMapMethod<Object?, Object?>(
        'readDocument',
        <String, Object?>{'uri': uri},
      );
      if (result == null) {
        throw const PlatformBridgeException('READ_FAILED', '未能读取文件内容');
      }
      return PlatformFilePayload.fromMap(result);
    } on PlatformException catch (e) {
      throw PlatformBridgeException(e.code, e.message ?? '读取文件失败');
    } on MissingPluginException {
      throw const PlatformBridgeException(
        'UNSUPPORTED_PLATFORM',
        '当前平台不支持读取文件',
      );
    }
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
    try {
      final result = await _methodChannel
          .invokeMapMethod<Object?, Object?>('getInitialIntent');
      return IncomingIntentPayload.fromMap(result);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Stream<IncomingIntentPayload> get intentStream {
    return _cachedIntentStream ??= _intentChannel
        .receiveBroadcastStream()
        .map((event) =>
            event is Map<Object?, Object?>
                ? IncomingIntentPayload.fromMap(event)
                : null)
        .where((payload) => payload != null)
        .cast<IncomingIntentPayload>();
  }

  @override
  Future<void> shareText(String text, {String? subject}) async {
    try {
      await _methodChannel.invokeMethod<bool>(
        'shareText',
        <String, Object?>{
          'text': text,
          'subject': subject,
        },
      );
    } on MissingPluginException {
      // No-op outside Android
    } on PlatformException catch (e) {
      throw PlatformBridgeException(e.code, e.message ?? '分享文本失败');
    }
  }

  @override
  Future<void> shareFile(String fileName, Uint8List bytes) async {
    try {
      await _methodChannel.invokeMethod<bool>(
        'shareFile',
        <String, Object?>{
          'fileName': fileName,
          'bytes': bytes,
        },
      );
    } on MissingPluginException {
      // No-op outside Android
    } on PlatformException catch (e) {
      throw PlatformBridgeException(e.code, e.message ?? '分享文件失败');
    }
  }

  @override
  bool get supportsRevealInFolder => false;

  @override
  bool get supportsFileShare => true;

  @override
  String? get shareTextFeedback => null;

  @override
  Future<bool> revealFile(String uri) async => false;

  @override
  Future<void> setKeepScreenOn(bool enabled) async {
    try {
      await _methodChannel.invokeMethod<bool>(
        'setKeepScreenOn',
        <String, Object?>{'enabled': enabled},
      );
    } on MissingPluginException {
      // No-op outside Android
    } on PlatformException {
      // Ignore screen flag error
    }
  }

  @override
  Future<void> writeAppFile(String name, String content) async {
    try {
      await _methodChannel.invokeMethod<bool>(
        'writeAppFile',
        <String, Object?>{
          'name': name,
          'content': content,
        },
      );
    } on MissingPluginException {
      // No-op outside Android
    }
  }

  @override
  Future<String?> readAppFile(String name) async {
    try {
      return await _methodChannel.invokeMethod<String>(
        'readAppFile',
        <String, Object?>{'name': name},
      );
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<void> deleteAppFile(String name) async {
    try {
      await _methodChannel.invokeMethod<bool>(
        'deleteAppFile',
        <String, Object?>{'name': name},
      );
    } on MissingPluginException {
      // No-op outside Android
    }
  }
}
