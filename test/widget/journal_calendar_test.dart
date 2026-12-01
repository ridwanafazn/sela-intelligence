import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sela/features/journal/journal_calendar_screen.dart';
import 'package:sela/features/journal/offline_journal_repository.dart';

import '../helpers/fake_journal_repository.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('calendar shows the month and the selected entry', (
    tester,
  ) async {
    final repository = FakeJournalRepository(entry: fakeJournal());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [journalRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          home: JournalCalendarScreen(initialMonth: DateTime(2026, 11)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kalender'), findsOneWidget);
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('Catatan pagi'), findsOneWidget);
    expect(find.text('1 jurnal pada tanggal ini.'), findsOneWidget);
  });
}
