import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../models/editor_menu_action.dart';
import '../models/editor_settings.dart';
import '../services/desktop_window_service.dart';
import '../theme/editor_theme.dart';
import 'design_system.dart';

class DesktopTitleBar extends StatefulWidget {
  const DesktopTitleBar({
    super.key,
    required this.controller,
    required this.sidebarVisible,
    required this.onToggleSidebar,
    required this.onRenameTitle,
    required this.onMenuAction,
    required this.onRequestClose,
  });

  final EditorController controller;
  final bool sidebarVisible;
  final VoidCallback onToggleSidebar;
  final VoidCallback onRenameTitle;
  final ValueChanged<EditorMenuAction> onMenuAction;
  final Future<void> Function() onRequestClose;

  @override
  State<DesktopTitleBar> createState() => _DesktopTitleBarState();
}

class _DesktopTitleBarState extends State<DesktopTitleBar> {
  bool _isMaximized = false;
  bool _menuOpen = false;

  @override
  void initState() {
    super.initState();
    DesktopWindowService.isMaximizedNotifier.addListener(_onMaximizedChanged);
    _syncMaximized();
  }

  @override
  void dispose() {
    DesktopWindowService.isMaximizedNotifier
        .removeListener(_onMaximizedChanged);
    super.dispose();
  }

  void _onMaximizedChanged() {
    final maximized = DesktopWindowService.isMaximizedNotifier.value;
    if (mounted && maximized != _isMaximized) {
      setState(() => _isMaximized = maximized);
    }
  }

  Future<void> _syncMaximized() async {
    final maximized = await DesktopWindowService.isMaximized();
    if (mounted && maximized != _isMaximized) {
      setState(() => _isMaximized = maximized);
    }
  }

  Future<void> _toggleMaximize() async {
    final maximized = await DesktopWindowService.toggleMaximize();
    if (mounted) {
      setState(() => _isMaximized = maximized);
    }
  }

  void _cycleTheme(Brightness platformBrightness) {
    final order = [
      EditorThemePreset.light,
      EditorThemePreset.sepia,
      EditorThemePreset.dark,
      EditorThemePreset.amoled,
    ];
    final current = EditorTheme.resolveEffectivePreset(
      widget.controller.settings.themePreset,
      platformBrightness,
    );
    final idx = order.indexOf(current);
    final next = order[(idx + 1) % order.length];
    widget.controller.updateSettings(
      widget.controller.settings.copyWith(themePreset: next),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;
    final controller = widget.controller;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final doc = controller.document;

        final leftGroup = Row(
          children: [
            const SizedBox(width: 8),
            AppIconAction(
              icon: Icons.view_sidebar_outlined,
              tooltip: widget.sidebarVisible ? '收起工作区侧边栏' : '展开工作区侧边栏',
              isActive: widget.sidebarVisible,
              onTap: widget.onToggleSidebar,
            ),
            const SizedBox(width: 8),
            const BrandLogoMark(size: 20, tile: true),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '/',
                style: TextStyle(
                  fontSize: 13,
                  color: palette.textMuted.withValues(alpha: 0.65),
                ),
              ),
            ),
            Flexible(
              child: AppInteractiveSurface(
                tooltip: doc.hasBackingFile ? '查看文档统计与信息' : '点击重命名文档',
                onTap: doc.hasBackingFile
                    ? () => widget.onMenuAction(EditorMenuAction.statistics)
                    : widget.onRenameTitle,
                builder: (context, hovered, pressed, t) {
                  final livePalette = context.editorPalette;
                  final bg = pressed
                      ? livePalette.pressedSurface
                      : Color.lerp(
                          livePalette.hoverSurface.withValues(alpha: 0.0),
                          livePalette.hoverSurface,
                          t,
                        )!;
                  return Container(
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            doc.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: livePalette.textPrimary,
                            ),
                          ),
                        ),
                        if (doc.isDirty)
                          Container(
                            width: 6.5,
                            height: 6.5,
                            margin: const EdgeInsets.only(left: 6),
                            decoration: BoxDecoration(
                              color: livePalette.dirtyBadge,
                              shape: BoxShape.circle,
                            ),
                          ),
                        if (doc.isReadOnlyFile)
                          Container(
                            margin: const EdgeInsets.only(left: 7),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: livePalette.hoverSurface,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: livePalette.chromeBorder,
                              ),
                            ),
                            child: Text(
                              '只读',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: livePalette.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 8),
          ],
        );

        final centerSegment = AppPillSegment<bool>(
          compact: true,
          selected: controller.isReadMode,
          onSelected: (readMode) {
            if (readMode != controller.isReadMode) {
              controller.toggleReadMode();
            }
          },
          options: const [
            AppPillSegmentOption(
              value: false,
              label: '编辑',
              icon: Icons.edit_outlined,
            ),
            AppPillSegmentOption(
              value: true,
              label: '阅读',
              icon: Icons.menu_book_outlined,
            ),
          ],
        );

        final rightGroup = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIconAction(
              icon: Icons.palette_outlined,
              tooltip: '切换主题 (${controller.settings.themePreset.label})',
              onTap: () =>
                  _cycleTheme(MediaQuery.platformBrightnessOf(context)),
            ),
            const SizedBox(width: 2),
            AppIconAction(
              icon: Icons.search_rounded,
              tooltip: '查找 (Ctrl+F)',
              isActive: controller.isFindPanelVisible,
              onTap: () => controller
                  .setFindPanelVisible(!controller.isFindPanelVisible),
            ),
            const SizedBox(width: 2),
            PopupMenuButton<EditorMenuAction>(
              tooltip: '更多功能',
              onOpened: () => setState(() => _menuOpen = true),
              onCanceled: () => setState(() => _menuOpen = false),
              onSelected: (action) {
                setState(() => _menuOpen = false);
                widget.onMenuAction(action);
              },
              offset: const Offset(0, 36),
              child: AppMoreTrigger(isOpen: _menuOpen),
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: EditorMenuAction.newFile,
                  child: _TitleMenuItem(
                    Icons.note_add_outlined,
                    '新建空白文档',
                    'Ctrl+N',
                  ),
                ),
                const PopupMenuItem(
                  value: EditorMenuAction.openFile,
                  child: _TitleMenuItem(
                    Icons.folder_open_outlined,
                    '打开文件...',
                    'Ctrl+O',
                  ),
                ),
                const PopupMenuItem(
                  value: EditorMenuAction.saveAs,
                  child: _TitleMenuItem(
                    Icons.save_as_outlined,
                    '另存为...',
                    'Ctrl+Shift+S',
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: EditorMenuAction.oneTapFormat,
                  child: _TitleMenuItem(
                    Icons.auto_fix_high_rounded,
                    '一键排版...',
                    'Ctrl+Shift+F',
                  ),
                ),
                const PopupMenuItem(
                  value: EditorMenuAction.traditionalToSimplified,
                  child: _TitleMenuItem(
                    Icons.g_translate_rounded,
                    '繁体一键转简体',
                    'Ctrl+Shift+T',
                  ),
                ),
                const PopupMenuItem(
                  value: EditorMenuAction.encoding,
                  child: _TitleMenuItem(
                    Icons.translate_rounded,
                    '编码与换行符',
                    null,
                  ),
                ),
                const PopupMenuItem(
                  value: EditorMenuAction.goToLine,
                  child: _TitleMenuItem(
                    Icons.format_list_numbered_rounded,
                    '跳转到行...',
                    'Ctrl+G',
                  ),
                ),
                const PopupMenuItem(
                  value: EditorMenuAction.statistics,
                  child: _TitleMenuItem(
                    Icons.analytics_outlined,
                    '文档统计与信息',
                    null,
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: EditorMenuAction.shareText,
                  child: _TitleMenuItem(
                    Icons.copy_all_outlined,
                    '复制全文',
                    null,
                  ),
                ),
                if (controller.supportsRevealInFolder && doc.hasBackingFile)
                  const PopupMenuItem(
                    value: EditorMenuAction.revealInFolder,
                    child: _TitleMenuItem(
                      Icons.folder_outlined,
                      '打开所在文件夹',
                      null,
                    ),
                  ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: EditorMenuAction.settings,
                  child: _TitleMenuItem(
                    Icons.tune_rounded,
                    '编辑器设置',
                    null,
                  ),
                ),
              ],
            ),
            Container(
              width: 1,
              height: 16,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              color: palette.chromeBorder,
            ),
            AppIconAction(
              icon: Icons.remove_rounded,
              tooltip: '最小化',
              size: 30,
              iconSize: 16,
              onTap: DesktopWindowService.minimize,
            ),
            const SizedBox(width: 2),
            AppIconAction(
              icon: _isMaximized
                  ? Icons.filter_none_rounded
                  : Icons.crop_square_rounded,
              tooltip: _isMaximized ? '还原' : '最大化',
              size: 30,
              iconSize: _isMaximized ? 13.5 : 15,
              onTap: _toggleMaximize,
            ),
            const SizedBox(width: 2),
            AppIconAction(
              icon: Icons.close_rounded,
              tooltip: '关闭',
              size: 30,
              iconSize: 16,
              dangerHover: true,
              onTap: () => widget.onRequestClose(),
            ),
            const SizedBox(width: 6),
          ],
        );

        return Container(
          height: 42,
          decoration: BoxDecoration(
            color: palette.sidebarSurface,
            border: Border(
              bottom: BorderSide(color: palette.chromeBorder),
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onPanStart: (_) => DesktopWindowService.startDrag(),
                  onDoubleTap: _toggleMaximize,
                ),
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final canCenterSegment = constraints.maxWidth >= 620;
                  return SizedBox(
                    height: 42,
                    child: canCenterSegment
                        ? Row(
                            children: [
                              Expanded(child: leftGroup),
                              centerSegment,
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: rightGroup,
                                ),
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(child: leftGroup),
                              centerSegment,
                              const SizedBox(width: 6),
                              rightGroup,
                            ],
                          ),
                  );
                },
              ),
              if (!_isMaximized) ...[
                Positioned(
                  top: 0,
                  left: 0,
                  width: 8,
                  height: 6,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.resizeUpLeftDownRight,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onPanStart: (_) =>
                          DesktopWindowService.startResizeTopLeft(),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 8,
                  right: 104,
                  height: 4,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.resizeUpDown,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onPanStart: (_) => DesktopWindowService.startResizeTop(),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  width: 5,
                  height: 5,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.resizeUpRightDownLeft,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onPanStart: (_) =>
                          DesktopWindowService.startResizeTopRight(),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _TitleMenuItem extends StatelessWidget {
  const _TitleMenuItem(this.icon, this.label, this.shortcut);

  final IconData icon;
  final String label;
  final String? shortcut;

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;
    return Row(
      children: [
        Icon(icon, size: 17, color: palette.textSecondary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 13, color: palette.textPrimary),
          ),
        ),
        if (shortcut != null) ...[
          const SizedBox(width: 16),
          Text(
            shortcut!,
            style: TextStyle(
              fontSize: 11,
              color: palette.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ],
    );
  }
}
