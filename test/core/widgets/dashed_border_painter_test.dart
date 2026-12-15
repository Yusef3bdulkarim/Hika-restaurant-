import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/widgets/dashed_border_painter.dart';

/// Keeps the drawn path, to check where the line really is.
class _PathCanvas extends Fake implements Canvas {
  late Path path;

  @override
  void drawPath(Path path, Paint paint) => this.path = path;
}

void main() {
  group('dashPath', () {
    Path line(double length) => Path()
      ..moveTo(0, 0)
      ..lineTo(length, 0);

    test('should cut the line into dashes with gaps when it is longer', () {
      // Act
      final dashes = dashPath(line(20), dash: 6, gap: 4).computeMetrics();

      // Assert: 0-6 and 10-16.
      expect(dashes.map((m) => m.length), [6, 6]);
    });

    test('should end at the line end when the last dash does not fit', () {
      // Act
      final dashes = dashPath(line(13), dash: 6, gap: 4);

      // Assert
      expect(dashes.getBounds().right, 13);
    });
  });

  group('DashedBorderPainter', () {
    const painter = DashedBorderPainter(
      color: Colors.red,
      radius: 10,
      strokeWidth: 2,
    );

    test('should draw one stroke with the given color and width', () {
      // Assert
      expect(
        (Canvas canvas) => painter.paint(canvas, const Size(100, 40)),
        paints..path(
          color: Colors.red,
          style: PaintingStyle.stroke,
          strokeWidth: 2,
        ),
      );
    });

    Path drawn() {
      final canvas = _PathCanvas();
      painter.paint(canvas, const Size(100, 40));
      return canvas.path;
    }

    test('should keep the line inside the box', () {
      // Assert: inset by half of the 2 px stroke.
      expect(drawn().getBounds(), const Rect.fromLTRB(1, 1, 99, 39));
    });

    test('should round the corners by the radius', () {
      // Act
      const corner = Offset(1, 1);
      final distances = [
        for (final dash in drawn().computeMetrics())
          for (var d = 0.0; d <= dash.length; d += 0.5)
            (dash.getTangentForOffset(d)!.position - corner).distance,
      ];

      // Assert: an arc of radius 10 passes 10 * (sqrt(2) - 1) = 4.14 away.
      final nearest = distances.reduce((a, b) => a < b ? a : b);
      expect(nearest, closeTo(4.14, 0.3));
    });

    test('should repaint only when a value changes', () {
      // Arrange
      DashedBorderPainter copy({
        Color color = Colors.red,
        double radius = 10,
        double strokeWidth = 2,
      }) => DashedBorderPainter(
        color: color,
        radius: radius,
        strokeWidth: strokeWidth,
      );

      // Assert
      expect(copy().shouldRepaint(painter), isFalse);
      expect(copy(color: Colors.blue).shouldRepaint(painter), isTrue);
      expect(copy(radius: 12).shouldRepaint(painter), isTrue);
      expect(copy(strokeWidth: 1).shouldRepaint(painter), isTrue);
    });
  });
}
