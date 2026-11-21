import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class SoftIconButton extends StatelessWidget {
  const SoftIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.danger = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.error : AppColors.primary;
    final button = Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Icon(icon, size: 19, color: color),
        ),
      ),
    );
    final semantics = Semantics(button: true, label: tooltip, child: button);
    if (tooltip == null) {
      return button;
    }
    return Tooltip(
      message: tooltip!,
      excludeFromSemantics: true,
      child: semantics,
    );
  }
}
