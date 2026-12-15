import 'package:flutter_test/flutter_test.dart';
import 'package:sela/features/timeline/findings.dart';
import 'package:sela/features/timeline/timeline_models.dart';

void main() {
  LifeMoment moment(String id, int year, {String? writing}) => LifeMoment(
    id: id,
    year: year,
    title: id,
    source: writing == null ? null : 'journal',
    sourceId: writing,
  );

  test('most moments from one writing say the line is thin', () {
    final items = [
      moment('a', 2026, writing: 'w1'),
      moment('b', 2025, writing: 'w1'),
      moment('c', 2025, writing: 'w1'),
      moment('d', 2025, writing: 'w1'),
      moment('e', 2025, writing: 'w2'),
    ];
    final found = findings(items, List.filled(items.length, null));
    expect(found.any((f) => f.meaning.contains('tulisan jadi sumber 4')), true);
  });

  test('moments from different writings give no such finding', () {
    final items = [
      moment('a', 2026, writing: 'w1'),
      moment('b', 2025, writing: 'w2'),
      moment('c', 2024, writing: 'w3'),
    ];
    final found = findings(items, List.filled(items.length, null));
    expect(found.any((f) => f.meaning.contains('tulisan jadi sumber')), false);
  });
}
