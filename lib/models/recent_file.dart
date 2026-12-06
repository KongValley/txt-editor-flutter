import 'dart:convert';
import 'text_document.dart';

class RecentFile {
  const RecentFile({
    required this.uri,
    required this.name,
    required this.encoding,
    required this.lastOpenedAt,
    this.sizeBytes = 0,
  });

  final String uri;
  final String name;
  final TextEncoding encoding;
  final DateTime lastOpenedAt;
  final int sizeBytes;

  Map<String, dynamic> toJson() {
    return {
      'uri': uri,
      'name': name,
      'encoding': encoding.name,
      'lastOpenedAt': lastOpenedAt.millisecondsSinceEpoch,
      'sizeBytes': sizeBytes,
    };
  }

  factory RecentFile.fromJson(Map<String, dynamic> json) {
    final millis = (json['lastOpenedAt'] as num?)?.toInt() ?? 0;
    return RecentFile(
      uri: json['uri'] as String? ?? '',
      name: json['name'] as String? ?? 'untitled.txt',
      encoding: TextEncoding.fromKey(json['encoding'] as String?),
      lastOpenedAt: DateTime.fromMillisecondsSinceEpoch(millis),
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
    );
  }

  static String encodeList(List<RecentFile> items) {
    return jsonEncode(items.map((item) => item.toJson()).toList());
  }

  static List<RecentFile> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(RecentFile.fromJson)
        .where((item) => item.uri.isNotEmpty)
        .toList();
  }
}
