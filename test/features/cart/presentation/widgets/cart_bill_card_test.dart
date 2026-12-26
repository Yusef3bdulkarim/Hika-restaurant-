import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_spacing.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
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
const _feeByPhone = 'يحددها المطعم عند التواصل';
const _feeOffline = 'تحدد عند عودة الاتصال';

const _priced = DeliveryPriced(areaId: 'a', fee: 25, isFree: false);
const _free = DeliveryPriced(areaId: 'a', fee: 25, isFree: true);
const _freeReached = FreeDelivery(minOrder: 300, left: 0);

FullBill _full({
  int subtotal = 445,
  CodeState? code = const CodeApplied(code: 'HIKA50', discount: 50),
  FreeDelivery? freeDelivery = const FreeDelivery(minOrder: 500, left: 105),
  BalanceState? balance,
  Points? points = const Points(points: 260, value: 13),
  CartDelivery? delivery,
  int savings = 50,
  int total = 395,
}) => FullBill(
  preview: CartPreview(
    lines: const {},
    subtotal: subtotal,
    code: code,
    codeRule: null,
    freeDelivery: freeDelivery,
    balance: balance,
    points: points,
    earn: null,
    deliveryFee: switch (delivery) {
      DeliveryPriced(:final fee, :final isFree) => isFree ? 0 : fee,
      _ => null,
    },
    delivery: delivery,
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
    bool hasArea = false,
    bool showFee = true,
    String? feeLaterText,
    Set<CartBillRow> marked = const {},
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
            child: SingleChildScrollView(
              child: switch ((showFee, feeLaterText, marked.isEmpty)) {
                (true, null, true) => CartBillCard(
                  bill: bill,
                  hasArea: hasArea,
                ),
                _ => CartBillRows(
                  bill: bill,
                  hasArea: hasArea,
                  showFee: showFee,
                  feeLaterText: feeLaterText,
                  marked: marked,
                ),
              },
            ),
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

  /// The yellow behind a marked row.
  final yellow = find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).color == colors.warningBg,
  );

  group('CartBillCard', () {
    group('full bill', () {
      testWidgets('should show the rows with the total last when the code '
          'is applied', (tester) async {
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
      const usedBalance = BalanceState(
        available: 17,
        minUse: 10,
        applied: 17,
        left: 0,
      );

      testWidgets('should say مجانا alone in green when free delivery is '
          'reached before an area', (tester) async {
        // Arrange + Act
        await pump(tester, _full(freeDelivery: _freeReached));

        // Assert: no struck fee in the text.
        expect(colorOf(tester, _feeFree), colors.positiveDeep);
        expect(find.text(_feeLater), findsNothing);
      });

      testWidgets('should say it comes later when there is no area and no free '
          'delivery offer', (tester) async {
        // Arrange + Act
        await pump(tester, _full(freeDelivery: null));

        // Assert
        expect(find.text(_feeLater), findsOneWidget);
      });

      testWidgets('should show the fee of the area and the total with it when '
          'it is known', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _full(delivery: _priced, balance: usedBalance, total: 403),
        );

        // Assert
        expect(textsOf(tester), [
          _subtotalLabel,
          l10n.money(445),
          _codeLabel,
          l10n.moneyOff(50),
          _feeLabel,
          l10n.money(25),
          _balanceLabel,
          l10n.moneyOff(17),
          _totalLabel,
          l10n.money(403),
        ]);
      });

      testWidgets('should strike the fee before مجانا when the delivery to the '
          'area is free', (tester) async {
        // Arrange + Act
        await pump(tester, _full(delivery: _free, freeDelivery: _freeReached));

        // Assert
        final value = tester.widget<Text>(
          find.text('${l10n.money(25)} $_feeFree'),
        );
        final [old as TextSpan, free as TextSpan] =
            (value.textSpan! as TextSpan).children!;
        expect(
          (old.text, old.style!.decoration, old.style!.color),
          (l10n.money(25), TextDecoration.lineThrough, colors.textSecondary),
        );
        expect((free.text, free.style), (' $_feeFree', null));
        expect(
          (value.style!.color, value.style!.decoration),
          (colors.positiveDeep, null),
        );
      });

      testWidgets('should read مجانا then the fee it replaces as one node when '
          'the delivery to the area is free', (tester) async {
        // Arrange + Act
        await pump(tester, _full(delivery: _free, freeDelivery: _freeReached));

        // Assert
        expect(
          find.bySemanticsLabel(
            '$_feeLabel\n$_feeFree\nبدلا من ${l10n.money(25)}',
          ),
          findsOneWidget,
        );
      });

      testWidgets('should say the restaurant tells it, with no fee in the '
          'total, when the area is by phone and free delivery is reached', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          _full(
            delivery: const DeliveryByPhone(areaId: 'a'),
            freeDelivery: _freeReached,
          ),
        );

        // Assert
        expect(textsOf(tester), [
          _subtotalLabel,
          l10n.money(445),
          _codeLabel,
          l10n.moneyOff(50),
          _feeLabel,
          _feeByPhone,
          _totalLabel,
          l10n.money(395),
        ]);
        expect(colorOf(tester, _feeByPhone), colors.textSecondary);
      });

      for (final (name, delivery) in const <(String, CartDelivery)>[
        ('closed', DeliveryClosed(areaId: 'a')),
        ('missing', DeliveryAreaMissing(areaId: 'a')),
      ]) {
        testWidgets('should say it comes later when the area is $name and free '
            'delivery is reached', (tester) async {
          // Arrange + Act
          await pump(
            tester,
            _full(delivery: delivery, freeDelivery: _freeReached),
          );

          // Assert
          expect(find.text(_feeLater), findsOneWidget);
          expect(find.text(_feeFree), findsNothing);
        });
      }

      for (final (name, delivery) in const <(String, CartDelivery)>[
        ('free', DeliveryPriced(areaId: 'a', fee: 1250, isFree: true)),
        ('by phone', DeliveryByPhone(areaId: 'a')),
      ]) {
        testWidgets('should not overflow at 130% font on a 360 wide screen '
            'when the delivery is $name', (tester) async {
          // Arrange + Act
          await pump(
            tester,
            _full(delivery: delivery, freeDelivery: _freeReached),
            textScale: 1.3,
          );

          // Assert
          expect(tester.takeException(), isNull);
        });
      }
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
            delivery: const DeliveryPriced(areaId: 'a', fee: 20, isFree: false),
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
      testWidgets('should draw nothing for the points when the order earns '
          'some', (tester) async {
        // Arrange + Act: 260 points, in no row.
        await pump(tester, _full(savings: 0));

        // Assert
        expect(find.textContaining('260'), findsNothing);
        expect(find.byType(HikaIcon), findsNothing);
      });

      testWidgets('should draw nothing for the savings when they are over 0', (
        tester,
      ) async {
        // Arrange + Act: 77 is in no row.
        await pump(tester, _full(points: null, savings: 77));

        // Assert
        expect(find.textContaining('77'), findsNothing);
        expect(find.byType(HikaIcon), findsNothing);
      });
    });

    group('local bill', () {
      testWidgets('should show the sum as the total, last', (tester) async {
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

      testWidgets('should say the fee comes with the connection when an area '
          'is chosen', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          LocalBill(subtotal: 445, unavailable: const {}),
          hasArea: true,
        );

        // Assert
        expect(textsOf(tester), [
          _subtotalLabel,
          l10n.money(445),
          _feeLabel,
          _feeOffline,
          _totalLabel,
          l10n.money(445),
        ]);
      });

      testWidgets('should not overflow at 130% font on a 360 wide screen when '
          'an area is chosen', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          LocalBill(subtotal: 12445, unavailable: const {}),
          hasArea: true,
          textScale: 1.3,
        );

        // Assert
        expect(tester.takeException(), isNull);
      });
    });

    group('semantics', () {
      testWidgets('should read each row as its own node', (tester) async {
        // Arrange + Act
        await pump(tester, _full());

        // Assert
        for (final label in [
          '$_subtotalLabel\n${l10n.money(445)}',
          '$_codeLabel\n${l10n.moneyOff(50)}',
          '$_feeLabel\n$_feeLater',
          '$_totalLabel\n${l10n.money(395)}',
        ]) {
          expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
        }
      });
    });

    group('layout', () {
      for (final (name, bill) in [
        ('the bill is full', _full()),
        ('the bill is local', LocalBill(subtotal: 445, unavailable: const {})),
      ]) {
        testWidgets('should end with the total when $name', (tester) async {
          // Arrange + Act
          await pump(tester, bill);

          // Assert: 16 padding and a 1 border under it.
          final card = tester.getRect(find.byType(CartBillCard));
          final row = find.ancestor(
            of: find.text(_totalLabel),
            matching: find.byType(Row),
          );
          expect(card.bottom - tester.getRect(row).bottom, 17);
        });
      }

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

  group('CartBillRows', () {
    group('showFee', () {
      for (final (name, bill, total) in [
        ('the bill is full', _full(delivery: _priced, total: 420), 420),
        (
          'the delivery is free',
          _full(delivery: _free, freeDelivery: _freeReached),
          395,
        ),
        (
          'the bill is local',
          LocalBill(subtotal: 445, unavailable: const {}),
          445,
        ),
      ]) {
        testWidgets('should show no fee row when it is off and $name', (
          tester,
        ) async {
          // Arrange + Act
          await pump(tester, bill, hasArea: true, showFee: false);

          // Assert
          expect(find.text(_feeLabel), findsNothing);
          expect(find.text(_feeFree), findsNothing);
          expect(textsOf(tester).last, l10n.money(total));
        });
      }
    });

    group('feeLaterText', () {
      const later = 'تحدد بعد إضافة العنوان';

      for (final (name, bill) in [
        ('there is no area in a full bill', _full(freeDelivery: null)),
        (
          'the area is closed in a full bill',
          _full(
            delivery: const DeliveryClosed(areaId: 'a'),
            freeDelivery: _freeReached,
          ),
        ),
        (
          'there is no area in a local bill',
          LocalBill(subtotal: 445, unavailable: const {}),
        ),
      ]) {
        testWidgets('should show it in place of the note of the cart when '
            '$name', (tester) async {
          // Arrange + Act
          await pump(tester, bill, feeLaterText: later);

          // Assert
          expect(find.text(later), findsOneWidget);
          expect(find.text(_feeLater), findsNothing);
          expect(colorOf(tester, later), colors.textSecondary);
        });
      }

      testWidgets('should keep the note of the connection when an area is '
          'chosen in a local bill', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          LocalBill(subtotal: 445, unavailable: const {}),
          hasArea: true,
          feeLaterText: later,
        );

        // Assert
        expect(find.text(_feeOffline), findsOneWidget);
        expect(find.text(later), findsNothing);
      });

      testWidgets('should keep the fee of the area when it is known', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          _full(delivery: _priced, total: 420),
          feeLaterText: later,
        );

        // Assert
        expect(find.text(l10n.money(25)), findsOneWidget);
        expect(find.text(later), findsNothing);
      });
    });

    group('marked', () {
      final bill = _full(
        delivery: _priced,
        balance: const BalanceState(
          available: 17,
          minUse: 10,
          applied: 17,
          left: 0,
        ),
        total: 403,
      );

      for (final (row, label, value) in [
        (CartBillRow.subtotal, _subtotalLabel, l10n.money(445)),
        (CartBillRow.fee, _feeLabel, l10n.money(25)),
        (CartBillRow.total, _totalLabel, l10n.money(403)),
      ]) {
        testWidgets('should draw the row $label alone on yellow when it is '
            'marked', (tester) async {
          // Arrange + Act
          await pump(tester, bill, hasArea: true, marked: {row});

          // Assert
          expect(yellow, findsOneWidget);
          final box = tester.getRect(yellow);
          expect(box.contains(tester.getCenter(find.text(label))), isTrue);
          expect(box.contains(tester.getCenter(find.text(value))), isTrue);
        });
      }

      testWidgets('should keep the label of a marked row in line with the '
          'other rows', (tester) async {
        // Arrange + Act
        await pump(tester, bill, hasArea: true, marked: {CartBillRow.fee});

        // Assert
        expect(
          tester.getTopRight(find.text(_feeLabel)).dx,
          tester.getTopRight(find.text(_subtotalLabel)).dx,
        );
        expect(
          tester.getRect(yellow).width,
          greaterThan(tester.getSize(find.byType(CartBillRows)).width),
        );
      });

      testWidgets('should leave 4 between a marked row and the row under it', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, bill, hasArea: true, marked: {CartBillRow.subtotal});

        // Assert
        final yellowBottom = tester.getRect(yellow).bottom;
        expect(
          tester.getTopLeft(find.text(_codeLabel)).dy - yellowBottom,
          HikaSpacing.xs,
        );
      });

      testWidgets('should draw the fee told by phone on yellow when the fee '
          'is marked', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _full(delivery: const DeliveryByPhone(areaId: 'a'), total: 378),
          hasArea: true,
          marked: {CartBillRow.fee},
        );

        // Assert
        expect(
          tester
              .getRect(yellow)
              .contains(tester.getCenter(find.text(_feeByPhone))),
          isTrue,
        );
      });

      testWidgets('should draw the three rows on yellow when all are marked', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          bill,
          hasArea: true,
          marked: CartBillRow.values.toSet(),
        );

        // Assert
        expect(yellow, findsNWidgets(3));
      });

      testWidgets('should draw no row on yellow in the bill of the cart', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, bill, hasArea: true);

        // Assert
        expect(find.byType(CartBillCard), findsOneWidget);
        expect(yellow, findsNothing);
      });

      testWidgets('should not overflow at 130% font on a 360 wide screen when '
          'the rows are marked', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          bill,
          hasArea: true,
          marked: CartBillRow.values.toSet(),
          width: 360,
          textScale: 1.3,
        );

        // Assert
        expect(tester.takeException(), isNull);
      });
    });
  });
}
