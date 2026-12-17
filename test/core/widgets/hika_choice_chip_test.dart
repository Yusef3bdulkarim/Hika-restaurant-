import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/dashed_border_painter.dart';
import 'package:hika_app/core/widgets/hika_choice_chip.dart';

void main() {
  const colors = HikaColors.light;
  const label = 'متوسط';
  const caption = '200 ج.م';

  void noop() {}

  Future<void> pump(WidgetTester tester, HikaChoiceChip chip) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Center(child: SizedBox(width: 110, child: chip)),
          ),
        ),
      );

  BoxDecoration decoration(WidgetTester tester) =>
      tester
              .widget<Container>(
                find.descendant(
                  of: find.byType(HikaChoiceChip),
                  matching: find.byType(Container),
                ),
              )
              .decoration!
          as BoxDecoration;

  Color? textColor(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color;

  group('HikaChoiceChip', () {
    testWidgets('should use tint bg and 1.5 primary border when selected', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaChoiceChip(label: label, selected: true, onTap: noop),
      );

      // Assert
      final box = decoration(tester);
      expect(box.color, colors.primaryTint);
      expect(box.border, Border.all(color: colors.primary, width: 1.5));
      final style = tester.widget<Text>(find.text(label)).style!;
      expect(style.color, colors.primaryDeep);
      expect(style.fontWeight, FontWeight.w600);
    });

    testWidgets(
      'should use 1 borderStrong border on surface when not selected',
      (tester) async {
        // Arrange + Act
        await pump(
          tester,
          HikaChoiceChip(label: label, selected: false, onTap: noop),
        );

        // Assert
        final box = decoration(tester);
        expect(box.color, colors.surface);
        expect(box.border, Border.all(color: colors.borderStrong));
        expect(textColor(tester, label), colors.textPrimary);
      },
    );

    testWidgets(
      'should use dashed border and disabled label when onTap is null',
      (tester) async {
        // Arrange + Act
        await pump(
          tester,
          const HikaChoiceChip(
            label: 'صغير',
            caption: 'غير متاح',
            selected: false,
            onTap: null,
          ),
        );

        // Assert: no solid border; the painter draws the border color as a stroke.
        final box = decoration(tester);
        expect(box.border, isNull);
        expect(box.color, colors.background);
        expect(
          find.descendant(
            of: find.byType(HikaChoiceChip),
            matching: find.byType(CustomPaint),
          ),
          paints..path(
            color: colors.border,
            style: PaintingStyle.stroke,
            strokeWidth: 1,
          ),
        );
        expect(textColor(tester, 'صغير'), colors.textDisabled);
        expect(textColor(tester, 'غير متاح'), colors.textSecondary);
      },
    );

    testWidgets('should round the dashed border like the chip', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaChoiceChip(label: label, selected: false, onTap: null),
      );

      // Assert
      final paint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(HikaChoiceChip),
          matching: find.byType(CustomPaint),
        ),
      );
      final painter = paint.foregroundPainter! as DashedBorderPainter;
      expect(
        BorderRadius.circular(painter.radius),
        decoration(tester).borderRadius,
      );
    });

    testWidgets('should be disabled with no tap action when unavailable', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        const HikaChoiceChip(label: label, selected: false, onTap: null),
      );

      // Assert
      expect(
        tester.getSemantics(find.byType(HikaChoiceChip)),
        isSemantics(
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should call onTap when available and tapped', (tester) async {
      // Arrange
      var taps = 0;
      await pump(
        tester,
        HikaChoiceChip(label: label, selected: false, onTap: () => taps++),
      );

      // Act
      await tester.tap(find.text(label));

      // Assert
      expect(taps, 1);
    });

    testWidgets('should be 48 high without caption', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaChoiceChip(label: label, selected: false, onTap: noop),
      );

      // Assert
      expect(tester.getSize(find.byType(HikaChoiceChip)).height, 48);
    });

    testWidgets('should be 64 high with caption', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaChoiceChip(
          label: label,
          caption: caption,
          selected: false,
          onTap: noop,
        ),
      );

      // Assert
      expect(tester.getSize(find.byType(HikaChoiceChip)).height, 64);
    });

    testWidgets('should read label and caption as one node', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(
        tester,
        HikaChoiceChip(
          label: label,
          caption: caption,
          selected: true,
          onTap: noop,
        ),
      );

      // Assert
      expect(
        tester.getSemantics(find.byType(HikaChoiceChip)),
        isSemantics(
          label: '$label\n$caption',
          isButton: true,
          hasCheckedState: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should not read as checked when selected but unavailable', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act: a picked slot that became full.
      await pump(
        tester,
        const HikaChoiceChip(
          label: label,
          caption: 'مكتمل',
          selected: true,
          onTap: null,
        ),
      );

      // Assert
      expect(
        tester.getSemantics(find.byType(HikaChoiceChip)),
        isSemantics(
          label: '$label\nمكتمل',
          isButton: true,
          hasCheckedState: true,
          isChecked: false,
          isInMutuallyExclusiveGroup: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      semantics.dispose();
    });
  });
}
