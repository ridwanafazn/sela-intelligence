import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import 'memory_models.dart';
import 'memory_repository.dart';

/// What the memory list shows. Paging, the status filter and the consent
/// switch live here, so a screen only reads it.
class MemoryListState {
  const MemoryListState({
    this.items = const [],
    this.consent,
    this.status = 'all',
    this.cursor,
    this.hasMore = false,
    this.loadingMore = false,
    this.reloading = false,
  });

  final List<MemoryItem> items;
  final MemoryConsent? consent;
  final String status;
  final String? cursor;
  final bool hasMore;

  /// A next page is on its way. The list stays on screen meanwhile.
  final bool loadingMore;

  /// The first page of a new filter, or a refresh, is on its way.
  final bool reloading;

  MemoryListState copyWith({
    List<MemoryItem>? items,
    MemoryConsent? consent,
    String? status,
    String? cursor,
    bool? hasMore,
    bool? loadingMore,
    bool? reloading,
    bool clearCursor = false,
  }) {
    return MemoryListState(
      items: items ?? this.items,
      consent: consent ?? this.consent,
      status: status ?? this.status,
      cursor: clearCursor ? null : (cursor ?? this.cursor),
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      reloading: reloading ?? this.reloading,
    );
  }
}

/// Dropped when the screen is left, so every visit starts from the server and
/// nothing outlives a sign-out.
final memoryListProvider =
    AsyncNotifierProvider.autoDispose<MemoryListController, MemoryListState>(
      MemoryListController.new,
    );

class MemoryListController extends AsyncNotifier<MemoryListState> {
  /// Bumped by every fresh read of page one. A page that comes back after a
  /// newer read started belongs to a filter nobody is looking at: dropped.
  int _generation = 0;

  MemoryRepository get _repo => ref.read(memoryRepositoryProvider);

  @override
  Future<MemoryListState> build() async {
    try {
      final consent = await _repo.consent();
      final page = await _repo.list();
      return MemoryListState(
        consent: consent,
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

  MemoryListState get _current => state.requireValue;

  /// Reads page one again, for a new filter or a pull to refresh. A failure
  /// keeps what is on screen and comes back as a message to show.
  Future<String?> reload({String? status}) async {
    if (!state.hasValue) {
      ref.invalidateSelf();
      return null;
    }
    final generation = ++_generation;
    final wanted = status ?? _current.status;
    state = AsyncData(_current.copyWith(status: wanted, reloading: true));
    try {
      final page = await _repo.list(status: wanted);
      if (generation != _generation) return null;
      state = AsyncData(
        _current.copyWith(
          items: page.items,
          cursor: page.nextCursor,
          clearCursor: page.nextCursor == null,
          hasMore: page.hasMore,
          reloading: false,
          loadingMore: false,
        ),
      );
      return null;
    } on ApiException catch (error) {
      if (generation != _generation) return null;
      state = AsyncData(_current.copyWith(reloading: false));
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return null;
      }
      return error.userMessage;
    } catch (_) {
      if (generation != _generation) return null;
      state = AsyncData(_current.copyWith(reloading: false));
      return 'Tidak bisa memuat memory.';
    }
  }

  Future<String?> loadMore() async {
    if (!state.hasValue) return null;
    final now = _current;
    if (!now.hasMore || now.loadingMore || now.reloading) return null;
    final generation = _generation;
    state = AsyncData(now.copyWith(loadingMore: true));
    try {
      final page = await _repo.list(status: now.status, cursor: now.cursor);
      if (generation != _generation) return null;
      state = AsyncData(
        _current.copyWith(
          items: [..._current.items, ...page.items],
          cursor: page.nextCursor,
          clearCursor: page.nextCursor == null,
          hasMore: page.hasMore,
          loadingMore: false,
        ),
      );
      return null;
    } on ApiException catch (error) {
      if (generation != _generation) return null;
      state = AsyncData(_current.copyWith(loadingMore: false));
      return error.userMessage;
    }
  }

  /// Saves the consent; an [ApiException] goes to the screen to show.
  Future<void> setConsent(bool granted) async {
    final consent = await _repo.updateConsent(granted);
    if (state.hasValue) state = AsyncData(_current.copyWith(consent: consent));
  }
}
