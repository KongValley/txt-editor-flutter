import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../theme/editor_theme.dart';
import 'design_system.dart';

class DesktopToolbar extends StatelessWidget {
  const DesktopToolbar({
    super.key,
    required this.controller,
    required this.onNewFile,
    required this.onOpenFile,
    required this.onSave,
    required this.onSaveAs,
    required this.onOpenFormat,
    required this.onConvertToSimplified,
    required this.onOpenEncoding,
    required this.onOpenSettings,
  });

  final EditorController controller;
  final VoidCallback onNewFile;
  final VoidCallback onOpenFile;
  final VoidCallback onSave;
  final VoidCallback onSaveAs;
  final VoidCallback onOpenFormat;
  final VoidCallback onConvertToSimplified;
  final VoidCallback onOpenEncoding;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final doc = controller.document;
        final settings = controller.settings;

        return Container(
          width: double.infinity,
          height: 40,
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: palette.chromeSurface,
            border: Border(
              bottom: BorderSide(color: palette.chromeBorder),
            ),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                AppHoverButton(
                  icon: Icons.note_add_outlined,
                  label: '新建',
                  tooltip: '新建空白文档 (Ctrl+N)',
                  onTap: onNewFile,
                ),
                const SizedBox(width: 2),
                AppHoverButton(
                  icon: Icons.folder_open_outlined,
                  label: '打开',
                  tooltip: '打开本地文件 (Ctrl+O)',
                  onTap: onOpenFile,
                ),
                const SizedBox(width: 2),
                AppHoverButton(
                  icon: Icons.save_outlined,
                  label: '保存',
                  tooltip: '保存 (Ctrl+S)',
                  isActive: doc.isDirty,
                  onTap: onSave,
                ),
                const SizedBox(width: 2),
                AppHoverButton(
                  icon: Icons.save_as_outlined,
                  label: '另存为',
                  tooltip: '另存为 (Ctrl+Shift+S)',
                  onTap: onSaveAs,
                ),
                _ToolbarDivider(color: palette.chromeBorder),
                AppIconAction(
                  icon: Icons.undo_rounded,
                  tooltip: '撤销 (Ctrl+Z)',
                  size: 28,
                  iconSize: 16,
                  enabled: controller.canUndo,
                  onTap: controller.undo,
                ),
                const SizedBox(width: 2),
                AppIconAction(
                  icon: Icons.redo_rounded,
                  tooltip: '重做 (Ctrl+Y)',
                  size: 28,
                  iconSize: 16,
                  enabled: controller.canRedo,
                  onTap: controller.redo,
                ),
                _ToolbarDivider(color: palette.chromeBorder),
                AppHoverButton(
                  icon: Icons.find_replace_rounded,
                  label: '查找替换',
                  tooltip: '查找与替换 (Ctrl+H)',
                  isActive: controller.isFindPanelVisible &&
                      controller.isReplaceExpanded,
                  onTap: () {
                    if (controller.isFindPanelVisible &&
                        controller.isReplaceExpanded) {
                      controller.setFindPanelVisible(false);
                    } else {
                      controller.setFindPanelVisible(
                        true,
                        expandReplace: true,
                      );
                    }
                  },
                ),
                const SizedBox(width: 4),
                AppHoverButton(
                  icon: Icons.auto_fix_high_rounded,
                  label: '一键排版',
                  tooltip: '一键排版整理 TXT 小说 (Ctrl+Shift+F)',
                  isAccent: true,
                  onTap: onOpenFormat,
                ),
                const SizedBox(width: 4),
                AppHoverButton(
                  icon: Icons.g_translate_rounded,
                  label: '繁→简',
                  tooltip: '繁体一键转简体 (Ctrl+Shift+T)',
                  onTap: onConvertToSimplified,
                ),
                _ToolbarDivider(color: palette.chromeBorder),
                AppHoverButton(
                  icon: Icons.translate_rounded,
                  label: doc.encoding.label,
                  tooltip: '编码与换行符',
                  onTap: onOpenEncoding,
                ),
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                  decoration: BoxDecoration(
                    color: palette.elevatedSurface,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: palette.chromeBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIconAction(
                        icon: Icons.text_decrease_rounded,
                        tooltip: '缩小字号 (Ctrl+-)',
                        size: 24,
                        iconSize: 14,
                        borderRadius: 5,
                        enabled: settings.fontSize > 12,
                        onTap: () => controller.adjustFontSize(-1),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Text(
                          '${settings.fontSize.round()}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: palette.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      AppIconAction(
                        icon: Icons.text_increase_rounded,
                        tooltip: '放大字号 (Ctrl+=)',
                        size: 24,
                        iconSize: 14,
                        borderRadius: 5,
                        enabled: settings.fontSize < 28,
                        onTap: () => controller.adjustFontSize(1),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                AppIconAction(
                  icon: Icons.tune_rounded,
                  tooltip: '编辑器设置',
                  size: 28,
                  iconSize: 16,
                  onTap: onOpenSettings,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ToolbarDivider extends StatelessWidget {
  const _ToolbarDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 16,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: color,
    );
  }
}
