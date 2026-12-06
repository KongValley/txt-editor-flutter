import 'dart:typed_data';

enum TextEncoding {
  utf8('UTF-8', 'UTF-8', false),
  utf8Bom('UTF-8 BOM', 'UTF-8', true),
  gb18030('GB18030 / GBK', 'GB18030', false),
  utf16Le('UTF-16 LE', 'UTF-16LE', true),
  utf16Be('UTF-16 BE', 'UTF-16BE', true),
  big5('Big5 繁体', 'Big5', false),
  shiftJis('Shift-JIS', 'Shift_JIS', false),
  latin1('ISO-8859-1', 'ISO-8859-1', false);

  const TextEncoding(this.label, this.javaCharset, this.hasBom);

  final String label;
  final String javaCharset;
  final bool hasBom;

  static TextEncoding fromKey(String? key) {
    return TextEncoding.values.firstWhere(
      (encoding) => encoding.name == key,
      orElse: () => TextEncoding.utf8,
    );
  }
}

enum LineEnding {
  lf('LF (\\n)', '\n', 'Unix / Android'),
  crlf('CRLF (\\r\\n)', '\r\n', 'Windows'),
  cr('CR (\\r)', '\r', 'Classic Mac');

  const LineEnding(this.label, this.sequence, this.description);

  final String label;
  final String sequence;
  final String description;

  String get shortLabel {
    switch (this) {
      case LineEnding.lf:
        return 'LF';
      case LineEnding.crlf:
        return 'CRLF';
      case LineEnding.cr:
        return 'CR';
    }
  }

  static LineEnding fromKey(String? key) {
    return LineEnding.values.firstWhere(
      (ending) => ending.name == key,
      orElse: () => LineEnding.lf,
    );
  }
}

class TextDocument {
  const TextDocument({
    required this.title,
    this.uri,
    this.encoding = TextEncoding.utf8,
    this.lineEnding = LineEnding.lf,
    this.isWritable = true,
    this.isDirty = false,
    this.rawBytes,
    this.fileSizeBytes = 0,
    this.lastSavedAt,
  });

  final String title;
  final String? uri;
  final TextEncoding encoding;
  final LineEnding lineEnding;
  final bool isWritable;
  final bool isDirty;
  final Uint8List? rawBytes;
  final int fileSizeBytes;
  final DateTime? lastSavedAt;

  bool get hasBackingFile => uri != null && uri!.isNotEmpty;
  bool get isReadOnlyFile => hasBackingFile && !isWritable;

  TextDocument copyWith({
    String? title,
    Object? uri = _sentinel,
    TextEncoding? encoding,
    LineEnding? lineEnding,
    bool? isWritable,
    bool? isDirty,
    Object? rawBytes = _sentinel,
    int? fileSizeBytes,
    Object? lastSavedAt = _sentinel,
  }) {
    return TextDocument(
      title: title ?? this.title,
      uri: identical(uri, _sentinel) ? this.uri : uri as String?,
      encoding: encoding ?? this.encoding,
      lineEnding: lineEnding ?? this.lineEnding,
      isWritable: isWritable ?? this.isWritable,
      isDirty: isDirty ?? this.isDirty,
      rawBytes:
          identical(rawBytes, _sentinel) ? this.rawBytes : rawBytes as Uint8List?,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      lastSavedAt: identical(lastSavedAt, _sentinel)
          ? this.lastSavedAt
          : lastSavedAt as DateTime?,
    );
  }

  static const Object _sentinel = Object();
}
