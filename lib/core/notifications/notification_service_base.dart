abstract class NotificationService {
  Future<void> initialize();

  Future<bool> requestPermission();

  Future<void> scheduleInsightReminder({
    required DateTime at,
    required String cadence,
  });

  Future<void> cancelInsightReminder();
}
