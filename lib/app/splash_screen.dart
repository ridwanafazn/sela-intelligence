import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../shared/widgets/sela_mark.dart';
import 'theme/app_colors.dart';

/// Flips to true once the splash intro has played, so the router waits for it.
final splashDoneProvider = Provider<ValueNotifier<bool>>((ref) {
  final done = ValueNotifier<bool>(false);
  ref.onDispose(done.dispose);
  return done;
});

/// The mark forms: the comma's head appears, its tail sweeps down into place,
/// then the name follows.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1600),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _finish();
      });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_intro.isAnimating || _intro.isCompleted) return;
    // With "Remove animations" on, the finished mark shows and we move on.
    if (MediaQuery.of(context).disableAnimations) {
      _intro.value = 1;
      _finish();
    } else {
      _intro.forward();
    }
  }

  void _finish() {
    // Deferred so the router never rebuilds in the middle of a frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(splashDoneProvider).value = true;
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  double _phase(double begin, double end, Curve curve) =>
      curve.transform(((_intro.value - begin) / (end - begin)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The Android launch colour, so there is no seam.
      backgroundColor: const Color(0xFFF6F7FB),
      body: Center(
        child: Semantics(
          label: AppConfig.appName,
          excludeSemantics: true,
          child: AnimatedBuilder(
            animation: _intro,
            builder: (context, _) {
              final word = _phase(0.62, 0.92, Curves.easeOutCubic);
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SelaMark(
                    size: 148,
                    head: _phase(0.04, 0.42, Curves.easeOutBack),
                    tail: _phase(0.34, 0.74, Curves.easeOutBack),
                  ),
                  Opacity(
                    opacity: word,
                    child: Transform.translate(
                      offset: Offset(0, 8 * (1 - word)),
                      child: Text(
                        AppConfig.appName,
                        textScaler: TextScaler.noScaling,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: AppColors.ink,
                              letterSpacing: 6 + 8 * (1 - word),
                            ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
