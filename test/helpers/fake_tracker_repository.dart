import 'package:sela/core/api/api_exception.dart';
import 'package:sela/features/trackers/tracker_models.dart';
import 'package:sela/features/trackers/tracker_repository.dart';

/// A server for trackers, kept in memory. [offline] makes every call fail the
/// way a missing connection does.
class FakeTrackerRepository implements TrackerRepository {
  FakeTrackerRepository({List<Tracker>? trackers, this.supported = true})
    : trackers = [...?trackers];

  final List<Tracker> trackers;
  final Map<String, List<TrackerEvent>> log = {};
  bool supported;
  bool offline = false;

  /// Ids of the events the server took, in order.
  final List<String> received = [];

  void _reach() {
    if (offline) {
      throw const ApiException(code: 'CONNECTION_ERROR', message: 'offline');
    }
  }

  int _index(String id) {
    final index = trackers.indexWhere((t) => t.id == id);
    if (index < 0) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'missing',
        statusCode: 404,
      );
    }
    return index;
  }

  @override
  Future<TrackerList> list({bool includeArchived = false}) async {
    _reach();
    return supported
        ? TrackerList(supported: true, trackers: [...trackers])
        : TrackerList.unsupported;
  }

  @override
  Future<Tracker> get(String id) async {
    _reach();
    return trackers[_index(id)];
  }

  @override
  Future<Tracker> create({
    required String id,
    required TrackerKind kind,
    required TrackerGoal goal,
    String? name,
    bool showDays = true,
    DateTime? startedAt,
  }) async {
    _reach();
    final start = (startedAt ?? DateTime.now()).toUtc();
    final tracker = Tracker(
      id: id,
      kind: kind,
      name: name == null || name.trim().isEmpty ? null : name.trim(),
      goal: goal,
      showDays: showDays,
      startedAt: start,
      archivedAt: null,
      summary: TrackerSummary(
        currentRunStartedAt: goal == TrackerGoal.quit ? start : null,
        longestRunDays: goal == TrackerGoal.quit ? 0 : null,
      ),
    );
    trackers.add(tracker);
    return tracker;
  }

  @override
  Future<Tracker> update(
    String id, {
    String? name,
    TrackerGoal? goal,
    bool? showDays,
    bool? archived,
  }) async {
    _reach();
    final index = _index(id);
    trackers[index] = trackers[index].copyWith(
      name: name,
      goal: goal,
      showDays: showDays,
    );
    return trackers[index];
  }

  @override
  Future<void> delete(String id) async {
    _reach();
    trackers.removeAt(_index(id));
    log.remove(id);
  }

  @override
  Future<List<TrackerEvent>> events(String id, {int limit = 50}) async {
    _reach();
    return [...?log[id]]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
  }

  @override
  Future<void> addEvent(
    String trackerId, {
    required String id,
    required TrackerEventKind kind,
    required DateTime occurredAt,
    String? note,
  }) async {
    _reach();
    final index = _index(trackerId);
    final stored = log.putIfAbsent(trackerId, () => []);
    if (stored.any((e) => e.id == id)) return;
    stored.add(
      TrackerEvent(
        id: id,
        trackerId: trackerId,
        kind: kind,
        occurredAt: occurredAt,
        note: note,
      ),
    );
    received.add(id);

    final tracker = trackers[index];
    final summary = tracker.summary;
    var runStart = summary.currentRunStartedAt;
    var longest = summary.longestRunDays;
    if (kind.beginsRun && runStart != null) {
      final ended = wholeDays(runStart, occurredAt);
      if (longest == null || ended > longest) longest = ended;
      runStart = occurredAt;
    }
    trackers[index] = Tracker(
      id: tracker.id,
      kind: tracker.kind,
      name: tracker.name,
      goal: tracker.goal,
      showDays: tracker.showDays,
      startedAt: tracker.startedAt,
      archivedAt: tracker.archivedAt,
      summary: TrackerSummary(
        currentRunStartedAt: runStart,
        longestRunDays: longest,
        totalDays: summary.totalDays,
        slipCount: summary.slipCount + (kind == TrackerEventKind.slip ? 1 : 0),
        slips60d: summary.slips60d + (kind == TrackerEventKind.slip ? 1 : 0),
        urges30d: summary.urges30d + (kind == TrackerEventKind.urge ? 1 : 0),
        lastSlipAt: kind == TrackerEventKind.slip
            ? occurredAt
            : summary.lastSlipAt,
      ),
    );
  }

  @override
  Future<void> deleteEvent(String trackerId, String eventId) async {
    _reach();
    log[trackerId]?.removeWhere((e) => e.id == eventId);
  }
}
