import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../theme/editor_theme.dart';

enum EditorMenuAction {
  newFile,
  openFile,
  saveAs,
  encoding,
  findReplace,
  goToLine,
  statistics,
  shareText,
  shareFile,
  settings,
}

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
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final doc = controller.document;
        return AppBar(
          leading: IconButton(
            tooltip: '文件与最近记录',
            icon: const Icon(Icons.menu_rounded),
            onPressed: onOpenDrawer,
          ),
          titleSpacing: 0,
          title: InkWell(
            onTap: doc.hasBackingFile
                ? () => onMenuAction(EditorMenuAction.statistics)
                : onRenameTitle,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      doc.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (doc.isDirty)
                    Container(
                      width: 7,
                      height: 7,
                      margin: const EdgeInsets.only(left: 6),
                      decoration: BoxDecoration(
                        color: palette.dirtyBadge,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            IconButton(
              tooltip: controller.isReadMode ? '切换为编辑模式' : '切换为阅读模式',
              icon: Icon(
                controller.isReadMode
                    ? Icons.edit_outlined
                    : Icons.menu_book_outlined,
              ),
              onPressed: controller.toggleReadMode,
            ),
            IconButton(
              tooltip: doc.isReadOnlyFile ? '另存为' : '保存',
              icon: Icon(
                doc.isReadOnlyFile
                    ? Icons.save_as_outlined
                    : Icons.save_outlined,
                color: doc.isDirty ? colorScheme.primary : null,
              ),
              onPressed: onSave,
            ),
            IconButton(
              tooltip: '查找与替换',
              icon: const Icon(Icons.search_rounded),
              onPressed: () =>
                  controller.setFindPanelVisible(!controller.isFindPanelVisible),
            ),
            PopupMenuButton<EditorMenuAction>(
              tooltip: '更多操作',
              onSelected: onMenuAction,
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: EditorMenuAction.newFile,
                  child: _MenuRow(Icons.note_add_outlined, '新建空白文档'),
                ),
                PopupMenuItem(
                  value: EditorMenuAction.openFile,
                  child: _MenuRow(Icons.folder_open_outlined, '打开手机文件...'),
                ),
                PopupMenuItem(
                  value: EditorMenuAction.saveAs,
                  child: _MenuRow(Icons.save_as_outlined, '另存为...'),
                ),
                PopupMenuDivider(),
                PopupMenuItem(
                  value: EditorMenuAction.encoding,
                  child: _MenuRow(Icons.translate_rounded, '编码与换行符'),
                ),
                PopupMenuItem(
                  value: EditorMenuAction.goToLine,
                  child: _MenuRow(Icons.format_list_numbered_rounded, '跳转到行...'),
                ),
                PopupMenuItem(
                  value: EditorMenuAction.statistics,
                  child: _MenuRow(Icons.analytics_outlined, '字数统计与文件信息'),
                ),
                PopupMenuDivider(),
                PopupMenuItem(
                  value: EditorMenuAction.shareText,
                  child: _MenuRow(Icons.share_outlined, '分享文本'),
                ),
                PopupMenuItem(
                  value: EditorMenuAction.shareFile,
                  child: _MenuRow(Icons.attach_file_rounded, '以 .txt 文件分享'),
                ),
                PopupMenuDivider(),
                PopupMenuItem(
                  value: EditorMenuAction.settings,
                  child: _MenuRow(Icons.tune_rounded, '编辑器设置'),
                ),
              ],
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              color: palette.chromeBorder,
            ),
          ),
        );
      },
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 12),
        Text(label),
      ],
    );
  }
}
