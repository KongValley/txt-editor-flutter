import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../models/editor_menu_action.dart';
import '../theme/editor_theme.dart';
import 'design_system.dart';

export '../models/editor_menu_action.dart';

class EditorAppBar extends StatelessWidget implements PreferredSizeWidget {
  const EditorAppBar({
    super.key,
    required this.controller,
    required this.onOpenDrawer,
    required this.onSave,
    required this.onRenameTitle,
    required this.onMenuAction,
  });

  final EditorController controller;
  final VoidCallback onOpenDrawer;
  final VoidCallback onSave;
  final VoidCallback onRenameTitle;
  final ValueChanged<EditorMenuAction> onMenuAction;

  @override
  Size get preferredSize => const Size.fromHeight(54);

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final doc = controller.document;

        return AnnotatedRegion(
          value: palette.overlayStyle,
          child: Container(
            decoration: BoxDecoration(
              color: palette.sidebarSurface,
              border: Border(
                bottom: BorderSide(color: palette.chromeBorder),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: 54,
                child: Row(
                  children: [
                    const SizedBox(width: 6),
                    AppIconAction(
                      icon: Icons.menu_rounded,
                      tooltip: '文件与最近记录',
                      size: 36,
                      iconSize: 20,
                      onTap: onOpenDrawer,
                    ),
                    const SizedBox(width: 4),
                    const BrandLogoMark(size: 22, tile: true),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppInteractiveSurface(
                        tooltip: doc.hasBackingFile ? '查看文档统计与信息' : '点击重命名文档',
                        onTap: doc.hasBackingFile
                            ? () => onMenuAction(EditorMenuAction.statistics)
                            : onRenameTitle,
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
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 6,
                            ),
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    doc.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w600,
                                      color: livePalette.textPrimary,
                                    ),
                                  ),
                                ),
                                if (doc.isDirty)
                                  Container(
                                    width: 7,
                                    height: 7,
                                    margin: const EdgeInsets.only(left: 6),
                                    decoration: BoxDecoration(
                                      color: livePalette.dirtyBadge,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    AppIconAction(
                      icon: controller.isReadMode
                          ? Icons.edit_outlined
                          : Icons.menu_book_outlined,
                      tooltip: controller.isReadMode ? '切换为编辑模式' : '切换为阅读模式',
                      size: 36,
                      iconSize: 19,
                      isActive: controller.isReadMode,
                      onTap: controller.toggleReadMode,
                    ),
                    AppIconAction(
                      icon: doc.isReadOnlyFile
                          ? Icons.save_as_outlined
                          : Icons.save_outlined,
                      tooltip: doc.isReadOnlyFile ? '另存为' : '保存',
                      size: 36,
                      iconSize: 19,
                      activeColor: doc.isDirty ? palette.accent : null,
                      onTap: onSave,
                    ),
                    AppIconAction(
                      icon: Icons.search_rounded,
                      tooltip: '查找与替换',
                      size: 36,
                      iconSize: 20,
                      isActive: controller.isFindPanelVisible,
                      onTap: () => controller
                          .setFindPanelVisible(!controller.isFindPanelVisible),
                    ),
                    _MobileMoreButton(
                      controller: controller,
                      hasBackingFile: doc.hasBackingFile,
                      onSelected: onMenuAction,
                    ),
                    const SizedBox(width: 4),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MobileMoreButton extends StatefulWidget {
  const _MobileMoreButton({
    required this.controller,
    required this.hasBackingFile,
    required this.onSelected,
  });

  final EditorController controller;
  final bool hasBackingFile;
  final ValueChanged<EditorMenuAction> onSelected;

  @override
  State<_MobileMoreButton> createState() => _MobileMoreButtonState();
}

class _MobileMoreButtonState extends State<_MobileMoreButton> {
  bool _menuOpen = false;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return PopupMenuButton<EditorMenuAction>(
      tooltip: '更多操作',
      onOpened: () => setState(() => _menuOpen = true),
      onCanceled: () => setState(() => _menuOpen = false),
      onSelected: (action) {
        setState(() => _menuOpen = false);
        widget.onSelected(action);
      },
      offset: const Offset(0, 44),
      child: AppMoreTrigger(
        size: 36,
        iconSize: 20,
        isOpen: _menuOpen,
      ),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: EditorMenuAction.newFile,
          child: _MenuRow(Icons.note_add_outlined, '新建空白文档'),
        ),
        const PopupMenuItem(
          value: EditorMenuAction.openFile,
          child: _MenuRow(Icons.folder_open_outlined, '打开文件...'),
        ),
        const PopupMenuItem(
          value: EditorMenuAction.saveAs,
          child: _MenuRow(Icons.save_as_outlined, '另存为...'),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: EditorMenuAction.oneTapFormat,
          child: _MenuRow(Icons.auto_fix_high_rounded, '一键排版...'),
        ),
        const PopupMenuItem(
          value: EditorMenuAction.traditionalToSimplified,
          child: _MenuRow(Icons.g_translate_rounded, '繁体一键转简体'),
        ),
        const PopupMenuItem(
          value: EditorMenuAction.encoding,
          child: _MenuRow(Icons.translate_rounded, '编码与换行符'),
        ),
        const PopupMenuItem(
          value: EditorMenuAction.goToLine,
          child: _MenuRow(
            Icons.format_list_numbered_rounded,
            '跳转到行...',
          ),
        ),
        const PopupMenuItem(
          value: EditorMenuAction.statistics,
          child: _MenuRow(
            Icons.analytics_outlined,
            '字数统计与文件信息',
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: EditorMenuAction.shareText,
          child: _MenuRow(
            controller.supportsFileShare
                ? Icons.share_outlined
                : Icons.copy_all_outlined,
            controller.supportsFileShare ? '分享文本' : '复制全文',
          ),
        ),
        if (controller.supportsFileShare)
          const PopupMenuItem(
            value: EditorMenuAction.shareFile,
            child: _MenuRow(
              Icons.attach_file_rounded,
              '以 .txt 文件分享',
            ),
          ),
        if (controller.supportsRevealInFolder && widget.hasBackingFile)
          const PopupMenuItem(
            value: EditorMenuAction.revealInFolder,
            child: _MenuRow(
              Icons.folder_outlined,
              '打开所在文件夹',
            ),
          ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: EditorMenuAction.settings,
          child: _MenuRow(Icons.tune_rounded, '编辑器设置'),
        ),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;
    return Row(
      children: [
        Icon(icon, size: 18, color: palette.textSecondary),
        const SizedBox(width: 11),
        Text(
          label,
          style: TextStyle(fontSize: 13.5, color: palette.textPrimary),
        ),
      ],
    );
  }
}
