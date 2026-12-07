import 'package:flutter_test/flutter_test.dart';
import 'package:txt_editor/models/format_options.dart';
import 'package:txt_editor/services/text_formatter_service.dart';

void main() {
  group('TextFormatterService', () {
    test('detects Chinese and English chapter headings accurately without false positives', () {
      expect(TextFormatterService.isChapterHeading('第一章 初入江湖'), isTrue);
      expect(TextFormatterService.isChapterHeading('第12章 危机四伏，暗流涌动'), isTrue);
      expect(TextFormatterService.isChapterHeading('【第3回】风波再起'), isTrue);
      expect(TextFormatterService.isChapterHeading('番外一：往事如烟'), isTrue);
      expect(TextFormatterService.isChapterHeading('Chapter 12: The Return'), isTrue);

      expect(
        TextFormatterService.isChapterHeading('第一章的内容非常精彩，大家都看入迷了。'),
        isFalse,
      );
      expect(
        TextFormatterService.isChapterHeading('第一天他就背上行囊出发了。'),
        isFalse,
      );
    });

    test('formats messy downloaded novel with standard reading preset', () {
      const messy =
          '  第一章 风起  \n\n\n\u3000\u3000   \n'
          '   那天夜里狂风大作\u200B，他推开木门。\u00A0  \n\n\n'
          '\t“你是谁？”   门外传来低沉的声音。\n'
          '   \n'
          '***\n'
          '第2章  暗夜\n'
          '故事继续进行。';

      final result = TextFormatterService.format(
        messy,
        TextFormatOptions.fromPreset(FormatPreset.novelReading),
      );

      expect(result.changed, isTrue);
      expect(result.chapterCount, 2);
      expect(result.paragraphCount, 3);
      expect(
        result.text,
        '第一章 风起\n\n'
        '\u3000\u3000那天夜里狂风大作，他推开木门。\n\n'
        '\u3000\u3000“你是谁？” 门外传来低沉的声音。\n\n'
        '***\n\n'
        '第2章 暗夜\n\n'
        '\u3000\u3000故事继续进行。',
      );
    });

    test('formats compact novel keeping blank line only before chapters', () {
      const input =
          '第一章 启程\n'
          '第一段话。\n'
          '第二段话。\n'
          '第二章 相遇\n'
          '第三段话。';

      final result = TextFormatterService.format(
        input,
        TextFormatOptions.fromPreset(FormatPreset.novelCompact),
      );

      expect(
        result.text,
        '第一章 启程\n'
        '\u3000\u3000第一段话。\n'
        '\u3000\u3000第二段话。\n\n'
        '第二章 相遇\n'
        '\u3000\u3000第三段话。',
      );
    });

    test('merges accidental hard line breaks while preserving dialogue and explicit indents', () {
      const wrapped =
          '第一章 破晓\n'
          '\u3000\u3000他沿着长街走了很\n'
          '久，直到天边泛起微光...\n'
          '“快走！”\n'
          '后面的脚步声越来越近。\n'
          '\u3000\u3000下一段虽然上段没句号但有缩进\n'
          'Hello\n'
          'world.';

      final result = TextFormatterService.format(
        wrapped,
        TextFormatOptions.fromPreset(FormatPreset.fixWrappedNovel),
      );

      expect(result.mergedLinesCount, 3);
      expect(
        result.text,
        '第一章 破晓\n\n'
        '\u3000\u3000他沿着长街走了很久，直到天边泛起微光……\n\n'
        '\u3000\u3000“快走！”\n\n'
        '\u3000\u3000后面的脚步声越来越近。\n\n'
        '\u3000\u3000下一段虽然上段没句号但有缩进Hello world.',
      );
    });
  });
}
