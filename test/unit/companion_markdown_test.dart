import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/features/companion/companion_markdown.dart';

void main() {
  test('renders bold, italic, and bullets without raw markers', () {
    final spans = buildCompanionMarkdownSpans(
      '**Mulai tidur** dan *kualitas tidur*\n- **Tiga baris**\n- Pod di luar kamar',
      const TextStyle(fontSize: 14),
    );

    final texts = <String>[];
    final boldTexts = <String>[];
    for (final span in spans.whereType<TextSpan>()) {
      final text = span.text ?? '';
      texts.add(text);
      if (span.style?.fontWeight == FontWeight.w700) {
        boldTexts.add(text);
      }
    }

    final joined = texts.join();
    expect(joined, contains('Mulai tidur'));
    expect(joined, contains('Tiga baris'));
    expect(joined, isNot(contains('**')));
    expect(boldTexts, contains('Mulai tidur'));
    expect(boldTexts, contains('Tiga baris'));
    expect(joined, contains('•  '));
  });

  test('unmatched markers are left as plain text', () {
    final spans = buildCompanionMarkdownSpans(
      'Ini **tidak ditutup',
      const TextStyle(fontSize: 14),
    );
    final joined = spans.whereType<TextSpan>().map((s) => s.text ?? '').join();
    expect(joined, contains('**tidak ditutup'));
  });
}
