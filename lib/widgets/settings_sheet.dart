import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../models/editor_settings.dart';
import '../services/chinese_converter_service.dart';
import 'design_system.dart';

class EditorSettingsSheet extends StatelessWidget {
  const EditorSettingsSheet({
    super.key,
    required this.controller,
  });

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final settings = controller.settings;
        return AppPanelScaffold(
          title: '编辑器设置',
          subtitle: '主题外观、排版阅读参数与工具行为',
          icon: Icons.tune_rounded,
          body: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppSectionLabel('主题与护眼配色'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: EditorThemePreset.values.map((preset) {
                  return ThemeSwatchCard(
                    preset: preset,
                    selected: settings.themePreset == preset,
                    onTap: () {
                      controller.updateSettings(
                        settings.copyWith(themePreset: preset),
                      );
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const AppSectionLabel('阅读与排版'),
              AppSectionGroup(
                children: [
                  AppSliderControl(
                    label: '字体大小',
                    valueLabel: '${settings.fontSize.round()} sp',
                    min: 12,
                    max: 28,
                    divisions: 16,
                    value: settings.fontSize,
                    onChanged: (value) {
                      controller.updateSettings(
                        settings.copyWith(fontSize: value.roundToDouble()),
                      );
                    },
                  ),
                  AppSliderControl(
                    label: '行距倍数',
                    valueLabel: settings.lineHeight.toStringAsFixed(1),
                    min: 1.2,
                    max: 2.2,
                    divisions: 10,
                    value: settings.lineHeight,
                    onChanged: (value) {
                      final rounded = (value * 10).round() / 10.0;
                      controller.updateSettings(
                        settings.copyWith(lineHeight: rounded),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const AppSectionLabel('字体风格'),
              AppPillSegment<EditorFontFamily>(
                expand: true,
                selected: settings.fontFamily,
                onSelected: (family) {
                  controller.updateSettings(
                    settings.copyWith(fontFamily: family),
                  );
                },
                options: EditorFontFamily.values
                    .map(
                      (family) => AppPillSegmentOption<EditorFontFamily>(
                        value: family,
                        label: family.label,
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 14),
              const AppSectionLabel('缩进空格数'),
              AppPillSegment<int>(
                expand: true,
                selected: settings.tabWidth,
                onSelected: (width) {
                  controller.updateSettings(
                    settings.copyWith(tabWidth: width),
                  );
                },
                options: const [
                  AppPillSegmentOption(value: 2, label: '2 空格'),
                  AppPillSegmentOption(value: 4, label: '4 空格'),
                ],
              ),
              const SizedBox(height: 16),
              const AppSectionLabel('行为偏好'),
              AppSectionGroup(
                children: [
                  AppToggleRow(
                    title: '自动换行',
                    subtitle: '关闭后可横向滚动查看长日志或代码',
                    value: settings.wordWrap,
                    onChanged: (value) {
                      controller.updateSettings(
                        settings.copyWith(wordWrap: value),
                      );
                    },
                  ),
                  AppToggleRow(
                    title: '显示行号',
                    value: settings.showLineNumbers,
                    onChanged: (value) {
                      controller.updateSettings(
                        settings.copyWith(showLineNumbers: value),
                      );
                    },
                  ),
                  AppToggleRow(
                    title: '键盘上方快捷工具栏',
                    subtitle: '手机端显示撤销、重做、缩进与常用标点',
                    value: settings.showQuickAccessoryBar,
                    onChanged: (value) {
                      controller.updateSettings(
                        settings.copyWith(showQuickAccessoryBar: value),
                      );
                    },
                  ),
                  AppToggleRow(
                    title: '阅读模式保持屏幕常亮',
                    value: settings.keepScreenOnInReadMode,
                    onChanged: (value) {
                      controller.updateSettings(
                        settings.copyWith(keepScreenOnInReadMode: value),
                      );
                    },
                  ),
                  AppToggleRow(
                    title: '自动保存草稿',
                    subtitle: '意外退出时自动恢复未保存内容',
                    value: settings.autoSaveDraft,
                    onChanged: (value) {
                      controller.updateSettings(
                        settings.copyWith(autoSaveDraft: value),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const AppSectionLabel('繁转简转换标准'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TraditionalToSimplifiedVariant.values.map((variant) {
                  return AppOptionPill(
                    label: variant.label,
                    tooltip: variant.description,
                    selected: settings.chineseConversionVariant == variant,
                    onTap: () {
                      controller.updateSettings(
                        settings.copyWith(chineseConversionVariant: variant),
                      );
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}
