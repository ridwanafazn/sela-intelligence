import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/features/insights/insight_models.dart';
import 'package:sela/features/insights/insight_repository.dart';
import 'package:sela/features/insights/insights_controller.dart';
import 'package:sela/features/journal/journal_revision.dart';
import 'package:sela/features/themes/theme_models.dart';
import 'package:sela/features/themes/theme_repository.dart';

InsightListItem _item(String id) =>
    InsightListItem.fromJson({'id': id, 'title': 'Insight $id'});

InsightPage _page(List<String> ids, {String? next}) => InsightPage(
  items: [for (final id in ids) _item(id)],
  nextCursor: next,
  hasMore: next != null,
);

/// Answers each `list` call from a queue, so a test decides which one returns
/// first.
class _Insights implements InsightRepository {
  final lists = <Completer<InsightPage>>[];
  final calls = <({String period, String? cursor})>[];
  Object? requestError;
  InsightJob job_ = const InsightJob(
    jobId: 'job-1',
    status: 'completed',
    outcome: 'insight_created',
    insightId: 'new-1',
    message: null,
    retryAfterSeconds: 1,
  );

  @override
  Future<InsightPage> list({
    String period = 'all',
    String? cursor,
    int limit = 20,
  }) {
    calls.add((period: period, cursor: cursor));
    final completer = Completer<InsightPage>();
    lists.add(completer);
    return completer.future;
  }

  @override
  Future<InsightAccepted> request({
    required String period,
    String? startDate,
    String? endDate,
    String? focus,
    String? idempotencyKey,
  }) async {
    final error = requestError;
    if (error is ApiException) throw error;
    return const InsightAccepted(
      jobId: 'job-1',
      status: 'queued',
      retryAfterSeconds: 1,
    );
  }

  @override
  Future<InsightJob> job(String jobId) async => job_;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Themes implements ThemeRepository {
  ThemeOverview overview_ = const ThemeOverview(journalCount: 3, themes: []);
  int overviewCalls = 0;

  @override
  Future<ThemeOverview> overview({DateTime? from, DateTime? to}) async {
    overviewCalls++;
    return overview_;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

ProviderContainer _container(_Insights insights, _Themes themes) {
  final container = ProviderContainer(
    overrides: [
      insightRepositoryProvider.overrideWithValue(insights),
      themeRepositoryProvider.overrideWithValue(themes),
    ],
  );
  addTearDown(container.dispose);
  // autoDispose: something has to listen, as the screen does.
  container.listen(insightsProvider, (_, _) {});
  return container;
}

Future<InsightsState> _loaded(
  ProviderContainer container,
  _Insights insights, [
  InsightPage? first,
]) async {
  final future = container.read(insightsProvider.future);
  await Future<void>.delayed(Duration.zero);
  insights.lists.first.complete(first ?? _page(['a', 'b']));
  await future;
  // The themes come in on their own, a moment later.
  await Future<void>.delayed(Duration.zero);
  return _now(container);
}

InsightsState _now(ProviderContainer container) =>
    container.read(insightsProvider).requireValue;

void main() {
  test('reads page one and the themes together', () async {
    final insights = _Insights();
    final themes = _Themes();
    final container = _container(insights, themes);

    final state = await _loaded(container, insights);

    expect(state.items.map((i) => i.id), ['a', 'b']);
    expect(state.overview, isNotNull);
    expect(state.hasMore, isFalse);
    expect(themes.overviewCalls, 1);
  });

  test('a server without themes leaves that part out', () async {
    final insights = _Insights();
    final themes = _Themes()..overview_ = ThemeOverview.unsupported;
    final container = _container(insights, themes);

    final state = await _loaded(container, insights);

    expect(state.overview, isNull);
  });

  test('a failed first read becomes a message, and a retry recovers', () async {
    final insights = _Insights();
    final container = _container(insights, _Themes());
    final future = container.read(insightsProvider.future);
    await Future<void>.delayed(Duration.zero);
    insights.lists.first.completeError(
      const ApiException(code: 'CONNECTION_ERROR', message: 'offline'),
    );

    final state = await future;
    expect(state.items, isEmpty);
    expect(state.error, contains('Tidak bisa terhubung'));

    final retry = container.read(insightsProvider.notifier).reload();
    await Future<void>.delayed(Duration.zero);
    expect(_now(container).loading, isTrue);
    insights.lists.last.complete(_page(['x']));
    await retry;

    expect(_now(container).items.map((i) => i.id), ['x']);
    expect(_now(container).error, isNull);
    expect(_now(container).loading, isFalse);
  });

  test('another period reads page one again with that period', () async {
    final insights = _Insights();
    final container = _container(insights, _Themes());
    await _loaded(container, insights);

    final reload = container
        .read(insightsProvider.notifier)
        .reload(period: 'weekly');
    await Future<void>.delayed(Duration.zero);
    insights.lists.last.complete(_page(['w']));
    await reload;

    expect(insights.calls.last.period, 'weekly');
    expect(_now(container).period, 'weekly');
    expect(_now(container).items.map((i) => i.id), ['w']);
  });

  test(
    'a slow answer for the old period never overwrites the new one',
    () async {
      final insights = _Insights();
      final container = _container(insights, _Themes());
      await _loaded(container, insights);
      final controller = container.read(insightsProvider.notifier);

      final slow = controller.reload(period: 'weekly');
      await Future<void>.delayed(Duration.zero);
      final fast = controller.reload(period: 'monthly');
      await Future<void>.delayed(Duration.zero);
      insights.lists.last.complete(_page(['m']));
      await fast;
      insights.lists[insights.lists.length - 2].complete(_page(['w']));
      await slow;

      expect(_now(container).period, 'monthly');
      expect(_now(container).items.map((i) => i.id), ['m']);
    },
  );

  test('load more appends the next page', () async {
    final insights = _Insights();
    final container = _container(insights, _Themes());
    await _loaded(container, insights, _page(['a'], next: 'c1'));

    final more = container.read(insightsProvider.notifier).loadMore();
    await Future<void>.delayed(Duration.zero);
    expect(_now(container).loadingMore, isTrue);
    insights.lists.last.complete(_page(['b']));
    await more;

    expect(insights.calls.last.cursor, 'c1');
    expect(_now(container).items.map((i) => i.id), ['a', 'b']);
    expect(_now(container).hasMore, isFalse);
  });

  group('asking for an insight', () {
    test('opens the new insight and reads the list again', () async {
      final insights = _Insights();
      final container = _container(insights, _Themes());
      await _loaded(container, insights);

      final result = container
          .read(insightsProvider.notifier)
          .request(period: 'weekly');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(_now(container).requesting, isTrue);
      insights.lists.last.complete(_page(['new-1', 'a']));
      final done = await result;

      expect(done, isA<InsightCreated>());
      expect((done as InsightCreated).insightId, 'new-1');
      expect(_now(container).requesting, isFalse);
      expect(_now(container).statusMessage, isNull);
      expect(_now(container).items.first.id, 'new-1');
    });

    test('explains why a finished job made nothing', () async {
      final insights = _Insights()
        ..job_ = const InsightJob(
          jobId: 'job-1',
          status: 'completed',
          outcome: 'insufficient_evidence',
          insightId: null,
          message: null,
          retryAfterSeconds: 1,
        );
      final container = _container(insights, _Themes());
      await _loaded(container, insights);

      final result = container
          .read(insightsProvider.notifier)
          .request(period: 'monthly');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      insights.lists.last.complete(_page(['a']));
      final done = await result;

      expect(done, isA<InsightNotCreated>());
      expect(_now(container).statusMessage, contains('cukup konteks'));
      expect(_now(container).requesting, isFalse);
    });

    test('asks the screen for consent when the server wants it', () async {
      final insights = _Insights()
        ..requestError = const ApiException(
          code: 'CONSENT_REQUIRED',
          message: 'consent',
          statusCode: 403,
        );
      final container = _container(insights, _Themes());
      await _loaded(container, insights);

      final done = await container
          .read(insightsProvider.notifier)
          .request(period: 'weekly');

      expect(done, isA<InsightNeedsConsent>());
      expect(_now(container).statusMessage, contains('Profil > Privasi'));
      expect(_now(container).requesting, isFalse);
    });
  });

  test('a changed journal reads the themes again', () async {
    final insights = _Insights();
    final themes = _Themes();
    final container = _container(insights, themes);
    await _loaded(container, insights);
    expect(themes.overviewCalls, 1);

    container.read(journalRevisionProvider.notifier).bump();
    await Future<void>.delayed(Duration.zero);

    expect(themes.overviewCalls, 2);
  });

  test('a new sign-in starts from a fresh read, never the last one', () async {
    final first = _Insights();
    final themes = _Themes();
    final a = ProviderContainer(
      overrides: [
        insightRepositoryProvider.overrideWithValue(first),
        themeRepositoryProvider.overrideWithValue(themes),
      ],
    );
    final subscription = a.listen(insightsProvider, (_, _) {});
    final loadA = a.read(insightsProvider.future);
    await Future<void>.delayed(Duration.zero);
    first.lists.first.complete(_page(['from-a']));
    await loadA;

    // The screen goes away, as it does when the person signs out.
    subscription.close();
    await Future<void>.delayed(Duration.zero);

    final second = _Insights();
    final b = ProviderContainer(
      overrides: [
        insightRepositoryProvider.overrideWithValue(second),
        themeRepositoryProvider.overrideWithValue(themes),
      ],
    );
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    b.listen(insightsProvider, (_, _) {});
    final loadB = b.read(insightsProvider.future);
    await Future<void>.delayed(Duration.zero);
    second.lists.first.complete(_page(['from-b']));
    final stateB = await loadB;

    expect(stateB.items.map((i) => i.id), ['from-b']);
  });
}
