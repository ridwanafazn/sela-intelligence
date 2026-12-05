import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sela/app/app.dart';
import 'package:sela/app/theme/app_theme.dart';
import 'package:sela/core/auth/token_store.dart';
import 'package:sela/core/providers.dart';
import 'package:sela/features/journal/journal_editor_screen.dart';
import 'package:sela/features/journal/offline_journal_repository.dart';
import 'package:sela/features/themes/theme_repository.dart';

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_journal_repository.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('unauthenticated boot lands on the welcome screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(MemoryTokenStore()),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ],
        child: const SelaApp(),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('SELA'), findsOneWidget);
    expect(find.text('Mulai menulis'), findsOneWidget);
  });

  testWidgets('editor autosaves a draft after two seconds', (tester) async {
    final repository = FakeJournalRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          journalRepositoryProvider.overrideWithValue(repository),
          themeSupportProvider.overrideWith((ref) async => false),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const JournalEditorScreen(),
        ),
      ),
    );

    await tester.enterText(
      find.byType(TextField).last,
      'Hari ini saya menulis untuk menguji autosave.',
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(repository.createCalls, 1);
    expect(repository.lastStatus, 'draft');
    expect(find.textContaining('tersimpan'), findsOneWidget);
  });

  testWidgets('a template opens its line but is not saved on its own', (
    tester,
  ) async {
    final repository = FakeJournalRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          journalRepositoryProvider.overrideWithValue(repository),
          themeSupportProvider.overrideWith((ref) async => false),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const JournalEditorScreen(templateId: 'menguras'),
        ),
      ),
    );

    final field = tester.widget<TextField>(find.byType(TextField).last);
    expect(field.controller!.text, 'Yang menguras: ');

    await tester.tap(find.text('Terbitkan'));
    await tester.pump();
    expect(repository.createCalls, 0);

    await tester.tap(find.text('Butuh pemantik?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yang ngebantu'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    expect(field.controller!.text, 'Yang menguras:\nYang ngebantu: ');
    expect(repository.createCalls, 0);

    await tester.enterText(find.byType(TextField).last, 'Yang menguras: rapat');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(repository.createCalls, 1);
  });
}
