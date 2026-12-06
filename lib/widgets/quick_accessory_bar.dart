import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../theme/editor_theme.dart';

class QuickAccessoryBar extends StatelessWidget {
  const QuickAccessoryBar({
    super.key,
    required this.controller,
    required this.editorFocusNode,
  });

  final EditorController controller;
  final FocusNode editorFocusNode;

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        if (controller.isReadMode || !controller.settings.showQuickAccessoryBar) {
          return const SizedBox.shrink();
        }

        return Container(
          height: 44,
          decoration: BoxDecoration(
            color: palette.chromeSurface,
            border: Border(
              top: BorderSide(color: palette.chromeBorder),
            ),
          ),
          child: Row(
            children: [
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
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  children: [
                    _AccessoryTextButton(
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
                    _AccessoryTextButton(
                      label: '“”',
                      tooltip: '中文双引号（可包裹选中文本）',
                      onTap: () => controller.wrapOrInsertPair('“', '”'),
                    ),
                    _AccessoryTextButton(
                      label: '反缩进',
                      tooltip: '减少行缩进',
                      onTap: controller.outdentLines,
                    ),
                    _AccessoryTextButton(
                      label: '行首',
                      tooltip: '跳至行首',
                      onTap: controller.moveCursorToLineStart,
                    ),
                    _AccessoryTextButton(
                      label: '行尾',
                      tooltip: '跳至行尾',
                      onTap: controller.moveCursorToLineEnd,
                    ),
                    _AccessoryTextButton(
                      label: '「」',
                      tooltip: '直角引号',
                      onTap: () => controller.wrapOrInsertPair('「', '」'),
                    ),
                    _AccessoryTextButton(
                      label: '（）',
                      tooltip: '中文括号',
                      onTap: () => controller.wrapOrInsertPair('（', '）'),
                    ),
                    _AccessoryTextButton(
                      label: '()',
                      tooltip: '英文圆括号',
                      onTap: () => controller.wrapOrInsertPair('(', ')'),
                    ),
                    _AccessoryTextButton(
                      label: '[]',
                      tooltip: '方括号',
                      onTap: () => controller.wrapOrInsertPair('[', ']'),
                    ),
                    _AccessoryTextButton(
                      label: '{}',
                      tooltip: '花括号',
                      onTap: () => controller.wrapOrInsertPair('{', '}'),
                    ),
                    _AccessoryTextButton(
                      label: '——',
                      tooltip: '破折号',
                      onTap: () => controller.insertTextAtCursor('——'),
                    ),
                    _AccessoryTextButton(
                      label: '……',
                      tooltip: '省略号',
                      onTap: () => controller.insertTextAtCursor('……'),
                    ),
                    _AccessoryTextButton(
                      label: '、',
                      tooltip: '顿号',
                      onTap: () => controller.insertTextAtCursor('、'),
                    ),
                    _AccessoryTextButton(
                      label: '#',
                      onTap: () => controller.insertTextAtCursor('#'),
                    ),
                    _AccessoryTextButton(
                      label: '-',
                      onTap: () => controller.insertTextAtCursor('-'),
                    ),
                    _AccessoryTextButton(
                      label: '_',
                      onTap: () => controller.insertTextAtCursor('_'),
                    ),
                    _AccessoryTextButton(
                      label: '/',
                      onTap: () => controller.insertTextAtCursor('/'),
                    ),
                  ],
                ),
              ),
              _VerticalDivider(color: palette.chromeBorder),
              _AccessoryIconButton(
                icon: Icons.keyboard_hide_outlined,
                tooltip: '收起键盘',
                color: colorScheme.primary,
                onTap: () {
                  editorFocusNode.unfocus();
                  FocusManager.instance.primaryFocus?.unfocus();
                },
              ),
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
      height: 22,
      margin: const EdgeInsets.symmetric(horizontal: 2),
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
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final effectiveColor = enabled
        ? (color ?? onSurface)
        : onSurface.withValues(alpha: 0.3);

    return Tooltip(
      message: tooltip ?? '',
      child: Focus(
        canRequestFocus: false,
        descendantsAreFocusable: false,
        child: InkWell(
          canRequestFocus: false,
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 20, color: effectiveColor),
          ),
        ),
      ),
    );
  }
}

class _AccessoryTextButton extends StatelessWidget {
  const _AccessoryTextButton({
    required this.label,
    required this.onTap,
    this.tooltip,
  });

  final String label;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;

    return Tooltip(
      message: tooltip ?? '',
      child: Focus(
        canRequestFocus: false,
        descendantsAreFocusable: false,
        child: InkWell(
          canRequestFocus: false,
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
            decoration: BoxDecoration(
              color: onSurface.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
