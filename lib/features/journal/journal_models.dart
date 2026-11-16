class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.title,
    required this.content,
    required this.entryDate,
    required this.status,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String? title;
  final String content;
  final String entryDate;
  final String status;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isDraft => status == 'draft';

  String get displayTitle {
    final value = title?.trim();
    if (value != null && value.isNotEmpty) {
      return value;
    }
    final firstLine = content
        .split('\n')
        .map((line) => line.trim())
        .firstWhere((line) => line.isNotEmpty, orElse: () => '');
    return firstLine.isEmpty ? 'Tanpa judul' : firstLine;
  }

  String get excerpt {
    final normalized = content.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.length <= 160) {
      return normalized;
    }
    return '${normalized.substring(0, 160)}…';
  }

  factory JournalEntry.fromJson(Map<String, dynamic> json) {
    return JournalEntry(
      id: json['id'] as String? ?? '',
      title: json['title'] as String?,
      content: json['content'] as String? ?? '',
      entryDate: json['entry_date'] as String? ?? '',
      status: json['status'] as String? ?? 'active',
      version: (json['version'] as num?)?.toInt() ?? 1,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class JournalPage {
  const JournalPage({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<JournalEntry> items;
  final String? nextCursor;
  final bool hasMore;
}
