import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_logo.dart';
import 'package:hika_app/core/widgets/hika_stamp.dart';

void main() {
  const colors = HikaColors.light;
  const amountText = '+17 ج.م';

  Future<void> pump(WidgetTester tester, HikaStamp stamp) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Center(child: stamp),
    ),
  );

  HikaLogo logo(WidgetTester tester, HikaLogoVariant variant) =>
      tester.widget<HikaLogo>(
        find.byWidgetPredicate((w) => w is HikaLogo && w.variant == variant),
      );

  Color? textColor(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style?.color;

  group('HikaStamp', () {
    testWidgets('should be 168, turned −8 degrees and at 0.94 opacity', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, const HikaStamp.order(number: 1042));

      // Assert
      expect(tester.getSize(find.byType(HikaStamp)), const Size(168, 168));
      final turn = tester.widget<Transform>(
        find.descendant(
          of: find.byType(HikaStamp),
          matching: find.byType(Transform),
        ),
      );
      expect(turn.transform, Matrix4.rotationZ(-8 * math.pi / 180));
      expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 0.94);
    });

    testWidgets(
      'should draw primary rings with the word, number and label when order',
      (tester) async {
        // Arrange + Act
        await pump(tester, const HikaStamp.order(number: 1042));

        // Assert
        expect(logo(tester, HikaLogoVariant.rings).color, colors.primary);
        expect(logo(tester, HikaLogoVariant.word).color, colors.primary);
        expect(textColor(tester, '1042'), colors.primary);
        expect(textColor(tester, 'رقم الطلب'), colors.primary);
      },
    );

    testWidgets('should show the number left to right', (tester) async {
      // Arrange + Act
      await pump(tester, const HikaStamp.order(number: 1042));

      // Assert
      expect(
        tester.widget<Text>(find.text('1042')).textDirection,
        TextDirection.ltr,
      );
    });

    testWidgets(
      'should draw positive rings with check and money in positiveDeep '
      'when delivered',
      (tester) async {
        // Arrange + Act
        await pump(tester, const HikaStamp.delivered(amount: 17));

        // Assert
        expect(logo(tester, HikaLogoVariant.rings).color, colors.positive);
        final check = tester.widget<HikaIcon>(find.byType(HikaIcon));
        expect(
          (check.icon, check.size, check.color),
          (HikaIcons.check, 36, colors.positiveDeep),
        );
        expect(textColor(tester, amountText), colors.positiveDeep);
        expect(textColor(tester, 'أضيف إلى رصيدك'), colors.positiveDeep);
      },
    );

    testWidgets('should read one label with the number', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, const HikaStamp.order(number: 1042));

      // Assert
      expect(find.bySemanticsLabel('رقم الطلب 1042'), findsOneWidget);
      expect(find.bySemanticsLabel('1042'), findsNothing);
      semantics.dispose();
    });

    testWidgets('should read one label with the amount', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, const HikaStamp.delivered(amount: 17));

      // Assert
      expect(find.bySemanticsLabel('أضيف إلى رصيدك 17 ج.م'), findsOneWidget);
      expect(find.bySemanticsLabel(amountText), findsNothing);
      semantics.dispose();
    });
  });
}
