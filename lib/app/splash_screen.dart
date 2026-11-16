import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../shared/widgets/dawn_background.dart';
import '../shared/widgets/soft_orb.dart';
import 'theme/app_colors.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SoftOrb(
                size: 132,
                colors: [AppColors.lavender, AppColors.peach],
              ),
              const SizedBox(height: 26),
              Text(
                AppConfig.appName,
                style: theme.textTheme.displaySmall?.copyWith(letterSpacing: 4),
              ),
              const SizedBox(height: 8),
              Text(
                'A space to understand yourself.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 30),
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
