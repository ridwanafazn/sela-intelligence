import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Optional one-line openers. Choosing one only types its prefix into the
/// page, so an entry stays plain text and needs nothing from the server.
class JournalTemplate {
  const JournalTemplate(this.id, this.label, this.color, this.tint);

  final String id;
  final String label;
  final Color color;
  final Color tint;

  /// The line it writes.
  String get prefix => '$label:';

  static const all = [
    JournalTemplate(
      'menguras',
      'Yang menguras',
      AppColors.lineDrain,
      AppColors.lineDrainSoft,
    ),
    JournalTemplate(
      'ngebantu',
      'Yang ngebantu',
      AppColors.lineHelp,
      AppColors.lineHelpSoft,
    ),
    JournalTemplate(
      'syukur',
      'Yang aku syukuri',
      AppColors.lineGrateful,
      AppColors.lineGratefulSoft,
    ),
    JournalTemplate(
      'muter',
      'Yang muter di kepala',
      AppColors.lineLoop,
      AppColors.lineLoopSoft,
    ),
  ];

  static JournalTemplate? byId(String? id) {
    for (final template in all) {
      if (template.id == id) return template;
    }
    return null;
  }

  /// False when [content] is only template lines nobody has finished.
  static bool hasOwnWords(String content) {
    var rest = content;
    for (final template in all) {
      rest = rest.replaceAll(template.prefix, '');
    }
    return rest.trim().isNotEmpty;
  }

  /// [content] with each template's line opener in its own colour.
  static TextSpan span(String content, TextStyle? style) {
    final openers = RegExp(
      '^(${all.map((t) => RegExp.escape(t.prefix)).join('|')})',
      multiLine: true,
    );
    final children = <TextSpan>[];
    var from = 0;
    for (final match in openers.allMatches(content)) {
      final template = all.firstWhere((t) => t.prefix == match[0]);
      children
        ..add(TextSpan(text: content.substring(from, match.start)))
        ..add(
          TextSpan(
            text: match[0],
            style: TextStyle(
              color: template.color,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      from = match.end;
    }
    children.add(TextSpan(text: content.substring(from)));
    return TextSpan(style: style, children: children);
  }

  /// The templates whose line opens a line of [content].
  static List<JournalTemplate> usedIn(String content) {
    final lines = content.split('\n').map((line) => line.trimLeft());
    return [
      for (final template in all)
        if (lines.any((line) => line.startsWith(template.prefix))) template,
    ];
  }
}
