import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../models/editor_settings.dart';
import '../models/recent_file.dart';
import '../services/text_analysis_service.dart';
import '../theme/editor_theme.dart';
import 'design_system.dart';

class EditorDrawer extends StatelessWidget {
  const EditorDrawer({
    super.key,
    required this.controller,
    required this.onNewFile,
    required this.onOpenFile,
    required this.onOpenRecent,
    required this.onOpenFormat,
    required this.onConvertToSimplified,
    required this.onOpenSettings,
  });

  final EditorController controller;
  final VoidCallback onNewFile;
  final VoidCallback onOpenFile;
  final ValueChanged<RecentFile> onOpenRecent;
  final VoidCallback onOpenFormat;
  final VoidCallback onConvertToSimplified;
  final VoidCallback onOpenSettings;

  String _formatDateTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes} 分钟前';
    if (diff.inDays < 1) return '${diff.inHours} 小时前';
    if (diff.inDays < 7) return '${diff.inDays} 天前';
    return '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;

    return Drawer(
      width: 296,
      backgroundColor: palette.sidebarSurface,
      surfaceTintColor: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: palette.sidebarSurface,
          border: Border(
            right: BorderSide(color: palette.chromeBorder),
          ),
        ),
        child: SafeArea(
          child: AnimatedBuilder(
            animation: controller,
            builder: (context, _) {
              final recentFiles = controller.recentFiles;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: palette.elevatedSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: palette.chromeBorder),
                      ),
                      child: Row(
                        children: [
                          const BrandLogoMark(size: 36, tile: true),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'TXT 编辑器',
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    color: palette.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${controller.document.title}${controller.document.isDirty ? ' · 未保存' : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: palette.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: AppSectionGroup(
                      children: [
                        _DrawerActionRow(
                          icon: Icons.note_add_outlined,
                          title: '新建空白文档',
                          onTap: () {
                            Navigator.pop(context);
                            onNewFile();
                          },
                        ),
                        _DrawerActionRow(
                          icon: Icons.folder_open_outlined,
                          title: '打开文件',
                          subtitle: '选择本地 TXT 或文本文件',
                          onTap: () {
                            Navigator.pop(context);
                            onOpenFile();
                          },
                        ),
                        _DrawerActionRow(
                          icon: Icons.auto_fix_high_rounded,
                          title: '一键排版',
                          subtitle: '清理空行、规范缩进与章节标题',
                          isAccent: true,
                          onTap: () {
                            Navigator.pop(context);
                            onOpenFormat();
                          },
                        ),
                        _DrawerActionRow(
                          icon: Icons.g_translate_rounded,
                          title: '繁体一键转简体',
                          subtitle: '支持全文或选中文本瞬间转简体',
                          onTap: () {
                            Navigator.pop(context);
                            onConvertToSimplified();
                          },
                        ),
                        _DrawerActionRow(
                          icon: Icons.tune_rounded,
                          title: '编辑器设置',
                          onTap: () {
                            Navigator.pop(context);
                            onOpenSettings();
                          },
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 10, 4),
                    child: Row(
                      children: [
                        Text(
                          '最近打开',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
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
                                    color: livePalette.accent,
                                    fontWeight: FontWeight.w500,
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
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                '暂无最近文件\n点击上方「打开文件」或直接从其他应用用 TXT 编辑器打开',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.5,
                                  color: palette.textMuted,
                                ),
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            itemCount: recentFiles.length,
                            itemBuilder: (context, index) {
                              final item = recentFiles[index];
                              final isCurrent =
                                  item.uri == controller.document.uri;
                              return AppInteractiveSurface(
                                onTap: () {
                                  Navigator.pop(context);
                                  onOpenRecent(item);
                                },
                                builder: (context, hovered, pressed, t) {
                                  final livePalette = context.editorPalette;
                                  final Color bg;
                                  final Color borderColor;
                                  if (isCurrent) {
                                    bg = pressed
                                        ? livePalette.pressedSurface
                                        : Color.lerp(
                                            livePalette.activeSurface,
                                            livePalette.activeHoverSurface,
                                            t,
                                          )!;
                                    borderColor = livePalette.accent
                                        .withValues(alpha: 0.35);
                                  } else {
                                    bg = pressed
                                        ? livePalette.pressedSurface
                                        : Color.lerp(
                                            livePalette.hoverSurface
                                                .withValues(alpha: 0.0),
                                            livePalette.hoverSurface,
                                            t,
                                          )!;
                                    borderColor = livePalette.chromeBorder
                                        .withValues(alpha: 0.0);
                                  }

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 4),
                                    padding: const EdgeInsets.fromLTRB(
                                      10,
                                      8,
                                      6,
                                      8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: bg,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: borderColor),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.article_outlined,
                                          size: 18,
                                          color: isCurrent
                                              ? livePalette.accent
                                              : livePalette.textSecondary,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: isCurrent
                                                      ? FontWeight.w600
                                                      : FontWeight.w500,
                                                  color: isCurrent
                                                      ? livePalette.accent
                                                      : livePalette.textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${item.encoding.label} · ${TextAnalysisService.formatByteSize(item.sizeBytes)} · ${_formatDateTime(item.lastOpenedAt)}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  color: livePalette.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        AppIconAction(
                                          icon: Icons.close_rounded,
                                          tooltip: '移出记录',
                                          size: 26,
                                          iconSize: 15,
                                          onTap: () => controller
                                              .removeRecentFile(item.uri),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: palette.dividerSubtle),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          '快速主题',
                          style: TextStyle(
                            fontSize: 12,
                            color: palette.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        for (final preset in const [
                          EditorThemePreset.light,
                          EditorThemePreset.sepia,
                          EditorThemePreset.dark,
                          EditorThemePreset.amoled,
                        ]) ...[
                          const SizedBox(width: 8),
                          _DrawerThemeDot(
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
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DrawerActionRow extends StatelessWidget {
  const _DrawerActionRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.isAccent = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool isAccent;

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

        return Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(9),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                icon,
                size: 19,
                color: isAccent ? palette.accent : palette.textSecondary,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight:
                            isAccent ? FontWeight.w600 : FontWeight.w500,
                        color:
                            isAccent ? palette.accent : palette.textPrimary,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 1),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: palette.textMuted,
                        ),
                      ),
                    ],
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

class _DrawerThemeDot extends StatelessWidget {
  const _DrawerThemeDot({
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
          width: 24,
          height: 24,
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            color: ringFill,
            shape: BoxShape.circle,
            border: Border.all(
              color: borderColor,
              width: selected ? 2.0 : 1.0,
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
