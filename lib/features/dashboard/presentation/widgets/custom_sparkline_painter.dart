import 'package:flutter/material.dart';

/// Custom painter to render the rising sales sparkline trend graph.
class CustomSparklinePainter extends CustomPainter {
  final List<double> points;
  final Color lineColor;
  final double strokeWidth;

  const CustomSparklinePainter({
    required this.points,
    this.lineColor = Colors.white,
    this.strokeWidth = 2.8,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final minVal = points.reduce((curr, next) => curr < next ? curr : next);
    final maxVal = points.reduce((curr, next) => curr > next ? curr : next);
    final range = (maxVal - minVal) == 0 ? 1.0 : (maxVal - minVal);

    final path = Path();
    final stepX = size.width / (points.length - 1);

    for (int i = 0; i < points.length; i++) {
      final normalizedY = (points[i] - minVal) / range;
      // Invert Y because canvas Y increases downwards
      final x = i * stepX;
      final y = size.height - (normalizedY * (size.height - 8)) - 4;

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomSparklinePainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.lineColor != lineColor;
  }
}
