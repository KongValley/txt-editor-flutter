import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../models/editor_settings.dart';
import '../models/recent_file.dart';
import '../services/text_analysis_service.dart';
import '../theme/editor_theme.dart';
import 'design_system.dart';

class WorkspaceSidebar extends StatelessWidget {
  const WorkspaceSidebar({
    super.key,
    required this.controller,
    required this.onOpenRecent,
    required this.onOpenStats,
    required this.onOpenSettings,
  });

  final EditorController controller;
  final ValueChanged<RecentFile> onOpenRecent;
  final VoidCallback onOpenStats;
  final VoidCallback onOpenSettings;

  String _formatDateTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${time.month}/${time.day}';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final doc = controller.document;
        final recentFiles = controller.recentFiles;

        return Container(
          width: 244,
          decoration: BoxDecoration(
            color: palette.sidebarSurface,
            border: Border(
              right: BorderSide(color: palette.chromeBorder),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: palette.elevatedSurface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: palette.chromeBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.article_outlined,
                            size: 15,
                            color: palette.accent,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              doc.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: palette.textPrimary,
                              ),
                            ),
                          ),
                          AppIconAction(
                            icon: Icons.analytics_outlined,
                            tooltip: '文档字数统计',
                            size: 24,
                            iconSize: 14,
                            onTap: onOpenStats,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _MetaTag(
                            text: doc.isDirty ? '未保存' : '已就绪',
                            color: doc.isDirty
                                ? palette.dirtyBadge
                                : palette.accent,
                          ),
                          const SizedBox(width: 6),
                          _MetaTag(
                            text: doc.lineEnding.shortLabel,
                            color: palette.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${controller.charCount} 字 · ${controller.lineCount} 行',
                              textAlign: TextAlign.end,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: palette.textMuted,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (controller.supportsRevealInFolder &&
                          doc.hasBackingFile) ...[
                        const SizedBox(height: 8),
                        Divider(height: 1, color: palette.dividerSubtle),
                        const SizedBox(height: 6),
                        AppInteractiveSurface(
                          onTap: controller.revealInFolder,
                          builder: (context, hovered, pressed, t) {
                            final livePalette = context.editorPalette;
                            final bg = pressed
                                ? livePalette.pressedSurface
                                : Color.lerp(
                                    livePalette.hoverSurface
                                        .withValues(alpha: 0.0),
                                    livePalette.hoverSurface,
                                    t,
                                  )!;
                            final fg = pressed
                                ? livePalette.textPrimary
                                : Color.lerp(
                                    livePalette.textSecondary,
                                    livePalette.textPrimary,
                                    t,
                                  )!;
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.folder_open_outlined,
                                    size: 13,
                                    color: fg,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '在资源管理器中定位',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: fg,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 10, 4),
                child: Row(
                  children: [
                    Text(
                      '最近打开',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                        color: palette.textMuted,
                      ),
                    ),
                    const Spacer(),
                    if (recentFiles.isNotEmpty)
                      AppInteractiveSurface(
                        onTap: controller.clearRecentFiles,
                        builder: (context, hovered, pressed, t) {
                          final livePalette = context.editorPalette;
                          final bg = pressed
                              ? livePalette.pressedSurface
                              : Color.lerp(
                                  livePalette.hoverSurface
                                      .withValues(alpha: 0.0),
                                  livePalette.hoverSurface,
                                  t,
                                )!;
                          final fg = pressed
                              ? livePalette.textPrimary
                              : Color.lerp(
                                  livePalette.textMuted,
                                  livePalette.textPrimary,
                                  t,
                                )!;
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              '清空',
                              style: TextStyle(
                                fontSize: 12,
                                color: fg,
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
              Expanded(
                child: recentFiles.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            '暂无最近记录\n可直接拖入 .txt 文件到窗口打开',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.5,
                              color: palette.textMuted,
                            ),
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        itemCount: recentFiles.length,
                        itemBuilder: (context, index) {
                          final item = recentFiles[index];
                          final isCurrent = item.uri == doc.uri;
                          return _RecentFileRow(
                            item: item,
                            isCurrent: isCurrent,
                            timeLabel: _formatDateTime(item.lastOpenedAt),
                            onTap: () => onOpenRecent(item),
                            onRemove: () =>
                                controller.removeRecentFile(item.uri),
                          );
                        },
                      ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 10, 10),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: palette.dividerSubtle),
                  ),
                ),
                child: Row(
                  children: [
                    for (final preset in const [
                      EditorThemePreset.light,
                      EditorThemePreset.sepia,
                      EditorThemePreset.dark,
                      EditorThemePreset.amoled,
                    ]) ...[
                      _MiniThemeDot(
                        preset: preset,
                        selected: EditorTheme.resolveEffectivePreset(
                              controller.settings.themePreset,
                              MediaQuery.platformBrightnessOf(context),
                            ) ==
                            preset,
                        onTap: () => controller.updateSettings(
                          controller.settings.copyWith(themePreset: preset),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    const Spacer(),
                    AppIconAction(
                      icon: Icons.tune_rounded,
                      tooltip: '偏好设置',
                      size: 26,
                      iconSize: 15,
                      onTap: onOpenSettings,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MetaTag extends StatelessWidget {
  const _MetaTag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _RecentFileRow extends StatelessWidget {
  const _RecentFileRow({
    required this.item,
    required this.isCurrent,
    required this.timeLabel,
    required this.onTap,
    required this.onRemove,
  });

  final RecentFile item;
  final bool isCurrent;
  final String timeLabel;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return AppInteractiveSurface(
      onTap: onTap,
      builder: (context, hovered, pressed, t) {
        final palette = context.editorPalette;
        final Color bg;
        if (isCurrent) {
          bg = pressed
              ? palette.pressedSurface
              : Color.lerp(
                  palette.activeSurface,
                  palette.activeHoverSurface,
                  t,
                )!;
        } else {
          bg = pressed
              ? palette.pressedSurface
              : Color.lerp(
                  palette.hoverSurface.withValues(alpha: 0.0),
                  palette.hoverSurface,
                  t,
                )!;
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 3),
          padding: const EdgeInsets.fromLTRB(8, 7, 6, 7),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 22,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: isCurrent
                      ? palette.accent
                      : palette.accent.withValues(alpha: 0.0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            isCurrent ? FontWeight.w600 : FontWeight.w500,
                        color:
                            isCurrent ? palette.accent : palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${item.encoding.label} · ${TextAnalysisService.formatByteSize(item.sizeBytes)} · $timeLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (hovered)
                AppIconAction(
                  icon: Icons.close_rounded,
                  tooltip: '移出最近记录',
                  size: 22,
                  iconSize: 13,
                  onTap: onRemove,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniThemeDot extends StatelessWidget {
  const _MiniThemeDot({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final EditorThemePreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final preview = EditorTheme.paletteFor(
      preset,
      MediaQuery.platformBrightnessOf(context),
    );
    return AppInteractiveSurface(
      tooltip: '主题：${preset.label}',
      onTap: onTap,
      builder: (context, hovered, pressed, t) {
        final palette = context.editorPalette;
        final borderColor = selected
            ? palette.accent
            : Color.lerp(
                palette.chromeBorder,
                palette.textMuted.withValues(alpha: 0.65),
                pressed ? 1.0 : t,
              )!;
        final ringFill = pressed
            ? palette.pressedSurface
            : Color.lerp(
                palette.hoverSurface.withValues(alpha: 0.0),
                palette.hoverSurface,
                t,
              )!;

        return Container(
          width: 20,
          height: 20,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: ringFill,
            shape: BoxShape.circle,
            border: Border.all(
              color: borderColor,
              width: selected ? 1.8 : 1.0,
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: preview.canvasBackground,
              shape: BoxShape.circle,
            ),
          ),
        );
      },
    );
  }
}
