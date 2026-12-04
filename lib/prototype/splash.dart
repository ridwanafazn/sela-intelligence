import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'tone.dart';

/// The mark assembles itself: two slivers fly in, stand upright, then unfold
/// into the two pages of the launcher icon, leaving the interval (sela).
/// Always drawn on the Android launch colour so there is no seam.
class SplashIntro extends StatefulWidget {
  const SplashIntro({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<SplashIntro> createState() => _SplashIntroState();
}

class _SplashIntroState extends State<SplashIntro>
    with SingleTickerProviderStateMixin {
  late final _play = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // With "Remove animations" on, the finished mark shows and we move on.
    final still = MediaQuery.disableAnimationsOf(context);
    // Start after the first frame, so no motion is lost while the engine warms.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (!still) await _play.forward();
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _play.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const tone = Tone.day;
    final still = MediaQuery.disableAnimationsOf(context);
    return ColoredBox(
      color: tone.ground,
      child: AnimatedBuilder(
        animation: _play,
        builder: (context, _) {
          final t = still ? 1.0 : _play.value;
          final word = _phase(t, 0.62, 0.86, Curves.easeOutCubic);
          return Center(
            child: Semantics(
              label: 'SELA',
              excludeSemantics: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomPaint(
                    size: const Size.square(148),
                    painter: _Mark(
                      color: tone.ink,
                      travel: _phase(t, 0.06, 0.46, Curves.easeOutCubic),
                      unfold: _phase(t, 0.40, 0.72, Curves.easeOutBack),
                    ),
                  ),
                  Opacity(
                    opacity: word,
                    child: Transform.translate(
                      offset: Offset(0, 8 * (1 - word)),
                      child: Text(
                        'SELA',
                        textScaler: TextScaler.noScaling,
                        style: tone
                            .text(20, weight: 600)
                            .copyWith(
                              letterSpacing: 6 + 8 * (1 - word),
                              decoration: TextDecoration.none,
                            ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static double _phase(double t, double begin, double end, Curve curve) =>
      curve.transform(((t - begin) / (end - begin)).clamp(0.0, 1.0));
}

/// Same geometry as tool/generate_app_icon.py, on its 1024 canvas.
class _Mark extends CustomPainter {
  const _Mark({
    required this.color,
    required this.travel,
    required this.unfold,
  });

  final Color color;
  final double travel, unfold;

  static Offset _icon(double x, double y) =>
      Offset(512 + (x - 512) * 1.22, 512 + (y - 512) * 1.22);

  /// Left page, and where each corner sits while the page is still closed.
  static final _open = [
    _icon(300, 356),
    _icon(476, 292),
    _icon(490, 340),
    _icon(490, 684),
    _icon(476, 732),
    _icon(300, 668),
  ];
  static final _innerX = _icon(490, 0).dx;
  static final _top = _icon(0, 340).dy;
  static final _bottom = _icon(0, 684).dy;

  Path _page() {
    final points = [
      for (var i = 0; i < _open.length; i++)
        Offset(
          _innerX + (_open[i].dx - _innerX) * math.max(unfold, 0.09),
          (i < 3 ? _top : _bottom) +
              (_open[i].dy - (i < 3 ? _top : _bottom)) * unfold,
        ),
    ];
    return _rounded(points, 26);
  }

  static Path _rounded(List<Offset> p, double radius) {
    final path = Path();
    for (var i = 0; i < p.length; i++) {
      final here = p[i];
      Offset toward(Offset other) {
        final edge = other - here;
        final length = edge.distance;
        if (length == 0) return here;
        return here + edge / length * math.min(radius, length / 2);
      }

      final a = toward(p[(i - 1 + p.length) % p.length]);
      final b = toward(p[(i + 1) % p.length]);
      i == 0 ? path.moveTo(a.dx, a.dy) : path.lineTo(a.dx, a.dy);
      path.quadraticBezierTo(here.dx, here.dy, b.dx, b.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (travel == 0) return;
    canvas.scale(size.width / 1024);
    final paint = Paint()
      ..color = color.withValues(alpha: math.min(travel * 3, 1));
    final page = _page();
    final away = 1 - travel;
    for (final side in const [1.0, -1.0]) {
      canvas.save();
      // The right page is the left one mirrored.
      if (side < 0) {
        canvas
          ..translate(1024, 0)
          ..scale(-1, 1);
      }
      // Fly in from outside, tumbling, and stand upright on arrival.
      canvas
        ..translate(_innerX - 360 * away, 512 + side * 300 * away)
        ..rotate(side * -1.4 * away)
        ..translate(-_innerX, -512)
        ..drawPath(page, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Mark old) =>
      old.travel != travel || old.unfold != unfold || old.color != color;
}
