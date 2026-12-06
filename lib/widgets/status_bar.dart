import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../theme/editor_theme.dart';

class EditorStatusBar extends StatelessWidget {
  const EditorStatusBar({
    super.key,
    required this.controller,
    required this.onTapGoToLine,
    required this.onTapStats,
    required this.onTapEncoding,
  });

  final EditorController controller;
  final VoidCallback onTapGoToLine;
  final VoidCallback onTapStats;
  final VoidCallback onTapEncoding;

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;
    final textColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final doc = controller.document;
        final cursor = controller.cursorPosition;

        return Container(
          height: 30,
          decoration: BoxDecoration(
            color: palette.chromeSurface,
            border: Border(
              top: BorderSide(color: palette.chromeBorder),
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: (constraints.maxWidth - 20).clamp(0.0, double.infinity),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _StatusItem(
                            label:
                                '行 ${cursor.line}:${cursor.column} / ${controller.lineCount}',
                            color: textColor,
                            onTap: onTapGoToLine,
                          ),
                          const SizedBox(width: 8),
                          _StatusItem(
                            label: '${controller.charCount} 字',
                            color: textColor,
                            onTap: onTapStats,
                          ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (controller.isReadMode)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: _Badge(
                                label: '阅读模式',
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            )
                          else if (doc.isReadOnlyFile)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: _Badge(
                                label: '只读文件',
                                color: palette.readOnlyBadge,
                              ),
                            ),
                          _StatusItem(
                            label: doc.encoding.label,
                            color: textColor,
                            onTap: onTapEncoding,
                          ),
                          const SizedBox(width: 6),
                          _StatusItem(
                            label: doc.lineEnding.shortLabel,
                            color: textColor,
                            onTap: onTapEncoding,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _StatusItem extends StatelessWidget {
  const _StatusItem({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      canRequestFocus: false,
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
