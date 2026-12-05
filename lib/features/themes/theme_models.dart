/// A subject the user keeps writing about. Dates are when entries were written,
/// never when something happened.
class ThemeRef {
  const ThemeRef({required this.id, required this.name});

  final String id;
  final String name;

  factory ThemeRef.fromJson(Map<String, dynamic> json) => ThemeRef(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
  );
}

class ThemeMark {
  const ThemeMark({required this.journalId, required this.date});

  final String journalId;
  final DateTime date;

  factory ThemeMark.fromJson(Map<String, dynamic> json) => ThemeMark(
    journalId: json['journal_id'] as String? ?? '',
    date: DateTime.tryParse(json['entry_date'] as String? ?? '') ?? DateTime(0),
  );
}

class ThemeSummary {
  const ThemeSummary({
    required this.id,
    required this.name,
    required this.entryCount,
    required this.lastDate,
    required this.entries,
  });

  final String id;
  final String name;
  final int entryCount;
  final DateTime lastDate;
  final List<ThemeMark> entries;

  factory ThemeSummary.fromJson(Map<String, dynamic> json) => ThemeSummary(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    entryCount: (json['entry_count'] as num?)?.toInt() ?? 0,
    lastDate:
        DateTime.tryParse(json['last_date'] as String? ?? '') ?? DateTime(0),
    entries: _list(json['entries'], ThemeMark.fromJson),
  );
}

class ThemeOverview {
  const ThemeOverview({
    required this.journalCount,
    required this.themes,
    this.supported = true,
  });

  /// A server that predates themes: the app simply shows none.
  static const unsupported = ThemeOverview(
    journalCount: 0,
    themes: [],
    supported: false,
  );

  final int journalCount;
  final List<ThemeSummary> themes;
  final bool supported;

  /// Themes written about more than once.
  List<ThemeSummary> get recurring =>
      themes.where((theme) => theme.entryCount > 1).toList(growable: false);

  /// The names under each entry.
  Map<String, List<String>> get namesByJournal {
    final names = <String, List<String>>{};
    for (final theme in themes) {
      for (final mark in theme.entries) {
        (names[mark.journalId] ??= []).add(theme.name);
      }
    }
    return names;
  }

  factory ThemeOverview.fromJson(Map<String, dynamic> json) => ThemeOverview(
    journalCount: (json['journal_count'] as num?)?.toInt() ?? 0,
    themes: _list(json['themes'], ThemeSummary.fromJson),
  );
}

class ThemeEntry {
  const ThemeEntry({
    required this.journalId,
    required this.date,
    required this.title,
    required this.excerpt,
    required this.themes,
  });

  final String journalId;
  final DateTime date;
  final String? title;
  final String excerpt;
  final List<ThemeRef> themes;

  factory ThemeEntry.fromJson(Map<String, dynamic> json) => ThemeEntry(
    journalId: json['journal_id'] as String? ?? '',
    date: DateTime.tryParse(json['entry_date'] as String? ?? '') ?? DateTime(0),
    title: json['title'] as String?,
    excerpt: json['excerpt'] as String? ?? '',
    themes: _list(json['themes'], ThemeRef.fromJson),
  );
}

class ThemeDetail {
  const ThemeDetail({
    required this.id,
    required this.name,
    required this.entries,
  });

  final String id;
  final String name;
  final List<ThemeEntry> entries;

  factory ThemeDetail.fromJson(Map<String, dynamic> json) => ThemeDetail(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    entries: _list(json['entries'], ThemeEntry.fromJson),
  );
}

List<T> _list<T>(Object? raw, T Function(Map<String, dynamic>) read) =>
    raw is List
    ? raw.whereType<Map<String, dynamic>>().map(read).toList(growable: false)
    : <T>[];
