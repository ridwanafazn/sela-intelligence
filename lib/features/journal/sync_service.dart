import 'package:uuid/uuid.dart';

import '../../core/api/api_exception.dart';
import '../../core/offline/local_journal_store.dart';
import 'journal_repository.dart';

class SyncReport {
  const SyncReport({
    this.pushed = 0,
    this.pulled = 0,
    this.conflicts = 0,
    required this.pending,
    this.error,
    this.unauthorized = false,
  });

  final int pushed;
  final int pulled;
  final int conflicts;
  final int pending;
  final String? error;
  final bool unauthorized;
}

class SyncService {
  SyncService(this._remote, this._store);

  final JournalRepository _remote;
  final LocalJournalStore _store;
  final Uuid _uuid = const Uuid();

  bool get enabled => _store.available;

  Future<SyncReport> sync() async {
    if (!enabled) {
      return const SyncReport(pending: 0);
    }
    await _store.initialize();

    var pushed = 0;
    var conflicts = 0;
    var pending = await _store.outbox();
    String? error;
    var unauthorized = false;

    for (final item in pending) {
      final record = await _store.find(item.localId);
      if (record == null) {
        await _store.removeOutbox(item.localId);
        continue;
      }
      try {
        switch (item.operation) {
          case OutboxOperation.create:
            final created = await _remote.create(
              title: item.title,
              content: item.content,
              status: item.status,
              entryDate: item.entryDate,
              idempotencyKey: item.idempotencyKey,
            );
            await _store.upsert(
              record.copyWith(
                remoteId: created.id,
                version: created.version,
                title: created.title,
                content: created.content,
                entryDate: created.entryDate,
                status: created.status,
                createdAt: created.createdAt,
                updatedAt: created.updatedAt,
                pendingSync: false,
                conflict: false,
              ),
            );
            await _store.removeOutbox(item.localId);
            pushed++;
          case OutboxOperation.update:
            final remoteId = record.remoteId;
            if (remoteId == null) {
              await _store.removeOutbox(item.localId);
              continue;
            }
            final updated = await _remote.update(
              id: remoteId,
              version: record.version,
              title: record.title,
              content: record.content,
              status: record.status,
            );
            await _store.upsert(
              record.copyWith(
                version: updated.version,
                title: updated.title,
                content: updated.content,
                entryDate: updated.entryDate,
                status: updated.status,
                updatedAt: updated.updatedAt,
                pendingSync: false,
                conflict: false,
              ),
            );
            await _store.removeOutbox(item.localId);
            pushed++;
          case OutboxOperation.delete:
            final remoteId = record.remoteId;
            if (remoteId != null) {
              try {
                await _remote.delete(id: remoteId, version: record.version);
              } on ApiException catch (deleteError) {
                if (deleteError.statusCode != 404) {
                  rethrow;
                }
              }
            }
            await _store.removeOutbox(item.localId);
            await _store.remove(item.localId);
            pushed++;
        }
      } on ApiException catch (syncError) {
        if (_isNetworkError(syncError)) {
          error = syncError.userMessage;
          break;
        }
        if (syncError.statusCode == 409) {
          conflicts++;
          await _store.upsert(
            record.copyWith(conflict: true, pendingSync: true),
          );
          await _store.updateOutbox(
            item.copyWith(
              attempts: item.attempts + 1,
              lastError: syncError.message,
            ),
          );
          continue;
        }
        if (syncError.isUnauthenticated) {
          unauthorized = true;
          error = syncError.userMessage;
          break;
        }
        await _store.updateOutbox(
          item.copyWith(
            attempts: item.attempts + 1,
            lastError: syncError.message,
          ),
        );
      } catch (unknown) {
        error = 'Sinkronisasi gagal. Coba lagi.';
        break;
      }
    }

    var pulled = 0;
    if (error == null) {
      try {
        pulled = await _pullChanges();
      } on ApiException catch (pullError) {
        if (pullError.isUnauthenticated) {
          unauthorized = true;
          error = pullError.userMessage;
        } else if (!_isNetworkError(pullError)) {
          error = pullError.userMessage;
        } else if (_isNetworkError(pullError)) {
          error = pullError.userMessage;
        }
      } catch (_) {
        error = 'Perubahan terbaru belum bisa diambil.';
      }
    }

    pending = await _store.outbox();
    return SyncReport(
      pushed: pushed,
      pulled: pulled,
      conflicts: conflicts,
      pending: pending.length,
      error: error,
      unauthorized: unauthorized,
    );
  }

  Future<int> _pullChanges() async {
    var cursor = await _store.syncCursor();
    var pulled = 0;
    for (var pageIndex = 0; pageIndex < 10; pageIndex++) {
      final page = await _remote.changes(cursor: cursor, limit: 100);
      for (final change in page.items) {
        final existing = await _store.find(change.id);
        if (change.journal == null || change.deletedAt != null) {
          if (existing != null) {
            if (existing.pendingSync) {
              await _store.upsert(
                existing.copyWith(conflict: true, pendingSync: true),
              );
            } else {
              await _store.remove(existing.localId);
              pulled++;
            }
          }
          continue;
        }
        final journal = change.journal!;
        if (existing == null) {
          await _store.upsert(
            LocalJournalRecord.fromEntry(
              journal,
              localId: journal.id,
              pendingSync: false,
            ),
          );
          pulled++;
        } else if (existing.pendingSync) {
          if (journal.version != existing.version) {
            await _store.upsert(existing.copyWith(conflict: true));
          }
        } else {
          await _store.upsert(
            LocalJournalRecord.fromEntry(
              journal,
              localId: existing.localId,
              pendingSync: false,
            ),
          );
          pulled++;
        }
      }
      if (page.nextCursor != null && page.nextCursor!.isNotEmpty) {
        cursor = page.nextCursor;
        await _store.setSyncCursor(cursor!);
      }
      if (!page.hasMore) {
        break;
      }
    }
    return pulled;
  }

  Future<void> resolveKeepServer(String idOrRemoteId) async {
    await _store.initialize();
    final record = await _store.find(idOrRemoteId);
    if (record == null) {
      return;
    }
    final remoteId = record.remoteId;
    if (remoteId == null) {
      await _store.removeOutbox(record.localId);
      await _store.remove(record.localId);
      return;
    }
    final server = await _remote.get(remoteId);
    await _store.upsert(
      LocalJournalRecord.fromEntry(
        server,
        localId: record.localId,
        pendingSync: false,
      ),
    );
    await _store.removeOutbox(record.localId);
  }

  Future<void> resolveKeepLocal(String idOrRemoteId) async {
    await _store.initialize();
    final record = await _store.find(idOrRemoteId);
    if (record == null) {
      return;
    }
    final created = await _remote.create(
      title: record.title,
      content: record.content,
      status: record.status,
      entryDate: record.entryDate,
      idempotencyKey: _uuid.v4(),
    );
    await _store.upsert(
      record.copyWith(
        remoteId: created.id,
        version: created.version,
        title: created.title,
        content: created.content,
        entryDate: created.entryDate,
        status: created.status,
        updatedAt: created.updatedAt,
        pendingSync: false,
        conflict: false,
      ),
    );
    await _store.removeOutbox(record.localId);
  }

  Future<int> pendingCount() async {
    if (!enabled) {
      return 0;
    }
    await _store.initialize();
    return (await _store.outbox()).length;
  }

  Future<void> clearLocal() {
    return _store.clear();
  }

  bool _isNetworkError(ApiException error) {
    return error.statusCode == null &&
        (error.code == 'CONNECTION_ERROR' ||
            error.code == 'TIMEOUT' ||
            error.code == 'NETWORK_ERROR');
  }
}
