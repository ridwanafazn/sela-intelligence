import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/core/api/api_exception.dart';
import 'package:sela/core/notifications/notification_service.dart';
import 'package:sela/core/notifications/notification_service_stub.dart';
import 'package:sela/features/insights/insight_models.dart';
import 'package:sela/features/insights/insight_repository.dart';
import 'package:sela/features/insights/insight_schedule_controller.dart';

InsightSchedule _schedule({
  bool enabled = false,
  String? cadence,
  DateTime? next,
}) => InsightSchedule(
  enabled: enabled,
  cadence: cadence,
  timezone: 'Asia/Jakarta',
  nextRunAt: next,
  lastRunAt: null,
  budgetBlocked: false,
  updatedAt: null,
);

class _Repo implements InsightRepository {
  InsightSchedule current = _schedule();
  Object? readError;
  Object? saveError;
  final saved = <({bool enabled, String? cadence})>[];
  var reads = 0;

  @override
  Future<InsightSchedule> schedule() async {
    reads++;
    final error = readError;
    if (error is ApiException) throw error;
    return current;
  }

  @override
  Future<InsightSchedule> updateSchedule({
    required bool enabled,
    String? cadence,
  }) async {
    final error = saveError;
    if (error is ApiException) throw error;
    saved.add((enabled: enabled, cadence: cadence));
    return current = _schedule(
      enabled: enabled,
      cadence: cadence,
      next: enabled ? DateTime.utc(2026, 12, 14, 1) : null,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Records what the phone was asked to do with its own reminder.
class _Notifications extends StubNotificationService {
  bool allowed = true;
  final log = <String>[];

  @override
  Future<bool> requestPermission() async {
    log.add('permission');
    return allowed;
  }

  @override
  Future<void> scheduleInsightReminder({
    required DateTime at,
    required String cadence,
  }) async => log.add('schedule $cadence');

  @override
  Future<void> cancelInsightReminder() async => log.add('cancel');
}

ProviderContainer _container(_Repo repo, _Notifications notifications) {
  final container = ProviderContainer(
    overrides: [
      insightRepositoryProvider.overrideWithValue(repo),
      notificationServiceProvider.overrideWithValue(notifications),
    ],
  );
  addTearDown(container.dispose);
  // autoDispose: something has to listen, as the screen does.
  container.listen(insightScheduleProvider, (_, _) {});
  return container;
}

const _offline = ApiException(code: 'CONNECTION_ERROR', message: 'offline');

void main() {
  test(
    'starts from what the server has, without asking for permission',
    () async {
      final repo = _Repo()
        ..current = _schedule(
          enabled: true,
          cadence: 'monthly',
          next: DateTime.utc(2026, 12, 20),
        );
      final notifications = _Notifications();
      final container = _container(repo, notifications);

      final state = await container.read(insightScheduleProvider.future);

      expect(state.enabled, isTrue);
      expect(state.cadence, 'monthly');
      expect(notifications.log, ['schedule monthly']);
    },
  );

  test('a schedule that is off cancels the phone reminder', () async {
    final notifications = _Notifications();
    final container = _container(_Repo(), notifications);

    final state = await container.read(insightScheduleProvider.future);

    expect(state.enabled, isFalse);
    expect(state.cadence, 'weekly');
    expect(notifications.log, ['cancel']);
  });

  test('a failed read is a message, and a retry reads again', () async {
    final repo = _Repo()..readError = _offline;
    final container = _container(repo, _Notifications());

    final first = await container.read(insightScheduleProvider.future);
    expect(first.error, contains('Tidak bisa terhubung'));

    repo.readError = null;
    container.read(insightScheduleProvider.notifier).reload();
    final second = await container.read(insightScheduleProvider.future);

    expect(second.error, isNull);
    expect(repo.reads, 2);
  });

  test('edits stay on the phone until saved', () async {
    final repo = _Repo();
    final container = _container(repo, _Notifications());
    await container.read(insightScheduleProvider.future);
    final controller = container.read(insightScheduleProvider.notifier);

    controller.setEnabled(true);
    controller.setCadence('monthly');

    final state = container.read(insightScheduleProvider).requireValue;
    expect(state.enabled, isTrue);
    expect(state.cadence, 'monthly');
    expect(repo.saved, isEmpty);
  });

  test('saving asks permission and sets the reminder', () async {
    final repo = _Repo();
    final notifications = _Notifications();
    final container = _container(repo, notifications);
    await container.read(insightScheduleProvider.future);
    notifications.log.clear();
    final controller = container.read(insightScheduleProvider.notifier);
    controller
      ..setEnabled(true)
      ..setCadence('monthly');

    final message = await controller.save();

    expect(message, 'Jadwal insight disimpan.');
    expect(repo.saved.single, (enabled: true, cadence: 'monthly'));
    expect(notifications.log, ['permission', 'schedule monthly']);
    expect(
      container.read(insightScheduleProvider).requireValue.saving,
      isFalse,
    );
  });

  test(
    'without permission the reminder is cancelled, the schedule kept',
    () async {
      final repo = _Repo();
      final notifications = _Notifications()..allowed = false;
      final container = _container(repo, notifications);
      await container.read(insightScheduleProvider.future);
      notifications.log.clear();
      final controller = container.read(insightScheduleProvider.notifier)
        ..setEnabled(true);

      await controller.save();

      expect(repo.saved, hasLength(1));
      expect(notifications.log, ['permission', 'cancel']);
    },
  );

  test('turning it off says so and sends no cadence', () async {
    final repo = _Repo()
      ..current = _schedule(
        enabled: true,
        cadence: 'weekly',
        next: DateTime.utc(2026, 12, 14),
      );
    final container = _container(repo, _Notifications());
    await container.read(insightScheduleProvider.future);
    final controller = container.read(insightScheduleProvider.notifier)
      ..setEnabled(false);

    final message = await controller.save();

    expect(message, 'Jadwal insight dimatikan.');
    expect(repo.saved.single, (enabled: false, cadence: null));
  });

  test('a refused save says why and keeps the edits', () async {
    final repo = _Repo()..saveError = _offline;
    final container = _container(repo, _Notifications());
    await container.read(insightScheduleProvider.future);
    final controller = container.read(insightScheduleProvider.notifier)
      ..setEnabled(true);

    final message = await controller.save();

    expect(message, contains('Tidak bisa terhubung'));
    final state = container.read(insightScheduleProvider).requireValue;
    expect(state.enabled, isTrue);
    expect(state.saving, isFalse);
  });
}
