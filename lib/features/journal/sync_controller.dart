import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/observability/telemetry.dart';
import '../../core/offline/local_store_provider.dart';
import '../../core/providers.dart';
import 'journal_repository.dart';
import 'sync_service.dart';

class SyncState {
  const SyncState({
    this.initialized = false,
    this.syncing = false,
    this.online = true,
    this.offlineEnabled = false,
    this.pending = 0,
    this.conflicts = 0,
    this.lastSyncedAt,
    this.error,
  });

  final bool initialized;
  final bool syncing;
  final bool online;
  final bool offlineEnabled;
  final int pending;
  final int conflicts;
  final DateTime? lastSyncedAt;
  final String? error;

  bool get needsAttention => conflicts > 0 || error != null;

  SyncState copyWith({
    bool? initialized,
    bool? syncing,
    bool? online,
    bool? offlineEnabled,
    int? pending,
    int? conflicts,
    DateTime? lastSyncedAt,
    String? error,
    bool clearError = false,
  }) {
    return SyncState(
      initialized: initialized ?? this.initialized,
      syncing: syncing ?? this.syncing,
      online: online ?? this.online,
      offlineEnabled: offlineEnabled ?? this.offlineEnabled,
      pending: pending ?? this.pending,
      conflicts: conflicts ?? this.conflicts,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

final syncServiceProvider = Provider<SyncService>((ref) {
  return SyncService(
    ref.watch(remoteJournalRepositoryProvider),
    ref.watch(localJournalStoreProvider),
  );
});

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);

class SyncController extends Notifier<SyncState> {
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _initialized = false;

  @override
  SyncState build() {
    ref.onDispose(() {
      _subscription?.cancel();
    });
    return const SyncState();
  }

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }
    _initialized = true;
    final service = ref.read(syncServiceProvider);
    if (!service.enabled) {
      state = const SyncState(initialized: true, offlineEnabled: false);
      return;
    }
    final store = ref.read(localJournalStoreProvider);
    await store.initialize();
    state = state.copyWith(initialized: true, offlineEnabled: true);
    await _refreshConnectivity();
    _subscription ??= Connectivity().onConnectivityChanged.listen((results) {
      final online = _hasConnection(results);
      state = state.copyWith(online: online);
      if (online) {
        unawaited(syncNow());
      }
    });
    if (state.online) {
      unawaited(syncNow());
    }
  }

  Future<void> _refreshConnectivity() async {
    final results = await Connectivity().checkConnectivity();
    state = state.copyWith(online: _hasConnection(results));
  }

  bool _hasConnection(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }

  Future<void> syncNow() async {
    if (!state.offlineEnabled || state.syncing) {
      return;
    }
    if (!state.online) {
      state = state.copyWith(
        error: 'Offline. Perubahan akan disinkronkan saat online.',
      );
      return;
    }
    state = state.copyWith(syncing: true, clearError: true);
    try {
      final report = await ref.read(syncServiceProvider).sync();
      if (report.unauthorized) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return;
      }
      ref
          .read(telemetryProvider)
          .recordEvent(
            'journal_sync_completed',
            attributes: {
              'pushed': report.pushed,
              'pulled': report.pulled,
              'conflicts': report.conflicts,
              'pending': report.pending,
            },
          );
      final conflicts = await _conflictCount();
      state = state.copyWith(
        syncing: false,
        pending: report.pending,
        conflicts: conflicts,
        lastSyncedAt: DateTime.now(),
        error: report.error,
      );
    } catch (_) {
      state = state.copyWith(
        syncing: false,
        error: 'Sinkronisasi gagal. Coba lagi.',
      );
    }
  }

  Future<void> refreshStatus() async {
    if (!state.offlineEnabled) {
      return;
    }
    final pending = await ref.read(syncServiceProvider).pendingCount();
    final conflicts = await _conflictCount();
    state = state.copyWith(pending: pending, conflicts: conflicts);
  }

  Future<int> _conflictCount() async {
    final store = ref.read(localJournalStoreProvider);
    final records = await store.list();
    return records.where((record) => record.conflict).length;
  }

  Future<void> resolveKeepServer(String id) async {
    await ref.read(syncServiceProvider).resolveKeepServer(id);
    await syncNow();
    await refreshStatus();
  }

  Future<void> resolveKeepLocal(String id) async {
    await ref.read(syncServiceProvider).resolveKeepLocal(id);
    await syncNow();
    await refreshStatus();
  }

  Future<void> clearLocal() async {
    await ref.read(syncServiceProvider).clearLocal();
    reset();
  }

  void reset() {
    _subscription?.cancel();
    _subscription = null;
    _initialized = false;
    state = const SyncState();
  }
}
