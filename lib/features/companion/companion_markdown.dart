import 'package:flutter/material.dart';

/// A small, dependency-free renderer for the markdown the Companion commonly
/// emits: **bold**, *italic*, headings, and dash/star bullets. It does not
/// attempt to render tables, code blocks, or links.
class CompanionMarkdownText extends StatelessWidget {
  const CompanionMarkdownText({super.key, required this.text, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.bodyMedium;
    return SelectableText.rich(
      TextSpan(children: buildCompanionMarkdownSpans(text, base), style: base),
    );
  }
}

List<InlineSpan> buildCompanionMarkdownSpans(String text, TextStyle? style) {
  final base = style ?? const TextStyle();
  final normal = base.copyWith(fontWeight: FontWeight.w400);
  final bold = base.copyWith(fontWeight: FontWeight.w700);
  final italic = base.copyWith(fontStyle: FontStyle.italic);

  final lines = text.replaceAll('\r\n', '\n').split('\n');
  final spans = <InlineSpan>[];
  for (var index = 0; index < lines.length; index++) {
    final line = lines[index];
    final bullet = _bulletPrefix(line);
    final heading = _heading.firstMatch(line);
    if (heading != null) {
      // Headings are set in bold at body size; chat text has no other levels.
      _appendInline(spans, heading[1]!, bold, bold, italic);
    } else if (bullet != null) {
      spans.add(TextSpan(text: '•  ', style: normal));
      _appendInline(spans, bullet, normal, bold, italic);
    } else {
      _appendInline(spans, line, normal, bold, italic);
    }
    if (index < lines.length - 1) {
      spans.add(TextSpan(text: '\n', style: normal));
    }
  }
  return spans;
}

final _heading = RegExp(r'^#{1,6}\s+(.*)$');

String? _bulletPrefix(String line) {
  for (final marker in ['- ', '* ', '• ']) {
    if (line.startsWith(marker)) {
      return line.substring(marker.length);
    }
  }
  return null;
}

void _appendInline(
  List<InlineSpan> spans,
  String text,
  TextStyle normal,
  TextStyle bold,
  TextStyle italic,
) {
  var index = 0;
  while (index < text.length) {
    final boldStart = text.indexOf('**', index);
    final italicStart = text.indexOf('*', index);

    if (boldStart >= 0 && (italicStart < 0 || boldStart <= italicStart)) {
      final boldEnd = text.indexOf('**', boldStart + 2);
      if (boldEnd < 0) {
        spans.add(TextSpan(text: text.substring(index), style: normal));
        return;
      }
      if (boldStart > index) {
        spans.add(
          TextSpan(text: text.substring(index, boldStart), style: normal),
        );
      }
      final content = text.substring(boldStart + 2, boldEnd);
      if (content.isNotEmpty) {
        spans.add(TextSpan(text: content, style: bold));
      }
      index = boldEnd + 2;
      continue;
    }

    if (italicStart >= 0) {
      final italicEnd = text.indexOf('*', italicStart + 1);
      if (italicEnd < 0) {
        spans.add(TextSpan(text: text.substring(index), style: normal));
        return;
      }
      if (italicStart > index) {
        spans.add(
          TextSpan(text: text.substring(index, italicStart), style: normal),
        );
      }
      final content = text.substring(italicStart + 1, italicEnd);
      if (content.isNotEmpty) {
        spans.add(TextSpan(text: content, style: italic));
      }
      index = italicEnd + 1;
      continue;
    }

    spans.add(TextSpan(text: text.substring(index), style: normal));
    return;
  }
}
