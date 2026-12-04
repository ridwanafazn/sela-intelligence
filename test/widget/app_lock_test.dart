import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/app/app.dart';
import 'package:sela/app/splash_screen.dart';
import 'package:sela/core/auth/auth_models.dart';
import 'package:sela/core/auth/token_store.dart';
import 'package:sela/core/device/device_store.dart';
import 'package:sela/core/notifications/notification_service.dart';
import 'package:sela/core/providers.dart';
import 'package:sela/features/journal/offline_journal_repository.dart';
import 'package:sela/demo/demo_data.dart';
import 'package:sela/features/security/app_lock.dart';
import 'package:sela/features/security/daily_reminder.dart';
import 'package:sela/features/security/lock_gate.dart';

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_journal_repository.dart';

class _Notifications extends DemoNotificationService {
  _Notifications({this.allowed = true});

  final bool allowed;
  String? scheduled;

  @override
  Future<bool> requestPermission() async => allowed;

  @override
  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async => scheduled = '$hour:$minute';

  @override
  Future<void> cancelDailyReminder() async => scheduled = null;
}

ProviderContainer _container(
  MemoryDeviceStore store, [
  NotificationService? notifications,
]) {
  final container = ProviderContainer(
    overrides: [
      deviceStoreProvider.overrideWithValue(store),
      if (notifications != null)
        notificationServiceProvider.overrideWithValue(notifications),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<AppLockController> _lock(ProviderContainer container) async {
  container.listen(appLockProvider, (_, _) {});
  final controller = container.read(appLockProvider.notifier);
  await Future<void>.delayed(Duration.zero);
  return controller;
}

void main() {
  test('a PIN locks the next start and only the right PIN opens it', () async {
    final store = MemoryDeviceStore();
    await (await _lock(_container(store))).setPin('2580');
    expect(store.values[DeviceStore.lockKey], isNot(contains('2580')));

    final restarted = _container(store);
    final lock = await _lock(restarted);
    expect(restarted.read(appLockProvider).locked, isTrue);
    expect(await lock.unlock('0000'), isFalse);
    expect(await lock.unlock('2580'), isTrue);
    expect(restarted.read(appLockProvider).locked, isFalse);
  });

  test('five wrong PINs start a cooldown that blocks the right one', () async {
    final container = _container(MemoryDeviceStore());
    final lock = await _lock(container);
    await lock.setPin('2580');
    final now = DateTime(2026, 12, 4, 20);
    for (var i = 0; i < 5; i++) {
      await lock.unlock('0000', now: now);
    }
    expect(await lock.unlock('2580', now: now), isFalse);
    final later = now.add(const Duration(seconds: 31));
    expect(await lock.unlock('2580', now: later), isTrue);
  });

  test('a short trip away does not lock, a long one does', () async {
    final container = _container(MemoryDeviceStore());
    final lock = await _lock(container);
    await lock.setPin('2580');
    final now = DateTime(2026, 12, 4, 20);

    lock.leftApp(now: now);
    lock.returned(now: now.add(const Duration(seconds: 5)));
    expect(container.read(appLockProvider).locked, isFalse);

    lock.leftApp(now: now);
    lock.returned(now: now.add(const Duration(minutes: 2)));
    expect(container.read(appLockProvider).locked, isTrue);
  });

  test('the reminder is saved only when notifications are allowed', () async {
    const time = TimeOfDay(hour: 20, minute: 30);
    final denied = MemoryDeviceStore();
    final off = _container(denied, _Notifications(allowed: false));
    await off.read(dailyReminderProvider.future);
    expect(
      await off.read(dailyReminderProvider.notifier).enable(time),
      isFalse,
    );
    expect(denied.values, isEmpty);

    final store = MemoryDeviceStore();
    final notifications = _Notifications();
    final on = _container(store, notifications);
    await on.read(dailyReminderProvider.future);
    await on.read(dailyReminderProvider.notifier).enable(time);
    expect(notifications.scheduled, '20:30');
    expect(store.values[DeviceStore.reminderKey], '20:30');

    await on.read(dailyReminderProvider.notifier).disable();
    expect(notifications.scheduled, isNull);
    expect(store.values, isEmpty);
  });

  testWidgets('a signed-in app opens behind the PIN pad', (tester) async {
    final store = MemoryDeviceStore();
    final setup = _container(store);
    await tester.runAsync(() async => (await _lock(setup)).setPin('2580'));

    final tokens = MemoryTokenStore();
    await tokens.write(
      TokenPair(
        accessToken: 'a',
        refreshToken: 'r',
        expiresAt: DateTime.now().add(const Duration(days: 1)),
      ),
    );
    final splashDone = ValueNotifier(false);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceStoreProvider.overrideWithValue(store),
          tokenStoreProvider.overrideWithValue(tokens),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          journalRepositoryProvider.overrideWithValue(FakeJournalRepository()),
          splashDoneProvider.overrideWithValue(splashDone),
        ],
        child: const SelaApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LockGate), findsOneWidget);
    // Still on the splash: nothing private to cover yet.
    expect(find.text('Masukkan PIN'), findsNothing);

    splashDone.value = true;
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Masukkan PIN'), findsOneWidget);

    for (final digit in ['2', '5', '8', '0']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Masukkan PIN'), findsNothing);
  });
}
