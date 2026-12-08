import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// The launcher mark: a comma, where you stop for a moment and then keep
/// writing. Same geometry as tool/generate_app_icon.py, on its 1024 canvas.
///
/// [head] and [tail] drive the splash: the round head appears, then the tail
/// sweeps down into place. Both at 1 is the finished mark.
class SelaMark extends StatelessWidget {
  const SelaMark({
    super.key,
    required this.size,
    this.color = AppColors.primary,
    this.head = 1,
    this.tail = 1,
  });

  final double size;
  final Color color;
  final double head, tail;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _MarkPainter(color, head, tail),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.color, this.head, this.tail);

  final Color color;
  final double head, tail;

  static const _center = Offset(512, 420);
  static const _radius = 140.0;

  /// The mark spans y 280 to 800 on the icon canvas; standing alone it is
  /// centred on its own box rather than on the icon.
  static const _lift = 28.0;

  static final Path _tail = Path()
    ..moveTo(652, 420)
    ..cubicTo(652, 600, 600, 720, 452, 800)
    ..cubicTo(500, 740, 520, 680, 514, 560)
    ..arcToPoint(
      const Offset(652, 420),
      radius: const Radius.circular(_radius),
      clockwise: false,
    )
    ..close();

  static final Path _whole = Path.combine(
    PathOperation.union,
    Path()..addOval(Rect.fromCircle(center: _center, radius: _radius)),
    _tail,
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (head <= 0) return;
    canvas
      ..scale(size.width / 1024)
      ..translate(0, -_lift);
    if (head == 1 && tail == 1) {
      // One path when settled, so no seam shows where head and tail meet.
      canvas.drawPath(_whole, Paint()..color = color);
      return;
    }
    canvas.drawCircle(_center, _radius * head, Paint()..color = color);
    if (tail <= 0) return;
    canvas
      ..save()
      // The tail swings in around the head's lower right.
      ..translate(560, 470)
      ..rotate(-70 * math.pi / 180 * (1 - tail))
      ..translate(-560, -470)
      ..drawPath(
        _tail,
        Paint()..color = color.withValues(alpha: math.min(tail * 2.5, 1)),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.head != head || old.tail != tail || old.color != color;
}
