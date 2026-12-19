import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_radii.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_balance_panel.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_code_section.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_discounts_card.dart';

void main() {
  const colors = HikaColors.light;
  const longCode = 'ABCDEFGHIJKLMNOPQRST';
  const balance = BalanceState(available: 17, minUse: 15, applied: 17, left: 0);
  const bigBalance = BalanceState(
    available: 100,
    minUse: 15,
    applied: 60,
    left: 40,
  );

  /// Pumped again in the same test, it updates the card in place.
  Future<void> pump(
    WidgetTester tester, {
    String? promoCode,
    CodeState? codeState,
    BalanceState? balance,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Material(
            // The cart scrolls.
            child: SingleChildScrollView(
              child: SizedBox(
                // A 360 screen, less the page margins.
                width: 328,
                child: CartDiscountsCard(
                  code: CartCodeSection(
                    promoCode: promoCode,
                    codeState: codeState,
                    isPricing: false,
                    showAmounts: true,
                    onApply: (_) {},
                    onRemove: () {},
                    onFocusChanged: (_) {},
                  ),
                  panel: balance == null
                      ? null
                      : CartBalancePanel(
                          balance: balance,
                          useBalance: true,
                          pricedWithBalance: true,
                          showAmounts: true,
                          onChanged: (_) {},
                          points: const Points(points: 12460, value: 623),
                          isPointsPending: false,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  group('CartDiscountsCard', () {
    testWidgets('should hold the code only when there is no panel', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert: 16 padding and a 1 border.
      final card = tester.getRect(find.byType(CartDiscountsCard));
      expect(tester.getRect(find.byType(CartCodeSection)), card.deflate(17));
      expect(find.byType(CartBalancePanel), findsNothing);
    });

    testWidgets('should put the panel 12 under the code when there is one', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, balance: balance);

      // Assert
      final code = tester.getRect(find.byType(CartCodeSection));
      final panel = tester.getRect(find.byType(CartBalancePanel));
      expect(panel.top, code.bottom + 12);
    });

    testWidgets('should keep 16 around the two parts when there is a panel', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, balance: balance);

      // Assert: and a 1 border.
      final card = tester.getRect(find.byType(CartDiscountsCard));
      expect(
        tester
            .getRect(find.byType(CartCodeSection))
            .expandToInclude(tester.getRect(find.byType(CartBalancePanel))),
        card.deflate(17),
      );
    });

    testWidgets('should draw no line between the parts when there is a panel', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, balance: balance);

      // Assert
      expect(
        find.ancestor(
          of: find.byType(Divider),
          matching: find.byType(CartBalancePanel),
        ),
        findsOneWidget,
      );
      expect(find.byType(Divider), findsOneWidget);
    });

    testWidgets('should look like the other cards when shown', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final box = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(CartDiscountsCard),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        box.decoration,
        BoxDecoration(
          color: colors.surface,
          border: Border.all(color: colors.border),
          borderRadius: BorderRadius.circular(HikaRadii.lg),
        ),
      );
    });

    testWidgets('should keep the typed text when the panel comes', (
      tester,
    ) async {
      // Arrange
      await pump(tester);
      await tester.tap(find.text('هل لديك كود خصم'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(find.byType(TextField), 'HIKA');

      // Act
      await pump(tester, balance: balance);

      // Assert
      expect(find.text('HIKA'), findsOneWidget);
    });

    for (final (name, state) in <(String, CodeState)>[
      (
        'a code below its min',
        const CodeBelowMin(code: longCode, minOrder: 200, left: 35),
      ),
      ('a refused code', const CodeNotFound(code: longCode)),
    ]) {
      testWidgets('should fit with $name and a part of the balance when the '
          'font is 130 % at 360 wide', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          promoCode: longCode,
          codeState: state,
          balance: bigBalance,
          textScale: 1.3,
        );

        // Assert
        expect(tester.takeException(), isNull);
      });
    }
  });
}
