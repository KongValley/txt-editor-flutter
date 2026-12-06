class SearchOptions {
  const SearchOptions({
    this.caseSensitive = false,
    this.useRegex = false,
    this.wholeWord = false,
  });

  final bool caseSensitive;
  final bool useRegex;
  final bool wholeWord;

  SearchOptions copyWith({
    bool? caseSensitive,
    bool? useRegex,
    bool? wholeWord,
  }) {
    return SearchOptions(
      caseSensitive: caseSensitive ?? this.caseSensitive,
      useRegex: useRegex ?? this.useRegex,
      wholeWord: wholeWord ?? this.wholeWord,
    );
  }
}

class SearchMatch {
  const SearchMatch({
    required this.start,
    required this.end,
  });

  final int start;
  final int end;

  int get length => end - start;
}

class SearchResult {
  const SearchResult({
    this.matches = const [],
    this.errorMessage,
  });

  final List<SearchMatch> matches;
  final String? errorMessage;

  bool get hasError => errorMessage != null;
}

class CursorPosition {
  const CursorPosition({
    required this.line,
    required this.column,
  });

  final int line;
  final int column;
}

class TextStatistics {
  const TextStatistics({
    required this.totalChars,
    required this.charsWithoutSpaces,
    required this.lineCount,
    required this.wordOrCjkCount,
    required this.paragraphCount,
  });

  final int totalChars;
  final int charsWithoutSpaces;
  final int lineCount;
  final int wordOrCjkCount;
  final int paragraphCount;
}
