import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../services/text_analysis_service.dart';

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
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          style: isDestructive
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                  foregroundColor: Theme.of(context).colorScheme.onError,
                )
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel),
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
    builder: (context) => AlertDialog(
      title: const Text('尚未保存更改'),
      content: Text('「$fileTitle」有未保存的修改，是否先保存？'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, UnsavedChangesChoice.cancel),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, UnsavedChangesChoice.discard),
          child: Text(
            '不保存',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, UnsavedChangesChoice.save),
          child: const Text('保存'),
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
}) async {
  final inputController = TextEditingController(text: '$currentLine');
  final result = await showDialog<int>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('跳转到行'),
      content: TextField(
        controller: inputController,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: '行号 (1 - $maxLine)',
          border: const OutlineInputBorder(),
        ),
        onSubmitted: (value) {
          final parsed = int.tryParse(value.trim());
          if (parsed != null) {
            Navigator.pop(context, parsed.clamp(1, maxLine));
          }
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () {
            final parsed = int.tryParse(inputController.text.trim());
            if (parsed == null) return;
            Navigator.pop(context, parsed.clamp(1, maxLine));
          },
          child: const Text('跳转'),
        ),
      ],
    ),
  );
  inputController.dispose();
  return result;
}

Future<String?> showRenameTitleDialog(
  BuildContext context, {
  required String currentTitle,
}) async {
  final inputController = TextEditingController(text: currentTitle);
  final result = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('修改文档名称'),
      content: TextField(
        controller: inputController,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: '文件名',
          hintText: '例如：笔记.txt',
          border: OutlineInputBorder(),
        ),
        onSubmitted: (value) {
          if (value.trim().isNotEmpty) {
            Navigator.pop(context, value.trim());
          }
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () {
            final text = inputController.text.trim();
            if (text.isEmpty) return;
            Navigator.pop(context, text);
          },
          child: const Text('确定'),
        ),
      ],
    ),
  );
  inputController.dispose();
  return result;
}

Future<void> showStatisticsDialog(
  BuildContext context,
  EditorController controller,
) async {
  final stats = controller.computeStatistics();
  final doc = controller.document;

  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('文档统计与信息'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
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
          const Divider(height: 16),
          _InfoRow('总字符数', '${stats.totalChars}'),
          _InfoRow('不含空白字符', '${stats.charsWithoutSpaces}'),
          _InfoRow('词 / 中文字数', '${stats.wordOrCjkCount}'),
          _InfoRow('总行数', '${stats.lineCount}'),
          _InfoRow('非空段落', '${stats.paragraphCount}'),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('关闭'),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 13.5,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
