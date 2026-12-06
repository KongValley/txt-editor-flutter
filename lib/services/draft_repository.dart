import 'dart:convert';
import '../models/text_document.dart';
import 'platform_bridge.dart';

class RecoveredDraft {
  const RecoveredDraft({
    required this.title,
    required this.text,
    required this.encoding,
    required this.lineEnding,
    required this.isWritable,
    required this.savedAt,
    this.uri,
  });

  final String title;
  final String text;
  final TextEncoding encoding;
  final LineEnding lineEnding;
  final bool isWritable;
  final DateTime savedAt;
  final String? uri;
}

abstract class DraftStore {
  Future<void> saveDraft(TextDocument document, String text);
  Future<RecoveredDraft?> loadDraft();
  Future<void> clearDraft();
}

class PlatformDraftStore implements DraftStore {
  PlatformDraftStore(this._platformBridge);

  static const _metaFileName = 'autosave_meta.json';
  static const _contentFileName = 'autosave_content.txt';

  final PlatformBridge _platformBridge;

  @override
  Future<void> saveDraft(TextDocument document, String text) async {
    final meta = jsonEncode({
      'title': document.title,
      'uri': document.uri,
      'encoding': document.encoding.name,
      'lineEnding': document.lineEnding.name,
      'isWritable': document.isWritable,
      'savedAt': DateTime.now().millisecondsSinceEpoch,
    });
    await _platformBridge.writeAppFile(_contentFileName, text);
    await _platformBridge.writeAppFile(_metaFileName, meta);
  }

  @override
  Future<RecoveredDraft?> loadDraft() async {
    final metaRaw = await _platformBridge.readAppFile(_metaFileName);
    if (metaRaw == null || metaRaw.isEmpty) return null;
    final content = await _platformBridge.readAppFile(_contentFileName);
    if (content == null) return null;

    try {
      final decoded = jsonDecode(metaRaw);
      if (decoded is! Map<String, dynamic>) return null;
      final millis = (decoded['savedAt'] as num?)?.toInt() ?? 0;
      return RecoveredDraft(
        title: (decoded['title'] as String?) ?? '未命名.txt',
        uri: decoded['uri'] as String?,
        text: content,
        encoding: TextEncoding.fromKey(decoded['encoding'] as String?),
        lineEnding: LineEnding.fromKey(decoded['lineEnding'] as String?),
        isWritable: (decoded['isWritable'] as bool?) ?? true,
        savedAt: DateTime.fromMillisecondsSinceEpoch(millis),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> clearDraft() async {
    await _platformBridge.deleteAppFile(_metaFileName);
    await _platformBridge.deleteAppFile(_contentFileName);
  }
}
