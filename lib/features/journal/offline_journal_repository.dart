import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/api/api_exception.dart';
import '../../core/offline/local_journal_store.dart';
import '../../core/offline/local_store_provider.dart';
import 'journal_models.dart';
import 'journal_repository.dart';

class OfflineJournalRepository implements JournalRepository {
  OfflineJournalRepository(this._remote, this._store);

  final JournalRepository _remote;
  final LocalJournalStore _store;
  final Uuid _uuid = const Uuid();

  bool get offlineEnabled => _store.available;

  @override
  Future<JournalPage> list({
    String? cursor,
    int limit = 20,
    String? query,
    String? status,
    String? from,
    String? to,
  }) async {
    if (!offlineEnabled) {
      return _remote.list(
        cursor: cursor,
        limit: limit,
        query: query,
        status: status,
        from: from,
        to: to,
      );
    }
    await _store.initialize();
    try {
      final page = await _remote.list(
        cursor: cursor,
        limit: limit,
        query: query,
        status: status,
        from: from,
        to: to,
      );
      for (final entry in page.items) {
        await _store.upsert(_recordFromEntry(entry, pending: false));
      }
      final local = await _store.list(
        query: query,
        status: status,
        from: from,
        to: to,
      );
      final remoteIds = page.items.map((entry) => entry.id).toSet();
      final pending = local
          .where(
            (record) =>
                record.pendingSync &&
                (record.remoteId == null ||
                    !remoteIds.contains(record.remoteId)),
          )
          .map((record) => record.toEntry())
          .toList(growable: false);
      final items = [...pending, ...page.items];
      items.sort((a, b) {
        final byDate = b.entryDate.compareTo(a.entryDate);
        return byDate != 0 ? byDate : b.id.compareTo(a.id);
      });
      return JournalPage(
        items: items,
        nextCursor: page.nextCursor,
        hasMore: page.hasMore,
      );
    } on ApiException catch (error) {
      if (!_isNetworkError(error)) {
        rethrow;
      }
      final local = await _store.list(
        query: query,
        status: status,
        from: from,
        to: to,
      );
      return JournalPage(
        items: local.map((record) => record.toEntry()).toList(growable: false),
        nextCursor: null,
        hasMore: false,
      );
    }
  }

  @override
  Future<JournalEntry> get(String id) async {
    if (!offlineEnabled) {
      return _remote.get(id);
    }
    await _store.initialize();
    final cached = await _store.find(id);
    if (cached != null && (cached.pendingSync || cached.conflict)) {
      return cached.toEntry();
    }
    if (_isRemoteId(id)) {
      try {
        final entry = await _remote.get(cached?.remoteId ?? id);
        await _store.upsert(
          _recordFromEntry(entry, localId: cached?.localId, pending: false),
        );
        return entry;
      } on ApiException catch (error) {
        if (!_isNetworkError(error) && error.statusCode != 404) {
          rethrow;
        }
        if (cached != null) {
          return cached.toEntry();
        }
        rethrow;
      }
    }
    if (cached != null) {
      return cached.toEntry();
    }
    final entry = await _remote.get(id);
    await _store.upsert(_recordFromEntry(entry, pending: false));
    return entry;
  }

  @override
  Future<JournalEntry> create({
    String? title,
    required String content,
    String status = 'active',
    String? entryDate,
    String? idempotencyKey,
  }) async {
    if (!offlineEnabled) {
      return _remote.create(
        title: title,
        content: content,
        status: status,
        entryDate: entryDate,
        idempotencyKey: idempotencyKey,
      );
    }
    await _store.initialize();
    try {
      final entry = await _remote.create(
        title: title,
        content: content,
        status: status,
        entryDate: entryDate,
        idempotencyKey: idempotencyKey,
      );
      await _store.upsert(_recordFromEntry(entry, pending: false));
      return entry;
    } on ApiException catch (error) {
      if (!_isNetworkError(error)) {
        rethrow;
      }
    }

    final now = DateTime.now().toUtc();
    final localId = _uuid.v4();
    final date = entryDate ?? _today(now);
    final record = LocalJournalRecord(
      localId: localId,
      remoteId: null,
      title: title?.trim().isEmpty == true ? null : title?.trim(),
      content: content,
      entryDate: date,
      status: status,
      version: 1,
      createdAt: now,
      updatedAt: now,
      deleted: false,
      pendingSync: true,
      conflict: false,
    );
    await _store.upsert(record);
    await _store.enqueue(
      OutboxRecord(
        localId: localId,
        operation: OutboxOperation.create,
        remoteId: null,
        baseVersion: 1,
        title: record.title,
        content: record.content,
        entryDate: record.entryDate,
        status: record.status,
        idempotencyKey: idempotencyKey ?? _uuid.v4(),
        createdAt: now,
        attempts: 0,
        lastError: null,
      ),
    );
    return record.toEntry();
  }

  @override
  Future<JournalEntry> update({
    required String id,
    required int version,
    String? title,
    required String content,
    required String status,
  }) async {
    if (!offlineEnabled) {
      return _remote.update(
        id: id,
        version: version,
        title: title,
        content: content,
        status: status,
      );
    }
    await _store.initialize();
    final cached = await _store.find(id);
    if (cached?.conflict == true) {
      throw const ApiException(
        code: 'LOCAL_CONFLICT',
        message: 'Jurnal ini memiliki konflik sinkronisasi.',
        statusCode: 409,
      );
    }

    if (cached != null && cached.pendingSync) {
      return _queueUpdate(
        cached,
        title: title,
        content: content,
        status: status,
      );
    }

    try {
      final entry = await _remote.update(
        id: cached?.remoteId ?? id,
        version: cached?.version ?? version,
        title: title,
        content: content,
        status: status,
      );
      final localId = cached?.localId ?? entry.id;
      await _store.upsert(
        _recordFromEntry(entry, localId: localId, pending: false),
      );
      return entry;
    } on ApiException catch (error) {
      if (!_isNetworkError(error) || cached == null) {
        rethrow;
      }
      return _queueUpdate(
        cached,
        title: title,
        content: content,
        status: status,
      );
    }
  }

  Future<JournalEntry> _queueUpdate(
    LocalJournalRecord cached, {
    required String? title,
    required String content,
    required String status,
  }) async {
    final now = DateTime.now().toUtc();
    final record = cached.copyWith(
      title: title?.trim().isEmpty == true ? null : title?.trim(),
      content: content,
      status: status,
      updatedAt: now,
      pendingSync: true,
    );
    await _store.upsert(record);

    final pending = await _store.outbox();
    OutboxRecord? existing;
    for (final item in pending) {
      if (item.localId == record.localId) {
        existing = item;
        break;
      }
    }
    final operation = existing?.operation == OutboxOperation.create
        ? OutboxOperation.create
        : OutboxOperation.update;
    await _store.enqueue(
      OutboxRecord(
        localId: record.localId,
        operation: operation,
        remoteId: record.remoteId,
        baseVersion: record.version,
        title: record.title,
        content: record.content,
        entryDate: record.entryDate,
        status: record.status,
        idempotencyKey: existing?.idempotencyKey ?? _uuid.v4(),
        createdAt: existing?.createdAt ?? now,
        attempts: 0,
        lastError: null,
      ),
    );
    return record.toEntry();
  }

  @override
  Future<void> delete({required String id, required int version}) async {
    if (!offlineEnabled) {
      return _remote.delete(id: id, version: version);
    }
    await _store.initialize();
    final cached = await _store.find(id);
    if (cached == null) {
      return _remote.delete(id: id, version: version);
    }

    if (cached.pendingSync && cached.remoteId == null) {
      await _store.removeOutbox(cached.localId);
      await _store.remove(cached.localId);
      return;
    }

    try {
      await _remote.delete(id: cached.remoteId ?? id, version: cached.version);
      await _store.removeOutbox(cached.localId);
      await _store.remove(cached.localId);
    } on ApiException catch (error) {
      if (!_isNetworkError(error)) {
        rethrow;
      }
      final now = DateTime.now().toUtc();
      await _store.upsert(
        cached.copyWith(deleted: true, pendingSync: true, updatedAt: now),
      );
      await _store.enqueue(
        OutboxRecord(
          localId: cached.localId,
          operation: OutboxOperation.delete,
          remoteId: cached.remoteId,
          baseVersion: cached.version,
          title: cached.title,
          content: cached.content,
          entryDate: cached.entryDate,
          status: cached.status,
          idempotencyKey: _uuid.v4(),
          createdAt: now,
          attempts: 0,
          lastError: null,
        ),
      );
    }
  }

  @override
  Future<JournalChangePage> changes({String? cursor, int limit = 100}) {
    return _remote.changes(cursor: cursor, limit: limit);
  }

  LocalJournalRecord _recordFromEntry(
    JournalEntry entry, {
    String? localId,
    required bool pending,
  }) {
    return LocalJournalRecord.fromEntry(
      entry,
      localId: localId ?? entry.id,
      pendingSync: pending,
    );
  }

  bool _isRemoteId(String id) => !id.contains('-local-');

  bool _isNetworkError(ApiException error) {
    return error.statusCode == null &&
        (error.code == 'CONNECTION_ERROR' ||
            error.code == 'TIMEOUT' ||
            error.code == 'NETWORK_ERROR');
  }

  String _today(DateTime now) {
    final local = now.toLocal();
    return '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}';
  }
}

final journalRepositoryProvider = Provider<JournalRepository>((ref) {
  return OfflineJournalRepository(
    ref.watch(remoteJournalRepositoryProvider),
    ref.watch(localJournalStoreProvider),
  );
});
