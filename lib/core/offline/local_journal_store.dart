import '../../features/journal/journal_models.dart';
import 'read_cache.dart';

enum OutboxOperation { create, update, delete }

class LocalJournalRecord {
  const LocalJournalRecord({
    required this.localId,
    required this.remoteId,
    required this.title,
    required this.content,
    required this.entryDate,
    required this.status,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
    required this.deleted,
    required this.pendingSync,
    required this.conflict,
  });

  final String localId;
  final String? remoteId;
  final String? title;
  final String content;
  final String entryDate;
  final String status;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool deleted;
  final bool pendingSync;
  final bool conflict;

  JournalEntry toEntry() {
    return JournalEntry(
      id: remoteId ?? localId,
      title: title,
      content: content,
      entryDate: entryDate,
      status: status,
      version: version,
      createdAt: createdAt,
      updatedAt: updatedAt,
      remoteId: remoteId,
      pendingSync: pendingSync,
      conflict: conflict,
    );
  }

  LocalJournalRecord copyWith({
    String? localId,
    String? remoteId,
    String? title,
    String? content,
    String? entryDate,
    String? status,
    int? version,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? deleted,
    bool? pendingSync,
    bool? conflict,
  }) {
    return LocalJournalRecord(
      localId: localId ?? this.localId,
      remoteId: remoteId ?? this.remoteId,
      title: title ?? this.title,
      content: content ?? this.content,
      entryDate: entryDate ?? this.entryDate,
      status: status ?? this.status,
      version: version ?? this.version,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
      pendingSync: pendingSync ?? this.pendingSync,
      conflict: conflict ?? this.conflict,
    );
  }

  factory LocalJournalRecord.fromEntry(
    JournalEntry entry, {
    required String localId,
    required bool pendingSync,
    bool conflict = false,
  }) {
    return LocalJournalRecord(
      localId: localId,
      remoteId: entry.remoteId ?? entry.id,
      title: entry.title,
      content: entry.content,
      entryDate: entry.entryDate,
      status: entry.status,
      version: entry.version,
      createdAt: entry.createdAt,
      updatedAt: entry.updatedAt,
      deleted: false,
      pendingSync: pendingSync,
      conflict: conflict,
    );
  }
}

class OutboxRecord {
  const OutboxRecord({
    required this.localId,
    required this.operation,
    required this.remoteId,
    required this.baseVersion,
    required this.title,
    required this.content,
    required this.entryDate,
    required this.status,
    required this.idempotencyKey,
    required this.createdAt,
    required this.attempts,
    required this.lastError,
  });

  final String localId;
  final OutboxOperation operation;
  final String? remoteId;
  final int baseVersion;
  final String? title;
  final String content;
  final String entryDate;
  final String status;
  final String idempotencyKey;
  final DateTime createdAt;
  final int attempts;
  final String? lastError;

  OutboxRecord copyWith({
    String? remoteId,
    int? baseVersion,
    String? title,
    String? content,
    String? entryDate,
    String? status,
    int? attempts,
    String? lastError,
  }) {
    return OutboxRecord(
      localId: localId,
      operation: operation,
      remoteId: remoteId ?? this.remoteId,
      baseVersion: baseVersion ?? this.baseVersion,
      title: title ?? this.title,
      content: content ?? this.content,
      entryDate: entryDate ?? this.entryDate,
      status: status ?? this.status,
      idempotencyKey: idempotencyKey,
      createdAt: createdAt,
      attempts: attempts ?? this.attempts,
      lastError: lastError ?? this.lastError,
    );
  }
}

abstract class LocalJournalStore implements ReadCache {
  @override
  bool get available;
  bool get encrypted;

  @override
  Future<void> initialize();

  Future<List<LocalJournalRecord>> list({
    String? query,
    String? status,
    String? from,
    String? to,
  });

  Future<LocalJournalRecord?> find(String idOrRemoteId);

  Future<void> upsert(LocalJournalRecord record);

  Future<void> remove(String localId);

  Future<void> enqueue(OutboxRecord record);

  Future<void> updateOutbox(OutboxRecord record);

  Future<void> removeOutbox(String localId);

  Future<List<OutboxRecord>> outbox();

  Future<String?> syncCursor();

  Future<void> setSyncCursor(String cursor);

  Future<void> clear();

  Future<void> dispose();
}
