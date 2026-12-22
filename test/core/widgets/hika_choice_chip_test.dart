import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_fonts.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/dashed_border_painter.dart';
import 'package:hika_app/core/widgets/hika_choice_chip.dart';

void main() {
  const colors = HikaColors.light;
  const label = 'متوسط';
  const caption = '200 ج.م';
  const slot = '10:00 – 10:30 م';
  const midnightSlot = '11:30 م – 12:00 ص';

  void noop() {}

  // The real font: the widths decide what stays on one line.
  setUpAll(() async {
    final loader = FontLoader(HikaFonts.readex);
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/ReadexPro-$weight.ttf'));
    }
    await loader.load();
  });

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

  /// Three slots in a row, 8 apart, as the time sheet lays them out.
  Future<void> pumpSlotRow(
    WidgetTester tester, {
    double width = 360,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
            child: SizedBox(
              width: width,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Expanded(
                    child: HikaChoiceChip.slot(
                      label: slot,
                      selected: true,
                      onTap: noop,
                    ),
                  ),
                  Expanded(
                    child: HikaChoiceChip.slot(
                      label: midnightSlot,
                      selected: false,
                      onTap: noop,
                    ),
                  ),
                  const Expanded(
                    child: HikaChoiceChip.slot(
                      label: '12:00 – 12:30 ص',
                      selected: false,
                      onTap: null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// Lines of a text, from its height and line height.
  int lines(WidgetTester tester, String text) {
    final style = tester.widget<Text>(find.text(text)).style!;
    final lineHeight = style.fontSize! * style.height!;
    return (tester.getSize(find.text(text)).height / lineHeight).round();
  }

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

    testWidgets('should be 52 high when slot', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaChoiceChip.slot(label: slot, selected: false, onTap: noop),
      );

      // Assert
      expect(tester.getSize(find.byType(HikaChoiceChip)).height, 52);
    });

    testWidgets('should use the small text when slot', (tester) async {
      // Arrange + Act
      await pumpSlotRow(tester);

      // Assert: 12 in every state; semibold only when selected.
      final selected = tester.widget<Text>(find.text(slot)).style!;
      expect(selected.fontSize, 12);
      expect(selected.fontWeight, FontWeight.w600);
      expect(selected.color, colors.primaryDeep);
      final plain = tester.widget<Text>(find.text(midnightSlot)).style!;
      expect(plain.fontSize, 12);
      expect(plain.fontWeight, FontWeight.w500);
      expect(plain.color, colors.textPrimary);
      final unavailable = tester
          .widget<Text>(find.text('12:00 – 12:30 ص'))
          .style!;
      expect(unavailable.fontSize, 12);
      expect(unavailable.color, colors.textDisabled);
    });

    testWidgets('should keep a time on one line when three slots share 360', (
      tester,
    ) async {
      // Arrange + Act
      await pumpSlotRow(tester);

      // Assert
      expect(tester.takeException(), isNull);
      expect(lines(tester, slot), 1);
      expect(lines(tester, midnightSlot), lessThanOrEqualTo(2));
    });

    testWidgets('should not overflow when three slots share 360 at 130%', (
      tester,
    ) async {
      // Arrange + Act
      await pumpSlotRow(tester, textScale: 1.3);

      // Assert: the chip grows with its text instead of clipping it.
      expect(tester.takeException(), isNull);
      for (final chip in tester.widgetList(find.byType(HikaChoiceChip))) {
        expect(
          tester.getSize(find.byWidget(chip)).height,
          greaterThanOrEqualTo(52),
        );
      }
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
