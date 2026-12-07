import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../models/text_document.dart';
import '../theme/editor_theme.dart';
import 'design_system.dart';
import 'dialogs.dart';

class EncodingAndLineEndingSheet extends StatefulWidget {
  const EncodingAndLineEndingSheet({
    super.key,
    required this.controller,
  });

  final EditorController controller;

  @override
  State<EncodingAndLineEndingSheet> createState() =>
      _EncodingAndLineEndingSheetState();
}

class _EncodingAndLineEndingSheetState
    extends State<EncodingAndLineEndingSheet> {
  // 0 = Convert encoding on save, 1 = Re-decode raw bytes
  int _modeIndex = 0;

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final doc = widget.controller.document;
        final canReopen = doc.rawBytes != null;

        return AppPanelScaffold(
          title: '编码与换行符',
          subtitle: '切换保存字符集、修复乱码或统一换行符',
          icon: Icons.translate_rounded,
          body: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppSectionLabel('换行符格式'),
              AppPillSegment<LineEnding>(
                expand: true,
                selected: doc.lineEnding,
                onSelected: widget.controller.changeLineEnding,
                options: LineEnding.values
                    .map(
                      (ending) => AppPillSegmentOption<LineEnding>(
                        value: ending,
                        label: ending.shortLabel,
                        tooltip: '${ending.label} (${ending.description})',
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
              const AppSectionLabel('字符编码操作方式'),
              AppPillSegment<int>(
                expand: true,
                selected: _modeIndex,
                onSelected: (index) => setState(() => _modeIndex = index),
                options: [
                  const AppPillSegmentOption<int>(
                    value: 0,
                    label: '转换保存编码',
                  ),
                  AppPillSegmentOption<int>(
                    value: 1,
                    enabled: canReopen,
                    label: '按编码重新解码',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _modeIndex == 0
                    ? '保留当前文字内容，下次保存时按所选编码写入（适用于统一转成 UTF-8 或 GBK）。'
                    : '遇到乱码时，用所选编码重新解析原文件字节（未保存编辑将被覆盖）。',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: palette.textMuted,
                ),
              ),
              const SizedBox(height: 12),
              AppSectionGroup(
                children: TextEncoding.values.map((encoding) {
                  final selected = doc.encoding == encoding;
                  return AppInteractiveSurface(
                    onTap: () async {
                      final navigator = Navigator.of(context);
                      if (_modeIndex == 0) {
                        widget.controller.convertEncoding(encoding);
                        navigator.pop();
                        return;
                      }

                      if (doc.isDirty) {
                        final confirmed = await showConfirmDialog(
                          context,
                          title: '重新解码将丢弃未保存修改',
                          message: '确定要使用 ${encoding.label} 重新读取原文件吗？',
                          confirmLabel: '重新读取',
                          isDestructive: true,
                        );
                        if (!confirmed) return;
                      }
                      await widget.controller.reopenWithEncoding(encoding);
                      if (mounted) navigator.pop();
                    },
                    builder: (context, hovered, pressed, t) {
                      final livePalette = context.editorPalette;
                      final Color bg;
                      if (selected) {
                        bg = pressed
                            ? livePalette.pressedSurface
                            : Color.lerp(
                                livePalette.activeSurface,
                                livePalette.activeHoverSurface,
                                t,
                              )!;
                      } else {
                        bg = pressed
                            ? livePalette.pressedSurface
                            : Color.lerp(
                                livePalette.hoverSurface.withValues(alpha: 0.0),
                                livePalette.hoverSurface,
                                t,
                              )!;
                      }

                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                encoding.label,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: selected
                                      ? livePalette.accent
                                      : livePalette.textPrimary,
                                ),
                              ),
                            ),
                            if (selected)
                              Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: livePalette.accent,
                              ),
                          ],
                        ),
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
