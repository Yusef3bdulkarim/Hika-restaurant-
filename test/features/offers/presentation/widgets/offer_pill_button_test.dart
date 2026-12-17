import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/offers/presentation/widgets/offer_pill_button.dart';

void main() {
  const colors = HikaColors.light;
  const label = 'استخدام';
  const semanticLabel = 'استخدام الكود HIKA20';

  Future<void> pump(WidgetTester tester, {VoidCallback? onTap}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Center(
              child: OfferPillButton(
                label: label,
                semanticLabel: semanticLabel,
                onTap: onTap ?? () {},
              ),
            ),
          ),
        ),
      );

  Finder pill() => find.descendant(
    of: find.byType(OfferPillButton),
    matching: find.byType(Container),
  );

  Color? pillColor(WidgetTester tester) =>
      (tester.widget<Container>(pill()).decoration! as BoxDecoration).color;

  group('OfferPillButton', () {
    testWidgets('should be a 36 pill in a 48 touch target', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(tester.getSize(pill()).height, 36);
      expect(tester.getSize(find.byType(OfferPillButton)).height, 48);
    });

    testWidgets('should hug its label with 18 on each side', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final labelWidth = tester.getSize(find.text(label)).width;
      expect(tester.getSize(pill()).width, labelWidth + 36);
    });

    testWidgets('should call onTap when tapped above the pill', (tester) async {
      // Arrange
      var taps = 0;
      await pump(tester, onTap: () => taps++);

      // Act
      final box = tester.getRect(find.byType(OfferPillButton));
      await tester.tapAt(box.topCenter + const Offset(0, 2));

      // Assert
      expect(taps, 1);
    });

    testWidgets('should darken while pressed', (tester) async {
      // Arrange
      await pump(tester);
      final before = pillColor(tester);

      // Act
      final gesture = await tester.startGesture(tester.getCenter(pill()));
      await tester.pump();
      final during = pillColor(tester);
      await gesture.up();
      await tester.pumpAndSettle();

      // Assert
      expect(before, colors.primary);
      expect(during, colors.primaryPressed);
    });

    testWidgets('should read the full label as one button', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester);

      // Assert
      expect(
        tester.getSemantics(find.byType(OfferPillButton)),
        isSemantics(label: semanticLabel, isButton: true, hasTapAction: true),
      );
      semantics.dispose();
    });
  });
}
