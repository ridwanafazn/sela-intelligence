import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sela/app/app.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/core/auth/auth_models.dart';
import 'package:sela/core/auth/token_store.dart';
import 'package:sela/core/device/device_store.dart';
import 'package:sela/core/offline/local_journal_store_memory.dart';
import 'package:sela/core/offline/local_store_provider.dart';
import 'package:sela/core/providers.dart';
import 'package:sela/features/journal/journal_models.dart';
import 'package:sela/features/journal/journal_repository.dart';
import 'package:sela/features/journal/offline_journal_repository.dart';
import 'package:sela/features/journal/sync_controller.dart';

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_journal_repository.dart';

/// Refuses sync until the email is verified, like the server.
class _VerifiedOnly extends FakeJournalRepository {
  _VerifiedOnly(this.auth);

  final FakeAuthRepository auth;

  @override
  Future<JournalChangePage> changes({String? cursor, int limit = 100}) async {
    if (!(await auth.me()).user.emailVerified) {
      throw const ApiException(
        code: 'EMAIL_NOT_VERIFIED',
        message: 'Email belum diverifikasi.',
        statusCode: 403,
      );
    }
    return super.changes(cursor: cursor, limit: limit);
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets(
    'the refused first sync is run again once the email is verified',
    (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/connectivity'),
        (_) async => ['wifi'],
      );
      messenger.setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
        (_) async => null,
      );

      final auth = FakeAuthRepository(me: fakeMe(emailVerified: false));
      final journals = _VerifiedOnly(auth);
      final tokens = MemoryTokenStore();
      await tokens.write(
        TokenPair(
          accessToken: 'a',
          refreshToken: 'r',
          expiresAt: DateTime.utc(2030),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStoreProvider.overrideWithValue(tokens),
            deviceStoreProvider.overrideWithValue(MemoryDeviceStore()),
            authRepositoryProvider.overrideWithValue(auth),
            journalRepositoryProvider.overrideWithValue(journals),
            remoteJournalRepositoryProvider.overrideWithValue(journals),
            localJournalStoreProvider.overrideWithValue(MemoryJournalStore()),
          ],
          child: const SelaApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SelaApp)),
      );
      expect(container.read(syncControllerProvider).error, isNotNull);

      await container
          .read(authControllerProvider.notifier)
          .confirmEmailToken('token');
      await tester.pumpAndSettle();

      expect(container.read(syncControllerProvider).error, isNull);
      // Removes the app so its timers end with it.
      await tester.pumpWidget(const SizedBox());
    },
  );
}
