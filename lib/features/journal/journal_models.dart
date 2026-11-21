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
    this.remoteId,
    this.pendingSync = false,
    this.conflict = false,
  });

  final String id;
  final String? title;
  final String content;
  final String entryDate;
  final String status;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? remoteId;
  final bool pendingSync;
  final bool conflict;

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
    return '${normalized.substring(0, 160)}...';
  }

  JournalEntry copyWith({
    String? id,
    String? title,
    String? content,
    String? entryDate,
    String? status,
    int? version,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? remoteId,
    bool? pendingSync,
    bool? conflict,
  }) {
    return JournalEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      entryDate: entryDate ?? this.entryDate,
      status: status ?? this.status,
      version: version ?? this.version,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      remoteId: remoteId ?? this.remoteId,
      pendingSync: pendingSync ?? this.pendingSync,
      conflict: conflict ?? this.conflict,
    );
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
      remoteId: json['remote_id'] as String?,
      pendingSync: json['pending_sync'] as bool? ?? false,
      conflict: json['conflict'] as bool? ?? false,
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

class JournalChange {
  const JournalChange({
    required this.id,
    required this.version,
    required this.updatedAt,
    required this.deletedAt,
    required this.journal,
  });

  final String id;
  final int version;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final JournalEntry? journal;

  factory JournalChange.fromJson(Map<String, dynamic> json) {
    final journalJson = json['journal'];
    return JournalChange(
      id: json['id'] as String? ?? '',
      version: (json['version'] as num?)?.toInt() ?? 1,
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '') ??
          DateTime.now(),
      deletedAt: DateTime.tryParse(json['deleted_at'] as String? ?? ''),
      journal: journalJson is Map<String, dynamic>
          ? JournalEntry.fromJson(journalJson)
          : null,
    );
  }
}

class JournalChangePage {
  const JournalChangePage({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
    required this.serverTime,
  });

  final List<JournalChange> items;
  final String? nextCursor;
  final bool hasMore;
  final DateTime serverTime;
}
