import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// The launcher mark: two pages around an interval (sela). Same geometry as
/// tool/generate_app_icon.py, on its 1024 canvas.
///
/// [travel] and [unfold] drive the splash: two slivers fly in, stand upright,
/// then open into the pages. Both at 1 is the finished mark.
class SelaMark extends StatelessWidget {
  const SelaMark({
    super.key,
    required this.size,
    this.color = AppColors.primary,
    this.travel = 1,
    this.unfold = 1,
  });

  final double size;
  final Color color;
  final double travel, unfold;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _MarkPainter(color, travel, unfold),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.color, this.travel, this.unfold);

  final Color color;
  final double travel, unfold;

  static Offset _icon(double x, double y) =>
      Offset(512 + (x - 512) * 1.22, 512 + (y - 512) * 1.22);

  /// Left page, corner by corner.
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
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final here = points[i];
      Offset toward(Offset other) {
        final edge = other - here;
        final length = edge.distance;
        if (length == 0) return here;
        return here + edge / length * math.min(26, length / 2);
      }

      final a = toward(points[(i - 1 + points.length) % points.length]);
      final b = toward(points[(i + 1) % points.length]);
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
      canvas
        ..translate(_innerX - 360 * away, 512 + side * 300 * away)
        ..rotate(side * -1.4 * away)
        ..translate(-_innerX, -512)
        ..drawPath(page, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.travel != travel || old.unfold != unfold || old.color != color;
}
