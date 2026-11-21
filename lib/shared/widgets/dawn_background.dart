import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'soft_orb.dart';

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
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.auroraGradient),
      child: Stack(
        children: [
          Positioned(
            top: -92,
            right: -70,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.55,
                child: SoftOrb(
                  size: 240,
                  colors: const [AppColors.sky, AppColors.ice],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -110,
            left: -90,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.35,
                child: SoftOrb(
                  size: 250,
                  colors: const [AppColors.violet, AppColors.primaryContainer],
                ),
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}
