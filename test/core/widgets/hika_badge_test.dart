import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';

void main() {
  const colors = HikaColors.light;

  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Align(alignment: Alignment.topRight, child: child),
      ),
    ),
  );

  Decoration decorationOf(WidgetTester tester, Type type) => tester
      .widget<DecoratedBox>(
        find.descendant(
          of: find.byType(type),
          matching: find.byType(DecoratedBox),
        ),
      )
      .decoration;

  Color? textColorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color;

  group('HikaBadge', () {
    final tones = <(HikaBadgeTone, Color, Color)>[
      (HikaBadgeTone.positive, colors.positiveTint, colors.positiveDeep),
      (HikaBadgeTone.brand, colors.primaryTint, colors.primaryDeep),
      (HikaBadgeTone.info, colors.infoBg, colors.infoFg),
      (HikaBadgeTone.neutral, colors.surfaceMuted, colors.textPrimary),
      (HikaBadgeTone.inverse, colors.textPrimary, colors.onPrimary),
      (HikaBadgeTone.error, colors.errorBg, colors.errorFg),
    ];
    for (final (tone, background, foreground) in tones) {
      testWidgets('should use its bg and text colors when ${tone.name}', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, HikaBadge(label: 'جديد', tone: tone));

        // Assert
        final box = decorationOf(tester, HikaBadge) as BoxDecoration;
        expect(box.color, background);
        expect(textColorOf(tester, 'جديد'), foreground);
      });
    }

    testWidgets('should be at least 24 high with sm radius', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaBadge(label: 'جديد', tone: HikaBadgeTone.neutral),
      );

      // Assert
      expect(tester.getSize(find.byType(HikaBadge)).height, 24);
      final box = decorationOf(tester, HikaBadge) as BoxDecoration;
      expect(box.borderRadius, BorderRadius.circular(8));
    });

    testWidgets('should hug its label when the parent is wider', (
      tester,
    ) async {
      // Arrange + Act: a Column gives the full screen width.
      await pump(
        tester,
        const Column(
          children: [HikaBadge(label: 'جديد', tone: HikaBadgeTone.neutral)],
        ),
      );

      // Assert: label width + 8 on each side.
      final label = tester.getSize(find.text('جديد')).width;
      expect(tester.getSize(find.byType(HikaBadge)).width, label + 16);
    });
  });

  group('HikaCountBadge', () {
    testWidgets('should be at least 20 × 20 when count is one digit', (
      tester,
    ) async {
      // Arrange: the test font draws a digit as wide as the font size (12),
      // so shrink the text below the minimum to see the min size work.
      const badge = MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(0.5)),
        child: HikaCountBadge(count: 1),
      );

      // Act
      await pump(tester, badge);

      // Assert
      expect(tester.getSize(find.byType(HikaCountBadge)), const Size(20, 20));
    });

    testWidgets('should use a primary pill with onPrimary text', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, const HikaCountBadge(count: 1));

      // Assert
      final shape = decorationOf(tester, HikaCountBadge) as ShapeDecoration;
      expect(shape.color, colors.primary);
      expect(shape.shape, const StadiumBorder());
      expect(textColorOf(tester, '1'), colors.onPrimary);
    });

    testWidgets('should show the count with English digits when 99 or less', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, const HikaCountBadge(count: 99));

      // Assert
      expect(find.text('99'), findsOneWidget);
    });

    testWidgets('should show 99+ when count is above 99', (tester) async {
      // Arrange + Act
      await pump(tester, const HikaCountBadge(count: 100));

      // Assert
      expect(find.text('99+'), findsOneWidget);
    });

    testWidgets('should lay out the count left to right', (tester) async {
      // Arrange + Act: RTL around it would draw «+99».
      await pump(tester, const HikaCountBadge(count: 100));

      // Assert
      expect(
        tester.widget<Text>(find.text('99+')).textDirection,
        TextDirection.ltr,
      );
    });

    testWidgets('should draw a 2 ring when ringColor is given', (tester) async {
      // Arrange + Act
      await pump(tester, HikaCountBadge(count: 1, ringColor: colors.surface));

      // Assert
      final shape = decorationOf(tester, HikaCountBadge) as ShapeDecoration;
      expect(
        shape.shape,
        StadiumBorder(side: BorderSide(color: colors.surface, width: 2)),
      );
    });
  });
}
