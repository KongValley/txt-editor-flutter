import '../models/search_models.dart';

class TextAnalysisService {
  const TextAnalysisService._();

  static int countLines(String text) {
    if (text.isEmpty) return 1;
    var lines = 1;
    for (var i = 0; i < text.length; i++) {
      if (text.codeUnitAt(i) == 0x0A) {
        lines++;
      }
    }
    return lines;
  }

  static CursorPosition computeCursorPosition(String text, int offset) {
    final safeOffset = offset.clamp(0, text.length);
    var line = 1;
    var lastLineStart = 0;
    for (var i = 0; i < safeOffset; i++) {
      if (text.codeUnitAt(i) == 0x0A) {
        line++;
        lastLineStart = i + 1;
      }
    }
    final column = safeOffset - lastLineStart + 1;
    return CursorPosition(line: line, column: column);
  }

  static int offsetForLine(String text, int targetLine) {
    if (targetLine <= 1 || text.isEmpty) return 0;
    var currentLine = 1;
    for (var i = 0; i < text.length; i++) {
      if (text.codeUnitAt(i) == 0x0A) {
        currentLine++;
        if (currentLine == targetLine) {
          return i + 1;
        }
      }
    }
    // If targetLine exceeds total lines, return start of last line.
    final lastNewline = text.lastIndexOf('\n');
    return lastNewline >= 0 ? lastNewline + 1 : 0;
  }

  static List<int> computeLineStartOffsets(String text) {
    final offsets = <int>[0];
    for (var i = 0; i < text.length; i++) {
      if (text.codeUnitAt(i) == 0x0A) {
        offsets.add(i + 1);
      }
    }
    return offsets;
  }

  static TextStatistics computeStatistics(String text) {
    if (text.isEmpty) {
      return const TextStatistics(
        totalChars: 0,
        charsWithoutSpaces: 0,
        lineCount: 1,
        wordOrCjkCount: 0,
        paragraphCount: 0,
      );
    }

    var totalChars = 0;
    var charsWithoutSpaces = 0;
    var lineCount = 1;
    var wordOrCjkCount = 0;
    var paragraphCount = 0;

    var inLatinWord = false;
    var currentLineHasNonSpace = false;

    for (final rune in text.runes) {
      totalChars++;

      if (rune == 0x0A) {
        lineCount++;
        if (currentLineHasNonSpace) {
          paragraphCount++;
          currentLineHasNonSpace = false;
        }
        inLatinWord = false;
        continue;
      }

      final isWhitespace = _isWhitespaceRune(rune);
      if (!isWhitespace) {
        charsWithoutSpaces++;
        currentLineHasNonSpace = true;
      }

      if (_isCjkRune(rune)) {
        wordOrCjkCount++;
        inLatinWord = false;
      } else if (_isLatinWordRune(rune)) {
        if (!inLatinWord) {
          wordOrCjkCount++;
          inLatinWord = true;
        }
      } else {
        inLatinWord = false;
      }
    }

    if (currentLineHasNonSpace) {
      paragraphCount++;
    }

    return TextStatistics(
      totalChars: totalChars,
      charsWithoutSpaces: charsWithoutSpaces,
      lineCount: lineCount,
      wordOrCjkCount: wordOrCjkCount,
      paragraphCount: paragraphCount,
    );
  }

  static SearchResult findMatches(
    String text,
    String query,
    SearchOptions options,
  ) {
    if (query.isEmpty || text.isEmpty) {
      return const SearchResult();
    }

    final pattern = _buildPattern(query, options);
    if (pattern == null) {
      return const SearchResult(errorMessage: '正则表达式语法无效');
    }

    final matches = <SearchMatch>[];
    for (final match in pattern.allMatches(text)) {
      if (match.end == match.start) continue;
      matches.add(SearchMatch(start: match.start, end: match.end));
    }

    return SearchResult(matches: matches);
  }

  static String replaceAllMatches(
    String text,
    String query,
    String replacement,
    SearchOptions options,
  ) {
    if (query.isEmpty || text.isEmpty) return text;
    final pattern = _buildPattern(query, options);
    if (pattern == null) return text;

    if (!options.useRegex) {
      return text.replaceAll(pattern, replacement);
    }

    return text.replaceAllMapped(pattern, (match) {
      return replacement.replaceAllMapped(RegExp(r'\$(\d+)'), (groupRef) {
        final index = int.tryParse(groupRef.group(1) ?? '');
        if (index == null || index < 0 || index > match.groupCount) {
          return groupRef.group(0) ?? '';
        }
        return match.group(index) ?? '';
      });
    });
  }

  static String formatByteSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  static RegExp? _buildPattern(String query, SearchOptions options) {
    var source = options.useRegex ? query : RegExp.escape(query);
    if (options.wholeWord) {
      source = '\\b(?:$source)\\b';
    }
    try {
      return RegExp(
        source,
        caseSensitive: options.caseSensitive,
        multiLine: true,
      );
    } on FormatException {
      return null;
    }
  }

  static bool _isWhitespaceRune(int rune) {
    return rune == 0x20 ||
        rune == 0x09 ||
        rune == 0x0D ||
        rune == 0x0A ||
        rune == 0x3000 ||
        rune == 0x00A0;
  }

  static bool _isCjkRune(int rune) {
    return (rune >= 0x4E00 && rune <= 0x9FFF) ||
        (rune >= 0x3400 && rune <= 0x4DBF) ||
        (rune >= 0xF900 && rune <= 0xFAFF);
  }

  static bool _isLatinWordRune(int rune) {
    return (rune >= 0x30 && rune <= 0x39) ||
        (rune >= 0x41 && rune <= 0x5A) ||
        (rune >= 0x61 && rune <= 0x7A) ||
        rune == 0x5F;
  }
}
