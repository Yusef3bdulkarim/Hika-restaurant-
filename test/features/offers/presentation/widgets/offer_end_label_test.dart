import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/features/offers/domain/entities/offers.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';
import 'package:hika_app/features/offers/presentation/widgets/offer_end_label.dart';

void main() {
  const colors = HikaColors.light;

  Future<void> pump(WidgetTester tester, {required int daysLeft}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OfferEndLabel(
            offer: CodeOffer(
              code: PromoCode(
                code: 'HIKA20',
                value: const PercentOff(20),
                endsAt: DateTime(2026, 11, 5, 23),
              ),
              lastDay: DateTime.utc(2026, 11, 5),
              daysLeft: daysLeft,
            ),
          ),
        ),
      );

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color;

  group('OfferEndLabel', () {
    for (final (daysLeft, text) in [
      (0, 'ينتهي اليوم'),
      (1, 'ينتهي غدا'),
      (2, 'ينتهي خلال يومين'),
      (3, 'ينتهي خلال 3 أيام'),
    ]) {
      testWidgets('should say «$text» in orange with a clock when $daysLeft '
          'days are left', (tester) async {
        // Arrange + Act
        await pump(tester, daysLeft: daysLeft);

        // Assert
        expect(colorOf(tester, text), colors.warningFg);
        final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
        expect(
          (icon.icon, icon.size, icon.color),
          (HikaIcons.clock, 14, colors.warningIcon),
        );
      });
    }

    testWidgets('should show the last day with no clock when 4 days are left', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, daysLeft: 4);

      // Assert
      expect(colorOf(tester, 'حتى 5\u00A0نوفمبر'), colors.textSecondary);
      expect(find.byType(HikaIcon), findsNothing);
    });
  });
}
