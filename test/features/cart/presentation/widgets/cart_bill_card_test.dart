import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/features/cart/domain/entities/cart_bill.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_bill_card.dart';

const _subtotalLabel = 'المجموع';
const _codeLabel = 'خصم الكود';
const _feeLabel = 'رسوم التوصيل';
const _balanceLabel = 'الرصيد';
const _totalLabel = 'الإجمالي';
const _feeLater = 'تحدد بعد اختيار المنطقة';
const _feeFree = 'مجانا';

FullBill _full({
  int subtotal = 445,
  CodeState? code = const CodeApplied(code: 'HIKA50', discount: 50),
  FreeDelivery? freeDelivery = const FreeDelivery(minOrder: 500, left: 105),
  BalanceState? balance,
  Points? points = const Points(points: 260, value: 13),
  int? deliveryFee,
  int savings = 50,
  int total = 395,
}) => FullBill(
  preview: CartPreview(
    lines: const {},
    subtotal: subtotal,
    code: code,
    freeDelivery: freeDelivery,
    balance: balance,
    points: points,
    deliveryFee: deliveryFee,
    savings: savings,
    total: total,
  ),
);

void main() {
  const colors = HikaColors.light;
  final l10n = lookupAppLocalizations(const Locale('ar'));

  Future<void> pump(
    WidgetTester tester,
    CartBill bill, {
    double width = 328,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: width,
            // The card scrolls with the cart page.
            child: SingleChildScrollView(child: CartBillCard(bill: bill)),
          ),
        ),
      ),
    ),
  );

  /// Every text of the card, top to bottom, the label before its value.
  List<String> textsOf(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(find.byType(Text))) text.data!,
  ];

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color;

  group('CartBillCard', () {
    group('full bill', () {
      testWidgets('should show the rows, total, points and savings in order '
          'when the code is applied', (tester) async {
        // Arrange + Act
        await pump(tester, _full());

        // Assert
        expect(textsOf(tester), [
          _subtotalLabel,
          l10n.money(445),
          _codeLabel,
          l10n.moneyOff(50),
          _feeLabel,
          _feeLater,
          _totalLabel,
          l10n.money(395),
          'ستضاف 260 نقطة بقيمة ${l10n.money(13)} إلى رصيدك بعد التوصيل',
          'وفرت ${l10n.money(50)} في هذا الطلب',
        ]);
      });

      testWidgets('should draw the discount in green when the code is '
          'applied', (tester) async {
        // Arrange + Act
        await pump(tester, _full());

        // Assert
        expect(colorOf(tester, l10n.moneyOff(50)), colors.positiveDeep);
      });

      testWidgets('should show the total of the preview when it is not the sum '
          'of the rows', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _full(
            balance: const BalanceState(
              available: 17,
              minUse: 10,
              applied: 17,
              left: 0,
            ),
            total: 378,
          ),
        );

        // Assert
        expect(find.text(l10n.money(378)), findsOneWidget);
      });

      for (final (name, code) in <(String, CodeState?)>[
        ('there is no code', null),
        (
          'the code is below its minimum',
          const CodeBelowMin(code: 'A', minOrder: 500, left: 55),
        ),
        ('the code is not found', const CodeNotFound(code: 'A')),
        ('the code expired', CodeExpired(code: 'A', endsAt: DateTime(2026))),
        ('the code is used', const CodeUsed(code: 'A')),
        (
          'the discount rounds down to 0',
          const CodeApplied(code: 'A', discount: 0),
        ),
      ]) {
        testWidgets('should show no code row when $name', (tester) async {
          // Arrange + Act
          await pump(tester, _full(code: code, savings: 0, total: 445));

          // Assert
          expect(find.text(_codeLabel), findsNothing);
        });
      }
    });

    group('delivery fee', () {
      testWidgets('should say مجانا in green when free delivery is reached', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          _full(freeDelivery: const FreeDelivery(minOrder: 300, left: 0)),
        );

        // Assert
        expect(colorOf(tester, _feeFree), colors.positiveDeep);
        expect(find.text(_feeLater), findsNothing);
      });

      testWidgets('should say it comes later when there is no free delivery '
          'offer', (tester) async {
        // Arrange + Act
        await pump(tester, _full(freeDelivery: null));

        // Assert
        expect(find.text(_feeLater), findsOneWidget);
      });

      testWidgets('should show the fee when it is known', (tester) async {
        // Arrange + Act
        await pump(tester, _full(deliveryFee: 25, total: 420));

        // Assert
        expect(find.text(l10n.money(25)), findsOneWidget);
        expect(find.text(_feeLater), findsNothing);
      });
    });

    group('balance', () {
      const applied = BalanceState(
        available: 100,
        minUse: 15,
        applied: 60,
        left: 40,
      );

      testWidgets('should show the balance after the fee with the total of the '
          'preview when it pays for all the items', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _full(
            subtotal: 60,
            code: null,
            balance: applied,
            points: null,
            deliveryFee: 20,
            savings: 0,
            total: 20,
          ),
        );

        // Assert
        expect(textsOf(tester), [
          _subtotalLabel,
          l10n.money(60),
          _feeLabel,
          l10n.money(20),
          _balanceLabel,
          l10n.moneyOff(60),
          _totalLabel,
          l10n.money(20),
        ]);
      });

      testWidgets('should sit over the divider when shown', (tester) async {
        // Arrange + Act
        await pump(tester, _full(balance: applied));

        // Assert
        expect(
          tester.getBottomLeft(find.text(_balanceLabel)).dy,
          lessThan(tester.getTopLeft(find.byType(CartBillDivider)).dy),
        );
      });

      testWidgets('should draw the amount in green when shown', (tester) async {
        // Arrange + Act
        await pump(tester, _full(balance: applied));

        // Assert
        expect(colorOf(tester, l10n.moneyOff(60)), colors.positiveDeep);
      });

      testWidgets('should read the label and the amount as one node when '
          'shown', (tester) async {
        // Arrange + Act
        await pump(tester, _full(balance: applied));

        // Assert
        expect(
          find.bySemanticsLabel('$_balanceLabel\n${l10n.moneyOff(60)}'),
          findsOneWidget,
        );
      });

      for (final (name, balance) in const <(String, BalanceState?)>[
        ('there is no balance', null),
        (
          'nothing of it is applied',
          BalanceState(available: 17, minUse: 15, applied: 0, left: 17),
        ),
      ]) {
        testWidgets('should show no balance row when $name', (tester) async {
          // Arrange + Act
          await pump(tester, _full(balance: balance));

          // Assert
          expect(find.text(_balanceLabel), findsNothing);
        });
      }

      testWidgets('should not overflow when the font is 130% on a 360 wide '
          'screen', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _full(
            balance: const BalanceState(
              available: 12500,
              minUse: 15,
              applied: 12445,
              left: 55,
            ),
          ),
          textScale: 1.3,
        );

        // Assert
        expect(tester.takeException(), isNull);
      });
    });

    group('points and savings', () {
      testWidgets('should show no points line when the order earns none', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _full(points: null));

        // Assert
        expect(find.textContaining('ستضاف'), findsNothing);
      });

      testWidgets('should show no savings box when nothing is saved', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _full(code: null, savings: 0, total: 445));

        // Assert
        expect(find.textContaining('وفرت'), findsNothing);
      });

      for (final (count, words) in [
        (1, 'نقطة واحدة'),
        (2, 'نقطتان'),
        (5, '5 نقاط'),
        (20, '20 نقطة'),
        (260, '260 نقطة'),
        (1260, '1,260 نقطة'),
      ]) {
        testWidgets('should say «$words» when the order earns $count', (
          tester,
        ) async {
          // Arrange + Act
          await pump(tester, _full(points: Points(points: count, value: 7)));

          // Assert
          expect(
            find.text(
              'ستضاف $words بقيمة ${l10n.money(7)} إلى رصيدك بعد التوصيل',
            ),
            findsOneWidget,
          );
        });
      }
    });

    group('local bill', () {
      testWidgets('should show three rows with the sum as the total', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, LocalBill(subtotal: 445, unavailable: const {}));

        // Assert
        expect(textsOf(tester), [
          _subtotalLabel,
          l10n.money(445),
          _feeLabel,
          _feeLater,
          _totalLabel,
          l10n.money(445),
        ]);
      });
    });

    group('semantics', () {
      testWidgets('should read each row and each line as its own node', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _full());

        // Assert
        for (final label in [
          '$_subtotalLabel\n${l10n.money(445)}',
          '$_codeLabel\n${l10n.moneyOff(50)}',
          '$_feeLabel\n$_feeLater',
          '$_totalLabel\n${l10n.money(395)}',
          l10n.cartPoints(260, '260', l10n.money(13)),
          l10n.cartSavings(l10n.money(50)),
        ]) {
          expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
        }
      });
    });

    group('layout', () {
      testWidgets('should put the labels at the right and the values at the '
          'left', (tester) async {
        // Arrange + Act
        await pump(tester, _full());

        // Assert: 16 padding and a 1 border.
        final card = tester.getRect(find.byType(CartBillCard));
        expect(tester.getRect(find.text(_totalLabel)).right, card.right - 17);
        expect(tester.getRect(find.text(l10n.money(395))).left, card.left + 17);
      });

      testWidgets('should not overflow at 130% font on a 360 wide screen', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          _full(
            subtotal: 12445,
            code: const CodeApplied(code: 'A', discount: 1250),
            points: const Points(points: 12460, value: 623),
            savings: 1250,
            total: 11195,
          ),
          textScale: 1.3,
        );

        // Assert
        expect(tester.takeException(), isNull);
      });
    });
  });
}
