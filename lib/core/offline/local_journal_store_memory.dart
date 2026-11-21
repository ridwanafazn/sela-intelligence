import 'local_journal_store.dart';

class MemoryJournalStore implements LocalJournalStore {
  MemoryJournalStore({this.available = true});

  @override
  final bool available;

  @override
  bool get encrypted => false;

  final Map<String, LocalJournalRecord> _records = {};
  final Map<String, OutboxRecord> _outbox = {};
  final Map<String, Object> _readCache = {};
  String? _cursor;

  @override
  Future<void> initialize() async {}

  @override
  Future<List<LocalJournalRecord>> list({
    String? query,
    String? status,
    String? from,
    String? to,
  }) async {
    var records = _records.values
        .where((record) => !record.deleted)
        .toList(growable: false);
    if (query != null && query.trim().isNotEmpty) {
      final needle = query.toLowerCase();
      records = records
          .where(
            (record) =>
                (record.title ?? '').toLowerCase().contains(needle) ||
                record.content.toLowerCase().contains(needle),
          )
          .toList(growable: false);
    }
    if (status != null && status.isNotEmpty) {
      records = records
          .where((record) => record.status == status)
          .toList(growable: false);
    }
    if (from != null && from.isNotEmpty) {
      records = records
          .where((record) => record.entryDate.compareTo(from) >= 0)
          .toList(growable: false);
    }
    if (to != null && to.isNotEmpty) {
      records = records
          .where((record) => record.entryDate.compareTo(to) <= 0)
          .toList(growable: false);
    }
    records.sort((a, b) {
      final byDate = b.entryDate.compareTo(a.entryDate);
      return byDate != 0 ? byDate : b.localId.compareTo(a.localId);
    });
    return records;
  }

  @override
  Future<LocalJournalRecord?> find(String idOrRemoteId) async {
    final direct = _records[idOrRemoteId];
    if (direct != null) {
      return direct;
    }
    for (final record in _records.values) {
      if (record.remoteId == idOrRemoteId) {
        return record;
      }
    }
    return null;
  }

  @override
  Future<void> upsert(LocalJournalRecord record) async {
    _records[record.localId] = record;
  }

  @override
  Future<void> remove(String localId) async {
    _records.remove(localId);
  }

  @override
  Future<void> enqueue(OutboxRecord record) async {
    _outbox[record.localId] = record;
  }

  @override
  Future<void> updateOutbox(OutboxRecord record) async {
    _outbox[record.localId] = record;
  }

  @override
  Future<void> removeOutbox(String localId) async {
    _outbox.remove(localId);
  }

  @override
  Future<List<OutboxRecord>> outbox() async {
    final records = _outbox.values.toList(growable: false);
    records.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return records;
  }

  @override
  Future<String?> syncCursor() async => _cursor;

  @override
  Future<void> setSyncCursor(String cursor) async {
    _cursor = cursor;
  }

  @override
  Future<Object?> getCachedResponse(String key) async {
    return _readCache[key];
  }

  @override
  Future<void> putCachedResponse(String key, Object payload) async {
    _readCache[key] = payload;
  }

  @override
  Future<void> clearReadCache() async {
    _readCache.clear();
  }

  @override
  Future<void> clear() async {
    _records.clear();
    _outbox.clear();
    _readCache.clear();
    _cursor = null;
  }

  @override
  Future<void> dispose() async {}
}

LocalJournalStore createMemoryJournalStore({bool available = false}) {
  return MemoryJournalStore(available: available);
}

LocalJournalStore createJournalStore() {
  return MemoryJournalStore(available: false);
}
