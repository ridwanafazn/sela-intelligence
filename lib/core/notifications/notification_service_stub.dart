import 'notification_service_base.dart';

class StubNotificationService implements NotificationService {
  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> scheduleInsightReminder({
    required DateTime at,
    required String cadence,
  }) async {}

  @override
  Future<void> cancelInsightReminder() async {}

  @override
  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {}

  @override
  Future<void> cancelDailyReminder() async {}
}

NotificationService createNotificationService() {
  return StubNotificationService();
}
