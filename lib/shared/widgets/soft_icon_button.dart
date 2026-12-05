import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// A round white button: 40 dp to the eye, 48 dp to the finger.
class SoftIconButton extends StatelessWidget {
  const SoftIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.danger = false,
    this.color,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final bool danger;
  final Color? color;

  static ButtonStyle get style => IconButton.styleFrom(
    fixedSize: const Size(40, 40),
    minimumSize: const Size(40, 40),
    padding: EdgeInsets.zero,
    tapTargetSize: MaterialTapTargetSize.padded,
    backgroundColor: AppColors.surface,
    disabledBackgroundColor: AppColors.surface,
    shadowColor: AppShadows.color,
    elevation: 3,
  );

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      iconSize: 20,
      style: style,
      color: color ?? (danger ? AppColors.error : AppColors.primary),
      icon: Icon(icon),
    );
  }
}
