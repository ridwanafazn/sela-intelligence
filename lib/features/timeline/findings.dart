import 'timeline_models.dart';

/// One thing the line shows at a glance: a short figure and what it means.
typedef Finding = ({String figure, String meaning});

/// Counted from the moments themselves, never written by a model. [items] come
/// latest year first, and [stages] holds the stage going on at each.
List<Finding> findings(List<LifeMoment> items, List<String?> stages) {
  if (items.isEmpty) return const [];
  final found = <Finding>[];

  final perYear = <int, int>{};
  for (final item in items) {
    perYear[item.year] = (perYear[item.year] ?? 0) + 1;
  }
  final years = perYear.keys.toList()..sort();
  var fullest = years.last;
  for (final year in years.reversed) {
    if (perYear[year]! > perYear[fullest]!) fullest = year;
  }
  if (perYear[fullest]! > 1) {
    found.add((
      figure: '$fullest',
      meaning: 'tahun terpadat, ${perYear[fullest]} momen',
    ));
  }

  // The longest stretch with nothing told; failing that, what came before.
  var from = 0;
  var silent = 0;
  for (var index = 1; index < years.length; index++) {
    final gap = years[index] - years[index - 1] - 1;
    if (gap > silent) {
      silent = gap;
      from = years[index - 1] + 1;
    }
  }
  if (silent > 1) {
    found.add((
      figure: '$silent th',
      meaning: 'belum ada cerita, $from–${from + silent - 1}',
    ));
  } else {
    // Most moments read from one writing say the line is thin, not the life.
    final perWriting = <String, int>{};
    for (final item in items) {
      final id = item.sourceId;
      if (id != null) perWriting[id] = (perWriting[id] ?? 0) + 1;
    }
    final most = perWriting.values.fold(0, (a, b) => a > b ? a : b);
    if (most > 2 && most * 2 >= items.length) {
      found.add((
        figure: '1',
        meaning: 'tulisan jadi sumber $most momen. Tulis lagi agar garis kaya',
      ));
    }
  }

  final latest = stages.first;
  if (latest != null &&
      stages.any((stage) => stage != null && stage != latest)) {
    final since = items[stages.lastIndexOf(latest)].year;
    found.add((figure: '$since', meaning: 'mulai babak $latest'));
  }

  if (found.length < 2) {
    found.add((figure: '${items.length}', meaning: 'momen di garismu'));
  }
  return found;
}
