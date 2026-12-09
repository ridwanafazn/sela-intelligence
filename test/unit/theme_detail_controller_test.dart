import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/features/insights/insight_models.dart';
import 'package:sela/features/insights/insight_repository.dart';
import 'package:sela/features/journal/journal_models.dart';
import 'package:sela/features/journal/journal_repository.dart';
import 'package:sela/features/journal/journal_revision.dart';
import 'package:sela/features/journal/offline_journal_repository.dart';
import 'package:sela/features/themes/theme_detail_controller.dart';
import 'package:sela/features/themes/theme_models.dart';
import 'package:sela/features/themes/theme_repository.dart';

import '../helpers/fake_journal_repository.dart';

ThemeDetail _theme(String id, {String name = 'Kerja', int entries = 2}) =>
    ThemeDetail(
      id: id,
      name: name,
      entries: [
        for (var i = 0; i < entries; i++)
          ThemeEntry(
            journalId: 'j$i',
            date: DateTime.now().subtract(Duration(days: 3 + i)),
            title: 'Tulisan $i',
            excerpt: '...',
            themes: const [],
          ),
      ],
    );

class _Themes implements ThemeRepository {
  final reads = <String>[];
  final calls = <String>[];
  Object? getError;
  Object? actionError;
  var themeName = 'Kerja';

  @override
  Future<ThemeDetail> get(String id) async {
    reads.add(id);
    final error = getError;
    if (error is ApiException) throw error;
    return _theme(id, name: themeName);
  }

  @override
  Future<ThemeOverview> overview({DateTime? from, DateTime? to}) async {
    final error = actionError;
    if (error is ApiException) throw error;
    return ThemeOverview(
      journalCount: 5,
      themes: [
        ThemeSummary(
          id: 't1',
          name: 'Kerja',
          entryCount: 2,
          lastDate: DateTime.now(),
          entries: const [],
        ),
        ThemeSummary(
          id: 't2',
          name: 'Tidur',
          entryCount: 1,
          lastDate: DateTime.now(),
          entries: const [],
        ),
      ],
    );
  }

  @override
  Future<void> rename(String id, String name) async {
    final error = actionError;
    if (error is ApiException) throw error;
    calls.add('rename $id $name');
    themeName = name;
  }

  @override
  Future<void> merge(String id, String intoId) async {
    final error = actionError;
    if (error is ApiException) throw error;
    calls.add('merge $id $intoId');
  }

  @override
  Future<void> delete(String id) async {
    final error = actionError;
    if (error is ApiException) throw error;
    calls.add('delete $id');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Journals implements JournalRepository {
  @override
  Future<JournalPage> list({
    String? cursor,
    int limit = 20,
    String? query,
    String? status,
    String? from,
    String? to,
  }) async => JournalPage(
    items: [fakeJournal(id: 'x')],
    nextCursor: null,
    hasMore: false,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Insights implements InsightRepository {
  InsightJob job_ = const InsightJob(
    jobId: 'job-1',
    status: 'completed',
    outcome: 'insight_created',
    insightId: 'new-1',
    message: null,
    retryAfterSeconds: 1,
  );
  Object? requestError;
  String? focus;
  String? startDate;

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
    this.focus = focus;
    this.startDate = startDate;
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

({ProviderContainer container, _Themes themes, _Insights insights}) _setup({
  Object? getError,
}) {
  final themes = _Themes()..getError = getError;
  final insights = _Insights();
  final container = ProviderContainer(
    overrides: [
      themeRepositoryProvider.overrideWithValue(themes),
      journalRepositoryProvider.overrideWithValue(_Journals()),
      insightRepositoryProvider.overrideWithValue(insights),
    ],
  );
  addTearDown(container.dispose);
  // autoDispose: something has to listen, as the screen does.
  container.listen(themeDetailProvider('t1'), (_, _) {});
  return (container: container, themes: themes, insights: insights);
}

const _offline = ApiException(code: 'CONNECTION_ERROR', message: 'offline');

Future<ThemeDetailState> _loaded(ProviderContainer container) async {
  await container.read(themeDetailProvider('t1').future);
  // The days with writing come in on their own, a moment later.
  await Future<void>.delayed(Duration.zero);
  return container.read(themeDetailProvider('t1')).requireValue;
}

void main() {
  test('reads the theme, then the days with writing', () async {
    final s = _setup();

    final state = await _loaded(s.container);

    expect(state.theme?.id, 't1');
    expect(state.writtenDays, hasLength(1));
    expect(state.error, isNull);
  });

  test('a failed read is a message, and a reload recovers', () async {
    final s = _setup(getError: _offline);
    final state = await s.container.read(themeDetailProvider('t1').future);
    expect(state.error, contains('Tidak bisa terhubung'));
    expect(state.theme, isNull);

    s.themes.getError = null;
    await s.container.read(themeDetailProvider('t1').notifier).reload();

    final now = s.container.read(themeDetailProvider('t1')).requireValue;
    expect(now.theme?.id, 't1');
    expect(now.error, isNull);
  });

  test('a reload keeps what is on screen if it fails', () async {
    final s = _setup();
    await _loaded(s.container);
    s.themes.getError = _offline;

    await s.container.read(themeDetailProvider('t1').notifier).reload();

    final now = s.container.read(themeDetailProvider('t1')).requireValue;
    expect(now.theme?.id, 't1');
    expect(now.error, contains('Tidak bisa terhubung'));
  });

  test('renaming tells the lists and reads the theme again', () async {
    final s = _setup();
    await _loaded(s.container);
    final before = s.container.read(journalRevisionProvider);

    final error = await s.container
        .read(themeDetailProvider('t1').notifier)
        .rename('Pekerjaan');

    expect(error, isNull);
    expect(s.themes.calls, ['rename t1 Pekerjaan']);
    expect(s.container.read(journalRevisionProvider), before + 1);
    expect(
      s.container.read(themeDetailProvider('t1')).requireValue.theme?.name,
      'Pekerjaan',
    );
  });

  test('a name already taken points to merging', () async {
    final s = _setup();
    await _loaded(s.container);
    s.themes.actionError = const ApiException(
      code: 'CONFLICT',
      message: 'exists',
      statusCode: 409,
    );

    final error = await s.container
        .read(themeDetailProvider('t1').notifier)
        .rename('Tidur');

    expect(error, contains('Gabungkan'));
  });

  test('merge targets leave this theme out', () async {
    final s = _setup();
    await _loaded(s.container);

    final targets = await s.container
        .read(themeDetailProvider('t1').notifier)
        .mergeTargets();

    expect(targets.error, isNull);
    expect(targets.others.map((t) => t.id), ['t2']);
  });

  test('merging and deleting tell the lists, and report refusals', () async {
    final s = _setup();
    await _loaded(s.container);
    final controller = s.container.read(themeDetailProvider('t1').notifier);
    final before = s.container.read(journalRevisionProvider);

    expect(await controller.merge('t2'), isNull);
    expect(await controller.delete(), isNull);
    expect(s.themes.calls, ['merge t1 t2', 'delete t1']);
    expect(s.container.read(journalRevisionProvider), before + 2);

    s.themes.actionError = _offline;
    expect(await controller.merge('t2'), contains('Tidak bisa terhubung'));
    expect(await controller.delete(), contains('Tidak bisa terhubung'));
  });

  group('asking why it keeps coming back', () {
    test('asks about this theme and returns the new insight', () async {
      final s = _setup();
      await _loaded(s.container);

      final result = await s.container
          .read(themeDetailProvider('t1').notifier)
          .ask();

      expect(result, isA<ThemeAskCreated>());
      expect((result as ThemeAskCreated).insightId, 'new-1');
      expect(s.insights.focus, contains('"Kerja"'));
      expect(
        s.container.read(themeDetailProvider('t1')).requireValue.asking,
        isFalse,
      );
    });

    test('explains why a finished job made nothing', () async {
      final s = _setup();
      s.insights.job_ = const InsightJob(
        jobId: 'job-1',
        status: 'completed',
        outcome: 'insufficient_evidence',
        insightId: null,
        message: null,
        retryAfterSeconds: 1,
      );
      await _loaded(s.container);

      final result = await s.container
          .read(themeDetailProvider('t1').notifier)
          .ask();

      expect(result, isA<ThemeAskMessage>());
      expect((result as ThemeAskMessage).message, contains('cukup konteks'));
    });

    test('a refused request says why', () async {
      final s = _setup();
      s.insights.requestError = _offline;
      await _loaded(s.container);

      final result = await s.container
          .read(themeDetailProvider('t1').notifier)
          .ask();

      expect(
        (result as ThemeAskMessage).message,
        contains('Tidak bisa terhubung'),
      );
    });
  });

  test('two themes keep their own state', () async {
    final s = _setup();
    s.container.listen(themeDetailProvider('t2'), (_, _) {});

    final a = await s.container.read(themeDetailProvider('t1').future);
    final b = await s.container.read(themeDetailProvider('t2').future);

    expect(a.theme?.id, 't1');
    expect(b.theme?.id, 't2');
  });
}
