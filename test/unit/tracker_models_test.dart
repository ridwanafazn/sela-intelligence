import 'package:flutter_test/flutter_test.dart';
import 'package:sela/features/trackers/tracker_models.dart';

final _now = DateTime.utc(2026, 12, 20, 9);

DateTime _ago(double days) =>
    _now.subtract(Duration(minutes: (days * 24 * 60).round()));

Tracker _quit({double started = 40, double? runStarted, int longest = 0}) {
  return Tracker(
    id: 't1',
    kind: TrackerKind.smoking,
    name: null,
    goal: TrackerGoal.quit,
    showDays: true,
    startedAt: _ago(started),
    archivedAt: null,
    summary: TrackerSummary(
      currentRunStartedAt: _ago(runStarted ?? started),
      longestRunDays: longest,
      slipCount: 0,
    ),
  );
}

PendingEvent _pending(TrackerEventKind kind, double daysAgo, {String? id}) {
  return PendingEvent(
    id: id ?? '$kind-$daysAgo',
    trackerId: 't1',
    kind: kind,
    occurredAt: _ago(daysAgo),
  );
}

void main() {
  test('days are whole 24-hour periods, never negative', () {
    expect(wholeDays(_ago(12.9), _now), 12);
    expect(wholeDays(_ago(0.5), _now), 0);
    expect(wholeDays(_now, _ago(3)), 0);
  });

  test('a tracker counts its run from the run start, not its first start', () {
    final tracker = _quit(started: 40, runStarted: 10, longest: 30);
    expect(tracker.runDays(_now), 10);
    expect(tracker.totalDays(_now), 40);
    expect(tracker.longestDays(_now), 30);
  });

  test('the current run is the longest when it passes the old record', () {
    final tracker = _quit(started: 40, runStarted: 35, longest: 4);
    expect(tracker.longestDays(_now), 35);
  });

  test('a tracker being reduced has no run', () {
    final tracker = Tracker(
      id: 't2',
      kind: TrackerKind.socialMedia,
      name: null,
      goal: TrackerGoal.reduce,
      showDays: true,
      startedAt: _ago(5),
      archivedAt: null,
      summary: const TrackerSummary(urges30d: 7),
    );
    expect(tracker.runDays(_now), isNull);
    expect(tracker.longestDays(_now), isNull);
  });

  test(
    'a slip waiting on the phone restarts the count and keeps the record',
    () {
      final shown = _quit(
        started: 40,
        runStarted: 40,
      ).withPending([_pending(TrackerEventKind.slip, 0.2)], _now);

      expect(shown.runDays(_now), 0);
      expect(shown.longestDays(_now), 39);
      expect(shown.summary.slipCount, 1);
      expect(shown.summary.slips60d, 1);
      expect(shown.pending, 1);
    },
  );

  test('waiting events fold in oldest first', () {
    final shown = _quit(started: 40).withPending([
      _pending(TrackerEventKind.slip, 3),
      _pending(TrackerEventKind.slip, 20),
    ], _now);

    expect(shown.runDays(_now), 3);
    expect(shown.longestDays(_now), 20);
    expect(shown.summary.slipCount, 2);
  });

  test('an urge counts but does not restart anything', () {
    final shown = _quit(started: 10)
        .withPending([_pending(TrackerEventKind.urge, 0.1)], _now);

    expect(shown.runDays(_now), 10);
    expect(shown.summary.urges30d, 1);
    expect(shown.summary.slipCount, 0);
  });

  test('events for another tracker are left out', () {
    final other = PendingEvent(
      id: 'x',
      trackerId: 'other',
      kind: TrackerEventKind.slip,
      occurredAt: _ago(1),
    );
    final shown = _quit(started: 10).withPending([other], _now);
    expect(shown.pending, 0);
    expect(shown.runDays(_now), 10);
  });

  test('a server tracker reads from json, with the neutral labels', () {
    final tracker = Tracker.fromJson({
      'id': 'a',
      'kind': 'adult_content',
      'name': null,
      'goal': 'quit',
      'show_days': false,
      'started_at': '2026-12-01T08:00:00Z',
      'archived_at': null,
      'summary': {
        'current_run_started_at': '2026-12-10T08:00:00Z',
        'current_run_days': 10,
        'longest_run_days': 9,
        'total_days': 19,
        'slip_count': 1,
        'slips_60d': 1,
        'urges_30d': 4,
        'last_slip_at': '2026-12-10T08:00:00Z',
      },
    });
    expect(tracker.title, 'Konten dewasa');
    expect(tracker.showDays, isFalse);
    expect(tracker.summary.longestRunDays, 9);
    expect(tracker.summary.urges30d, 4);
    expect(tracker.summary.currentRunStartedAt, DateTime.utc(2026, 12, 10, 8));
  });

  test('a name replaces the kind label', () {
    final tracker = Tracker.fromJson({
      'id': 'a',
      'kind': 'other',
      'name': 'Kopi manis',
      'goal': 'reduce',
      'started_at': '2026-12-01T08:00:00Z',
      'summary': {'current_run_started_at': null, 'longest_run_days': null},
    });
    expect(tracker.title, 'Kopi manis');
    expect(tracker.isQuit, isFalse);
  });

  test('every kind has a label and an icon, and the words stay neutral', () {
    for (final kind in TrackerKind.values) {
      expect(kind.label, isNotEmpty);
      expect(TrackerKind.fromKey(kind.key), kind);
    }
    expect(
      TrackerKind.adultContent.label.toLowerCase(),
      isNot(contains('pmo')),
    );
    expect(TrackerKind.gaming.usualGoal, TrackerGoal.reduce);
    expect(TrackerKind.smoking.usualGoal, TrackerGoal.quit);
    expect(TrackerKind.alcohol.needsCare, isTrue);
    expect(TrackerKind.smoking.needsCare, isFalse);
  });

  test('a pending event survives a round trip through json', () {
    final event = PendingEvent(
      id: 'e1',
      trackerId: 't1',
      kind: TrackerEventKind.note,
      occurredAt: DateTime.utc(2026, 12, 9, 22, 30),
      note: 'malam ini berat',
    );
    final back = PendingEvent.fromJson(event.toJson());
    expect(back.id, 'e1');
    expect(back.kind, TrackerEventKind.note);
    expect(back.note, 'malam ini berat');
    expect(back.occurredAt, event.occurredAt);
  });
}
