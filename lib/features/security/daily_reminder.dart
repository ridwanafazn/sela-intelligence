import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/device/device_store.dart';
import '../../core/notifications/notification_service.dart';

/// The time of the daily writing reminder, or null when it is off.
class DailyReminderController extends AsyncNotifier<TimeOfDay?> {
  @override
  Future<TimeOfDay?> build() async {
    final raw = await ref
        .read(deviceStoreProvider)
        .read(DeviceStore.reminderKey);
    final parts = raw?.split(':');
    if (parts == null || parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  /// False when the phone does not allow or cannot schedule it.
  Future<bool> enable(TimeOfDay time) async {
    final notifications = ref.read(notificationServiceProvider);
    if (!await notifications.requestPermission()) return false;
    try {
      await notifications.scheduleDailyReminder(
        hour: time.hour,
        minute: time.minute,
      );
    } catch (error) {
      debugPrint('reminder.schedule failed type=${error.runtimeType}');
      return false;
    }
    await ref
        .read(deviceStoreProvider)
        .write(DeviceStore.reminderKey, '${time.hour}:${time.minute}');
    state = AsyncData(time);
    return true;
  }

  Future<void> disable() async {
    await ref.read(notificationServiceProvider).cancelDailyReminder();
    await ref.read(deviceStoreProvider).delete(DeviceStore.reminderKey);
    state = const AsyncData(null);
  }
}

final dailyReminderProvider =
    AsyncNotifierProvider<DailyReminderController, TimeOfDay?>(
      DailyReminderController.new,
    );
