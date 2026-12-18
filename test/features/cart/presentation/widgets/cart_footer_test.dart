import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_spinner.dart';
import 'package:hika_app/features/cart/domain/entities/cart_bill.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_footer.dart';

const _checkout = 'إتمام الطلب';
const _reached = 'التوصيل مجاني لهذا الطلب';
const _nothing = 'لا توجد أصناف متاحة في السلة';

FullBill _full({
  FreeDelivery? freeDelivery = const FreeDelivery(minOrder: 500, left: 75),
  int total = 395,
}) => FullBill(
  preview: CartPreview(
    lines: const {},
    subtotal: 445,
    code: null,
    freeDelivery: freeDelivery,
    balance: null,
    points: null,
    deliveryFee: null,
    savings: 0,
    total: total,
  ),
);

final _local = LocalBill(subtotal: 445, unavailable: const {});

void main() {
  const colors = HikaColors.light;
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final left75 = 'تبقى ${l10n.money(75)} للتوصيل المجاني';

  Future<void> pump(
    WidgetTester tester, {
    CartBill? bill,
    bool checkoutPending = false,
    bool nothingToOrder = false,
    VoidCallback? onCheckout,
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
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: 360,
            child: CartFooter(
              bill: bill,
              checkoutPending: checkoutPending,
              nothingToOrder: nothingToOrder,
              onCheckout: onCheckout ?? () {},
            ),
          ),
        ),
      ),
    ),
  );

  final bar = find.byType(FractionallySizedBox);
  final barFill = find.descendant(of: bar, matching: find.byType(DecoratedBox));

  Color? barColor(WidgetTester tester) =>
      (tester.widget<DecoratedBox>(barFill).decoration as ShapeDecoration)
          .color;

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color;

  HikaButton buttonOf(WidgetTester tester) =>
      tester.widget<HikaButton>(find.byType(HikaButton));

  group('CartFooter', () {
    group('strip', () {
      testWidgets('should say how much is left when free delivery is not '
          'reached', (tester) async {
        // Arrange + Act
        await pump(tester, bill: _full());

        // Assert
        expect(find.text(left75), findsOneWidget);
      });

      testWidgets('should fill the bar from the right up to the progress when '
          'free delivery is not reached', (tester) async {
        // Arrange + Act
        await pump(tester, bill: _full());

        // Assert: 425 of 500, on 328 between the side paddings.
        final fill = tester.getRect(barFill);
        final footer = tester.getRect(find.byType(CartFooter));
        expect(fill.width, moreOrLessEquals(328 * 0.85));
        expect(fill.height, 4);
        expect(fill.right, footer.right - 16);
        expect(barColor(tester), colors.primary);
      });

      testWidgets('should say it in green when free delivery is reached', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          bill: _full(freeDelivery: const FreeDelivery(minOrder: 300, left: 0)),
        );

        // Assert
        expect(colorOf(tester, _reached), colors.positiveDeep);
      });

      testWidgets('should show a full green bar when free delivery is '
          'reached', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          bill: _full(freeDelivery: const FreeDelivery(minOrder: 300, left: 0)),
        );

        // Assert
        expect(tester.getSize(barFill), const Size(328, 4));
        expect(barColor(tester), colors.positive);
      });

      for (final (name, bill) in <(String, CartBill?)>[
        ('there is no free delivery offer', _full(freeDelivery: null)),
        ('the bill is local', _local),
        ('there is no bill yet', null),
      ]) {
        testWidgets('should show no strip when $name', (tester) async {
          // Arrange + Act
          await pump(tester, bill: bill);

          // Assert
          expect(bar, findsNothing);
          expect(find.textContaining('التوصيل'), findsNothing);
          expect(find.textContaining('للتوصيل'), findsNothing);
        });
      }

      testWidgets('should be read as a live region', (tester) async {
        // Arrange + Act
        await pump(tester, bill: _full());

        // Assert
        expect(
          tester.getSemantics(find.text(left75)),
          isSemantics(label: left75, isLiveRegion: true),
        );
      });
    });

    group('button', () {
      for (final (name, bill, total) in [
        ('the bill is full', _full(), 395),
        ('the bill is local', _local, 445),
      ]) {
        testWidgets('should show the total of the bill when $name', (
          tester,
        ) async {
          // Arrange + Act
          await pump(tester, bill: bill);

          // Assert
          expect(
            find.descendant(
              of: find.byType(HikaButton),
              matching: find.text(l10n.money(total)),
            ),
            findsOneWidget,
          );
        });
      }

      testWidgets('should keep the label in place with no total when there is '
          'no bill', (tester) async {
        // Arrange
        await pump(tester, bill: _full());
        final withTotal = tester.getRect(find.text(_checkout)).right;

        // Act
        await pump(tester);

        // Assert
        expect(buttonOf(tester).priceLoading, isTrue);
        expect(find.textContaining('ج.م'), findsNothing);
        expect(tester.getRect(find.text(_checkout)).right, withTotal);
      });

      testWidgets('should call onCheckout when tapped', (tester) async {
        // Arrange
        var taps = 0;
        await pump(tester, bill: _full(), onCheckout: () => taps++);

        // Act
        await tester.tap(find.text(_checkout));

        // Assert
        expect(taps, 1);
      });

      testWidgets('should call onCheckout when tapped before the bill comes', (
        tester,
      ) async {
        // Arrange
        var taps = 0;
        await pump(tester, onCheckout: () => taps++);

        // Act
        await tester.tap(find.text(_checkout));

        // Assert
        expect(taps, 1);
      });

      testWidgets('should show the spinner when a tap waits', (tester) async {
        // Arrange + Act
        await pump(tester, checkoutPending: true);

        // Assert
        expect(find.byType(HikaSpinner), findsOneWidget);
      });

      testWidgets('should ignore a second tap when one waits', (tester) async {
        // Arrange
        var taps = 0;
        await pump(tester, checkoutPending: true, onCheckout: () => taps++);

        // Act
        await tester.tap(find.byType(HikaButton));

        // Assert
        expect(taps, 0);
      });
    });

    group('nothing to order', () {
      testWidgets('should say why under the button', (tester) async {
        // Arrange + Act
        await pump(tester, bill: _full(total: 0), nothingToOrder: true);

        // Assert
        expect(
          tester.getRect(find.text(_nothing)).top,
          greaterThan(tester.getRect(find.text(_checkout)).bottom),
        );
      });

      testWidgets('should ignore a tap', (tester) async {
        // Arrange
        var taps = 0;
        await pump(
          tester,
          bill: _full(total: 0),
          nothingToOrder: true,
          onCheckout: () => taps++,
        );

        // Act
        await tester.tap(find.text(_checkout));

        // Assert
        expect(taps, 0);
      });

      testWidgets('should keep the total of the bill', (tester) async {
        // Arrange + Act
        await pump(tester, bill: _full(total: 0), nothingToOrder: true);

        // Assert
        expect(find.text(l10n.money(0)), findsOneWidget);
      });
    });

    group('layout', () {
      for (final (name, freeDelivery, nothingToOrder) in [
        (
          'something is left',
          const FreeDelivery(minOrder: 12500, left: 12250),
          false,
        ),
        (
          'free delivery is reached',
          const FreeDelivery(minOrder: 1, left: 0),
          false,
        ),
        (
          'nothing can be ordered',
          const FreeDelivery(minOrder: 500, left: 500),
          true,
        ),
      ]) {
        testWidgets('should not overflow at 130% font on a 360 wide screen '
            'when $name', (tester) async {
          // Arrange + Act
          await pump(
            tester,
            bill: _full(freeDelivery: freeDelivery, total: 11195),
            nothingToOrder: nothingToOrder,
            textScale: 1.3,
          );

          // Assert
          expect(tester.takeException(), isNull);
        });
      }
    });
  });
}
