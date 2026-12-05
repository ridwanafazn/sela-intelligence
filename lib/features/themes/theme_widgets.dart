import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import 'theme_models.dart';

/// The days the pattern views cover: four whole weeks, Monday first.
class ThemeWindow {
  ThemeWindow(DateTime today)
    : today = DateUtils.dateOnly(today),
      start = DateUtils.addDaysToDate(
        DateUtils.dateOnly(today),
        1 - today.weekday - 21,
      );

  static const days = 28;

  final DateTime today;
  final DateTime start;

  DateTime day(int index) => DateUtils.addDaysToDate(start, index);

  DateTime get end => day(days - 1);

  String get startLabel => DateFormat('d MMM', 'id_ID').format(start);
}

String shortDate(DateTime date) => DateFormat('d MMM', 'id_ID').format(date);

/// One cell for each of the 28 days; the days written about are filled.
class ThemeStrip extends StatelessWidget {
  const ThemeStrip({
    super.key,
    required this.marks,
    required this.window,
    required this.hue,
    this.onDeep = false,
  });

  final List<ThemeMark> marks;
  final ThemeWindow window;
  final ThemeHue hue;
  final bool onDeep;

  @override
  Widget build(BuildContext context) {
    final written = {for (final mark in marks) DateUtils.dateOnly(mark.date)};
    final empty = onDeep ? AppColors.deep2 : AppColors.background;
    final count = [
      for (var i = 0; i < ThemeWindow.days; i++)
        if (written.contains(window.day(i))) 1,
    ].length;
    return Semantics(
      label: 'Ditulis pada $count hari dalam 4 minggu.',
      child: SizedBox(
        height: onDeep ? 16 : 12,
        child: Row(
          children: [
            for (var i = 0; i < ThemeWindow.days; i++)
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    color: written.contains(window.day(i))
                        ? hue.fill
                        : window.day(i).isAfter(window.today)
                        ? empty.withValues(alpha: 0.4)
                        : empty,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The navy card on the home screen.
class PatternCard extends StatelessWidget {
  const PatternCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.soft,
      ),
      child: Material(
        color: AppColors.deep,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: Colors.white),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

/// A label on the left, a quieter fact on the right.
class PatternHead extends StatelessWidget {
  const PatternHead(this.left, this.right, {super.key});

  final String left;
  final String right;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        children: [
          Text(
            left,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          Text(
            right,
            style: const TextStyle(fontSize: 13, color: AppColors.onDeepMuted),
          ),
        ],
      ),
    );
  }
}

/// One theme inside the navy card: its name, how often, and its days.
class PatternRow extends StatelessWidget {
  const PatternRow({
    super.key,
    required this.name,
    required this.detail,
    required this.marks,
    required this.window,
    required this.hue,
    this.onTap,
  });

  final String name;
  final String detail;
  final List<ThemeMark> marks;
  final ThemeWindow window;
  final ThemeHue hue;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.deepLine)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 12,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  detail,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onDeepMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ThemeStrip(marks: marks, window: window, hue: hue, onDeep: true),
          ],
        ),
      ),
    );
  }
}

/// Asks for a theme name. Returns null when the user cancels.
Future<String?> askThemeName(
  BuildContext context, {
  required String title,
  String initial = '',
  String action = 'Simpan',
  List<String> suggestions = const [],
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _NameDialog(
      title: title,
      initial: initial,
      action: action,
      suggestions: suggestions,
    ),
  );
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.initial,
    required this.action,
    required this.suggestions,
  });

  final String title;
  final String initial;
  final String action;
  final List<String> suggestions;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit([String? picked]) {
    final name = (picked ?? _controller.text).trim();
    if (name.isNotEmpty) Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              maxLength: 40,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: const InputDecoration(labelText: 'Nama topik'),
            ),
            if (widget.suggestions.isNotEmpty)
              Wrap(
                spacing: 8,
                children: [
                  for (final name in widget.suggestions.take(6))
                    ActionChip(
                      label: Text(name),
                      onPressed: () => _submit(name),
                    ),
                ],
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.action)),
      ],
    );
  }
}
