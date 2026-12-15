import 'package:flutter/rendering.dart';

/// [source] cut into dashes, ready to be drawn as a stroke.
Path dashPath(Path source, {required double dash, required double gap}) {
  final dashes = Path();
  for (final metric in source.computeMetrics()) {
    for (var d = 0.0; d < metric.length; d += dash + gap) {
      dashes.addPath(metric.extractPath(d, d + dash), Offset.zero);
    }
  }
  return dashes;
}

/// Dashed rounded border: the unavailable chip, the promo code box.
class DashedBorderPainter extends CustomPainter {
  const DashedBorderPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
  });

  final Color color;
  final double radius;
  final double strokeWidth;

  static const _dash = 4.0;
  static const _gap = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    // Inset by half the stroke so the line sits inside the box, like a CSS border.
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    final outline = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    canvas.drawPath(
      dashPath(outline, dash: _dash, gap: _gap),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
  }

  @override
  bool shouldRepaint(DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.radius != radius ||
      oldDelegate.strokeWidth != strokeWidth;
}
