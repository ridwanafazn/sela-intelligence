abstract class NotificationService {
  Future<void> initialize();

  Future<bool> requestPermission();

  Future<void> scheduleInsightReminder({
    required DateTime at,
    required String cadence,
  });

  Future<void> cancelInsightReminder();

  /// A writing nudge at the same time every day.
  Future<void> scheduleDailyReminder({required int hour, required int minute});

  Future<void> cancelDailyReminder();
}
