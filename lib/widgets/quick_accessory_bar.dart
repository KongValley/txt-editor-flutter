import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../theme/editor_theme.dart';
import 'design_system.dart';

class QuickAccessoryBar extends StatelessWidget {
  const QuickAccessoryBar({
    super.key,
    required this.controller,
    required this.editorFocusNode,
    this.onOpenFormat,
    this.onConvertToSimplified,
  });

  final EditorController controller;
  final FocusNode editorFocusNode;
  final VoidCallback? onOpenFormat;
  final VoidCallback? onConvertToSimplified;

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        if (controller.isReadMode || !controller.settings.showQuickAccessoryBar) {
          return const SizedBox.shrink();
        }

        return Container(
          height: 46,
          decoration: BoxDecoration(
            color: palette.sidebarSurface,
            border: Border(
              top: BorderSide(color: palette.chromeBorder),
            ),
          ),
          child: Row(
            children: [
              const SizedBox(width: 4),
              _AccessoryIconButton(
                icon: Icons.undo_rounded,
                tooltip: '撤销',
                enabled: controller.canUndo,
                onTap: controller.undo,
              ),
              _AccessoryIconButton(
                icon: Icons.redo_rounded,
                tooltip: '重做',
                enabled: controller.canRedo,
                onTap: controller.redo,
              ),
              _VerticalDivider(color: palette.chromeBorder),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      _AccessoryKeycap(
                        label: 'Tab',
                        tooltip: '插入缩进',
                        onTap: controller.insertIndent,
                      ),
                      _AccessoryIconButton(
                        icon: Icons.chevron_left_rounded,
                        tooltip: '光标左移一字',
                        onTap: () => controller.moveCursorBy(-1),
                      ),
                      _AccessoryIconButton(
                        icon: Icons.chevron_right_rounded,
                        tooltip: '光标右移一字',
                        onTap: () => controller.moveCursorBy(1),
                      ),
                      _AccessoryKeycap(
                        label: '“”',
                        tooltip: '中文双引号（可包裹选中文本）',
                        onTap: () => controller.wrapOrInsertPair('“', '”'),
                      ),
                      if (onOpenFormat != null)
                        _AccessoryKeycap(
                          label: '排版',
                          tooltip: '一键排版整理 TXT 小说',
                          isAccent: true,
                          onTap: onOpenFormat!,
                        ),
                      if (onConvertToSimplified != null)
                        _AccessoryKeycap(
                          label: '繁→简',
                          tooltip: '繁体一键转简体',
                          isAccent: true,
                          onTap: onConvertToSimplified!,
                        ),
                      _AccessoryKeycap(
                        label: '反缩进',
                        tooltip: '减少行缩进',
                        onTap: controller.outdentLines,
                      ),
                      _AccessoryKeycap(
                        label: '行首',
                        tooltip: '跳至行首',
                        onTap: controller.moveCursorToLineStart,
                      ),
                      _AccessoryKeycap(
                        label: '行尾',
                        tooltip: '跳至行尾',
                        onTap: controller.moveCursorToLineEnd,
                      ),
                      _AccessoryKeycap(
                        label: '「」',
                        tooltip: '直角引号',
                        onTap: () => controller.wrapOrInsertPair('「', '」'),
                      ),
                      _AccessoryKeycap(
                        label: '（）',
                        tooltip: '中文括号',
                        onTap: () => controller.wrapOrInsertPair('（', '）'),
                      ),
                      _AccessoryKeycap(
                        label: '()',
                        tooltip: '英文圆括号',
                        onTap: () => controller.wrapOrInsertPair('(', ')'),
                      ),
                      _AccessoryKeycap(
                        label: '[]',
                        tooltip: '方括号',
                        onTap: () => controller.wrapOrInsertPair('[', ']'),
                      ),
                      _AccessoryKeycap(
                        label: '{}',
                        tooltip: '花括号',
                        onTap: () => controller.wrapOrInsertPair('{', '}'),
                      ),
                      _AccessoryKeycap(
                        label: '——',
                        tooltip: '破折号',
                        onTap: () => controller.insertTextAtCursor('——'),
                      ),
                      _AccessoryKeycap(
                        label: '……',
                        tooltip: '省略号',
                        onTap: () => controller.insertTextAtCursor('……'),
                      ),
                      _AccessoryKeycap(
                        label: '、',
                        tooltip: '顿号',
                        onTap: () => controller.insertTextAtCursor('、'),
                      ),
                      _AccessoryKeycap(
                        label: '#',
                        onTap: () => controller.insertTextAtCursor('#'),
                      ),
                      _AccessoryKeycap(
                        label: '-',
                        onTap: () => controller.insertTextAtCursor('-'),
                      ),
                      _AccessoryKeycap(
                        label: '_',
                        onTap: () => controller.insertTextAtCursor('_'),
                      ),
                      _AccessoryKeycap(
                        label: '/',
                        onTap: () => controller.insertTextAtCursor('/'),
                      ),
                    ],
                  ),
                ),
              ),
              _VerticalDivider(color: palette.chromeBorder),
              _AccessoryIconButton(
                icon: Icons.keyboard_hide_outlined,
                tooltip: '收起键盘',
                color: palette.accent,
                onTap: () {
                  editorFocusNode.unfocus();
                  FocusManager.instance.primaryFocus?.unfocus();
                },
              ),
              const SizedBox(width: 4),
            ],
          ),
        );
      },
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  const _VerticalDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 20,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      color: color,
    );
  }
}

class _AccessoryIconButton extends StatelessWidget {
  const _AccessoryIconButton({
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.enabled = true,
    this.color,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool enabled;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      descendantsAreFocusable: false,
      child: AppInteractiveSurface(
        enabled: enabled,
        tooltip: tooltip,
        onTap: enabled ? onTap : null,
        builder: (context, hovered, pressed, t) {
          final palette = context.editorPalette;
          final bg = !enabled
              ? palette.hoverSurface.withValues(alpha: 0.0)
              : (pressed
                  ? palette.pressedSurface
                  : Color.lerp(
                      palette.hoverSurface.withValues(alpha: 0.0),
                      palette.hoverSurface,
                      t,
                    )!);
          final effectiveColor = enabled
              ? (color ?? palette.textPrimary)
              : palette.textMuted.withValues(alpha: 0.4);

          return Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 19, color: effectiveColor),
          );
        },
      ),
    );
  }
}

class _AccessoryKeycap extends StatelessWidget {
  const _AccessoryKeycap({
    required this.label,
    required this.onTap,
    this.tooltip,
    this.isAccent = false,
  });

  final String label;
  final VoidCallback onTap;
  final String? tooltip;
  final bool isAccent;

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      descendantsAreFocusable: false,
      child: AppInteractiveSurface(
        tooltip: tooltip,
        onTap: onTap,
        builder: (context, hovered, pressed, t) {
          final palette = context.editorPalette;

          final Color bg;
          final Color borderColor;
          final Color fg;

          if (isAccent) {
            bg = pressed
                ? palette.pressedSurface
                : Color.lerp(
                    palette.activeSurface,
                    palette.activeHoverSurface,
                    t,
                  )!;
            borderColor =
                palette.accent.withValues(alpha: pressed ? 0.65 : (0.35 + 0.20 * t));
            fg = palette.accent;
          } else {
            bg = pressed
                ? palette.pressedSurface
                : Color.lerp(palette.elevatedSurface, palette.hoverSurface, t)!;
            borderColor = Color.lerp(
              palette.chromeBorder,
              palette.textMuted.withValues(alpha: 0.45),
              pressed ? 1.0 : t,
            )!;
            fg = palette.textPrimary;
          }

          return Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 2.5),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 1,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isAccent ? FontWeight.w600 : FontWeight.w500,
                color: fg,
              ),
            ),
          );
        },
      ),
    );
  }
}
