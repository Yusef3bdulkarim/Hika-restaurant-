import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_link_button.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';

void main() {
  const colors = HikaColors.light;
  const title = 'تعذّر تحديث الأسعار';
  const message = 'يمكن المحاولة مرة أخرى بعد لحظات';

  Future<void> pump(WidgetTester tester, InlineAlert alert) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Center(child: SizedBox(width: 343, child: alert)),
          ),
        ),
      );

  TextStyle styleOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!;

  group('InlineAlert', () {
    // (tone, bg, text, icon color, icon) from HO-C-Feedback.
    final tones = <(InlineAlertTone, Color, Color, Color, HikaIcons)>[
      (
        InlineAlertTone.success,
        colors.successBg,
        colors.successFg,
        colors.successFg,
        HikaIcons.success,
      ),
      (
        InlineAlertTone.info,
        colors.infoBg,
        colors.infoFg,
        colors.infoFg,
        HikaIcons.info,
      ),
      (
        InlineAlertTone.warning,
        colors.warningBg,
        colors.warningFg,
        colors.warningIcon,
        HikaIcons.warning,
      ),
      (
        InlineAlertTone.error,
        colors.errorBg,
        colors.errorFg,
        colors.errorFg,
        HikaIcons.error,
      ),
      (
        InlineAlertTone.neutral,
        colors.surfaceMuted,
        colors.textPrimary,
        colors.textSecondary,
        HikaIcons.info,
      ),
    ];
    for (final (tone, background, text, iconColor, glyph) in tones) {
      testWidgets('should use tone bg, text and icon when ${tone.name}', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          InlineAlert(tone: tone, title: title, message: message),
        );

        // Assert
        final box = tester.widget<Container>(
          find.descendant(
            of: find.byType(InlineAlert),
            matching: find.byType(Container),
          ),
        );
        final decoration = box.decoration! as BoxDecoration;
        expect(decoration.color, background);
        expect(decoration.borderRadius, BorderRadius.circular(12));
        expect(styleOf(tester, title).color, text);
        expect(styleOf(tester, message).color, text);
        final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
        expect(icon.icon, glyph);
        expect(icon.color, iconColor);
        expect(icon.size, 20);
      });
    }

    testWidgets('should use labelStrong title and bodySmall message when '
        'message is given', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        const InlineAlert(
          tone: InlineAlertTone.info,
          title: title,
          message: message,
        ),
      );

      // Assert
      expect(styleOf(tester, title).fontWeight, FontWeight.w600);
      expect(styleOf(tester, message).fontSize, 14);
      expect(styleOf(tester, message).fontWeight, FontWeight.w400);
    });

    testWidgets('should use label title when the title is alone', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const InlineAlert(tone: InlineAlertTone.neutral, title: title),
      );

      // Assert
      expect(styleOf(tester, title).fontSize, 14);
      expect(styleOf(tester, title).fontWeight, FontWeight.w500);
    });

    testWidgets('should show action and call onAction when tapped', (
      tester,
    ) async {
      // Arrange
      var taps = 0;
      await pump(
        tester,
        InlineAlert(
          tone: InlineAlertTone.error,
          title: title,
          actionLabel: 'إعادة المحاولة',
          onAction: () => taps++,
        ),
      );

      // Act
      await tester.tap(find.text('إعادة المحاولة'));

      // Assert
      expect(find.byType(HikaLinkButton), findsOneWidget);
      expect(taps, 1);
    });

    testWidgets('should show no action when actionLabel is null', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const InlineAlert(tone: InlineAlertTone.info, title: title),
      );

      // Assert
      expect(find.byType(HikaLinkButton), findsNothing);
    });

    testWidgets('should show the given icon instead of the tone icon', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const InlineAlert(
          tone: InlineAlertTone.info,
          title: title,
          icon: HikaIcons.moon,
        ),
      );

      // Assert
      final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
      expect(icon.icon, HikaIcons.moon);
      expect(icon.color, colors.infoFg);
    });

    testWidgets('should be a live region with title and message', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const InlineAlert(
          tone: InlineAlertTone.success,
          title: title,
          message: message,
        ),
      );

      // Assert
      expect(
        tester.getSemantics(find.text(title)),
        isSemantics(label: '$title\n$message', isLiveRegion: true),
      );
    });

    test('should assert when actionLabel comes without onAction', () {
      // Act + Assert
      expect(
        () => InlineAlert(
          tone: InlineAlertTone.error,
          title: title,
          actionLabel: 'إعادة المحاولة',
        ),
        throwsAssertionError,
      );
    });
  });
}
