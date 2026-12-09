import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/providers.dart';
import 'insight_models.dart';
import 'insight_repository.dart';

/// The schedule screen: what the server has, and the switch and cadence the
/// person is editing before they save.
class InsightScheduleState {
  const InsightScheduleState({
    this.schedule,
    this.enabled = false,
    this.cadence = 'weekly',
    this.saving = false,
    this.error,
  });

  final InsightSchedule? schedule;
  final bool enabled;
  final String cadence;
  final bool saving;

  /// Why the read failed; the screen shows it with a retry.
  final String? error;

  InsightScheduleState copyWith({
    InsightSchedule? schedule,
    bool? enabled,
    String? cadence,
    bool? saving,
  }) {
    return InsightScheduleState(
      schedule: schedule ?? this.schedule,
      enabled: enabled ?? this.enabled,
      cadence: cadence ?? this.cadence,
      saving: saving ?? this.saving,
      error: error,
    );
  }
}

/// Dropped with the screen, so the next person to sign in on this phone never
/// sees the last person's schedule.
final insightScheduleProvider =
    AsyncNotifierProvider.autoDispose<
      InsightScheduleController,
      InsightScheduleState
    >(InsightScheduleController.new);

class InsightScheduleController extends AsyncNotifier<InsightScheduleState> {
  InsightRepository get _repo => ref.read(insightRepositoryProvider);

  @override
  Future<InsightScheduleState> build() async {
    try {
      final schedule = await _repo.schedule();
      await _syncReminder(schedule, requestPermission: false);
      return _fromServer(schedule);
    } on ApiException catch (error) {
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).expireSession();
      }
      return InsightScheduleState(error: error.userMessage);
    } catch (_) {
      return const InsightScheduleState(
        error: 'Tidak bisa memuat jadwal insight.',
      );
    }
  }

  InsightScheduleState _fromServer(InsightSchedule schedule) {
    return InsightScheduleState(
      schedule: schedule,
      enabled: schedule.enabled,
      cadence: schedule.cadence ?? 'weekly',
    );
  }

  InsightScheduleState get _current => state.requireValue;

  /// The retry after a failed read.
  void reload() => ref.invalidateSelf();

  void setEnabled(bool value) {
    if (state.hasValue) state = AsyncData(_current.copyWith(enabled: value));
  }

  void setCadence(String value) {
    if (state.hasValue) state = AsyncData(_current.copyWith(cadence: value));
  }

  /// Saves the schedule and the local reminder that goes with it. Returns the
  /// message to show, or null if a save is already on its way.
  Future<String?> save() async {
    if (!state.hasValue || _current.saving) return null;
    final now = _current;
    state = AsyncData(now.copyWith(saving: true));
    try {
      final schedule = await _repo.updateSchedule(
        enabled: now.enabled,
        cadence: now.enabled ? now.cadence : null,
      );
      if (!ref.mounted) return null;
      state = AsyncData(_fromServer(schedule));
      await _syncReminder(schedule, requestPermission: schedule.enabled);
      return schedule.enabled
          ? 'Jadwal insight disimpan.'
          : 'Jadwal insight dimatikan.';
    } on ApiException catch (error) {
      if (ref.mounted) state = AsyncData(_current.copyWith(saving: false));
      return error.userMessage;
    }
  }

  /// Keeps the phone's own reminder in step with the server's next run.
  Future<void> _syncReminder(
    InsightSchedule schedule, {
    required bool requestPermission,
  }) async {
    final notifications = ref.read(notificationServiceProvider);
    if (!schedule.enabled || schedule.nextRunAt == null) {
      await notifications.cancelInsightReminder();
      return;
    }
    var allowed = true;
    if (requestPermission) {
      allowed = await notifications.requestPermission();
    }
    if (!allowed) {
      await notifications.cancelInsightReminder();
      return;
    }
    await notifications.scheduleInsightReminder(
      at: schedule.nextRunAt!,
      cadence: schedule.cadence ?? 'weekly',
    );
  }
}
