import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sela/app/theme/app_theme.dart';
import 'package:sela/core/auth/auth_models.dart';
import 'package:sela/core/auth/token_store.dart';
import 'package:sela/core/providers.dart';
import 'package:sela/demo/demo_data.dart';
import 'package:sela/features/insights/insight_repository.dart';
import 'package:sela/features/timeline/timeline_repository.dart';
import 'package:sela/features/timeline/timeline_screen.dart';

MemoryTokenStore signedIn() {
  final store = MemoryTokenStore();
  unawaited(
    store.write(
      TokenPair(accessToken: 'a', refreshToken: 'r', expiresAt: DateTime(2030)),
    ),
  );
  return store;
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  Future<DemoTimelineRepository> pump(
    WidgetTester tester, {
    bool empty = false,
  }) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = DemoTimelineRepository(empty: empty);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(signedIn()),
          authRepositoryProvider.overrideWithValue(DemoAuthRepository()),
          insightRepositoryProvider.overrideWithValue(DemoInsightRepository()),
          timelineRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const TimelineScreen()),
      ),
    );
    await tester.pumpAndSettle();
    // Signed in, so the screen loads what is stored.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TimelineScreen)),
    );
    await tester.runAsync(
      () => container.read(authControllerProvider.notifier).initialize(),
    );
    await tester.pumpAndSettle();
    return repository;
  }

  testWidgets('SELA fills the line without asking for approval', (
    tester,
  ) async {
    final repository = await pump(tester);
    expect(find.text('Mulai kerja lepas desain'), findsOneWidget);
    expect(find.text('diisi SELA · ketuk untuk membuka'), findsOneWidget);
    expect(find.text('Tambahkan'), findsNothing);
    expect((await repository.list()).length, 5);
  });

  testWidgets('this week\'s insight sits above the line', (tester) async {
    await pump(tester);
    expect(find.text('Pekan ini'), findsOneWidget);
  });

  testWidgets('the line opens with what can be found out at a glance', (
    tester,
  ) async {
    await pump(tester);

    // Counted from the moments, with no text from a model.
    expect(find.text('2025'), findsWidgets);
    expect(find.textContaining('tahun terpadat'), findsOneWidget);
    expect(find.textContaining('belum ada cerita'), findsOneWidget);
    expect(find.text('Kuliah'), findsOneWidget);
    // A moment is a short chip; the sheet holds the rest.
    expect(find.text('Lulus kuliah'), findsOneWidget);
  });

  testWidgets('a moment filled from writing opens that writing', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('Mulai kerja lepas desain'));
    await tester.pumpAndSettle();
    expect(find.text('Buka tulisannya'), findsOneWidget);
    expect(find.text('Diisi SELA dari jurnal'), findsOneWidget);
    // One the person wrote has no writing to open.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lulus kuliah'));
    await tester.pumpAndSettle();
    expect(find.text('Buka tulisannya'), findsNothing);
    expect(find.text('Ubah atau hapus'), findsOneWidget);
  });

  testWidgets('a moment can be added, changed and removed', (tester) async {
    final repository = await pump(tester, empty: true);

    await tester.tap(find.text('Tambah momen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Tulis momennya.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Apa yang terjadi'),
      'Lulus',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Tahun'), '2025');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Lulus'), findsOneWidget);

    await tester.tap(find.text('Lulus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ubah atau hapus'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Apa yang terjadi'),
      'Wisuda',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect((await repository.list()).single.title, 'Wisuda');

    await tester.tap(find.text('Wisuda'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ubah atau hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(await repository.list(), isEmpty);
    expect(find.text('Garis hidupmu masih kosong.'), findsOneWidget);
  });
}
