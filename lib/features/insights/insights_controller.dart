import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../journal/journal_revision.dart';
import '../themes/theme_models.dart';
import '../themes/theme_repository.dart';
import 'insight_models.dart';
import 'insight_repository.dart';
import 'insight_wait.dart';

/// The Pola screen: saved insights page by page, the theme overview above them,
/// and the request of a new insight. Which sheet or dialog opens stays with the
/// screen.
class InsightsState {
  const InsightsState({
    this.items = const [],
    this.period = 'all',
    this.cursor,
    this.hasMore = true,
    this.loading = false,
    this.loadingMore = false,
    this.error,
    this.overview,
    this.requesting = false,
    this.statusMessage,
  });

  final List<InsightListItem> items;
  final String period;
  final String? cursor;
  final bool hasMore;

  /// Page one is being read, so the screen shows a spinner instead of the list.
  final bool loading;
  final bool loadingMore;

  /// Why the last read failed. Cleared by the next read.
  final String? error;

  /// Null where themes are not available, which hides that part.
  final ThemeOverview? overview;

  /// A new insight is being made. [statusMessage] says how far it got, or why
  /// it did not come out.
  final bool requesting;
  final String? statusMessage;

  InsightsState copyWith({
    List<InsightListItem>? items,
    String? period,
    String? cursor,
    bool clearCursor = false,
    bool? hasMore,
    bool? loading,
    bool? loadingMore,
    String? error,
    bool clearError = false,
    ThemeOverview? overview,
    bool clearOverview = false,
    bool? requesting,
    String? statusMessage,
    bool clearStatus = false,
  }) {
    return InsightsState(
      items: items ?? this.items,
      period: period ?? this.period,
      cursor: clearCursor ? null : (cursor ?? this.cursor),
      hasMore: hasMore ?? this.hasMore,
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      error: clearError ? null : (error ?? this.error),
      overview: clearOverview ? null : (overview ?? this.overview),
      requesting: requesting ?? this.requesting,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
    );
  }
}

/// How a request for a new insight ended, for the screen to act on.
sealed class InsightRequestResult {
  const InsightRequestResult();
}

/// An insight was made; the screen opens it.
class InsightCreated extends InsightRequestResult {
  const InsightCreated(this.insightId);

  final String insightId;
}

/// Nothing to open. The message is already in [InsightsState.statusMessage].
class InsightNotCreated extends InsightRequestResult {
  const InsightNotCreated();
}

/// The server keeps AI closed until age and terms are agreed.
class InsightNeedsConsent extends InsightRequestResult {
  const InsightNeedsConsent();
}

/// Dropped with the screen, so the next person to sign in on this phone starts
/// from a fresh read, never from the last person's insights.
final insightsProvider =
    AsyncNotifierProvider.autoDispose<InsightsController, InsightsState>(
      InsightsController.new,
    );

class InsightsController extends AsyncNotifier<InsightsState> {
  /// Bumped by each read of page one, so an older answer never overwrites a
  /// newer one (the period changed while the first was still on its way).
  int _generation = 0;

  /// Kept here as well as in the state, because the themes can arrive before
  /// the first page of insights does.
  ThemeOverview? _overview;

  InsightRepository get _insights => ref.read(insightRepositoryProvider);

  @override
  Future<InsightsState> build() async {
    // A journal that changed can change the themes.
    ref.listen(journalRevisionProvider, (_, _) => unawaited(reloadThemes()));
    // The themes come in on their own, so a slow answer never holds the list.
    unawaited(Future.microtask(reloadThemes));
    try {
      final page = await _insights.list();
      return InsightsState(
        items: page.items,
        cursor: page.nextCursor,
        hasMore: page.hasMore,
        overview: _overview,
      );
    } on ApiException catch (error) {
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
      }
      return InsightsState(error: error.userMessage, overview: _overview);
    } catch (_) {
      return InsightsState(
        error: 'Tidak bisa memuat insight.',
        overview: _overview,
      );
    }
  }

  InsightsState get _current => state.requireValue;

  Future<ThemeOverview?> _readThemes() async {
    try {
      final overview = await ref.read(themeRepositoryProvider).overview();
      return overview.supported ? overview : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> reloadThemes() async {
    final overview = await _readThemes();
    if (!ref.mounted) return;
    _overview = overview;
    if (!state.hasValue) return;
    state = AsyncData(
      overview == null
          ? _current.copyWith(clearOverview: true)
          : _current.copyWith(overview: overview),
    );
  }

  /// Pull to refresh: the insights and the themes together.
  Future<void> refresh() async {
    await Future.wait([reload(), reloadThemes()]);
  }

  /// Reads page one again, for another period, a retry, or after coming back
  /// from an insight. The entries on screen are hidden while it runs.
  Future<void> reload({String? period}) async {
    if (!state.hasValue) {
      ref.invalidateSelf();
      return;
    }
    final wanted = period ?? _current.period;
    final generation = ++_generation;
    state = AsyncData(
      _current.copyWith(period: wanted, loading: true, clearError: true),
    );
    try {
      final page = await _insights.list(period: wanted);
      if (generation != _generation || !ref.mounted) return;
      state = AsyncData(
        _current.copyWith(
          items: page.items,
          cursor: page.nextCursor,
          clearCursor: page.nextCursor == null,
          hasMore: page.hasMore,
          loading: false,
          loadingMore: false,
        ),
      );
    } on ApiException catch (error) {
      if (generation != _generation || !ref.mounted) return;
      state = AsyncData(_current.copyWith(loading: false, loadingMore: false));
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return;
      }
      state = AsyncData(_current.copyWith(error: error.userMessage));
    } catch (_) {
      if (generation != _generation || !ref.mounted) return;
      state = AsyncData(
        _current.copyWith(
          loading: false,
          loadingMore: false,
          error: 'Tidak bisa memuat insight.',
        ),
      );
    }
  }

  Future<void> loadMore() async {
    if (!state.hasValue) return;
    final now = _current;
    if (!now.hasMore || now.loading || now.loadingMore) return;
    final generation = _generation;
    state = AsyncData(now.copyWith(loadingMore: true, clearError: true));
    try {
      final page = await _insights.list(period: now.period, cursor: now.cursor);
      if (generation != _generation || !ref.mounted) return;
      state = AsyncData(
        _current.copyWith(
          items: [..._current.items, ...page.items],
          cursor: page.nextCursor,
          clearCursor: page.nextCursor == null,
          hasMore: page.hasMore,
          loadingMore: false,
        ),
      );
    } on ApiException catch (error) {
      if (generation != _generation || !ref.mounted) return;
      state = AsyncData(_current.copyWith(loadingMore: false));
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
        return;
      }
      state = AsyncData(_current.copyWith(error: error.userMessage));
    } catch (_) {
      if (generation != _generation || !ref.mounted) return;
      state = AsyncData(
        _current.copyWith(
          loadingMore: false,
          error: 'Tidak bisa memuat insight.',
        ),
      );
    }
  }

  void _status(String message) {
    if (ref.mounted && state.hasValue) {
      state = AsyncData(_current.copyWith(statusMessage: message));
    }
  }

  /// Asks for an insight and waits for it. The days are `yyyy-MM-dd`, only for
  /// a custom period.
  Future<InsightRequestResult> request({
    required String period,
    String? startDate,
    String? endDate,
  }) async {
    if (!state.hasValue || _current.requesting) {
      return const InsightNotCreated();
    }
    state = AsyncData(
      _current.copyWith(
        requesting: true,
        statusMessage: 'Menyiapkan insight...',
      ),
    );

    String? message;
    InsightRequestResult result = const InsightNotCreated();
    try {
      final accepted = await _insights.request(
        period: period,
        startDate: startDate,
        endDate: endDate,
      );
      if (!ref.mounted) return const InsightNotCreated();
      _status('Insight sedang diproses...');
      final job = await finishInsightJob(
        _insights,
        accepted.jobId,
        stop: () => !ref.mounted,
      );
      if (!ref.mounted) return const InsightNotCreated();
      if (job == null) {
        message = 'Insight masih diproses. Muat ulang sebentar lagi.';
      } else if (job.status == 'completed') {
        await reload();
        if (!ref.mounted) return const InsightNotCreated();
        if (job.outcome == 'insight_created' && job.insightId != null) {
          result = InsightCreated(job.insightId!);
        } else {
          message = insightOutcomeMessage(job);
        }
      } else {
        message = insightOutcomeMessage(job);
      }
    } on ApiException catch (error) {
      message = error.userMessage;
      if (error.isConsentRequired) result = const InsightNeedsConsent();
    } catch (_) {
      message = 'Tidak bisa membuat insight.';
    }
    if (ref.mounted && state.hasValue) {
      state = AsyncData(
        message == null
            ? _current.copyWith(requesting: false, clearStatus: true)
            : _current.copyWith(requesting: false, statusMessage: message),
      );
    }
    return result;
  }

  /// The screen says so after the person agreed to the terms.
  void saved() => _status('Tersimpan. Minta insight lagi.');
}
