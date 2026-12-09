import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sela/app/theme/app_theme.dart';
import 'package:sela/features/journal/journal_models.dart';
import 'package:sela/features/journal/journal_repository.dart';
import 'package:sela/features/journal/offline_journal_repository.dart';
import 'package:sela/features/search/search_models.dart';
import 'package:sela/features/search/search_repository.dart';
import 'package:sela/features/search/search_screen.dart';
import 'package:sela/features/themes/theme_models.dart';
import 'package:sela/features/themes/theme_repository.dart';

import '../helpers/fake_journal_repository.dart';

class _Journals implements JournalRepository {
  final queries = <String?>[];
  final statuses = <String?>[];

  @override
  Future<JournalPage> list({
    String? cursor,
    int limit = 20,
    String? query,
    String? status,
    String? from,
    String? to,
  }) async {
    queries.add(query);
    statuses.add(status);
    final found = query == null || query.isEmpty
        ? <JournalEntry>[]
        : [fakeJournal(id: 'j1', title: 'Pagi yang tenang')];
    return JournalPage(items: found, nextCursor: null, hasMore: false);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Search implements SearchRepository {
  @override
  Future<SearchResponse> search({
    required String query,
    List<String> types = const [],
    int limit = 10,
  }) async => SearchResponse(
    query: query,
    results: [
      SearchResult.fromJson({
        'type': 'memory',
        'id': 'm1',
        'title': 'Memory tentang tenang',
      }),
    ],
    counts: const {},
    limit: limit,
  );
}

class _Themes implements ThemeRepository {
  @override
  Future<ThemeOverview> overview({DateTime? from, DateTime? to}) async =>
      const ThemeOverview(journalCount: 0, themes: []);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('typing searches after a pause and shows entries and others', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final journals = _Journals();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          journalRepositoryProvider.overrideWithValue(journals),
          searchRepositoryProvider.overrideWithValue(_Search()),
          themeRepositoryProvider.overrideWithValue(_Themes()),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const SearchScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada yang cocok'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'tenang');
    await tester.pump(const Duration(milliseconds: 100));
    // Nothing yet: the screen waits for a pause in typing.
    expect(journals.queries, ['']);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(journals.queries.last, 'tenang');
    expect(find.text('Pagi yang tenang'), findsOneWidget);
    expect(find.text('Memory tentang tenang'), findsOneWidget);
    expect(find.text('1 tulisan'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Draf'));
    await tester.pumpAndSettle();
    expect(journals.queries.last, 'tenang');
    expect(journals.statuses.last, 'draft');
  });
}
