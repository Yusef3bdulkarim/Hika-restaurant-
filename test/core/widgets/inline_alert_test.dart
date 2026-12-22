import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_link_button.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';

void main() {
  const colors = HikaColors.light;
  const title = 'تعذر تحديث الأسعار';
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

    group('two actions', () {
      const first = 'تغيير العنوان';
      const second = 'استلام من الفرع';

      InlineAlert twoActions({VoidCallback? onFirst, VoidCallback? onSecond}) =>
          InlineAlert(
            tone: InlineAlertTone.warning,
            title: 'توقف التوصيل إلى منطقة ج الآن',
            actionLabel: first,
            onAction: onFirst ?? () {},
            secondaryActionLabel: second,
            onSecondaryAction: onSecond ?? () {},
          );

      testWidgets('should call each action once when each is tapped', (
        tester,
      ) async {
        // Arrange
        var firstTaps = 0;
        var secondTaps = 0;
        await pump(
          tester,
          twoActions(onFirst: () => firstTaps++, onSecond: () => secondTaps++),
        );

        // Act
        await tester.tap(find.text(first));
        await tester.tap(find.text(second));

        // Assert
        expect(firstTaps, 1);
        expect(secondTaps, 1);
      });

      testWidgets('should give both actions at least 48 height', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, twoActions());

        // Assert
        final buttons = find.byType(HikaLinkButton);
        expect(buttons, findsNWidgets(2));
        expect(tester.getSize(buttons.at(0)).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(buttons.at(1)).height, greaterThanOrEqualTo(48));
      });

      testWidgets('should wrap the second action under the first when 360 '
          'wide at 130% font', (tester) async {
        // Arrange + Act
        await tester.pumpWidget(
          MaterialApp(
            theme: HikaTheme.light(),
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Center(child: SizedBox(width: 360, child: twoActions())),
              ),
            ),
          ),
        );

        // Assert
        final buttons = find.byType(HikaLinkButton);
        expect(tester.takeException(), isNull);
        expect(
          tester.getTopLeft(buttons.at(1)).dy,
          greaterThan(tester.getTopLeft(buttons.at(0)).dy),
        );
      });

      test('should assert when the second action comes without the first', () {
        // Act + Assert
        expect(
          () => InlineAlert(
            tone: InlineAlertTone.warning,
            title: title,
            secondaryActionLabel: second,
            onSecondaryAction: () {},
          ),
          throwsAssertionError,
        );
      });

      test('should assert when secondaryActionLabel comes without '
          'onSecondaryAction', () {
        // Act + Assert
        expect(
          () => InlineAlert(
            tone: InlineAlertTone.warning,
            title: title,
            actionLabel: first,
            onAction: () {},
            secondaryActionLabel: second,
          ),
          throwsAssertionError,
        );
      });
    });
  });
}
