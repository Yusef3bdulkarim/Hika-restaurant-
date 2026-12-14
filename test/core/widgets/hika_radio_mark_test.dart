import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_radio_mark.dart';

void main() {
  const colors = HikaColors.light;

  Future<void> pump(WidgetTester tester, HikaRadioMark mark) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          home: Center(child: mark),
        ),
      );

  // Containers in build order: ring, then the dot when selected.
  Iterable<Container> containers(WidgetTester tester) =>
      tester.widgetList<Container>(
        find.descendant(
          of: find.byType(HikaRadioMark),
          matching: find.byType(Container),
        ),
      );

  BoxDecoration ring(WidgetTester tester) =>
      containers(tester).first.decoration! as BoxDecoration;

  group('HikaRadioMark', () {
    testWidgets('should draw a primary ring and dot when selected', (
      tester,
    ) async {
      // Act
      await pump(tester, const HikaRadioMark(selected: true));

      // Assert
      expect(ring(tester).border, Border.all(color: colors.primary, width: 2));
      final dot = containers(tester).elementAt(1).decoration! as BoxDecoration;
      expect(dot.color, colors.primary);
    });

    testWidgets('should draw an input ring and no dot when not selected', (
      tester,
    ) async {
      // Act
      await pump(tester, const HikaRadioMark(selected: false));

      // Assert
      expect(
        ring(tester).border,
        Border.all(color: colors.borderInput, width: 2),
      );
      expect(containers(tester), hasLength(1));
    });

    testWidgets('should draw a light ring when disabled', (tester) async {
      // Act
      await pump(tester, const HikaRadioMark(selected: false, enabled: false));

      // Assert
      expect(ring(tester).border, Border.all(color: colors.border, width: 2));
    });

    testWidgets('should fill the ring with the surface color when it builds', (
      tester,
    ) async {
      // Act
      await pump(tester, const HikaRadioMark(selected: false));

      // Assert
      expect(ring(tester).color, colors.surface);
    });

    testWidgets('should be 22 square when it builds', (tester) async {
      // Act
      await pump(tester, const HikaRadioMark(selected: false));

      // Assert
      expect(tester.getSize(find.byType(HikaRadioMark)), const Size(22, 22));
    });
  });
}
