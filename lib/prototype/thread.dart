import 'package:flutter/material.dart';

/// One stretch of the thread beside a source: a slightly slack line with a
/// knot level with the date. [progress] draws it in once.
class ThreadSegment extends CustomPainter {
  const ThreadSegment({
    required this.color,
    required this.ground,
    required this.first,
    required this.last,
    required this.sway,
    required this.progress,
    this.knotY = 13,
  });

  final Color color, ground;
  final bool first, last;
  final double sway, progress;

  /// Distance from the top to the middle of the first line of text.
  final double knotY;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final path = Path();
    if (!first) {
      path
        ..moveTo(x, 0)
        ..lineTo(x, knotY);
    }
    if (!last) {
      path
        ..moveTo(x, knotY)
        ..quadraticBezierTo(
          x + sway,
          (knotY + size.height) / 2,
          x,
          size.height,
        );
    }
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), line);
    }
    canvas
      ..drawCircle(Offset(x, knotY), 5, Paint()..color = ground)
      ..drawCircle(Offset(x, knotY), 3.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(ThreadSegment old) =>
      old.progress != progress || old.color != color;
}

/// The same thread laid across a week, tying the days that have a page.
class WeekThread extends CustomPainter {
  const WeekThread({required this.written, required this.color});

  /// Indexes 0..6 of the days with at least one entry, ascending.
  final List<int> written;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (written.isEmpty) return;
    double x(int day) => (day + 0.5) * size.width / 7;
    final y = size.height / 2;
    final path = Path()..moveTo(x(written.first), y);
    for (var i = 1; i < written.length; i++) {
      final from = x(written[i - 1]);
      final to = x(written[i]);
      path.quadraticBezierTo((from + to) / 2, y + 8, to, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    for (final day in written) {
      canvas.drawCircle(Offset(x(day), y), 3.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(WeekThread old) =>
      old.color != color || old.written.length != written.length;
}
