import 'package:flutter_test/flutter_test.dart';
import 'package:txt_editor/models/search_models.dart';
import 'package:txt_editor/services/text_analysis_service.dart';

void main() {
  group('TextAnalysisService', () {
    test('computes cursor position and line start offsets accurately', () {
      const text = '第一行\nabc\n第三行内容';
      expect(TextAnalysisService.countLines(text), 3);
      expect(TextAnalysisService.computeLineStartOffsets(text), [0, 4, 8]);

      final p1 = TextAnalysisService.computeCursorPosition(text, 0);
      expect(p1.line, 1);
      expect(p1.column, 1);

      final p2 = TextAnalysisService.computeCursorPosition(text, 6);
      expect(p2.line, 2);
      expect(p2.column, 3);

      expect(TextAnalysisService.offsetForLine(text, 1), 0);
      expect(TextAnalysisService.offsetForLine(text, 2), 4);
      expect(TextAnalysisService.offsetForLine(text, 3), 8);
      expect(TextAnalysisService.offsetForLine(text, 99), 8);
    });

    test('computes statistics for mixed Chinese, English, whitespace, and paragraphs', () {
      const text = '你好 world\n\nFlutter 编辑器 123';
      final stats = TextAnalysisService.computeStatistics(text);

      expect(stats.lineCount, 3);
      expect(stats.paragraphCount, 2);
      expect(stats.totalChars, text.runes.length);
      // Non-whitespace chars: 你好world + Flutter编辑器123 = 7 + 13 = 20
      expect(stats.charsWithoutSpaces, 20);
      // CJK chars (你好 + 编辑器 = 5) + Latin words (world, Flutter, 123 = 3) = 8
      expect(stats.wordOrCjkCount, 8);
    });

    test('finds matches with plain, case-sensitive, whole-word, and regex options', () {
      const text = 'Cat catalog cat CAT_1 cat';

      final insensitive = TextAnalysisService.findMatches(
        text,
        'cat',
        const SearchOptions(caseSensitive: false),
      );
      expect(insensitive.matches.length, 5);

      final sensitiveWhole = TextAnalysisService.findMatches(
        text,
        'cat',
        const SearchOptions(caseSensitive: true, wholeWord: true),
      );
      expect(sensitiveWhole.matches.length, 2);

      final regex = TextAnalysisService.findMatches(
        text,
        r'CAT_\d+',
        const SearchOptions(caseSensitive: true, useRegex: true),
      );
      expect(regex.matches.length, 1);
      expect(
        text.substring(regex.matches.first.start, regex.matches.first.end),
        'CAT_1',
      );
    });

    test('returns friendly error for invalid regex and avoids zero-width loop', () {
      final invalid = TextAnalysisService.findMatches(
        'abc',
        '[unclosed',
        const SearchOptions(useRegex: true),
      );
      expect(invalid.hasError, isTrue);

      final zeroWidth = TextAnalysisService.findMatches(
        'abc',
        '^',
        const SearchOptions(useRegex: true),
      );
      expect(zeroWidth.hasError, isFalse);
      expect(zeroWidth.matches, isEmpty);
    });

    test('replaces all matches including regex capture groups', () {
      const text = 'line 12, line 34';
      final replaced = TextAnalysisService.replaceAllMatches(
        text,
        r'line (\d+)',
        r'row #$1',
        const SearchOptions(useRegex: true),
      );
      expect(replaced, 'row #12, row #34');
    });
  });
}
