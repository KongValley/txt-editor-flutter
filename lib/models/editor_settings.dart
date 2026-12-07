import 'dart:convert';
import '../services/chinese_converter_service.dart';
import 'format_options.dart';

enum EditorThemePreset {
  system('跟随系统', '自动适配系统浅色或深色'),
  light('纸白', '高对比度清爽纸面'),
  sepia('护眼米黄', '柔和暖色调，适合长时间阅读与写作'),
  dark('深灰', '低眩光夜间编辑模式'),
  amoled('纯黑省电', 'OLED 屏幕纯黑背景');

  const EditorThemePreset(this.label, this.description);

  final String label;
  final String description;

  static EditorThemePreset fromKey(String? key) {
    return EditorThemePreset.values.firstWhere(
      (value) => value.name == key,
      orElse: () => EditorThemePreset.system,
    );
  }
}

enum EditorFontFamily {
  system('系统默认', null),
  monospace('等宽字体', 'monospace'),
  serif('衬线阅读', 'serif');

  const EditorFontFamily(this.label, this.fontFamily);

  final String label;
  final String? fontFamily;

  static EditorFontFamily fromKey(String? key) {
    return EditorFontFamily.values.firstWhere(
      (value) => value.name == key,
      orElse: () => EditorFontFamily.system,
    );
  }
}

class EditorSettings {
  const EditorSettings({
    this.themePreset = EditorThemePreset.system,
    this.fontSize = 16.0,
    this.lineHeight = 1.6,
    this.fontFamily = EditorFontFamily.system,
    this.showLineNumbers = true,
    this.wordWrap = true,
    this.tabWidth = 2,
    this.keepScreenOnInReadMode = true,
    this.showQuickAccessoryBar = true,
    this.autoSaveDraft = true,
    this.formatOptions = const TextFormatOptions(),
    this.chineseConversionVariant = TraditionalToSimplifiedVariant.standard,
  });

  final EditorThemePreset themePreset;
  final double fontSize;
  final double lineHeight;
  final EditorFontFamily fontFamily;
  final bool showLineNumbers;
  final bool wordWrap;
  final int tabWidth;
  final bool keepScreenOnInReadMode;
  final bool showQuickAccessoryBar;
  final bool autoSaveDraft;
  final TextFormatOptions formatOptions;
  final TraditionalToSimplifiedVariant chineseConversionVariant;

  String get tabString => ' ' * tabWidth;

  EditorSettings copyWith({
    EditorThemePreset? themePreset,
    double? fontSize,
    double? lineHeight,
    EditorFontFamily? fontFamily,
    bool? showLineNumbers,
    bool? wordWrap,
    int? tabWidth,
    bool? keepScreenOnInReadMode,
    bool? showQuickAccessoryBar,
    bool? autoSaveDraft,
    TextFormatOptions? formatOptions,
    TraditionalToSimplifiedVariant? chineseConversionVariant,
  }) {
    return EditorSettings(
      themePreset: themePreset ?? this.themePreset,
      fontSize: fontSize ?? this.fontSize,
      lineHeight: lineHeight ?? this.lineHeight,
      fontFamily: fontFamily ?? this.fontFamily,
      showLineNumbers: showLineNumbers ?? this.showLineNumbers,
      wordWrap: wordWrap ?? this.wordWrap,
      tabWidth: tabWidth ?? this.tabWidth,
      keepScreenOnInReadMode:
          keepScreenOnInReadMode ?? this.keepScreenOnInReadMode,
      showQuickAccessoryBar:
          showQuickAccessoryBar ?? this.showQuickAccessoryBar,
      autoSaveDraft: autoSaveDraft ?? this.autoSaveDraft,
      formatOptions: formatOptions ?? this.formatOptions,
      chineseConversionVariant:
          chineseConversionVariant ?? this.chineseConversionVariant,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'themePreset': themePreset.name,
      'fontSize': fontSize,
      'lineHeight': lineHeight,
      'fontFamily': fontFamily.name,
      'showLineNumbers': showLineNumbers,
      'wordWrap': wordWrap,
      'tabWidth': tabWidth,
      'keepScreenOnInReadMode': keepScreenOnInReadMode,
      'showQuickAccessoryBar': showQuickAccessoryBar,
      'autoSaveDraft': autoSaveDraft,
      'formatOptions': formatOptions.toJson(),
      'chineseConversionVariant': chineseConversionVariant.name,
    };
  }

  factory EditorSettings.fromJson(Map<String, dynamic> json) {
    final fontSize = (json['fontSize'] as num?)?.toDouble() ?? 16.0;
    final lineHeight = (json['lineHeight'] as num?)?.toDouble() ?? 1.6;
    final tabWidth = (json['tabWidth'] as num?)?.toInt() ?? 2;
    final rawFormat = json['formatOptions'];
    return EditorSettings(
      themePreset: EditorThemePreset.fromKey(json['themePreset'] as String?),
      fontSize: fontSize.clamp(12.0, 28.0),
      lineHeight: lineHeight.clamp(1.2, 2.2),
      fontFamily: EditorFontFamily.fromKey(json['fontFamily'] as String?),
      showLineNumbers: json['showLineNumbers'] as bool? ?? true,
      wordWrap: json['wordWrap'] as bool? ?? true,
      tabWidth: tabWidth == 4 ? 4 : 2,
      keepScreenOnInReadMode: json['keepScreenOnInReadMode'] as bool? ?? true,
      showQuickAccessoryBar: json['showQuickAccessoryBar'] as bool? ?? true,
      autoSaveDraft: json['autoSaveDraft'] as bool? ?? true,
      formatOptions: rawFormat is Map<String, dynamic>
          ? TextFormatOptions.fromJson(rawFormat)
          : const TextFormatOptions(),
      chineseConversionVariant: TraditionalToSimplifiedVariant.fromKey(
        json['chineseConversionVariant'] as String?,
      ),
    );
  }

  String encode() => jsonEncode(toJson());

  factory EditorSettings.decode(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return EditorSettings.fromJson(decoded);
    }
    return const EditorSettings();
  }
}
