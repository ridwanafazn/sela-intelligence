import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// The flat page ground.
class DawnBackground extends StatelessWidget {
  const DawnBackground({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: Padding(padding: padding, child: child),
    );
  }
}
