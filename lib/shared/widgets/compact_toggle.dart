import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';

/// A small line that opens detail the reader did not ask for yet, such as
/// sources or a feedback form.
class CompactToggle extends StatelessWidget {
  const CompactToggle({
    super.key,
    required this.label,
    required this.open,
    required this.onTap,
  });

  final String label;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      expanded: open,
      child: TextButton(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.muted,
          textStyle: Theme.of(context).textTheme.labelSmall,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(0, 36),
        ),
        onPressed: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label),
            const SizedBox(width: 2),
            RotatedBox(
              quarterTurns: open ? 2 : 0,
              child: const Icon(AppIcons.caretDown, size: 16),
            ),
          ],
        ),
      ),
    );
  }
}
