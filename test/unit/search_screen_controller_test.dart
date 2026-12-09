import 'dart:async';

import 'package:flutter/material.dart' show DateTimeRange;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/features/journal/journal_models.dart';
import 'package:sela/features/journal/journal_repository.dart';
import 'package:sela/features/journal/journal_revision.dart';
import 'package:sela/features/journal/offline_journal_repository.dart';
import 'package:sela/features/search/search_models.dart';
import 'package:sela/features/search/search_repository.dart';
import 'package:sela/features/search/search_screen_controller.dart';
import 'package:sela/features/themes/theme_models.dart';
import 'package:sela/features/themes/theme_repository.dart';

import '../helpers/fake_journal_repository.dart';

JournalPage _page(List<String> ids, {String? next}) => JournalPage(
  items: [for (final id in ids) fakeJournal(id: id, title: 'Tulisan $id')],
  nextCursor: next,
  hasMore: next != null,
);

class _Call {
  _Call(this.query, this.status, this.from, this.to, this.cursor);
  final String? query;
  final String? status;
  final String? from;
  final String? to;
  final String? cursor;
  final result = Completer<JournalPage>();
}

/// Each `list` call waits for the test to answer it, so a test decides which
/// request comes back first.
class _Journals implements JournalRepository {
  final calls = <_Call>[];

  @override
  Future<JournalPage> list({
    String? cursor,
    int limit = 20,
    String? query,
    String? status,
    String? from,
    String? to,
  }) {
    final call = _Call(query, status, from, to, cursor);
    calls.add(call);
    return call.result.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Search implements SearchRepository {
  final calls = <({String query, List<String> types})>[];
  Object? error;

  @override
  Future<SearchResponse> search({
    required String query,
    List<String> types = const [],
    int limit = 10,
  }) async {
    calls.add((query: query, types: types));
    final failure = error;
    if (failure is ApiException) throw failure;
    return SearchResponse(
      query: query,
      results: [
        SearchResult.fromJson({
          'type': 'memory',
          'id': 'm1',
          'title': 'Memory $query',
        }),
      ],
      counts: const {},
      limit: limit,
    );
  }
}

class _Themes implements ThemeRepository {
  int calls = 0;

  @override
  Future<ThemeOverview> overview({DateTime? from, DateTime? to}) async {
    calls++;
    return const ThemeOverview(journalCount: 1, themes: []);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

({
  ProviderContainer container,
  _Journals journals,
  _Search search,
  _Themes themes,
})
_setup() {
  final journals = _Journals();
  final search = _Search();
  final themes = _Themes();
  final container = ProviderContainer(
    overrides: [
      journalRepositoryProvider.overrideWithValue(journals),
      searchRepositoryProvider.overrideWithValue(search),
      themeRepositoryProvider.overrideWithValue(themes),
    ],
  );
  addTearDown(container.dispose);
  // autoDispose: something has to listen, as the screen does.
  container.listen(searchProvider, (_, _) {});
  return (
    container: container,
    journals: journals,
    search: search,
    themes: themes,
  );
}

SearchState _now(ProviderContainer container) => container.read(searchProvider);

Future<void> _tick() => Future<void>.delayed(Duration.zero);

void main() {
  test('starts loading, then shows the first page and the themes', () async {
    final s = _setup();
    expect(_now(s.container).loading, isTrue);
    await _tick();

    expect(s.journals.calls, hasLength(1));
    s.journals.calls.first.result.complete(_page(['a', 'b'], next: 'c1'));
    await _tick();

    final state = _now(s.container);
    expect(state.entries.map((e) => e.id), ['a', 'b']);
    expect(state.hasMore, isTrue);
    expect(state.loading, isFalse);
    expect(state.overview, isNotNull);
    expect(s.themes.calls, 1);
  });

  test('words under two letters search entries only', () async {
    final s = _setup();
    await _tick();
    s.journals.calls.first.result.complete(_page([]));
    await _tick();

    unawaited(s.container.read(searchProvider.notifier).search(query: ' a '));
    await _tick();
    s.journals.calls.last.result.complete(_page(['x']));
    await _tick();

    expect(s.journals.calls.last.query, 'a');
    expect(s.search.calls, isEmpty);
    expect(_now(s.container).others, isEmpty);
  });

  test('longer words also search memories, insights and analyses', () async {
    final s = _setup();
    await _tick();
    s.journals.calls.first.result.complete(_page([]));
    await _tick();

    unawaited(
      s.container.read(searchProvider.notifier).search(query: 'tenang'),
    );
    await _tick();
    s.journals.calls.last.result.complete(_page(['x']));
    await _tick();

    expect(s.search.calls.single.query, 'tenang');
    expect(_now(s.container).others.single.id, 'm1');
  });

  test('a filter searches again with the words kept', () async {
    final s = _setup();
    await _tick();
    s.journals.calls.first.result.complete(_page([]));
    await _tick();
    final controller = s.container.read(searchProvider.notifier);
    unawaited(controller.search(query: 'tenang'));
    await _tick();
    s.journals.calls.last.result.complete(_page([]));
    await _tick();

    unawaited(controller.setStatus('draft'));
    await _tick();
    expect(s.journals.calls.last.status, 'draft');
    expect(s.journals.calls.last.query, 'tenang');
    s.journals.calls.last.result.complete(_page([]));
    await _tick();

    unawaited(
      controller.setRange(
        DateTimeRange(
          start: DateTime(2026, 11, 1),
          end: DateTime(2026, 11, 30),
        ),
      ),
    );
    await _tick();
    expect(s.journals.calls.last.from, '2026-11-01');
    expect(s.journals.calls.last.to, '2026-11-30');
    s.journals.calls.last.result.complete(_page([]));
    await _tick();

    unawaited(controller.setRange(null));
    await _tick();
    expect(s.journals.calls.last.from, isNull);
    s.journals.calls.last.result.complete(_page([]));
    await _tick();
    expect(_now(s.container).range, isNull);
  });

  test('an older answer never overwrites a newer one', () async {
    final s = _setup();
    await _tick();
    s.journals.calls.first.result.complete(_page([]));
    await _tick();
    final controller = s.container.read(searchProvider.notifier);

    unawaited(controller.search(query: 'lama'));
    await _tick();
    final slow = s.journals.calls.last;
    unawaited(controller.search(query: 'baru'));
    await _tick();
    final fast = s.journals.calls.last;

    fast.result.complete(_page(['baru']));
    await _tick();
    slow.result.complete(_page(['lama']));
    await _tick();

    expect(_now(s.container).entries.map((e) => e.id), ['baru']);
    expect(_now(s.container).loading, isFalse);
  });

  test('a failed search shows a message and a retry recovers', () async {
    final s = _setup();
    await _tick();
    s.journals.calls.first.result.completeError(
      const ApiException(code: 'CONNECTION_ERROR', message: 'offline'),
    );
    await _tick();

    expect(_now(s.container).error, contains('Tidak bisa terhubung'));
    expect(_now(s.container).loading, isFalse);

    unawaited(s.container.read(searchProvider.notifier).search());
    await _tick();
    expect(_now(s.container).error, isNull);
    s.journals.calls.last.result.complete(_page(['a']));
    await _tick();
    expect(_now(s.container).entries.single.id, 'a');
  });

  test('a failed wider search keeps the entries and says why', () async {
    final s = _setup();
    s.search.error = const ApiException(code: 'X', message: 'bad');
    await _tick();
    s.journals.calls.first.result.complete(_page([]));
    await _tick();

    unawaited(
      s.container.read(searchProvider.notifier).search(query: 'tenang'),
    );
    await _tick();
    s.journals.calls.last.result.complete(_page(['a']));
    await _tick();

    expect(_now(s.container).entries.single.id, 'a');
    expect(_now(s.container).othersError, isNotNull);
    expect(_now(s.container).others, isEmpty);
  });

  test('load more adds the next page after the first', () async {
    final s = _setup();
    await _tick();
    s.journals.calls.first.result.complete(_page(['a'], next: 'c1'));
    await _tick();

    final more = s.container.read(searchProvider.notifier).loadMore();
    await _tick();
    expect(s.journals.calls.last.cursor, 'c1');
    s.journals.calls.last.result.complete(_page(['b']));
    expect(await more, isNull);

    expect(_now(s.container).entries.map((e) => e.id), ['a', 'b']);
    expect(_now(s.container).hasMore, isFalse);
  });

  test('a changed journal searches and reads the themes again', () async {
    final s = _setup();
    await _tick();
    s.journals.calls.first.result.complete(_page(['a']));
    await _tick();
    expect(s.themes.calls, 1);

    s.container.read(journalRevisionProvider.notifier).bump();
    await _tick();

    expect(s.journals.calls, hasLength(2));
    expect(s.themes.calls, 2);
  });

  test('a new sign-in starts from a fresh search', () async {
    final first = _setup();
    await _tick();
    first.journals.calls.first.result.complete(_page(['from-a']));
    await _tick();
    expect(_now(first.container).entries.single.id, 'from-a');

    final second = _setup();
    await _tick();
    second.journals.calls.first.result.complete(_page(['from-b']));
    await _tick();

    expect(_now(second.container).entries.single.id, 'from-b');
    expect(_now(second.container).query, isEmpty);
  });
}
