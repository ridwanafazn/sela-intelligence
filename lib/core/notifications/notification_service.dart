import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'notification_service_base.dart';
import 'notification_service_stub.dart'
    if (dart.library.io) 'notification_service_native.dart'
    as platform;

export 'notification_service_base.dart';

NotificationService createNotificationService() {
  return platform.createNotificationService();
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return createNotificationService();
});
