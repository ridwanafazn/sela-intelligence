import 'package:flutter_test/flutter_test.dart';
import 'package:sela/features/insights/insight_models.dart';

void main() {
  test('an insight reads its theory when the server sends one', () {
    final lens = InsightDetail.fromJson({
      'id': 'i1',
      'lens': {
        'text': 'Sunk cost fallacy: ...',
        'references': [
          {'title': 'A work', 'url': 'https://example.org', 'year': 1985},
        ],
      },
    }).lens;

    expect(lens!.text, startsWith('Sunk cost'));
    expect(lens.references.single.byline, '1985');
    expect(InsightDetail.fromJson({'id': 'i2'}).lens, isNull);
  });
}
