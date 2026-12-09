import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sela/app/app.dart';
import 'package:sela/core/auth/auth_controller.dart';
import 'package:sela/core/auth/auth_models.dart';
import 'package:sela/core/auth/token_store.dart';
import 'package:sela/core/device/device_store.dart';
import 'package:sela/core/offline/local_journal_store.dart';
import 'package:sela/core/offline/local_journal_store_memory.dart';
import 'package:sela/core/offline/local_store_provider.dart';
import 'package:sela/core/providers.dart';
import 'package:sela/features/journal/journal_repository.dart';
import 'package:sela/features/journal/offline_journal_repository.dart';

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_journal_repository.dart';

Future<void> _writeOffline(
  MemoryJournalStore store,
  String id,
  String title,
) async {
  await store.upsert(
    LocalJournalRecord(
      localId: id,
      remoteId: null,
      title: title,
      content: 'belum terkirim',
      entryDate: '2026-12-09',
      status: 'active',
      version: 0,
      createdAt: DateTime.utc(2026, 12, 9),
      updatedAt: DateTime.utc(2026, 12, 9),
      deleted: false,
      pendingSync: true,
      conflict: false,
    ),
  );
  await store.enqueue(
    OutboxRecord(
      localId: id,
      operation: OutboxOperation.create,
      remoteId: null,
      baseVersion: 0,
      title: title,
      content: 'belum terkirim',
      entryDate: '2026-12-09',
      status: 'active',
      idempotencyKey: 'key-$id',
      createdAt: DateTime.utc(2026, 12, 9),
      attempts: 0,
      lastError: null,
    ),
  );
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets(
    'an entry written offline survives an expired session and is sent after '
    'signing in again',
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

      final auth = FakeAuthRepository();
      final journals = FakeJournalRepository();
      final tokens = MemoryTokenStore();
      await tokens.write(
        TokenPair(
          accessToken: 'a',
          refreshToken: 'r',
          expiresAt: DateTime.utc(2030),
        ),
      );
      final store = MemoryJournalStore();
      await _writeOffline(store, 'offline-1', 'ditulis tanpa internet');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStoreProvider.overrideWithValue(tokens),
            deviceStoreProvider.overrideWithValue(MemoryDeviceStore()),
            authRepositoryProvider.overrideWithValue(auth),
            journalRepositoryProvider.overrideWithValue(journals),
            remoteJournalRepositoryProvider.overrideWithValue(journals),
            localJournalStoreProvider.overrideWithValue(store),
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
      final controller = container.read(authControllerProvider.notifier);

      // Stop the sync that ran at start so the next one is the one under test.
      journals.createCalls = 0;
      await _writeOffline(store, 'offline-2', 'masih ditulis');

      await controller.expireSession();
      await tester.pumpAndSettle();

      expect(
        container.read(authControllerProvider).status,
        AuthStatus.unauthenticated,
      );
      expect(find.textContaining('aman di HP ini'), findsWidgets);
      expect((await store.outbox()).isNotEmpty, isTrue);

      await controller.login(email: 'ridwan@example.com', password: 'password');
      await tester.pumpAndSettle();

      expect(journals.createCalls, greaterThan(0));
      expect(await store.outbox(), isEmpty);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
