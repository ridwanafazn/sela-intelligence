import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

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
        gradient: width < height
            ? AppColors.currentVerticalGradient
            : AppColors.currentGradient,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
