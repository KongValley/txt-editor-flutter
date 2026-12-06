import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../models/recent_file.dart';
import '../services/text_analysis_service.dart';

class EditorDrawer extends StatelessWidget {
  const EditorDrawer({
    super.key,
    required this.controller,
    required this.onNewFile,
    required this.onOpenFile,
    required this.onOpenRecent,
    required this.onOpenSettings,
  });

  final EditorController controller;
  final VoidCallback onNewFile;
  final VoidCallback onOpenFile;
  final ValueChanged<RecentFile> onOpenRecent;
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
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: SafeArea(
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final recentFiles = controller.recentFiles;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.description_outlined,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'TXT 编辑器',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${controller.document.title}${controller.document.isDirty ? ' · 未保存' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.note_add_outlined),
                  title: const Text('新建空白文档'),
                  onTap: () {
                    Navigator.pop(context);
                    onNewFile();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.folder_open_outlined),
                  title: const Text('打开手机文件'),
                  subtitle: const Text('通过系统文件管理器选择 TXT'),
                  onTap: () {
                    Navigator.pop(context);
                    onOpenFile();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.tune_rounded),
                  title: const Text('编辑器设置'),
                  onTap: () {
                    Navigator.pop(context);
                    onOpenSettings();
                  },
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
                  child: Row(
                    children: [
                      Text(
                        '最近打开',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const Spacer(),
                      if (recentFiles.isNotEmpty)
                        TextButton(
                          onPressed: controller.clearRecentFiles,
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text('清空'),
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
                              '暂无最近文件\n点击上方「打开手机文件」或直接从其他应用选择用 TXT 编辑器打开',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        )
                      : ListView.builder(
                          itemCount: recentFiles.length,
                          itemBuilder: (context, index) {
                            final item = recentFiles[index];
                            final isCurrent = item.uri == controller.document.uri;
                            return ListTile(
                              selected: isCurrent,
                              leading: const Icon(Icons.article_outlined),
                              title: Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                '${item.encoding.label} · ${TextAnalysisService.formatByteSize(item.sizeBytes)} · ${_formatDateTime(item.lastOpenedAt)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                tooltip: '移出记录',
                                onPressed: () =>
                                    controller.removeRecentFile(item.uri),
                              ),
                              onTap: () {
                                Navigator.pop(context);
                                onOpenRecent(item);
                              },
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
