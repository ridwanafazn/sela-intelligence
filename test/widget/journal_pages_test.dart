import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sela/app/theme/app_theme.dart';
import 'package:sela/core/device/device_store.dart';
import 'package:sela/core/providers.dart';
import 'package:sela/demo/demo_data.dart';
import 'package:sela/features/journal/journal_list_screen.dart';
import 'package:sela/features/journal/offline_journal_repository.dart';
import 'package:sela/features/journal/widgets_home.dart';
import 'package:sela/features/steps/step_repository.dart';
import 'package:sela/features/themes/theme_repository.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('the entry list shows five at a time', (tester) async {
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final journals = DemoJournalRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(DemoAuthRepository()),
          deviceStoreProvider.overrideWithValue(MemoryDeviceStore()),
          journalRepositoryProvider.overrideWithValue(journals),
          themeRepositoryProvider.overrideWithValue(
            DemoThemeRepository(journals),
          ),
          stepRepositoryProvider.overrideWithValue(DemoStepRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const JournalListScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(EntryCard), findsNWidgets(5));
    expect(find.text('Halaman 1'), findsOneWidget);

    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Halaman 2'), findsOneWidget);
    expect(find.byType(EntryCard), findsWidgets);

    await tester.tap(find.text('Sebelumnya'));
    await tester.pumpAndSettle();
    expect(find.text('Halaman 1'), findsOneWidget);
  });
}
