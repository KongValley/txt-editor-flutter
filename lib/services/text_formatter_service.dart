import '../models/format_options.dart';

class TextFormatResult {
  const TextFormatResult({
    required this.text,
    required this.paragraphCount,
    required this.chapterCount,
    required this.mergedLinesCount,
    required this.removedBlankLinesCount,
    required this.changed,
  });

  final String text;
  final int paragraphCount;
  final int chapterCount;
  final int mergedLinesCount;
  final int removedBlankLinesCount;
  final bool changed;
}

class _RawLine {
  const _RawLine({
    required this.trimmed,
    required this.hadExplicitIndent,
    required this.isHeading,
    required this.isDivider,
  });

  final String trimmed;
  final bool hadExplicitIndent;
  final bool isHeading;
  final bool isDivider;

  bool get isEmpty => trimmed.isEmpty;
}

class TextFormatterService {
  const TextFormatterService._();

  static final RegExp _invisibleChars = RegExp(
    r'[\u200B\u200C\u200D\u200E\u200F\uFEFF\u00AD]',
  );

  static final RegExp _unicodeSpaces = RegExp(
    r'[\u00A0\u2000-\u200A\u202F\u205F]',
  );

  static final RegExp _multiSpaces = RegExp(r'[ \t]{2,}');

  static final RegExp _ellipsisPattern = RegExp(
    r'(?<![A-Za-z0-9/])\.(?:\s*\.){2,}(?![A-Za-z0-9/])',
  );

  static final RegExp _cjkChapterPattern = RegExp(
    r'^(?:正文[\s　]*)?(?:【|\[)?第\s*[零一二三四五六七八九十百千万两0-9]+\s*[章节回卷部篇幕集](?:[\s　:：\-—·、.\】\]].*)?$',
  );

  static final RegExp _cjkSpecialHeadingPattern = RegExp(
    r'^(?:序章|序言|楔子|引子|前言|尾声|终章|后记|番外(?:\s*[一二三四五六七八九十0-9]+)?)(?:[\s　:：\-—·].*)?$',
  );

  static final RegExp _englishChapterPattern = RegExp(
    r'^(?:chapter|prologue|epilogue|interlude)\s+(?:[0-9]+|[ivxlcdm]+)(?:[\s:.\-—].*)?$',
    caseSensitive: false,
  );

  static final RegExp _dividerPattern = RegExp(
    r'^[\*\-=—~_·•◆◇★☆]{3,}$',
  );

  static const String _terminalPunctuation =
      '。！？….”’」』）】》：:.!?"\'`;；~～';

  static const String _dialogueOpeners = '“「『"\'【（(';

  static bool isChapterHeading(String trimmedLine) {
    if (trimmedLine.isEmpty || trimmedLine.length > 50) return false;
    if (trimmedLine.endsWith('。') ||
        trimmedLine.endsWith('，') ||
        trimmedLine.endsWith('；')) {
      return false;
    }
    return _cjkChapterPattern.hasMatch(trimmedLine) ||
        _cjkSpecialHeadingPattern.hasMatch(trimmedLine) ||
        _englishChapterPattern.hasMatch(trimmedLine);
  }

  static bool isDividerLine(String trimmedLine) {
    if (trimmedLine.isEmpty) return false;
    return _dividerPattern.hasMatch(trimmedLine);
  }

  static TextFormatResult format(String input, TextFormatOptions options) {
    if (input.isEmpty) {
      return const TextFormatResult(
        text: '',
        paragraphCount: 0,
        chapterCount: 0,
        mergedLinesCount: 0,
        removedBlankLinesCount: 0,
        changed: false,
      );
    }

    final normalizedInput = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final sourceLines = normalizedInput.split('\n');

    final parsedLines = <_RawLine>[];
    var originalBlankLines = 0;

    for (final raw in sourceLines) {
      var cleaned = raw.replaceAll(_invisibleChars, '');
      cleaned = cleaned.replaceAll(_unicodeSpaces, ' ');
      final hadExplicitIndent = _hasExplicitIndent(cleaned);
      var trimmed = _trimBothEnds(cleaned);

      if (trimmed.isEmpty) {
        originalBlankLines++;
        parsedLines.add(
          const _RawLine(
            trimmed: '',
            hadExplicitIndent: false,
            isHeading: false,
            isDivider: false,
          ),
        );
        continue;
      }

      if (options.collapseInternalSpaces) {
        trimmed = trimmed.replaceAll(_multiSpaces, ' ');
      }
      if (options.normalizeEllipsis) {
        trimmed = trimmed.replaceAll(_ellipsisPattern, '……');
      }

      final heading =
          options.formatChapterHeadings && isChapterHeading(trimmed);
      final divider = isDividerLine(trimmed);

      parsedLines.add(
        _RawLine(
          trimmed: trimmed,
          hadExplicitIndent: hadExplicitIndent,
          isHeading: heading,
          isDivider: divider,
        ),
      );
    }

    // Collect non-empty blocks, optionally merging accidental hard line wraps.
    final blocks = <_RawLine>[];
    var mergedLinesCount = 0;

    for (var i = 0; i < parsedLines.length; i++) {
      final current = parsedLines[i];
      if (current.isEmpty) continue;

      if (options.mergeBrokenLines &&
          blocks.isNotEmpty &&
          _shouldMerge(previousWasBlank: i > 0 && parsedLines[i - 1].isEmpty, prev: blocks.last, next: current)) {
        final prev = blocks.removeLast();
        final joinedText = _joinWrappedLines(prev.trimmed, current.trimmed);
        blocks.add(
          _RawLine(
            trimmed: joinedText,
            hadExplicitIndent: prev.hadExplicitIndent,
            isHeading: false,
            isDivider: false,
          ),
        );
        mergedLinesCount++;
      } else {
        blocks.add(current);
      }
    }

    if (blocks.isEmpty) {
      return TextFormatResult(
        text: '',
        paragraphCount: 0,
        chapterCount: 0,
        mergedLinesCount: 0,
        removedBlankLinesCount: originalBlankLines,
        changed: normalizedInput.isNotEmpty,
      );
    }

    final outputLines = <String>[];
    var chapterCount = 0;
    var paragraphCount = 0;
    var newBlankLines = 0;

    for (var i = 0; i < blocks.length; i++) {
      final block = blocks[i];

      if (i > 0) {
        final needsBlankLine =
            options.spacing == ParagraphSpacing.singleBlankLine ||
                (block.isHeading && options.blankLineBeforeChapter);
        if (needsBlankLine) {
          outputLines.add('');
          newBlankLines++;
        }
      }

      if (block.isHeading) {
        chapterCount++;
        outputLines.add(block.trimmed);
      } else if (block.isDivider) {
        outputLines.add(block.trimmed);
      } else {
        paragraphCount++;
        outputLines.add('${options.indent.prefix}${block.trimmed}');
      }
    }

    final formatted = outputLines.join('\n');
    final removedBlankLines = (originalBlankLines - newBlankLines).clamp(0, originalBlankLines);

    return TextFormatResult(
      text: formatted,
      paragraphCount: paragraphCount,
      chapterCount: chapterCount,
      mergedLinesCount: mergedLinesCount,
      removedBlankLinesCount: removedBlankLines,
      changed: formatted != normalizedInput,
    );
  }

  static bool _shouldMerge({
    required bool previousWasBlank,
    required _RawLine prev,
    required _RawLine next,
  }) {
    if (previousWasBlank) return false;
    if (prev.isHeading || prev.isDivider || next.isHeading || next.isDivider) {
      return false;
    }
    if (next.hadExplicitIndent) {
      return false;
    }
    if (next.trimmed.isNotEmpty &&
        _dialogueOpeners.contains(next.trimmed[0])) {
      return false;
    }
    final lastChar = prev.trimmed[prev.trimmed.length - 1];
    if (_terminalPunctuation.contains(lastChar)) {
      return false;
    }
    return true;
  }

  static String _joinWrappedLines(String first, String second) {
    if (first.isEmpty) return second;
    if (second.isEmpty) return first;
    final lastUnit = first.codeUnitAt(first.length - 1);
    final firstUnit = second.codeUnitAt(0);
    if (_isAsciiWordOrPunct(lastUnit) && _isAsciiWordOrPunct(firstUnit)) {
      return '$first $second';
    }
    return '$first$second';
  }

  static bool _isAsciiWordOrPunct(int codeUnit) {
    return (codeUnit >= 0x30 && codeUnit <= 0x39) ||
        (codeUnit >= 0x41 && codeUnit <= 0x5A) ||
        (codeUnit >= 0x61 && codeUnit <= 0x7A);
  }

  static bool _hasExplicitIndent(String line) {
    if (line.isEmpty) return false;
    if (line.startsWith('\u3000') || line.startsWith('\t')) return true;
    return line.startsWith('  ');
  }

  static String _trimBothEnds(String input) {
    var start = 0;
    var end = input.length;
    while (start < end && _isTrimSpace(input.codeUnitAt(start))) {
      start++;
    }
    while (end > start && _isTrimSpace(input.codeUnitAt(end - 1))) {
      end--;
    }
    return input.substring(start, end);
  }

  static bool _isTrimSpace(int unit) {
    return unit == 0x20 || unit == 0x09 || unit == 0x3000;
  }
}
