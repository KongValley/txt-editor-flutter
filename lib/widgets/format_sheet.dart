import 'dart:async';
import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../models/format_options.dart';
import '../services/chinese_converter_service.dart';
import 'design_system.dart';

class OneTapFormatSheet extends StatefulWidget {
  const OneTapFormatSheet({
    super.key,
    required this.controller,
  });

  final EditorController controller;

  @override
  State<OneTapFormatSheet> createState() => _OneTapFormatSheetState();
}

class _OneTapFormatSheetState extends State<OneTapFormatSheet> {
  late TextFormatOptions _options;
  late bool _selectionOnly;

  @override
  void initState() {
    super.initState();
    _options = widget.controller.settings.formatOptions;
    _selectionOnly = widget.controller.hasNonEmptySelection;
  }

  FormatPreset? get _matchingPreset {
    final normalized = _options.copyWith(convertTraditionalToSimplified: false);
    for (final preset in FormatPreset.values) {
      if (normalized == TextFormatOptions.fromPreset(preset)) {
        return preset;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final hasSelection = widget.controller.hasNonEmptySelection;
    final selectedPreset = _matchingPreset;

    return AppPanelScaffold(
      title: '一键排版',
      subtitle: '自动清理乱码空行、规范首行缩进与章节标题（支持随时撤销）',
      icon: Icons.auto_fix_high_rounded,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSectionLabel('快捷预设'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: FormatPreset.values.map((preset) {
              return AppOptionPill(
                label: preset.label,
                selected: selectedPreset == preset,
                onTap: () {
                  setState(() {
                    _options = TextFormatOptions.fromPreset(preset).copyWith(
                      convertTraditionalToSimplified:
                          _options.convertTraditionalToSimplified,
                    );
                  });
                },
              );
            }).toList(),
          ),
          if (hasSelection) ...[
            const SizedBox(height: 14),
            AppSectionGroup(
              children: [
                AppToggleRow(
                  title: '仅排版当前选中文本',
                  value: _selectionOnly,
                  onChanged: (value) => setState(() => _selectionOnly = value),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          const AppSectionLabel('段首缩进'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ParagraphIndent.values.map((indent) {
              return AppOptionPill(
                label: indent.label,
                selected: _options.indent == indent,
                onTap: () {
                  setState(() {
                    _options = _options.copyWith(indent: indent);
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          const AppSectionLabel('段落间距'),
          AppPillSegment<ParagraphSpacing>(
            expand: true,
            selected: _options.spacing,
            onSelected: (spacing) {
              setState(() {
                _options = _options.copyWith(spacing: spacing);
              });
            },
            options: ParagraphSpacing.values
                .map(
                  (spacing) => AppPillSegmentOption<ParagraphSpacing>(
                    value: spacing,
                    label: spacing.label,
                    tooltip: spacing.description,
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          const AppSectionLabel('排版规则'),
          AppSectionGroup(
            children: [
              AppToggleRow(
                title: '识别章节标题并顶格',
                subtitle: '如「第X章 / 序章 / 番外 / Chapter」，不添加首行缩进',
                value: _options.formatChapterHeadings,
                onChanged: (value) {
                  setState(() {
                    _options = _options.copyWith(formatChapterHeadings: value);
                  });
                },
              ),
              if (_options.formatChapterHeadings)
                AppToggleRow(
                  title: '章节标题前自动空一行',
                  value: _options.blankLineBeforeChapter,
                  onChanged: (value) {
                    setState(() {
                      _options =
                          _options.copyWith(blankLineBeforeChapter: value);
                    });
                  },
                ),
              AppToggleRow(
                title: '智能合并错误硬断行',
                subtitle: '修复固定字数强行换行，保留句末标点与对话换行',
                value: _options.mergeBrokenLines,
                onChanged: (value) {
                  setState(() {
                    _options = _options.copyWith(mergeBrokenLines: value);
                  });
                },
              ),
              AppToggleRow(
                title: '清理多余空格与零宽字符',
                subtitle: '去除行尾空白、网页隐藏字符及段内连续空格',
                value: _options.collapseInternalSpaces,
                onChanged: (value) {
                  setState(() {
                    _options =
                        _options.copyWith(collapseInternalSpaces: value);
                  });
                },
              ),
              AppToggleRow(
                title: '英文省略号转为中文 ……',
                subtitle: '将正文中的 ... 或 ...... 规范为 ……',
                value: _options.normalizeEllipsis,
                onChanged: (value) {
                  setState(() {
                    _options = _options.copyWith(normalizeEllipsis: value);
                  });
                },
              ),
              AppToggleRow(
                title: '同时将繁体转为简体',
                subtitle:
                    '当前模式：${widget.controller.settings.chineseConversionVariant.label}',
                value: _options.convertTraditionalToSimplified,
                onChanged: (value) {
                  setState(() {
                    _options = _options.copyWith(
                      convertTraditionalToSimplified: value,
                    );
                  });
                },
              ),
            ],
          ),
          if (_options.convertTraditionalToSimplified) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: TraditionalToSimplifiedVariant.values.map((variant) {
                final current =
                    widget.controller.settings.chineseConversionVariant;
                return AppOptionPill(
                  label: variant.label,
                  tooltip: variant.description,
                  selected: current == variant,
                  onTap: () {
                    widget.controller.updateSettings(
                      widget.controller.settings.copyWith(
                        chineseConversionVariant: variant,
                      ),
                    );
                    setState(() {});
                  },
                );
              }).toList(),
            ),
          ],
        ],
      ),
      footer: AppPrimaryButton(
        fullWidth: true,
        icon: Icons.auto_fix_high_rounded,
        label: _selectionOnly && hasSelection ? '排版选中文本' : '立即一键排版',
        onPressed: () {
          Navigator.pop(context);
          unawaited(
            widget.controller.formatText(
              options: _options,
              selectionOnly: _selectionOnly,
            ),
          );
        },
      ),
    );
  }
}
