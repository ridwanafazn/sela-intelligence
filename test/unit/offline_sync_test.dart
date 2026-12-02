import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/core/offline/local_journal_store_memory.dart';
import 'package:sela/features/journal/journal_models.dart';
import 'package:sela/features/journal/journal_repository.dart';
import 'package:sela/features/journal/offline_journal_repository.dart';
import 'package:sela/features/journal/sync_service.dart';

class FakeRemoteJournalRepository implements JournalRepository {
  final Map<String, JournalEntry> entries = {};
  bool online = true;
  bool unauthorized = false;
  int _nextId = 1;

  void _requireOnline() {
    if (unauthorized) {
      throw const ApiException(
        code: 'UNAUTHENTICATED',
        message: 'Session expired.',
        statusCode: 401,
      );
    }
    if (!online) {
      throw const ApiException(code: 'CONNECTION_ERROR', message: 'offline');
    }
  }

  @override
  Future<JournalPage> list({
    String? cursor,
    int limit = 20,
    String? query,
    String? status,
    String? from,
    String? to,
  }) async {
    _requireOnline();
    final items = entries.values.toList(growable: false);
    return JournalPage(items: items, nextCursor: null, hasMore: false);
  }

  @override
  Future<JournalEntry> get(String id) async {
    _requireOnline();
    final entry = entries[id];
    if (entry == null) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'not found',
        statusCode: 404,
      );
    }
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
    _requireOnline();
    final now = DateTime.utc(2026, 11, 21, 10);
    final entry = JournalEntry(
      id: 'server-${_nextId++}',
      title: title,
      content: content,
      entryDate: entryDate ?? '2026-11-21',
      status: status,
      version: 1,
      createdAt: now,
      updatedAt: now,
    );
    entries[entry.id] = entry;
    return entry;
  }

  @override
  Future<JournalEntry> update({
    required String id,
    required int version,
    String? title,
    required String content,
    required String status,
  }) async {
    _requireOnline();
    final existing = entries[id];
    if (existing == null) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'not found',
        statusCode: 404,
      );
    }
    if (existing.version != version) {
      throw const ApiException(
        code: 'VERSION_CONFLICT',
        message: 'conflict',
        statusCode: 409,
      );
    }
    final updated = existing.copyWith(
      title: title,
      content: content,
      status: status,
      version: version + 1,
      updatedAt: DateTime.utc(2026, 11, 21, 11),
    );
    entries[id] = updated;
    return updated;
  }

  @override
  Future<void> delete({required String id, required int version}) async {
    _requireOnline();
    final existing = entries[id];
    if (existing == null) {
      return;
    }
    if (existing.version != version) {
      throw const ApiException(
        code: 'VERSION_CONFLICT',
        message: 'conflict',
        statusCode: 409,
      );
    }
    entries.remove(id);
  }

  @override
  Future<JournalChangePage> changes({String? cursor, int limit = 100}) async {
    _requireOnline();
    return JournalChangePage(
      items: const [],
      nextCursor: null,
      hasMore: false,
      serverTime: DateTime.utc(2026, 11, 21),
    );
  }
}

void main() {
  test('offline create queues and syncs to the server', () async {
    final store = MemoryJournalStore();
    final remote = FakeRemoteJournalRepository()..online = false;
    final repository = OfflineJournalRepository(remote, store);

    final created = await repository.create(
      title: 'Offline entry',
      content: 'Written while offline.',
      status: 'active',
    );
    expect(created.pendingSync, isTrue);
    expect(created.remoteId, isNull);
    expect(await store.outbox(), hasLength(1));

    remote.online = true;
    final report = await SyncService(remote, store).sync();

    expect(report.pushed, 1);
    expect(report.pending, 0);
    expect(remote.entries, hasLength(1));
    final cached = await store.find(created.id);
    expect(cached?.pendingSync, isFalse);
    expect(cached?.remoteId, isNotNull);
  });

  test('offline update queues and syncs against the server version', () async {
    final store = MemoryJournalStore();
    final remote = FakeRemoteJournalRepository();
    final repository = OfflineJournalRepository(remote, store);

    final created = await repository.create(
      title: 'Entry',
      content: 'Initial',
      status: 'active',
    );
    await SyncService(remote, store).sync();

    remote.online = false;
    final updated = await repository.update(
      id: created.id,
      version: 1,
      title: 'Entry',
      content: 'Updated offline',
      status: 'active',
    );
    expect(updated.pendingSync, isTrue);

    remote.online = true;
    await SyncService(remote, store).sync();
    expect(remote.entries.values.single.content, 'Updated offline');
  });

  test('list falls back to cache when offline', () async {
    final store = MemoryJournalStore();
    final remote = FakeRemoteJournalRepository();
    final repository = OfflineJournalRepository(remote, store);

    await repository.create(
      title: 'Cached',
      content: 'Cached content',
      status: 'active',
    );
    remote.online = false;
    final page = await repository.list();
    expect(page.items, hasLength(1));
    expect(page.items.single.content, 'Cached content');
  });

  test('offline delete queues and syncs removal', () async {
    final store = MemoryJournalStore();
    final remote = FakeRemoteJournalRepository();
    final repository = OfflineJournalRepository(remote, store);
    final sync = SyncService(remote, store);

    final created = await repository.create(
      title: 'Entry',
      content: 'Delete me',
      status: 'active',
    );
    await sync.sync();
    expect(remote.entries, hasLength(1));

    remote.online = false;
    await repository.delete(id: created.id, version: 1);
    expect(await store.outbox(), hasLength(1));

    remote.online = true;
    await sync.sync();
    expect(remote.entries, isEmpty);
    expect(await store.find(created.id), isNull);
  });

  test('conflict can be kept as a new local entry', () async {
    final store = MemoryJournalStore();
    final remote = FakeRemoteJournalRepository();
    final repository = OfflineJournalRepository(remote, store);
    final sync = SyncService(remote, store);

    final created = await repository.create(
      title: 'Entry',
      content: 'Initial',
      status: 'active',
    );
    await sync.sync();
    final remoteId = remote.entries.keys.single;

    remote.online = false;
    await repository.update(
      id: created.id,
      version: 1,
      title: 'Entry',
      content: 'Local copy',
      status: 'active',
    );
    remote.online = true;
    await remote.update(
      id: remoteId,
      version: 1,
      title: 'Entry',
      content: 'Server copy',
      status: 'active',
    );
    await sync.sync();

    await sync.resolveKeepLocal(created.id);
    expect(remote.entries, hasLength(2));
    expect(
      remote.entries.values.where((entry) => entry.content == 'Local copy'),
      hasLength(1),
    );
    final resolved = await store.find(created.id);
    expect(resolved?.conflict, isFalse);
    expect(resolved?.content, 'Local copy');
  });

  test(
    'version conflict is surfaced and can keep the server version',
    () async {
      final store = MemoryJournalStore();
      final remote = FakeRemoteJournalRepository();
      final repository = OfflineJournalRepository(remote, store);
      final sync = SyncService(remote, store);

      final created = await repository.create(
        title: 'Entry',
        content: 'Initial',
        status: 'active',
      );
      await sync.sync();
      final remoteId = remote.entries.keys.single;

      remote.online = false;
      await repository.update(
        id: created.id,
        version: 1,
        title: 'Entry',
        content: 'Local edit',
        status: 'active',
      );
      remote.online = true;
      await remote.update(
        id: remoteId,
        version: 1,
        title: 'Entry',
        content: 'Server edit',
        status: 'active',
      );

      final report = await sync.sync();
      expect(report.conflicts, 1);
      final conflict = await store.find(created.id);
      expect(conflict?.conflict, isTrue);
      expect(conflict?.content, 'Local edit');

      await sync.resolveKeepServer(created.id);
      final resolved = await store.find(created.id);
      expect(resolved?.conflict, isFalse);
      expect(resolved?.content, 'Server edit');
    },
  );

  test('sync reports an unauthenticated session', () async {
    final store = MemoryJournalStore();
    final remote = FakeRemoteJournalRepository()..unauthorized = true;

    final report = await SyncService(remote, store).sync();

    expect(report.unauthorized, isTrue);
    expect(report.error, isNotNull);
  });
}
