import 'package:flutter_test/flutter_test.dart';
import 'package:txt_editor/services/chinese_converter_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OpenCCChineseConverterService', () {
    test('converts Traditional Chinese to Simplified with context-sensitive disambiguation', () async {
      final service = OpenCCChineseConverterService();

      const traditional = '皇后與太後在後宮裡談論頭髮、發財和乾燥的天氣，乾坤未定。';
      final simplified = await service.convertToSimplified(
        traditional,
        variant: TraditionalToSimplifiedVariant.standard,
      );

      expect(
        simplified,
        '皇后与太后在后宫里谈论头发、发财和干燥的天气，乾坤未定。',
      );
    });

    test('supports Taiwan regional phrase conversion (tw2sp) and Hong Kong (hk2s)', () async {
      final service = OpenCCChineseConverterService();

      final twConverted = await service.convertToSimplified(
        '請用滑鼠打開這個軟體並檢查網路連線。',
        variant: TraditionalToSimplifiedVariant.taiwanWithPhrases,
      );
      expect(twConverted, '请用鼠标打开这个软件并检查网络连接。');

      final hkConverted = await service.convertToSimplified(
        '裏面的數碼產品很實用。',
        variant: TraditionalToSimplifiedVariant.hongKong,
      );
      expect(hkConverted, '里面的数码产品很实用。');
    });

    test('handles large documents smoothly via background Isolate', () async {
      final service = OpenCCChineseConverterService();
      final chunk = '第一章 風雲際會，俠客行於江湖。\n';
      final largeText = chunk * 500; // > 8000 chars triggers Isolate.run

      final converted = await service.convertToSimplified(largeText);
      expect(converted.length, largeText.length);
      expect(converted, startsWith('第一章 风云际会，侠客行于江湖。\n'));
      expect(converted, isNot(contains('風')));
    });
  });
}
