import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../theme/editor_theme.dart';
import 'design_system.dart';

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

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final doc = controller.document;
        final cursor = controller.cursorPosition;

        return Container(
          width: double.infinity,
          height: 28,
          decoration: BoxDecoration(
            color: palette.sidebarSurface,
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
                    minWidth:
                        (constraints.maxWidth - 20).clamp(0.0, double.infinity),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _StatusPill(
                            label:
                                '行 ${cursor.line}:${cursor.column} / ${controller.lineCount}',
                            onTap: onTapGoToLine,
                          ),
                          Container(
                            width: 1,
                            height: 11,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            color: palette.chromeBorder,
                          ),
                          _StatusPill(
                            label: '${controller.charCount} 字',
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
                              child: _ModeBadge(
                                label: '阅读模式',
                                color: palette.accent,
                              ),
                            )
                          else if (doc.isReadOnlyFile)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: _ModeBadge(
                                label: '只读文件',
                                color: palette.readOnlyBadge,
                              ),
                            ),
                          _StatusPill(
                            label: doc.encoding.label,
                            outlined: true,
                            onTap: onTapEncoding,
                          ),
                          const SizedBox(width: 4),
                          _StatusPill(
                            label: doc.lineEnding.shortLabel,
                            outlined: true,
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

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.onTap,
    this.outlined = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return AppInteractiveSurface(
      onTap: onTap,
      builder: (context, hovered, pressed, t) {
        final palette = context.editorPalette;
        final bg = pressed
            ? palette.pressedSurface
            : Color.lerp(
                palette.hoverSurface.withValues(alpha: 0.0),
                palette.hoverSurface,
                t,
              )!;
        final fg = pressed
            ? palette.textPrimary
            : Color.lerp(palette.textSecondary, palette.textPrimary, t)!;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(5),
            border: outlined
                ? Border.all(
                    color: Color.lerp(
                      palette.chromeBorder.withValues(alpha: 0.7),
                      palette.textMuted.withValues(alpha: 0.55),
                      pressed ? 1.0 : t,
                    )!,
                  )
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        );
      },
    );
  }
}

class _ModeBadge extends StatelessWidget {
  const _ModeBadge({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
