import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'notification_service_base.dart';

class NativeNotificationService implements NotificationService {
  NativeNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _insightNotificationId = 7001;
  static const _channelId = 'sela_insights';
  static const _channelName = 'Pengingat insight';
  static const _channelDescription = 'Pengingat jadwal refleksi SELA';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  @override
  Future<void> initialize() async {
    if (_initialized) {
      return;
    }
    _initialized = true;
    tz_data.initializeTimeZones();
    try {
      final timezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    }
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_stat_sela'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
      macOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    try {
      await _plugin.initialize(settings: settings);
    } catch (error) {
      debugPrint('notifications.initialize failed type=${error.runtimeType}');
    }
  }

  @override
  Future<bool> requestPermission() async {
    await initialize();
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? true;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        return await ios.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            true;
      }
      final macos = _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >();
      if (macos != null) {
        return await macos.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            true;
      }
      return true;
    } catch (error) {
      debugPrint('notifications.permission failed type=${error.runtimeType}');
      return false;
    }
  }

  @override
  Future<void> scheduleInsightReminder({
    required DateTime at,
    required String cadence,
  }) async {
    await initialize();
    if (!at.isAfter(DateTime.now())) {
      await cancelInsightReminder();
      return;
    }
    final monthly = cadence == 'monthly';
    try {
      await _plugin.zonedSchedule(
        id: _insightNotificationId,
        title: monthly
            ? 'Waktunya refleksi bulanan'
            : 'Waktunya refleksi mingguan',
        body: monthly
            ? 'Insight bulananmu sudah menunggu di SELA.'
            : 'Insight mingguanmu sudah menunggu di SELA.',
        scheduledDate: tz.TZDateTime.from(at, tz.local),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDescription,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(),
          macOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: '/insights',
      );
    } catch (error) {
      debugPrint('notifications.schedule failed type=${error.runtimeType}');
    }
  }

  @override
  Future<void> cancelInsightReminder() async {
    await initialize();
    try {
      await _plugin.cancel(id: _insightNotificationId);
    } catch (error) {
      debugPrint('notifications.cancel failed type=${error.runtimeType}');
    }
  }
}

NotificationService createNotificationService() {
  return NativeNotificationService();
}
