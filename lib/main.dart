import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'core/notifications/notification_service.dart';
import 'core/observability/telemetry.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final telemetry = kReleaseMode
      ? const NoopTelemetry()
      : const DebugTelemetry();

  FlutterError.onError = (details) {
    telemetry.recordError(
      details.exception,
      details.stack,
      operation: 'flutter',
    );
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    telemetry.recordError(error, stack, operation: 'platform');
    return true;
  };
  ErrorWidget.builder = (details) {
    return const Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: Color(0xFFF2F7FE),
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Terjadi kesalahan tampilan. Muat ulang aplikasi.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF0E1730),
                fontFamily: 'NunitoSans',
                fontSize: 14,
              ),
            ),
          ),
        ),
      ),
    );
  };

  await initializeDateFormatting('id_ID');
  final notifications = createNotificationService();
  await notifications.initialize();
  runApp(
    ProviderScope(
      overrides: [
        telemetryProvider.overrideWithValue(telemetry),
        notificationServiceProvider.overrideWithValue(notifications),
      ],
      child: const SelaApp(),
    ),
  );
}
