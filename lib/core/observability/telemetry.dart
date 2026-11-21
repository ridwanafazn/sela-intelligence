import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract class Telemetry {
  void recordError(Object error, StackTrace? stackTrace, {String? operation});

  void recordEvent(String name, {Map<String, Object?> attributes = const {}});
}

class NoopTelemetry implements Telemetry {
  const NoopTelemetry();

  @override
  void recordError(Object error, StackTrace? stackTrace, {String? operation}) {}

  @override
  void recordEvent(String name, {Map<String, Object?> attributes = const {}}) {}
}

class DebugTelemetry implements Telemetry {
  const DebugTelemetry();

  @override
  void recordError(Object error, StackTrace? stackTrace, {String? operation}) {
    if (kReleaseMode) {
      return;
    }
    debugPrint(
      'telemetry.error type=${error.runtimeType} operation=${operation ?? 'unknown'}',
    );
  }

  @override
  void recordEvent(String name, {Map<String, Object?> attributes = const {}}) {
    if (kReleaseMode) {
      return;
    }
    debugPrint('telemetry.event $name $attributes');
  }
}

final telemetryProvider = Provider<Telemetry>((ref) => const NoopTelemetry());
