import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../models/editor_settings.dart';

class EditorSettingsSheet extends StatelessWidget {
  const EditorSettingsSheet({
    super.key,
    required this.controller,
  });

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final settings = controller.settings;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Text(
                      '编辑器设置',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '主题与护眼配色',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: EditorThemePreset.values.map((preset) {
                    return ChoiceChip(
                      label: Text(preset.label),
                      selected: settings.themePreset == preset,
                      onSelected: (_) {
                        controller.updateSettings(
                          settings.copyWith(themePreset: preset),
                        );
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      '字体大小',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Text('${settings.fontSize.round()} sp'),
                  ],
                ),
                Slider(
                  min: 12,
                  max: 28,
                  divisions: 16,
                  value: settings.fontSize,
                  label: '${settings.fontSize.round()} sp',
                  onChanged: (value) {
                    controller.updateSettings(
                      settings.copyWith(fontSize: value.roundToDouble()),
                    );
                  },
                ),
                Row(
                  children: [
                    Text(
                      '行距倍数',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Text(settings.lineHeight.toStringAsFixed(1)),
                  ],
                ),
                Slider(
                  min: 1.2,
                  max: 2.2,
                  divisions: 10,
                  value: settings.lineHeight,
                  label: settings.lineHeight.toStringAsFixed(1),
                  onChanged: (value) {
                    final rounded = (value * 10).round() / 10.0;
                    controller.updateSettings(
                      settings.copyWith(lineHeight: rounded),
                    );
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  '字体风格',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<EditorFontFamily>(
                  segments: EditorFontFamily.values
                      .map(
                        (family) => ButtonSegment<EditorFontFamily>(
                          value: family,
                          label: Text(family.label),
                        ),
                      )
                      .toList(),
                  selected: {settings.fontFamily},
                  onSelectionChanged: (selection) {
                    controller.updateSettings(
                      settings.copyWith(fontFamily: selection.first),
                    );
                  },
                ),
                const SizedBox(height: 14),
                Text(
                  '缩进空格数',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment<int>(value: 2, label: Text('2 空格')),
                    ButtonSegment<int>(value: 4, label: Text('4 空格')),
                  ],
                  selected: {settings.tabWidth},
                  onSelectionChanged: (selection) {
                    controller.updateSettings(
                      settings.copyWith(tabWidth: selection.first),
                    );
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('自动换行'),
                  subtitle: const Text('关闭后可横向滚动查看长日志或代码'),
                  value: settings.wordWrap,
                  onChanged: (value) {
                    controller.updateSettings(
                      settings.copyWith(wordWrap: value),
                    );
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('显示行号'),
                  value: settings.showLineNumbers,
                  onChanged: (value) {
                    controller.updateSettings(
                      settings.copyWith(showLineNumbers: value),
                    );
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('键盘上方快捷工具栏'),
                  subtitle: const Text('显示撤销、重做、缩进、光标微调与常用标点'),
                  value: settings.showQuickAccessoryBar,
                  onChanged: (value) {
                    controller.updateSettings(
                      settings.copyWith(showQuickAccessoryBar: value),
                    );
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('阅读模式保持屏幕常亮'),
                  value: settings.keepScreenOnInReadMode,
                  onChanged: (value) {
                    controller.updateSettings(
                      settings.copyWith(keepScreenOnInReadMode: value),
                    );
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('自动保存草稿'),
                  subtitle: const Text('意外退出时自动恢复未保存内容'),
                  value: settings.autoSaveDraft,
                  onChanged: (value) {
                    controller.updateSettings(
                      settings.copyWith(autoSaveDraft: value),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
