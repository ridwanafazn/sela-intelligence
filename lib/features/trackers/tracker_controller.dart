import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import 'tracker_models.dart';
import 'tracker_repository.dart';

/// What the tracker screens read: the trackers as the server last said, and the
/// events still waiting on this phone.
class TrackersState {
  const TrackersState({
    this.supported = true,
    this.trackers = const [],
    this.pending = const [],
  });

  final bool supported;
  final List<Tracker> trackers;
  final List<PendingEvent> pending;

  /// The trackers with the waiting events folded in, so a count restarts at
  /// once when a slip was logged without a connection.
  List<Tracker> shown(DateTime now) => [
    for (final tracker in trackers) tracker.withPending(pending, now),
  ];

  Tracker? find(String id, DateTime now) {
    for (final tracker in trackers) {
      if (tracker.id == id) return tracker.withPending(pending, now);
    }
    return null;
  }

  TrackersState copyWith({
    bool? supported,
    List<Tracker>? trackers,
    List<PendingEvent>? pending,
  }) {
    return TrackersState(
      supported: supported ?? this.supported,
      trackers: trackers ?? this.trackers,
      pending: pending ?? this.pending,
    );
  }
}

bool _offline(ApiException error) =>
    error.code == 'CONNECTION_ERROR' ||
    error.code == 'TIMEOUT' ||
    error.code == 'NETWORK_ERROR';

final trackersProvider =
    AsyncNotifierProvider<TrackersController, TrackersState>(
      TrackersController.new,
    );

/// The reference for moving a screen's data into Riverpod: one notifier owns
/// loading, the change, and the error, and screens only watch it.
class TrackersController extends AsyncNotifier<TrackersState> {
  @override
  Future<TrackersState> build() async {
    // A different person signing in starts from nothing.
    final userId = ref.watch(
      authControllerProvider.select((auth) => auth.me?.user.id),
    );
    if (userId == null) return const TrackersState();
    return _load();
  }

  TrackerRepository get _repo => ref.read(trackerRepositoryProvider);
  PendingEventStore get _store => ref.read(pendingEventStoreProvider);

  Future<TrackersState> _load() async {
    var list = await _repo.list();
    if (!list.supported) return const TrackersState(supported: false);
    final before = await _store.all();
    final remaining = await _send(before);
    if (remaining.length != before.length) list = await _repo.list();
    return TrackersState(trackers: list.trackers, pending: remaining);
  }

  /// Sends what waits on the phone. It stops at the first sign of no
  /// connection; anything the server refuses for good is dropped.
  Future<List<PendingEvent>> _send(List<PendingEvent> waiting) async {
    final left = <PendingEvent>[];
    var stopped = false;
    for (final event in waiting) {
      if (stopped) {
        left.add(event);
        continue;
      }
      try {
        await _repo.addEvent(
          event.trackerId,
          id: event.id,
          kind: event.kind,
          occurredAt: event.occurredAt,
          note: event.note,
        );
        await _store.remove(event.id);
      } on ApiException catch (error) {
        if (_offline(error) || error.isUnauthenticated) {
          stopped = true;
          left.add(event);
        } else {
          // The tracker is gone, or the server will never take this event.
          await _store.remove(event.id);
        }
      }
    }
    return left;
  }

  /// Pull to refresh. A failed refresh keeps what is on screen.
  Future<void> refresh() async {
    try {
      state = AsyncData(await _load());
    } catch (error, stack) {
      if (!state.hasValue) state = AsyncError(error, stack);
      rethrow;
    }
  }

  TrackersState get _current => state.value ?? const TrackersState();

  /// Waits for the first load, so a list still in flight cannot overwrite a
  /// change made meanwhile. A failed load is not this change's problem.
  Future<void> _ready() async {
    try {
      await future;
    } catch (_) {}
  }

  void _put(Tracker tracker) {
    final current = _current;
    final trackers = [...current.trackers];
    final index = trackers.indexWhere((t) => t.id == tracker.id);
    if (index >= 0) {
      trackers[index] = tracker;
    } else {
      trackers.add(tracker);
    }
    state = AsyncData(current.copyWith(trackers: trackers));
  }

  Future<Tracker> create({
    required TrackerKind kind,
    required TrackerGoal goal,
    String? name,
    bool showDays = true,
    DateTime? startedAt,
  }) async {
    await _ready();
    final tracker = await _repo.create(
      id: const Uuid().v4(),
      kind: kind,
      goal: goal,
      name: name,
      showDays: showDays,
      startedAt: startedAt,
    );
    _put(tracker);
    return tracker;
  }

  Future<void> edit(
    String id, {
    String? name,
    TrackerGoal? goal,
    bool? showDays,
    bool? archived,
  }) async {
    await _ready();
    final tracker = await _repo.update(
      id,
      name: name,
      goal: goal,
      showDays: showDays,
      archived: archived,
    );
    if (tracker.archivedAt != null) {
      _drop(id);
    } else {
      _put(tracker);
    }
  }

  Future<void> remove(String id) async {
    await _ready();
    await _repo.delete(id);
    await _store.removeForTracker(id);
    _drop(id);
  }

  void _drop(String id) {
    final current = _current;
    state = AsyncData(
      current.copyWith(
        trackers: [
          for (final t in current.trackers)
            if (t.id != id) t,
        ],
        pending: [
          for (final e in current.pending)
            if (e.trackerId != id) e,
        ],
      ),
    );
  }

  /// Logs an event. True when the server has it; false when it was kept on the
  /// phone because there is no connection.
  Future<bool> log(
    String trackerId,
    TrackerEventKind kind, {
    String? note,
    DateTime? occurredAt,
  }) async {
    await _ready();
    final event = PendingEvent(
      id: const Uuid().v4(),
      trackerId: trackerId,
      kind: kind,
      occurredAt: (occurredAt ?? DateTime.now()).toUtc(),
      note: note == null || note.trim().isEmpty ? null : note.trim(),
    );
    try {
      await _repo.addEvent(
        trackerId,
        id: event.id,
        kind: kind,
        occurredAt: event.occurredAt,
        note: event.note,
      );
      _put(await _repo.get(trackerId));
      ref.invalidate(trackerEventsProvider(trackerId));
      return true;
    } on ApiException catch (error) {
      if (!_offline(error)) rethrow;
      await _store.add(event);
      state = AsyncData(
        _current.copyWith(pending: [..._current.pending, event]),
      );
      ref.invalidate(trackerEventsProvider(trackerId));
      return false;
    }
  }

  Future<void> removeEvent(String trackerId, TrackerEvent event) async {
    await _ready();
    if (event.pending) {
      await _store.remove(event.id);
      state = AsyncData(
        _current.copyWith(
          pending: [
            for (final e in _current.pending)
              if (e.id != event.id) e,
          ],
        ),
      );
    } else {
      await _repo.deleteEvent(trackerId, event.id);
      _put(await _repo.get(trackerId));
    }
    ref.invalidate(trackerEventsProvider(trackerId));
  }
}

/// The newest events of one tracker, with the ones still on the phone on top.
final trackerEventsProvider = FutureProvider.autoDispose
    .family<List<TrackerEvent>, String>((ref, trackerId) async {
      final remote = await ref
          .watch(trackerRepositoryProvider)
          .events(trackerId);
      final waiting = await ref.watch(pendingEventStoreProvider).all();
      final merged = <TrackerEvent>[
        for (final event in waiting)
          if (event.trackerId == trackerId) event.toEvent(),
        ...remote,
      ]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
      return merged;
    });
