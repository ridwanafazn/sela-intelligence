import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/app/app.dart';
import 'package:sela/app/theme/app_theme.dart';
import 'package:sela/core/auth/token_store.dart';
import 'package:sela/core/providers.dart';
import 'package:sela/features/journal/journal_editor_screen.dart';
import 'package:sela/features/journal/journal_repository.dart';

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_journal_repository.dart';

void main() {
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

    expect(find.text('Ruang tenang untuk memahami diri.'), findsOneWidget);
    expect(find.text('Mulai'), findsOneWidget);
  });

  testWidgets('editor autosaves a draft after two seconds', (tester) async {
    final repository = FakeJournalRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [journalRepositoryProvider.overrideWithValue(repository)],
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
}
