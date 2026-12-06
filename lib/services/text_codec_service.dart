import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/text_document.dart';
import 'platform_bridge.dart';

class DecodedTextResult {
  const DecodedTextResult({
    required this.text,
    required this.encoding,
    required this.lineEnding,
  });

  final String text;
  final TextEncoding encoding;
  final LineEnding lineEnding;
}

class TextCodecService {
  TextCodecService(this._platformBridge);

  final PlatformBridge _platformBridge;

  Future<DecodedTextResult> detectAndDecode(Uint8List bytes) async {
    if (bytes.isEmpty) {
      return const DecodedTextResult(
        text: '',
        encoding: TextEncoding.utf8,
        lineEnding: LineEnding.lf,
      );
    }

    final bomEncoding = _detectBomEncoding(bytes);
    if (bomEncoding != null) {
      final rawText = await decodeWithEncoding(bytes, bomEncoding);
      final lineEnding = detectLineEnding(rawText);
      return DecodedTextResult(
        text: normalizeLineEndings(rawText),
        encoding: bomEncoding,
        lineEnding: lineEnding,
      );
    }

    final utf16Heuristic = _detectUtf16WithoutBom(bytes);
    if (utf16Heuristic != null) {
      final rawText = await decodeWithEncoding(bytes, utf16Heuristic);
      final lineEnding = detectLineEnding(rawText);
      return DecodedTextResult(
        text: normalizeLineEndings(rawText),
        encoding: utf16Heuristic,
        lineEnding: lineEnding,
      );
    }

    // Strict UTF-8 check first (handles ASCII and standard UTF-8).
    try {
      final rawText = utf8.decode(bytes, allowMalformed: false);
      final lineEnding = detectLineEnding(rawText);
      return DecodedTextResult(
        text: normalizeLineEndings(rawText),
        encoding: TextEncoding.utf8,
        lineEnding: lineEnding,
      );
    } on FormatException {
      // Not valid UTF-8; probe common legacy/CJK encodings via native Charset.
    }

    for (final candidate in const [
      TextEncoding.gb18030,
      TextEncoding.big5,
      TextEncoding.shiftJis,
    ]) {
      try {
        final rawText = await _platformBridge.decodeBytes(
          bytes,
          candidate.javaCharset,
          reportErrors: true,
        );
        final lineEnding = detectLineEnding(rawText);
        return DecodedTextResult(
          text: normalizeLineEndings(rawText),
          encoding: candidate,
          lineEnding: lineEnding,
        );
      } on PlatformBridgeException {
        // Try next candidate
      } on MissingPluginException {
        break;
      }
    }

    // Fallback to permissive Latin-1 or UTF-8 replacement.
    final fallbackText = utf8.decode(bytes, allowMalformed: true);
    return DecodedTextResult(
      text: normalizeLineEndings(fallbackText),
      encoding: TextEncoding.utf8,
      lineEnding: detectLineEnding(fallbackText),
    );
  }

  Future<DecodedTextResult> decodeBytesWithEncoding(
    Uint8List bytes,
    TextEncoding encoding,
  ) async {
    final rawText = await decodeWithEncoding(bytes, encoding);
    return DecodedTextResult(
      text: normalizeLineEndings(rawText),
      encoding: encoding,
      lineEnding: detectLineEnding(rawText),
    );
  }

  Future<String> decodeWithEncoding(
    Uint8List bytes,
    TextEncoding encoding,
  ) async {
    if (bytes.isEmpty) return '';

    switch (encoding) {
      case TextEncoding.utf8:
        final sliced = _stripUtf8Bom(bytes);
        return utf8.decode(sliced, allowMalformed: true);
      case TextEncoding.utf8Bom:
        final sliced = _stripUtf8Bom(bytes);
        return utf8.decode(sliced, allowMalformed: true);
      case TextEncoding.utf16Le:
        return _decodeUtf16(bytes, littleEndian: true);
      case TextEncoding.utf16Be:
        return _decodeUtf16(bytes, littleEndian: false);
      case TextEncoding.latin1:
        return latin1.decode(bytes, allowInvalid: true);
      case TextEncoding.gb18030:
      case TextEncoding.big5:
      case TextEncoding.shiftJis:
        try {
          return await _platformBridge.decodeBytes(
            bytes,
            encoding.javaCharset,
            reportErrors: false,
          );
        } on MissingPluginException {
          return utf8.decode(bytes, allowMalformed: true);
        }
    }
  }

  Future<Uint8List> encodeText(
    String normalizedText,
    TextEncoding encoding,
    LineEnding lineEnding,
  ) async {
    final withLineEndings = applyLineEnding(normalizedText, lineEnding);

    switch (encoding) {
      case TextEncoding.utf8:
        return Uint8List.fromList(utf8.encode(withLineEndings));
      case TextEncoding.utf8Bom:
        final payload = utf8.encode(withLineEndings);
        final out = Uint8List(3 + payload.length);
        out[0] = 0xEF;
        out[1] = 0xBB;
        out[2] = 0xBF;
        out.setRange(3, out.length, payload);
        return out;
      case TextEncoding.utf16Le:
        return _encodeUtf16(withLineEndings, littleEndian: true);
      case TextEncoding.utf16Be:
        return _encodeUtf16(withLineEndings, littleEndian: false);
      case TextEncoding.latin1:
        return Uint8List.fromList(
          withLineEndings.codeUnits.map((c) => c <= 0xFF ? c : 0x3F).toList(),
        );
      case TextEncoding.gb18030:
      case TextEncoding.big5:
      case TextEncoding.shiftJis:
        try {
          return await _platformBridge.encodeText(
            withLineEndings,
            encoding.javaCharset,
            reportErrors: false,
          );
        } on MissingPluginException {
          return Uint8List.fromList(utf8.encode(withLineEndings));
        }
    }
  }

  static LineEnding detectLineEnding(String rawText) {
    if (rawText.isEmpty) return LineEnding.lf;
    var crlfCount = 0;
    var lfCount = 0;
    var crCount = 0;

    for (var i = 0; i < rawText.length; i++) {
      final code = rawText.codeUnitAt(i);
      if (code == 0x0D) {
        if (i + 1 < rawText.length && rawText.codeUnitAt(i + 1) == 0x0A) {
          crlfCount++;
          i++;
        } else {
          crCount++;
        }
      } else if (code == 0x0A) {
        lfCount++;
      }
    }

    if (crlfCount == 0 && lfCount == 0 && crCount == 0) {
      return LineEnding.lf;
    }
    if (crlfCount >= lfCount && crlfCount >= crCount) {
      return LineEnding.crlf;
    }
    if (crCount > lfCount && crCount > crlfCount) {
      return LineEnding.cr;
    }
    return LineEnding.lf;
  }

  static String normalizeLineEndings(String rawText) {
    if (!rawText.contains('\r')) return rawText;
    return rawText.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  }

  static String applyLineEnding(String normalizedText, LineEnding lineEnding) {
    switch (lineEnding) {
      case LineEnding.lf:
        return normalizedText;
      case LineEnding.crlf:
        return normalizedText.replaceAll('\n', '\r\n');
      case LineEnding.cr:
        return normalizedText.replaceAll('\n', '\r');
    }
  }

  TextEncoding? _detectBomEncoding(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xEF &&
        bytes[1] == 0xBB &&
        bytes[2] == 0xBF) {
      return TextEncoding.utf8Bom;
    }
    if (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xFE) {
      return TextEncoding.utf16Le;
    }
    if (bytes.length >= 2 && bytes[0] == 0xFE && bytes[1] == 0xFF) {
      return TextEncoding.utf16Be;
    }
    return null;
  }

  TextEncoding? _detectUtf16WithoutBom(Uint8List bytes) {
    if (bytes.length < 4 || bytes.length.isOdd) return null;
    final sampleLen = bytes.length > 512 ? 512 : bytes.length;
    var evenZeros = 0;
    var oddZeros = 0;
    for (var i = 0; i < sampleLen; i += 2) {
      if (bytes[i] == 0) evenZeros++;
      if (bytes[i + 1] == 0) oddZeros++;
    }
    final pairs = sampleLen ~/ 2;
    if (oddZeros > pairs * 0.45 && evenZeros < pairs * 0.1) {
      return TextEncoding.utf16Le;
    }
    if (evenZeros > pairs * 0.45 && oddZeros < pairs * 0.1) {
      return TextEncoding.utf16Be;
    }
    return null;
  }

  Uint8List _stripUtf8Bom(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xEF &&
        bytes[1] == 0xBB &&
        bytes[2] == 0xBF) {
      return bytes.sublist(3);
    }
    return bytes;
  }

  String _decodeUtf16(Uint8List bytes, {required bool littleEndian}) {
    var start = 0;
    if (bytes.length >= 2) {
      if (littleEndian && bytes[0] == 0xFF && bytes[1] == 0xFE) {
        start = 2;
      } else if (!littleEndian && bytes[0] == 0xFE && bytes[1] == 0xFF) {
        start = 2;
      }
    }

    final codeUnits = <int>[];
    var i = start;
    while (i + 1 < bytes.length) {
      final unit = littleEndian
          ? (bytes[i] | (bytes[i + 1] << 8))
          : ((bytes[i] << 8) | bytes[i + 1]);
      codeUnits.add(unit);
      i += 2;
    }
    if (i < bytes.length) {
      codeUnits.add(0xFFFD);
    }
    return String.fromCharCodes(codeUnits);
  }

  Uint8List _encodeUtf16(String text, {required bool littleEndian}) {
    final units = text.codeUnits;
    final out = Uint8List(2 + units.length * 2);
    if (littleEndian) {
      out[0] = 0xFF;
      out[1] = 0xFE;
    } else {
      out[0] = 0xFE;
      out[1] = 0xFF;
    }

    var offset = 2;
    for (final unit in units) {
      if (littleEndian) {
        out[offset++] = unit & 0xFF;
        out[offset++] = (unit >> 8) & 0xFF;
      } else {
        out[offset++] = (unit >> 8) & 0xFF;
        out[offset++] = unit & 0xFF;
      }
    }
    return out;
  }
}
