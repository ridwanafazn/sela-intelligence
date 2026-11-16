import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class SoftOrb extends StatelessWidget {
  const SoftOrb({
    super.key,
    required this.size,
    this.colors = const [AppColors.peach, AppColors.rose],
  });

  final double size;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final palette = colors.length >= 2 ? colors : [colors.first, colors.first];
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-0.35, -0.45),
                radius: 0.95,
                colors: [
                  Colors.white.withValues(alpha: 0.55),
                  palette.first,
                  palette.last,
                ],
                stops: const [0, 0.38, 1],
              ),
              boxShadow: [
                BoxShadow(
                  color: palette.last.withValues(alpha: 0.28),
                  blurRadius: size * 0.45,
                  offset: Offset(0, size * 0.16),
                ),
              ],
            ),
          ),
          Positioned(
            left: size * 0.2,
            top: size * 0.15,
            child: Container(
              width: size * 0.2,
              height: size * 0.2,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.35),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
