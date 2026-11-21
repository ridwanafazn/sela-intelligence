import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class SoftOrb extends StatelessWidget {
  const SoftOrb({
    super.key,
    required this.size,
    this.colors = const [AppColors.sky, AppColors.ice],
  });

  final double size;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final palette = colors.length >= 2 ? colors : [colors.first, colors.first];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.first, palette.last],
        ),
      ),
    );
  }
}
