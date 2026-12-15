import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';

/// What a tracker follows. The server keeps the key; the words and the icon are
/// ours. The adult-content label stays neutral on purpose.
enum TrackerKind {
  smoking('smoking', 'Rokok', Symbols.smoking_rooms_rounded),
  vaping('vaping', 'Vape', Symbols.cloud_rounded),
  alcohol('alcohol', 'Alkohol', Symbols.local_bar_rounded),
  gambling('gambling', 'Judi online', Symbols.casino_rounded),
  adultContent('adult_content', 'Konten dewasa', Symbols.lock_rounded),
  gaming('gaming', 'Game', Symbols.sports_esports_rounded),
  socialMedia('social_media', 'Media sosial', Symbols.phone_iphone_rounded),
  substances('substances', 'Obat atau narkoba', Symbols.medication_rounded),
  shopping('shopping', 'Belanja impulsif', Symbols.shopping_bag_rounded),
  food('food', 'Gula dan makanan', Symbols.cookie_rounded),
  other('other', 'Lainnya', Symbols.favorite_rounded);

  const TrackerKind(this.key, this.label, this.icon);

  final String key;
  final String label;
  final IconData icon;

  /// Stopping these suddenly can be dangerous, so the screen says to talk to a
  /// professional.
  bool get needsCare => this == alcohol || this == substances;

  /// Games and social media are usually cut back, not given up.
  TrackerGoal get usualGoal => switch (this) {
    gaming || socialMedia || shopping || food => TrackerGoal.reduce,
    _ => TrackerGoal.quit,
  };

  static TrackerKind fromKey(String? key) =>
      values.firstWhere((kind) => kind.key == key, orElse: () => other);
}

enum TrackerGoal {
  quit('quit', 'Berhenti'),
  reduce('reduce', 'Kurangi');

  const TrackerGoal(this.key, this.label);

  final String key;
  final String label;

  static TrackerGoal fromKey(String? key) => key == 'reduce' ? reduce : quit;
}

enum TrackerEventKind {
  start('start', 'Mulai'),
  urge('urge', 'Dorongan'),
  slip('slip', 'Mulai lagi'),
  note('note', 'Catatan');

  const TrackerEventKind(this.key, this.label);

  final String key;
  final String label;

  /// A slip or a start begins a new run.
  bool get beginsRun => this == slip || this == start;

  static TrackerEventKind fromKey(String? key) =>
      values.firstWhere((kind) => kind.key == key, orElse: () => note);
}

/// Whole 24-hour periods, the rule the server uses (not calendar days).
int wholeDays(DateTime from, DateTime to) =>
    to.isAfter(from) ? to.difference(from).inDays : 0;

/// "12 hari 5 jam 30 menit"; leading parts that are zero are left out.
String elapsedText(DateTime from, DateTime to) {
  final gone = to.isAfter(from) ? to.difference(from) : Duration.zero;
  final hours = gone.inHours % 24;
  return [
    if (gone.inDays > 0) '${gone.inDays} hari',
    if (gone.inHours > 0) '$hours jam',
    '${gone.inMinutes % 60} menit',
  ].join(' ');
}

DateTime? _time(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toUtc() : null;

class TrackerSummary {
  const TrackerSummary({
    this.currentRunStartedAt,
    this.longestRunDays,
    this.totalDays = 0,
    this.slipCount = 0,
    this.slips60d = 0,
    this.urges30d = 0,
    this.lastSlipAt,
  });

  /// Null for a tracker whose goal is to reduce, where a run has no meaning.
  final DateTime? currentRunStartedAt;
  final int? longestRunDays;
  final int totalDays;
  final int slipCount;
  final int slips60d;
  final int urges30d;
  final DateTime? lastSlipAt;

  factory TrackerSummary.fromJson(Map<String, dynamic> json) {
    return TrackerSummary(
      currentRunStartedAt: _time(json['current_run_started_at']),
      longestRunDays: (json['longest_run_days'] as num?)?.toInt(),
      totalDays: (json['total_days'] as num?)?.toInt() ?? 0,
      slipCount: (json['slip_count'] as num?)?.toInt() ?? 0,
      slips60d: (json['slips_60d'] as num?)?.toInt() ?? 0,
      urges30d: (json['urges_30d'] as num?)?.toInt() ?? 0,
      lastSlipAt: _time(json['last_slip_at']),
    );
  }
}

class Tracker {
  const Tracker({
    required this.id,
    required this.kind,
    required this.name,
    required this.goal,
    required this.showDays,
    required this.startedAt,
    required this.archivedAt,
    required this.summary,
    this.pending = 0,
  });

  final String id;
  final TrackerKind kind;
  final String? name;
  final TrackerGoal goal;
  final bool showDays;
  final DateTime startedAt;
  final DateTime? archivedAt;
  final TrackerSummary summary;

  /// Events logged on this phone that the server has not received yet.
  final int pending;

  factory Tracker.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'];
    return Tracker(
      id: json['id'] as String? ?? '',
      kind: TrackerKind.fromKey(json['kind'] as String?),
      name: json['name'] as String?,
      goal: TrackerGoal.fromKey(json['goal'] as String?),
      showDays: json['show_days'] as bool? ?? true,
      startedAt: _time(json['started_at']) ?? DateTime.now().toUtc(),
      archivedAt: _time(json['archived_at']),
      summary: summary is Map<String, dynamic>
          ? TrackerSummary.fromJson(summary)
          : const TrackerSummary(),
    );
  }

  String get title {
    final value = name?.trim();
    return value == null || value.isEmpty ? kind.label : value;
  }

  bool get isQuit => goal == TrackerGoal.quit;

  /// Days in the current run, counted here from its start so the figure is
  /// right offline. Null for a tracker that is being reduced.
  int? runDays(DateTime now) {
    final start = summary.currentRunStartedAt;
    return start == null ? null : wholeDays(start, now);
  }

  int totalDays(DateTime now) => wholeDays(startedAt, now);

  /// The longest run so far, the current one included.
  int? longestDays(DateTime now) {
    final longest = summary.longestRunDays;
    if (longest == null) return null;
    final current = runDays(now) ?? 0;
    return current > longest ? current : longest;
  }

  Tracker copyWith({
    String? name,
    TrackerGoal? goal,
    bool? showDays,
    TrackerSummary? summary,
    int? pending,
  }) {
    return Tracker(
      id: id,
      kind: kind,
      name: name ?? this.name,
      goal: goal ?? this.goal,
      showDays: showDays ?? this.showDays,
      startedAt: startedAt,
      archivedAt: archivedAt,
      summary: summary ?? this.summary,
      pending: pending ?? this.pending,
    );
  }

  /// This tracker with events that are still waiting on the phone folded in,
  /// so a slip logged offline restarts the count at once.
  Tracker withPending(List<PendingEvent> events, DateTime now) {
    final mine = events.where((event) => event.trackerId == id).toList()
      ..sort((a, b) => a.occurredAt.compareTo(b.occurredAt));
    if (mine.isEmpty) return this;

    var runStart = summary.currentRunStartedAt;
    var longest = summary.longestRunDays;
    var slips = summary.slipCount;
    var slips60 = summary.slips60d;
    var urges = summary.urges30d;
    var lastSlip = summary.lastSlipAt;
    for (final event in mine) {
      if (event.kind == TrackerEventKind.urge) urges++;
      if (event.kind == TrackerEventKind.slip) {
        slips++;
        slips60++;
        if (lastSlip == null || event.occurredAt.isAfter(lastSlip)) {
          lastSlip = event.occurredAt;
        }
      }
      if (event.kind.beginsRun && runStart != null) {
        final ended = wholeDays(runStart, event.occurredAt);
        if (longest == null || ended > longest) longest = ended;
        runStart = event.occurredAt;
      }
    }
    return Tracker(
      id: id,
      kind: kind,
      name: name,
      goal: goal,
      showDays: showDays,
      startedAt: startedAt,
      archivedAt: archivedAt,
      pending: mine.length,
      summary: TrackerSummary(
        currentRunStartedAt: runStart,
        longestRunDays: longest,
        totalDays: summary.totalDays,
        slipCount: slips,
        slips60d: slips60,
        urges30d: urges,
        lastSlipAt: lastSlip,
      ),
    );
  }
}

class TrackerEvent {
  const TrackerEvent({
    required this.id,
    required this.trackerId,
    required this.kind,
    required this.occurredAt,
    this.note,
    this.pending = false,
  });

  final String id;
  final String trackerId;
  final TrackerEventKind kind;
  final DateTime occurredAt;
  final String? note;

  /// True while the event only exists on this phone.
  final bool pending;

  factory TrackerEvent.fromJson(Map<String, dynamic> json) {
    return TrackerEvent(
      id: json['id'] as String? ?? '',
      trackerId: json['tracker_id'] as String? ?? '',
      kind: TrackerEventKind.fromKey(json['kind'] as String?),
      occurredAt: _time(json['occurred_at']) ?? DateTime.now().toUtc(),
      note: json['note'] as String?,
    );
  }
}

/// An event logged without a connection. It carries its own id, so sending it
/// twice cannot log it twice.
class PendingEvent {
  const PendingEvent({
    required this.id,
    required this.trackerId,
    required this.kind,
    required this.occurredAt,
    this.note,
  });

  final String id;
  final String trackerId;
  final TrackerEventKind kind;
  final DateTime occurredAt;
  final String? note;

  factory PendingEvent.fromJson(Map<String, dynamic> json) {
    return PendingEvent(
      id: json['id'] as String? ?? '',
      trackerId: json['tracker_id'] as String? ?? '',
      kind: TrackerEventKind.fromKey(json['kind'] as String?),
      occurredAt: _time(json['occurred_at']) ?? DateTime.now().toUtc(),
      note: json['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'tracker_id': trackerId,
    'kind': kind.key,
    'occurred_at': occurredAt.toUtc().toIso8601String(),
    if (note != null) 'note': note,
  };

  TrackerEvent toEvent() => TrackerEvent(
    id: id,
    trackerId: trackerId,
    kind: kind,
    occurredAt: occurredAt,
    note: note,
    pending: true,
  );
}

/// What the tracker list says: whether this server has trackers at all, and
/// the trackers.
class TrackerList {
  const TrackerList({required this.supported, required this.trackers});

  /// A server from before trackers: the feature stays hidden, with no error.
  static const unsupported = TrackerList(supported: false, trackers: []);

  final bool supported;
  final List<Tracker> trackers;
}
