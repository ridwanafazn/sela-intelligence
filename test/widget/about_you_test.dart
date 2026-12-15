import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sela/app/theme/app_theme.dart';
import 'package:sela/core/providers.dart';
import 'package:sela/demo/demo_data.dart';
import 'package:sela/features/profile/account_repository.dart';
import 'package:sela/features/profile/profile_edit_screen.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('about you is optional and saved with the switch', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final auth = DemoAuthRepository();
    final account = DemoAccountRepository();
    final router = GoRouter(
      initialLocation: '/edit',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(),
          routes: [
            GoRoute(path: 'edit', builder: (_, _) => const ProfileEditScreen()),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          accountRepositoryProvider.overrideWithValue(account),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentang kamu'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Kota'), ' Bandung ');
    await tester.tap(find.text('SELA menyesuaikan jawaban'));
    await tester.tap(find.text('Simpan profil'));
    await tester.pumpAndSettle();

    expect((await auth.me()).profile.city, 'Bandung');
    expect((await account.privacy()).profileContextEnabled, isTrue);
  });
}
