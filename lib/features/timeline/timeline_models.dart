/// One point on the person's life line.
class LifeMoment {
  const LifeMoment({
    required this.id,
    required this.year,
    required this.title,
    this.note,
    this.stage,
    this.source,
    this.sourceId,
  });

  final String id;
  final int year;
  final String title;
  final String? note;

  /// The stage of life, in the person's words ("Kuliah").
  final String? stage;

  /// Where SELA read a moment it filled in: `journal`, `message`, `memory`,
  /// `habit`, or `step`. Null for the person's own.
  final String? source;

  /// The writing that was read, when there is one to open.
  final String? sourceId;

  factory LifeMoment.fromJson(Map<String, dynamic> json) {
    return LifeMoment(
      id: json['id'] as String? ?? '',
      year: (json['year'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? '',
      note: json['note'] as String?,
      stage: json['stage'] as String?,
      source: json['source'] as String?,
      sourceId: json['source_id'] as String?,
    );
  }
}

/// What the person writes about a moment.
class MomentDraft {
  const MomentDraft({
    required this.year,
    required this.title,
    this.note,
    this.stage,
  });

  final int year;
  final String title;
  final String? note;
  final String? stage;

  Map<String, dynamic> toJson() => {
    'year': year,
    'title': title,
    'note': note,
    'stage': stage,
  };
}

/// One thing the line may be filled from: the person's choice, and whether the
/// privacy settings let it apply.
class FillSource {
  const FillSource({required this.on, required this.allowed});

  final bool on;
  final bool allowed;

  factory FillSource.fromJson(Object? json) {
    final map = json is Map<String, dynamic> ? json : const <String, dynamic>{};
    return FillSource(
      on: map['on'] as bool? ?? false,
      allowed: map['allowed'] as bool? ?? false,
    );
  }
}

class FillOverview {
  const FillOverview({
    required this.journals,
    required this.chats,
    required this.habits,
    this.added = 0,
  });

  final FillSource journals;
  final FillSource chats;
  final FillSource habits;

  /// Moments the last request put on the line.
  final int added;

  factory FillOverview.fromJson(Map<String, dynamic> json) {
    final sources = json['sources'] as Map<String, dynamic>? ?? const {};
    return FillOverview(
      journals: FillSource.fromJson(sources['journals']),
      chats: FillSource.fromJson(sources['chats']),
      habits: FillSource.fromJson(sources['habits']),
      added: (json['added'] as num?)?.toInt() ?? 0,
    );
  }
}
