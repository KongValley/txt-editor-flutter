import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../models/text_document.dart';
import 'dialogs.dart';

class EncodingAndLineEndingSheet extends StatefulWidget {
  const EncodingAndLineEndingSheet({
    super.key,
    required this.controller,
  });

  final EditorController controller;

  @override
  State<EncodingAndLineEndingSheet> createState() =>
      _EncodingAndLineEndingSheetState();
}

class _EncodingAndLineEndingSheetState
    extends State<EncodingAndLineEndingSheet> {
  // 0 = Convert encoding on save, 1 = Re-decode raw bytes
  int _modeIndex = 0;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final doc = widget.controller.document;
        final canReopen = doc.rawBytes != null;

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Text(
                      '编码与换行符',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '换行符格式',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<LineEnding>(
                  segments: LineEnding.values
                      .map(
                        (ending) => ButtonSegment<LineEnding>(
                          value: ending,
                          label: Text(ending.shortLabel),
                          tooltip: '${ending.label} (${ending.description})',
                        ),
                      )
                      .toList(),
                  selected: {doc.lineEnding},
                  onSelectionChanged: (selection) {
                    widget.controller.changeLineEnding(selection.first);
                  },
                ),
                const SizedBox(height: 16),
                Text(
                  '字符编码操作方式',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  segments: [
                    const ButtonSegment<int>(
                      value: 0,
                      label: Text('转换保存编码'),
                    ),
                    ButtonSegment<int>(
                      value: 1,
                      enabled: canReopen,
                      label: const Text('按编码重新解码'),
                    ),
                  ],
                  selected: {_modeIndex},
                  onSelectionChanged: (selection) {
                    setState(() => _modeIndex = selection.first);
                  },
                ),
                const SizedBox(height: 6),
                Text(
                  _modeIndex == 0
                      ? '保留当前文字内容，下次保存时按所选编码写入（适用于统一转成 UTF-8 或 GBK）。'
                      : '遇到乱码时，用所选编码重新解析原文件字节（未保存编辑将被覆盖）。',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                ...TextEncoding.values.map((encoding) {
                  final selected = doc.encoding == encoding;
                  return ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    selected: selected,
                    title: Text(encoding.label),
                    trailing: selected
                        ? Icon(Icons.check_rounded, color: colorScheme.primary)
                        : null,
                    onTap: () async {
                      if (_modeIndex == 0) {
                        widget.controller.convertEncoding(encoding);
                        if (context.mounted) Navigator.pop(context);
                        return;
                      }

                      if (doc.isDirty) {
                        final confirmed = await showConfirmDialog(
                          context,
                          title: '重新解码将丢弃未保存修改',
                          message: '确定要使用 ${encoding.label} 重新读取原文件吗？',
                          confirmLabel: '重新读取',
                          isDestructive: true,
                        );
                        if (!confirmed) return;
                      }
                      await widget.controller.reopenWithEncoding(encoding);
                      if (context.mounted) Navigator.pop(context);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}
