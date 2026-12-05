import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sela/app/theme/app_theme.dart';
import 'package:sela/core/auth/token_store.dart';
import 'package:sela/core/device/device_store.dart';
import 'package:sela/core/offline/local_journal_store_memory.dart';
import 'package:sela/core/offline/local_store_provider.dart';
import 'package:sela/core/providers.dart';
import 'package:sela/demo/demo_data.dart';
import 'package:sela/features/journal/journal_detail_screen.dart';
import 'package:sela/features/journal/journal_list_screen.dart';
import 'package:sela/features/journal/journal_paste_screen.dart';
import 'package:sela/features/journal/journal_repository.dart';
import 'package:sela/features/journal/offline_journal_repository.dart';
import 'package:sela/features/profile/account_repository.dart';
import 'package:sela/features/themes/theme_detail_screen.dart';
import 'package:sela/features/themes/theme_models.dart';
import 'package:sela/features/themes/theme_repository.dart';

import '../helpers/fake_auth_repository.dart';

/// A server from before themes: the list answers "unsupported" and the rest
/// do not exist.
class _OldServerThemes implements ThemeRepository {
  @override
  Future<ThemeOverview> overview({DateTime? from, DateTime? to}) async =>
      ThemeOverview.unsupported;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      Future<List<ThemeRef>>.error(StateError('no themes on this server'));
}

/// A server still reading: no theme until [done].
class _StillReading implements ThemeRepository {
  _StillReading(this.themes);

  final ThemeRepository themes;
  bool done = false;

  @override
  Future<ThemeOverview> overview({DateTime? from, DateTime? to}) async {
    final all = await themes.overview(from: from, to: to);
    return done
        ? all
        : ThemeOverview(journalCount: all.journalCount, themes: const []);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  required DemoJournalRepository journals,
  required ThemeRepository themes,
  DemoAccountRepository? account,
}) async {
  tester.view.physicalSize = const Size(360, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tokenStoreProvider.overrideWithValue(MemoryTokenStore()),
        deviceStoreProvider.overrideWithValue(MemoryDeviceStore()),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        journalRepositoryProvider.overrideWithValue(journals),
        remoteJournalRepositoryProvider.overrideWithValue(journals),
        localJournalStoreProvider.overrideWithValue(
          MemoryJournalStore(available: false),
        ),
        themeRepositoryProvider.overrideWithValue(themes),
        accountRepositoryProvider.overrideWithValue(
          account ?? DemoAccountRepository(),
        ),
      ],
      child: MaterialApp(theme: AppTheme.light, home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  test('"selalu hari" needs the same weekday on three different days', () {
    String line(List<int> days) => themeSummaryLine([
      for (final day in days)
        ThemeEntry(
          journalId: '$day',
          date: DateTime(2026, 12, day),
          title: null,
          excerpt: '',
          themes: const [],
        ),
    ]);

    expect(line([5, 5, 5]), contains('semuanya pada'));
    expect(line([5, 5, 5]), isNot(contains('selalu')));
    expect(line([12, 5, 5]), contains('3 kali sejak'));
    expect(line([19, 12, 5]), contains('selalu hari Sabtu'));
    expect(line([19, 12, 7]), contains('3 kali sejak'));
  });

  testWidgets('home leads with the themes that keep coming back', (
    tester,
  ) async {
    final journals = DemoJournalRepository();
    await _pump(
      tester,
      const JournalListScreen(),
      journals: journals,
      themes: DemoThemeRepository(journals),
    );

    expect(
      find.textContaining('sering kembali', findRichText: true),
      findsWidgets,
    );
    expect(find.text('Revisi klien'), findsWidgets);
    expect(find.text('Betulkan'), findsOneWidget);
    expect(find.text('Izinkan'), findsNothing);
  });

  testWidgets('a server without themes shows the journal and no error', (
    tester,
  ) async {
    final journals = DemoJournalRepository();
    await _pump(
      tester,
      const JournalListScreen(),
      journals: journals,
      themes: _OldServerThemes(),
    );

    expect(find.text('Tulisan terakhir'), findsOneWidget);
    expect(find.text('Betulkan'), findsNothing);
    expect(find.text('Belum ada tema'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('day one asks once, and says nothing returns yet', (
    tester,
  ) async {
    final journals = DemoJournalRepository(dayOne: true);
    final account = DemoAccountRepository(themesAllowed: false);
    await _pump(
      tester,
      const JournalListScreen(),
      journals: journals,
      themes: DemoThemeRepository(journals, empty: true),
      account: account,
    );

    expect(find.text('Belum kelihatan'), findsOneWidget);
    expect(find.text('Tempel tulisan lamamu'), findsOneWidget);
    expect(find.text('Izinkan'), findsOneWidget);

    await tester.tap(find.text('Izinkan'));
    await tester.pumpAndSettle();

    expect((await account.privacy()).themeExtractionEnabled, isTrue);
    expect(find.text('Izinkan'), findsNothing);
  });

  testWidgets('themes read after permission appear without reopening', (
    tester,
  ) async {
    final journals = DemoJournalRepository();
    final themes = _StillReading(DemoThemeRepository(journals));
    await _pump(
      tester,
      const JournalListScreen(),
      journals: journals,
      themes: themes,
      account: DemoAccountRepository(themesAllowed: false),
    );

    await tester.tap(find.text('Izinkan'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada yang kembali'), findsOneWidget);

    themes.done = true;
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada yang kembali'), findsNothing);
    expect(find.text('Revisi klien'), findsWidgets);
  });

  testWidgets('an entry keeps its page when themes are not there', (
    tester,
  ) async {
    final journals = DemoJournalRepository();
    await _pump(
      tester,
      JournalDetailScreen(entryId: demoEntries.first.id),
      journals: journals,
      themes: _OldServerThemes(),
    );

    expect(find.text('Bahas dengan Companion'), findsOneWidget);
    expect(find.text('+ topik'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a topic can be removed from an entry and put back', (
    tester,
  ) async {
    final journals = DemoJournalRepository();
    final themes = DemoThemeRepository(journals);
    final id = demoEntries.first.id;
    final before = await themes.forJournal(id);
    expect(before, isNotEmpty);
    await _pump(
      tester,
      JournalDetailScreen(entryId: id),
      journals: journals,
      themes: themes,
    );

    await tester.tap(find.widgetWithText(InputChip, before.first.name));
    await tester.pumpAndSettle();
    expect(
      (await themes.forJournal(id)).map((t) => t.name),
      isNot(contains(before.first.name)),
    );

    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(
      (await themes.forJournal(id)).map((t) => t.name),
      contains(before.first.name),
    );
  });

  testWidgets('a theme shows its days and the ways to correct it', (
    tester,
  ) async {
    final journals = DemoJournalRepository();
    final themes = DemoThemeRepository(journals);
    final first = (await themes.overview()).themes.first;
    await _pump(
      tester,
      ThemeDetailScreen(themeId: first.id),
      journals: journals,
      themes: themes,
    );

    expect(find.text('Hari kamu menulisnya'), findsOneWidget);
    expect(find.text('Tanya kenapa ini kembali'), findsOneWidget);
    await tester.tap(find.byTooltip('Betulkan tema'));
    await tester.pumpAndSettle();
    expect(find.text('Ganti nama'), findsOneWidget);
    expect(find.text('Gabungkan'), findsOneWidget);
    expect(find.text('Hapus tema'), findsOneWidget);
  });

  testWidgets('old writing is not saved without the date it was written', (
    tester,
  ) async {
    final journals = DemoJournalRepository();
    await _pump(
      tester,
      const JournalPasteScreen(),
      journals: journals,
      themes: DemoThemeRepository(journals),
    );
    final before = (await journals.list(limit: 100)).items.length;

    await tester.enterText(find.byType(TextField), 'Catatan lama contoh.');
    await tester.tap(find.text('Simpan, lalu tempel lagi'));
    await tester.pump();

    expect(
      find.text('Pilih dulu kira-kira kapan kamu menulisnya.'),
      findsOneWidget,
    );
    expect((await journals.list(limit: 100)).items.length, before);
  });
}
