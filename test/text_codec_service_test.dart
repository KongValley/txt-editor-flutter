import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:txt_editor/models/text_document.dart';
import 'package:txt_editor/services/platform_bridge.dart';
import 'package:txt_editor/services/text_codec_service.dart';

class _CodecFakePlatformBridge implements PlatformBridge {
  _CodecFakePlatformBridge({this.gbkDecodeMap = const {}});

  final Map<String, String> gbkDecodeMap;
  final Map<String, Uint8List> gbkEncodeMap = {};

  @override
  Future<String> decodeBytes(
    Uint8List bytes,
    String charset, {
    bool reportErrors = false,
  }) async {
    final key = '$charset:${bytes.join(',')}';
    if (gbkDecodeMap.containsKey(key)) {
      return gbkDecodeMap[key]!;
    }
    if (reportErrors) {
      throw const PlatformBridgeException('DECODE_ERROR', 'Unsupported in fake');
    }
    return utf8.decode(bytes, allowMalformed: true);
  }

  @override
  Future<Uint8List> encodeText(
    String text,
    String charset, {
    bool reportErrors = false,
  }) async {
    return gbkEncodeMap['$charset:$text'] ?? Uint8List.fromList(utf8.encode(text));
  }

  @override
  Future<PlatformSaveResult?> createDocument(String suggestedName, Uint8List bytes) =>
      throw UnimplementedError();

  @override
  Future<void> deleteAppFile(String name) async {}

  @override
  Future<IncomingIntentPayload?> getInitialIntent() async => null;

  @override
  Stream<IncomingIntentPayload> get intentStream => const Stream.empty();

  @override
  Future<PlatformFilePayload?> openDocument() async => null;

  @override
  Future<String?> readAppFile(String name) async => null;

  @override
  Future<PlatformFilePayload> readDocument(String uri) =>
      throw UnimplementedError();

  @override
  Future<PlatformSaveResult> saveDocument(String uri, Uint8List bytes) =>
      throw UnimplementedError();

  @override
  bool get supportsRevealInFolder => false;

  @override
  bool get supportsFileShare => true;

  @override
  String? get shareTextFeedback => null;

  @override
  Future<bool> revealFile(String uri) async => false;

  @override
  Future<void> setKeepScreenOn(bool enabled) async {}

  @override
  Future<void> shareFile(String fileName, Uint8List bytes) async {}

  @override
  Future<void> shareText(String text, {String? subject}) async {}

  @override
  Future<void> writeAppFile(String name, String content) async {}
}

void main() {
  group('TextCodecService', () {
    test('detects and decodes UTF-8 and normalizes CRLF', () async {
      final service = TextCodecService(_CodecFakePlatformBridge());
      final bytes = Uint8List.fromList(utf8.encode('第一行\r\n第二行\r\n'));

      final result = await service.detectAndDecode(bytes);

      expect(result.encoding, TextEncoding.utf8);
      expect(result.lineEnding, LineEnding.crlf);
      expect(result.text, '第一行\n第二行\n');
    });

    test('detects UTF-8 BOM and preserves BOM on re-encode', () async {
      final service = TextCodecService(_CodecFakePlatformBridge());
      final raw = Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode('你好TXT')]);

      final decoded = await service.detectAndDecode(raw);
      expect(decoded.encoding, TextEncoding.utf8Bom);
      expect(decoded.text, '你好TXT');

      final encoded = await service.encodeText(
        '你好TXT\n下一行',
        TextEncoding.utf8Bom,
        LineEnding.crlf,
      );
      expect(encoded.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
      expect(utf8.decode(encoded.sublist(3)), '你好TXT\r\n下一行');
    });

    test('roundtrips UTF-16LE and UTF-16BE with BOM', () async {
      final service = TextCodecService(_CodecFakePlatformBridge());

      final leBytes = await service.encodeText(
        'Hello中文\nLine2',
        TextEncoding.utf16Le,
        LineEnding.lf,
      );
      expect(leBytes.sublist(0, 2), [0xFF, 0xFE]);
      final leDecoded = await service.detectAndDecode(leBytes);
      expect(leDecoded.encoding, TextEncoding.utf16Le);
      expect(leDecoded.text, 'Hello中文\nLine2');

      final beBytes = await service.encodeText(
        'Hello中文\nLine2',
        TextEncoding.utf16Be,
        LineEnding.cr,
      );
      expect(beBytes.sublist(0, 2), [0xFE, 0xFF]);
      final beDecoded = await service.detectAndDecode(beBytes);
      expect(beDecoded.encoding, TextEncoding.utf16Be);
      expect(beDecoded.lineEnding, LineEnding.cr);
      expect(beDecoded.text, 'Hello中文\nLine2');
    });

    test('detects UTF-16LE without BOM via zero-byte heuristic', () async {
      final service = TextCodecService(_CodecFakePlatformBridge());
      // "ABCD" in UTF-16LE without BOM
      final bytes = Uint8List.fromList([0x41, 0x00, 0x42, 0x00, 0x43, 0x00, 0x44, 0x00]);

      final decoded = await service.detectAndDecode(bytes);
      expect(decoded.encoding, TextEncoding.utf16Le);
      expect(decoded.text, 'ABCD');
    });

    test('falls back to GB18030 via platform bridge when bytes are not valid UTF-8', () async {
      // GBK bytes for "中文" -> [0xD6, 0xD0, 0xCE, 0xC4]
      final gbkBytes = Uint8List.fromList([0xD6, 0xD0, 0xCE, 0xC4]);
      final bridge = _CodecFakePlatformBridge(
        gbkDecodeMap: {
          'GB18030:${gbkBytes.join(',')}': '中文',
        },
      );
      final service = TextCodecService(bridge);

      final decoded = await service.detectAndDecode(gbkBytes);
      expect(decoded.encoding, TextEncoding.gb18030);
      expect(decoded.text, '中文');
    });

    test('detectLineEnding handles LF, CRLF, CR, and empty strings', () {
      expect(TextCodecService.detectLineEnding(''), LineEnding.lf);
      expect(TextCodecService.detectLineEnding('a\nb\nc'), LineEnding.lf);
      expect(TextCodecService.detectLineEnding('a\r\nb\r\nc'), LineEnding.crlf);
      expect(TextCodecService.detectLineEnding('a\rb\rc'), LineEnding.cr);
    });
  });
}
