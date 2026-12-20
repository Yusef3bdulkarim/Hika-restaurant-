import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_toggle_chip.dart';

void main() {
  const colors = HikaColors.light;
  const label = 'الطعم';

  void noop() {}

  Future<void> pump(WidgetTester tester, HikaToggleChip chip) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Center(child: chip),
          ),
        ),
      );

  Finder check() =>
      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == HikaIcons.check);

  group('HikaToggleChip', () {
    testWidgets('should show check icon when selected', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaToggleChip(label: label, selected: true, onTap: noop),
      );

      // Assert
      expect(check(), findsOneWidget);
      expect(tester.widget<HikaIcon>(check()).color, colors.primaryDeep);
    });

    testWidgets('should not show check icon when not selected', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaToggleChip(label: label, selected: false, onTap: noop),
      );

      // Assert
      expect(check(), findsNothing);
    });

    testWidgets('should use tint bg and 1.5 primary border when selected', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaToggleChip(label: label, selected: true, onTap: noop),
      );

      // Assert
      final box =
          tester.widget<Container>(find.byType(Container)).decoration!
              as BoxDecoration;
      expect(box.color, colors.primaryTint);
      expect(box.border, Border.all(color: colors.primary, width: 1.5));
      final style = tester.widget<Text>(find.text(label)).style!;
      expect(style.color, colors.primaryDeep);
      expect(style.fontWeight, FontWeight.w600);
    });

    testWidgets('should be 48 high', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaToggleChip(label: label, selected: false, onTap: noop),
      );

      // Assert
      expect(tester.getSize(find.byType(HikaToggleChip)).height, 48);
    });

    testWidgets('should call onTap when tapped', (tester) async {
      // Arrange
      var taps = 0;
      await pump(
        tester,
        HikaToggleChip(label: label, selected: false, onTap: () => taps++),
      );

      // Act
      await tester.tap(find.text(label));

      // Assert
      expect(taps, 1);
    });

    testWidgets('should expose checked semantics when selected', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        HikaToggleChip(label: label, selected: true, onTap: noop),
      );

      // Assert: pick-many, so not in a mutually exclusive group.
      expect(
        tester.getSemantics(find.byType(HikaToggleChip)),
        isSemantics(
          label: label,
          isButton: true,
          hasCheckedState: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: false,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should be read as a radio when exclusive', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        HikaToggleChip(
          label: label,
          selected: true,
          onTap: noop,
          exclusive: true,
        ),
      );

      // Assert
      expect(
        tester.getSemantics(find.byType(HikaToggleChip)),
        isSemantics(
          label: label,
          hasCheckedState: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });
  });
}
