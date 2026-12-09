import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import 'journal_models.dart';
import 'journal_repository.dart';
import 'offline_journal_repository.dart';

/// The journal list as the home screen reads it: the entries so far and how to
/// get the next ones. Themes, privacy and the paste prompt stay with the
/// screen.
class JournalListState {
  const JournalListState({
    this.items = const [],
    this.cursor,
    this.hasMore = true,
    this.loadingMore = false,
    this.reloading = false,
    this.error,
  });

  final List<JournalEntry> items;
  final String? cursor;
  final bool hasMore;

  /// The next page is on its way. The entries stay where they are.
  final bool loadingMore;

  /// Page one is being read again. The entries stay where they are.
  final bool reloading;

  /// Why the last read failed; the screen only shows it when there is nothing
  /// else to show.
  final String? error;

  JournalListState copyWith({
    List<JournalEntry>? items,
    String? cursor,
    bool clearCursor = false,
    bool? hasMore,
    bool? loadingMore,
    bool? reloading,
    String? error,
    bool clearError = false,
  }) {
    return JournalListState(
      items: items ?? this.items,
      cursor: clearCursor ? null : (cursor ?? this.cursor),
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      reloading: reloading ?? this.reloading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Dropped with the home screen, so the next person to sign in on this phone
/// starts from a fresh read, never from the last person's entries.
final journalListProvider =
    AsyncNotifierProvider.autoDispose<JournalListController, JournalListState>(
      JournalListController.new,
    );

class JournalListController extends AsyncNotifier<JournalListState> {
  /// A change landed while a read was running; read page one again once it is
  /// done, so the list is never left showing what came before the change.
  bool _reloadAfter = false;

  JournalRepository get _repo => ref.read(journalRepositoryProvider);

  @override
  Future<JournalListState> build() async {
    try {
      final page = await _repo.list();
      if (_reloadAfter) {
        _reloadAfter = false;
        scheduleMicrotask(() {
          if (ref.mounted) unawaited(reload());
        });
      }
      return JournalListState(
        items: page.items,
        cursor: page.nextCursor,
        hasMore: page.hasMore,
      );
    } on ApiException catch (error) {
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
      }
      rethrow;
    }
  }

  JournalListState get _current => state.requireValue;

  bool get _busy =>
      state.isLoading || (state.value?.reloading ?? false) || _loadingMore;

  bool get _loadingMore => state.value?.loadingMore ?? false;

  /// Reads page one again. Asked while another read runs, it waits for that
  /// one and then reads once more.
  Future<void> reload() async {
    if (!state.hasValue && !state.isLoading) {
      ref.invalidateSelf();
      return;
    }
    if (_busy) {
      _reloadAfter = true;
      return;
    }
    state = AsyncData(_current.copyWith(reloading: true, clearError: true));
    try {
      final page = await _repo.list();
      if (!ref.mounted) return;
      state = AsyncData(
        _current.copyWith(
          items: page.items,
          cursor: page.nextCursor,
          clearCursor: page.nextCursor == null,
          hasMore: page.hasMore,
        ),
      );
    } on ApiException catch (error) {
      if (!ref.mounted) return;
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return;
      }
      state = AsyncData(_current.copyWith(error: error.userMessage));
    } catch (_) {
      if (!ref.mounted) return;
      state = AsyncData(_current.copyWith(error: 'Tidak bisa memuat jurnal.'));
    } finally {
      if (ref.mounted) {
        state = AsyncData(_current.copyWith(reloading: false));
        if (_reloadAfter) {
          _reloadAfter = false;
          unawaited(reload());
        }
      }
    }
  }

  /// Reads the next page; the entries already shown stay on screen.
  Future<void> loadMore() async {
    if (!state.hasValue || _busy || !_current.hasMore) return;
    state = AsyncData(_current.copyWith(loadingMore: true));
    try {
      final page = await _repo.list(cursor: _current.cursor);
      if (!ref.mounted) return;
      state = AsyncData(
        _current.copyWith(
          items: [..._current.items, ...page.items],
          cursor: page.nextCursor,
          clearCursor: page.nextCursor == null,
          hasMore: page.hasMore,
        ),
      );
    } on ApiException catch (error) {
      if (!ref.mounted) return;
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return;
      }
      state = AsyncData(_current.copyWith(error: error.userMessage));
    } catch (_) {
      if (!ref.mounted) return;
      state = AsyncData(_current.copyWith(error: 'Tidak bisa memuat jurnal.'));
    } finally {
      if (ref.mounted) {
        state = AsyncData(_current.copyWith(loadingMore: false));
        if (_reloadAfter) {
          _reloadAfter = false;
          unawaited(reload());
        }
      }
    }
  }
}
