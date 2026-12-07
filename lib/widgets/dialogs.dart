import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../services/text_analysis_service.dart';
import '../theme/editor_theme.dart';
import 'design_system.dart';

enum UnsavedChangesChoice {
  save,
  discard,
  cancel,
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = '确定',
  String cancelLabel = '取消',
  bool isDestructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (context) => AppDialogFrame(
      title: title,
      icon: isDestructive ? Icons.warning_amber_rounded : Icons.help_outline,
      content: Text(message),
      actions: [
        AppGhostButton(
          label: cancelLabel,
          onPressed: () => Navigator.pop(context, false),
        ),
        const SizedBox(width: 8),
        AppPrimaryButton(
          label: confirmLabel,
          destructive: isDestructive,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
  return result ?? false;
}

Future<UnsavedChangesChoice> showUnsavedChangesDialog(
  BuildContext context, {
  required String fileTitle,
}) async {
  final result = await showDialog<UnsavedChangesChoice>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (context) => AppDialogFrame(
      title: '尚未保存更改',
      icon: Icons.edit_note_rounded,
      content: Text('「$fileTitle」有未保存的修改，是否先保存？'),
      actions: [
        AppGhostButton(
          label: '取消',
          onPressed: () => Navigator.pop(context, UnsavedChangesChoice.cancel),
        ),
        AppGhostButton(
          label: '不保存',
          destructive: true,
          onPressed: () =>
              Navigator.pop(context, UnsavedChangesChoice.discard),
        ),
        const SizedBox(width: 8),
        AppPrimaryButton(
          label: '保存',
          onPressed: () => Navigator.pop(context, UnsavedChangesChoice.save),
        ),
      ],
    ),
  );
  return result ?? UnsavedChangesChoice.cancel;
}

Future<int?> showGoToLineDialog(
  BuildContext context, {
  required int currentLine,
  required int maxLine,
}) {
  return showDialog<int>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (context) => _TextInputDialog(
      title: '跳转到行',
      icon: Icons.format_list_numbered_rounded,
      initialValue: '$currentLine',
      confirmLabel: '跳转',
      labelText: '行号 (1 - $maxLine)',
      keyboardType: TextInputType.number,
      onConfirm: (dialogContext, value) {
        final parsed = int.tryParse(value.trim());
        if (parsed != null) {
          Navigator.pop(dialogContext, parsed.clamp(1, maxLine));
        }
      },
    ),
  );
}

Future<String?> showRenameTitleDialog(
  BuildContext context, {
  required String currentTitle,
}) {
  return showDialog<String>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (context) => _TextInputDialog(
      title: '修改文档名称',
      icon: Icons.drive_file_rename_outline_rounded,
      initialValue: currentTitle,
      confirmLabel: '确定',
      labelText: '文件名',
      hintText: '例如：笔记.txt',
      onConfirm: (dialogContext, value) {
        final trimmed = value.trim();
        if (trimmed.isNotEmpty) {
          Navigator.pop(dialogContext, trimmed);
        }
      },
    ),
  );
}

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.icon,
    required this.initialValue,
    required this.confirmLabel,
    required this.onConfirm,
    this.labelText,
    this.hintText,
    this.keyboardType,
  });

  final String title;
  final IconData icon;
  final String initialValue;
  final String confirmLabel;
  final String? labelText;
  final String? hintText;
  final TextInputType? keyboardType;
  final void Function(BuildContext context, String value) onConfirm;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final TextEditingController _inputController = TextEditingController(
    text: widget.initialValue,
  );

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogFrame(
      title: widget.title,
      icon: widget.icon,
      content: AppInputField(
        controller: _inputController,
        autofocus: true,
        keyboardType: widget.keyboardType,
        labelText: widget.labelText,
        hintText: widget.hintText,
        onSubmitted: (value) => widget.onConfirm(context, value),
      ),
      actions: [
        AppGhostButton(
          label: '取消',
          onPressed: () => Navigator.pop(context),
        ),
        const SizedBox(width: 8),
        AppPrimaryButton(
          label: widget.confirmLabel,
          onPressed: () => widget.onConfirm(context, _inputController.text),
        ),
      ],
    );
  }
}

Future<void> showStatisticsDialog(
  BuildContext context,
  EditorController controller,
) async {
  final stats = controller.computeStatistics();
  final doc = controller.document;

  await showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (context) => AppDialogFrame(
      title: '文档统计与信息',
      icon: Icons.analytics_outlined,
      maxWidth: 440,
      content: AppSectionGroup(
        children: [
          _InfoRow('文件名', doc.title),
          _InfoRow('状态', doc.isDirty ? '有未保存修改' : '已保存'),
          _InfoRow('编码格式', doc.encoding.label),
          _InfoRow('换行符', doc.lineEnding.label),
          if (doc.hasBackingFile)
            _InfoRow(
              '文件大小',
              TextAnalysisService.formatByteSize(doc.fileSizeBytes),
            ),
          _InfoRow('总字符数', '${stats.totalChars}'),
          _InfoRow('不含空白字符', '${stats.charsWithoutSpaces}'),
          _InfoRow('词 / 中文字数', '${stats.wordOrCjkCount}'),
          _InfoRow('总行数', '${stats.lineCount}'),
          _InfoRow('非空段落', '${stats.paragraphCount}'),
        ],
      ),
      actions: [
        AppPrimaryButton(
          label: '关闭',
          onPressed: () => Navigator.pop(context),
        ),
      ],
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              color: palette.textMuted,
              fontSize: 13,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
