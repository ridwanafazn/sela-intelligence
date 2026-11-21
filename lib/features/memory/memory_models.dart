class MemoryItem {
  const MemoryItem({
    required this.id,
    required this.content,
    required this.category,
    required this.sensitivity,
    required this.status,
    required this.confidence,
    required this.sourceCount,
    required this.supersedesMemoryId,
    required this.lastConfirmedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String content;
  final String? category;
  final String sensitivity;
  final String status;
  final double confidence;
  final int sourceCount;
  final String? supersedesMemoryId;
  final DateTime? lastConfirmedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isSensitive => sensitivity == 'sensitive';
  bool get isCandidate => status == 'candidate';

  factory MemoryItem.fromJson(Map<String, dynamic> json) {
    return MemoryItem(
      id: json['id'] as String? ?? '',
      content: json['content'] as String? ?? '',
      category: json['category'] as String?,
      sensitivity: json['sensitivity'] as String? ?? 'normal',
      status: json['status'] as String? ?? 'candidate',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
      sourceCount: (json['source_count'] as num?)?.toInt() ?? 0,
      supersedesMemoryId: json['supersedes_memory_id'] as String?,
      lastConfirmedAt: DateTime.tryParse(
        json['last_confirmed_at'] as String? ?? '',
      ),
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class MemorySource {
  const MemorySource({
    required this.id,
    required this.sourceType,
    required this.sourceId,
    required this.sourceDate,
    required this.excerpt,
    required this.sourceDeleted,
  });

  final String id;
  final String sourceType;
  final String sourceId;
  final DateTime? sourceDate;
  final String? excerpt;
  final bool sourceDeleted;

  factory MemorySource.fromJson(Map<String, dynamic> json) {
    return MemorySource(
      id: json['id'] as String? ?? '',
      sourceType: json['source_type'] as String? ?? 'journal',
      sourceId: json['source_id'] as String? ?? '',
      sourceDate: DateTime.tryParse(json['source_date'] as String? ?? ''),
      excerpt: json['excerpt'] as String?,
      sourceDeleted: json['source_deleted'] as bool? ?? false,
    );
  }
}

class MemoryDetail extends MemoryItem {
  const MemoryDetail({
    required super.id,
    required super.content,
    required super.category,
    required super.sensitivity,
    required super.status,
    required super.confidence,
    required super.sourceCount,
    required super.supersedesMemoryId,
    required super.lastConfirmedAt,
    required super.createdAt,
    required super.updatedAt,
    required this.sources,
    required this.conflictsWith,
  });

  final List<MemorySource> sources;
  final List<String> conflictsWith;

  factory MemoryDetail.fromJson(Map<String, dynamic> json) {
    final base = MemoryItem.fromJson(json);
    final sources =
        (json['sources'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(MemorySource.fromJson)
            .toList(growable: false) ??
        const [];
    final conflicts =
        (json['conflicts_with'] as List?)?.whereType<String>().toList(
          growable: false,
        ) ??
        const [];
    return MemoryDetail(
      id: base.id,
      content: base.content,
      category: base.category,
      sensitivity: base.sensitivity,
      status: base.status,
      confidence: base.confidence,
      sourceCount: base.sourceCount,
      supersedesMemoryId: base.supersedesMemoryId,
      lastConfirmedAt: base.lastConfirmedAt,
      createdAt: base.createdAt,
      updatedAt: base.updatedAt,
      sources: sources,
      conflictsWith: conflicts,
    );
  }
}

class MemoryPage {
  const MemoryPage({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<MemoryItem> items;
  final String? nextCursor;
  final bool hasMore;
}

class MemoryConsent {
  const MemoryConsent({
    required this.granted,
    required this.grantedAt,
    required this.revokedAt,
    required this.updatedAt,
  });

  final bool granted;
  final DateTime? grantedAt;
  final DateTime? revokedAt;
  final DateTime? updatedAt;

  factory MemoryConsent.fromJson(Map<String, dynamic> json) {
    return MemoryConsent(
      granted: json['granted'] as bool? ?? false,
      grantedAt: DateTime.tryParse(json['granted_at'] as String? ?? ''),
      revokedAt: DateTime.tryParse(json['revoked_at'] as String? ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
    );
  }
}
