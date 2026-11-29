import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_link_button.dart';

void main() {
  const colors = HikaColors.light;
  const label = 'إعادة المحاولة';

  Future<void> pump(WidgetTester tester, HikaLinkButton button) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Center(child: button),
          ),
        ),
      );

  TextStyle styleOf(WidgetTester tester) =>
      tester.widget<Text>(find.text(label)).style!;

  group('HikaLinkButton', () {
    testWidgets('should be at least 48 × 48 when the label is short', (
      tester,
    ) async {
      // Arrange + Act: no padding, one letter.
      await pump(
        tester,
        HikaLinkButton(label: 'أ', onPressed: () {}, padding: 0),
      );

      // Assert
      final size = tester.getSize(find.byType(HikaLinkButton));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, 48);
    });

    testWidgets('should use labelStrong in primaryDeep when on light', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, HikaLinkButton(label: label, onPressed: () {}));

      // Assert
      expect(styleOf(tester).color, colors.primaryDeep);
      expect(styleOf(tester).fontSize, 14);
      expect(styleOf(tester).fontWeight, FontWeight.w600);
    });

    testWidgets('should use primaryTint when onDark', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaLinkButton(label: label, onPressed: () {}, onDark: true),
      );

      // Assert
      expect(styleOf(tester).color, colors.primaryTint);
    });

    testWidgets('should call onPressed when tapped', (tester) async {
      // Arrange
      var taps = 0;
      await pump(tester, HikaLinkButton(label: label, onPressed: () => taps++));

      // Act
      await tester.tap(find.text(label));

      // Assert
      expect(taps, 1);
    });

    testWidgets('should be disabled with textDisabled when onPressed is null', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, const HikaLinkButton(label: label, onPressed: null));

      // Assert
      expect(styleOf(tester).color, colors.textDisabled);
      expect(
        tester.getSemantics(find.text(label)),
        matchesSemantics(label: label, isButton: true, hasEnabledState: true),
      );
    });
  });
}
