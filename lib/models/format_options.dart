enum ParagraphIndent {
  twoFullWidthSpaces('两全角空格 (　　)', '\u3000\u3000'),
  fourSpaces('4 个半角空格', '    '),
  twoSpaces('2 个半角空格', '  '),
  none('顶格无缩进', '');

  const ParagraphIndent(this.label, this.prefix);

  final String label;
  final String prefix;

  static ParagraphIndent fromKey(String? key) {
    return ParagraphIndent.values.firstWhere(
      (value) => value.name == key,
      orElse: () => ParagraphIndent.twoFullWidthSpaces,
    );
  }
}

enum ParagraphSpacing {
  singleBlankLine('段间空 1 行', '段落之间保留一行空白，手机阅读更舒适'),
  compact('紧凑无空行', '段间不留空行，仅靠首行缩进分段');

  const ParagraphSpacing(this.label, this.description);

  final String label;
  final String description;

  static ParagraphSpacing fromKey(String? key) {
    return ParagraphSpacing.values.firstWhere(
      (value) => value.name == key,
      orElse: () => ParagraphSpacing.singleBlankLine,
    );
  }
}

enum FormatPreset {
  novelReading('小说阅读（推荐）'),
  novelCompact('紧凑小说'),
  fixWrappedNovel('修复硬断行'),
  cleanPlainText('顶格空行纯文本');

  const FormatPreset(this.label);

  final String label;
}

class TextFormatOptions {
  const TextFormatOptions({
    this.indent = ParagraphIndent.twoFullWidthSpaces,
    this.spacing = ParagraphSpacing.singleBlankLine,
    this.formatChapterHeadings = true,
    this.blankLineBeforeChapter = true,
    this.mergeBrokenLines = false,
    this.collapseInternalSpaces = true,
    this.normalizeEllipsis = false,
    this.convertTraditionalToSimplified = false,
  });

  final ParagraphIndent indent;
  final ParagraphSpacing spacing;
  final bool formatChapterHeadings;
  final bool blankLineBeforeChapter;
  final bool mergeBrokenLines;
  final bool collapseInternalSpaces;
  final bool normalizeEllipsis;
  final bool convertTraditionalToSimplified;

  factory TextFormatOptions.fromPreset(FormatPreset preset) {
    switch (preset) {
      case FormatPreset.novelReading:
        return const TextFormatOptions(
          indent: ParagraphIndent.twoFullWidthSpaces,
          spacing: ParagraphSpacing.singleBlankLine,
          formatChapterHeadings: true,
          blankLineBeforeChapter: true,
          mergeBrokenLines: false,
          collapseInternalSpaces: true,
          normalizeEllipsis: false,
        );
      case FormatPreset.novelCompact:
        return const TextFormatOptions(
          indent: ParagraphIndent.twoFullWidthSpaces,
          spacing: ParagraphSpacing.compact,
          formatChapterHeadings: true,
          blankLineBeforeChapter: true,
          mergeBrokenLines: false,
          collapseInternalSpaces: true,
          normalizeEllipsis: false,
        );
      case FormatPreset.fixWrappedNovel:
        return const TextFormatOptions(
          indent: ParagraphIndent.twoFullWidthSpaces,
          spacing: ParagraphSpacing.singleBlankLine,
          formatChapterHeadings: true,
          blankLineBeforeChapter: true,
          mergeBrokenLines: true,
          collapseInternalSpaces: true,
          normalizeEllipsis: true,
        );
      case FormatPreset.cleanPlainText:
        return const TextFormatOptions(
          indent: ParagraphIndent.none,
          spacing: ParagraphSpacing.singleBlankLine,
          formatChapterHeadings: false,
          blankLineBeforeChapter: false,
          mergeBrokenLines: false,
          collapseInternalSpaces: true,
          normalizeEllipsis: false,
        );
    }
  }

  TextFormatOptions copyWith({
    ParagraphIndent? indent,
    ParagraphSpacing? spacing,
    bool? formatChapterHeadings,
    bool? blankLineBeforeChapter,
    bool? mergeBrokenLines,
    bool? collapseInternalSpaces,
    bool? normalizeEllipsis,
    bool? convertTraditionalToSimplified,
  }) {
    return TextFormatOptions(
      indent: indent ?? this.indent,
      spacing: spacing ?? this.spacing,
      formatChapterHeadings:
          formatChapterHeadings ?? this.formatChapterHeadings,
      blankLineBeforeChapter:
          blankLineBeforeChapter ?? this.blankLineBeforeChapter,
      mergeBrokenLines: mergeBrokenLines ?? this.mergeBrokenLines,
      collapseInternalSpaces:
          collapseInternalSpaces ?? this.collapseInternalSpaces,
      normalizeEllipsis: normalizeEllipsis ?? this.normalizeEllipsis,
      convertTraditionalToSimplified:
          convertTraditionalToSimplified ?? this.convertTraditionalToSimplified,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'indent': indent.name,
      'spacing': spacing.name,
      'formatChapterHeadings': formatChapterHeadings,
      'blankLineBeforeChapter': blankLineBeforeChapter,
      'mergeBrokenLines': mergeBrokenLines,
      'collapseInternalSpaces': collapseInternalSpaces,
      'normalizeEllipsis': normalizeEllipsis,
      'convertTraditionalToSimplified': convertTraditionalToSimplified,
    };
  }

  factory TextFormatOptions.fromJson(Map<String, dynamic> json) {
    return TextFormatOptions(
      indent: ParagraphIndent.fromKey(json['indent'] as String?),
      spacing: ParagraphSpacing.fromKey(json['spacing'] as String?),
      formatChapterHeadings: json['formatChapterHeadings'] as bool? ?? true,
      blankLineBeforeChapter: json['blankLineBeforeChapter'] as bool? ?? true,
      mergeBrokenLines: json['mergeBrokenLines'] as bool? ?? false,
      collapseInternalSpaces: json['collapseInternalSpaces'] as bool? ?? true,
      normalizeEllipsis: json['normalizeEllipsis'] as bool? ?? false,
      convertTraditionalToSimplified:
          json['convertTraditionalToSimplified'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TextFormatOptions &&
        other.indent == indent &&
        other.spacing == spacing &&
        other.formatChapterHeadings == formatChapterHeadings &&
        other.blankLineBeforeChapter == blankLineBeforeChapter &&
        other.mergeBrokenLines == mergeBrokenLines &&
        other.collapseInternalSpaces == collapseInternalSpaces &&
        other.normalizeEllipsis == normalizeEllipsis &&
        other.convertTraditionalToSimplified == convertTraditionalToSimplified;
  }

  @override
  int get hashCode => Object.hash(
        indent,
        spacing,
        formatChapterHeadings,
        blankLineBeforeChapter,
        mergeBrokenLines,
        collapseInternalSpaces,
        normalizeEllipsis,
        convertTraditionalToSimplified,
      );
}
