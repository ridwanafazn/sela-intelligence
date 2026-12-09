import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_envelope.dart';
import '../../core/api/api_exception.dart';
import '../../core/device/device_store.dart';
import '../../core/providers.dart';
import 'tracker_models.dart';

abstract class TrackerRepository {
  Future<TrackerList> list({bool includeArchived = false});

  Future<Tracker> get(String id);

  Future<Tracker> create({
    required String id,
    required TrackerKind kind,
    required TrackerGoal goal,
    String? name,
    bool showDays = true,
    DateTime? startedAt,
  });

  /// An empty [name] clears it.
  Future<Tracker> update(
    String id, {
    String? name,
    TrackerGoal? goal,
    bool? showDays,
    bool? archived,
  });

  Future<void> delete(String id);

  Future<List<TrackerEvent>> events(String id, {int limit = 50});

  Future<void> addEvent(
    String trackerId, {
    required String id,
    required TrackerEventKind kind,
    required DateTime occurredAt,
    String? note,
  });

  Future<void> deleteEvent(String trackerId, String eventId);
}

class HttpTrackerRepository implements TrackerRepository {
  HttpTrackerRepository(this._api);

  final ApiClient _api;

  @override
  Future<TrackerList> list({bool includeArchived = false}) async {
    try {
      final response = await _api.get(
        '/trackers',
        query: {if (includeArchived) 'include_archived': 'true'},
      );
      final trackers = dataList(response)
          .whereType<Map<String, dynamic>>()
          .map(Tracker.fromJson)
          .toList(growable: false);
      return TrackerList(supported: true, trackers: trackers);
    } on ApiException catch (error) {
      if (error.statusCode == 404) return TrackerList.unsupported;
      rethrow;
    }
  }

  @override
  Future<Tracker> get(String id) async =>
      Tracker.fromJson(dataMap(await _api.get('/trackers/$id')));

  @override
  Future<Tracker> create({
    required String id,
    required TrackerKind kind,
    required TrackerGoal goal,
    String? name,
    bool showDays = true,
    DateTime? startedAt,
  }) async {
    final response = await _api.post(
      '/trackers',
      data: {
        'id': id,
        'kind': kind.key,
        'goal': goal.key,
        if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
        'show_days': showDays,
        if (startedAt != null)
          'started_at': startedAt.toUtc().toIso8601String(),
      },
    );
    return Tracker.fromJson(dataMap(response));
  }

  @override
  Future<Tracker> update(
    String id, {
    String? name,
    TrackerGoal? goal,
    bool? showDays,
    bool? archived,
  }) async {
    final response = await _api.patch(
      '/trackers/$id',
      data: {
        if (name != null) 'name': name.trim(),
        if (goal != null) 'goal': goal.key,
        'show_days': ?showDays,
        'archived': ?archived,
      },
    );
    return Tracker.fromJson(dataMap(response));
  }

  @override
  Future<void> delete(String id) async {
    await _api.delete('/trackers/$id');
  }

  @override
  Future<List<TrackerEvent>> events(String id, {int limit = 50}) async {
    final response = await _api.get(
      '/trackers/$id/events',
      query: {'limit': limit},
    );
    return dataList(response)
        .whereType<Map<String, dynamic>>()
        .map(TrackerEvent.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> addEvent(
    String trackerId, {
    required String id,
    required TrackerEventKind kind,
    required DateTime occurredAt,
    String? note,
  }) async {
    await _api.post(
      '/trackers/$trackerId/events',
      data: {
        'id': id,
        'kind': kind.key,
        'occurred_at': occurredAt.toUtc().toIso8601String(),
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
  }

  @override
  Future<void> deleteEvent(String trackerId, String eventId) async {
    await _api.delete('/trackers/$trackerId/events/$eventId');
  }
}

final trackerRepositoryProvider = Provider<TrackerRepository>(
  (ref) => HttpTrackerRepository(ref.watch(apiClientProvider)),
);

/// Events logged without a connection, kept on this phone (in the keystore,
/// because notes are private) until the server has them.
class PendingEventStore {
  PendingEventStore(this._device);

  final DeviceStore _device;

  Future<List<PendingEvent>> all() async {
    final raw = await _device.read(DeviceStore.trackerPendingKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(PendingEvent.fromJson)
          .where((event) => event.id.isNotEmpty && event.trackerId.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<void> add(PendingEvent event) async {
    final events = [...await all(), event];
    await _write(events);
  }

  Future<void> remove(String eventId) async {
    final events = (await all()).where((e) => e.id != eventId).toList();
    await _write(events);
  }

  Future<void> removeForTracker(String trackerId) async {
    final events = (await all())
        .where((e) => e.trackerId != trackerId)
        .toList();
    await _write(events);
  }

  Future<void> _write(List<PendingEvent> events) async {
    if (events.isEmpty) {
      await _device.delete(DeviceStore.trackerPendingKey);
      return;
    }
    await _device.write(
      DeviceStore.trackerPendingKey,
      jsonEncode(events.map((event) => event.toJson()).toList()),
    );
  }
}

final pendingEventStoreProvider = Provider<PendingEventStore>(
  (ref) => PendingEventStore(ref.watch(deviceStoreProvider)),
);
