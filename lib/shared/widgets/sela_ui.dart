import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import 'soft_icon_button.dart';

/// The day's heading. Wrap one phrase in `*asterisks*` to write it in cobalt.
class AccentHeading extends StatelessWidget {
  const AccentHeading(this.text, {super.key, this.style, this.accent});

  final String text;
  final TextStyle? style;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final parts = text.split('*');
    return Semantics(
      header: true,
      child: Text.rich(
        TextSpan(
          children: [
            for (var i = 0; i < parts.length; i++)
              TextSpan(
                text: parts[i],
                style: i.isOdd
                    ? TextStyle(color: accent ?? AppColors.primary)
                    : null,
              ),
          ],
        ),
        style: style ?? Theme.of(context).textTheme.headlineMedium,
      ),
    );
  }
}

/// Back on the left, an optional label in the middle, actions on the right.
class TopBar extends StatelessWidget {
  const TopBar({super.key, this.onBack, this.center, this.actions = const []});

  final VoidCallback? onBack;
  final Widget? center;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 2),
        child: Row(
          children: [
            SoftIconButton(
              icon: AppIcons.arrowBack,
              tooltip: 'Kembali',
              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: Center(
                child: DefaultTextStyle.merge(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                  child: center ?? const SizedBox.shrink(),
                ),
              ),
            ),
            if (actions.isEmpty) const SizedBox(width: 48) else ...actions,
          ],
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action, this.onAction});

  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(text, style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
        if (action != null)
          TextButton(onPressed: onAction, child: Text(action!)),
      ],
    );
  }
}

/// The cobalt tile that dates an entry.
class DateTile extends StatelessWidget {
  const DateTile(this.date, {super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context);
    return Container(
      width: scale.scale(46),
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${date.day}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              height: 1.1,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            DateFormat('MMM', 'id_ID').format(date),
            style: const TextStyle(
              color: Color(0xE6FFFFFF),
              fontSize: 11,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
