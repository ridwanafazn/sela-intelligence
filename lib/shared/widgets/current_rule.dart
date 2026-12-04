import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// A short piece of the thread: a flat line in the accent colour.
class CurrentRule extends StatelessWidget {
  const CurrentRule({
    super.key,
    this.width = 42,
    this.height = 3,
    this.radius = 2,
  });

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
