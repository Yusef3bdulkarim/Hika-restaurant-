import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_bill_card.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/order_change.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_change_alerts.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

const _pizzaName = 'بيتزا ميكس لحوم';
const _shrimpName = 'صاروخ الجمبري';
const _mealName = 'وجبة الفرد';
const _areaName = 'منطقة ج';
const _code = 'HIKA20';

/// Non-breaking space of an amount.
const _nb = '\u00A0';

/// An item with two sizes: its name carries the size.
final _pizza = ItemLine(
  itemId: 'mix',
  name: _pizzaName,
  qty: 1,
  unitPrice: 170,
  size: SizeKey.medium,
);

/// An item with one size: its name alone.
final _shrimp = ItemLine(
  itemId: 'shrimp',
  name: _shrimpName,
  qty: 1,
  unitPrice: 85,
  size: SizeKey.medium,
);

/// A meal with the shrimp as its pick.
final _meal = MealLine(
  mealId: 'solo',
  name: _mealName,
  picks: const [MealPick(itemId: 'shrimp')],
  qty: 1,
  unitPrice: 190,
);

final _cart = Cart(lines: [_pizza, _shrimp, _meal], promoCode: _code);

const _menu = Menu(
  categories: [
    MenuCategory(
      id: 'pizza',
      name: 'بيتزا',
      items: [
        MenuItem(
          id: 'mix',
          categoryId: 'pizza',
          name: _pizzaName,
          sizes: [
            ItemSize(key: SizeKey.medium, price: 170, soldOut: false),
            ItemSize(key: SizeKey.large, price: 220, soldOut: false),
          ],
          isBestSeller: false,
          isNew: false,
          soldOut: false,
        ),
        MenuItem(
          id: 'shrimp',
          categoryId: 'pizza',
          name: _shrimpName,
          sizes: [ItemSize(key: SizeKey.medium, price: 85, soldOut: false)],
          isBestSeller: false,
          isNew: false,
          soldOut: false,
        ),
      ],
    ),
  ],
  meals: [
    Meal(id: 'solo', name: _mealName, price: 190, soldOut: false, slots: []),
  ],
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  Future<void> pump(
    WidgetTester tester,
    List<OrderChange> changes, {
    Cart? cart,
    Menu? menu = _menu,
    String? areaName = _areaName,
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
        child: Material(
          child: SingleChildScrollView(
            child: Center(
              child: SizedBox(
                width: width,
                child: CheckoutChangeAlerts(
                  changes: changes,
                  cart: cart ?? _cart,
                  menu: menu,
                  areaName: areaName,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// The titles of the alerts, top to bottom.
  List<String> titlesOf(WidgetTester tester) => [
    for (final alert in tester.widgetList<InlineAlert>(
      find.byType(InlineAlert),
    ))
      alert.title,
  ];

  group('CheckoutChangeAlerts', () {
    group('texts of the design', () {
      for (final (name, change, text) in [
        (
          'cout: an item with one size is sold out',
          LineOut(key: _shrimp.key),
          'نفد صاروخ الجمبري اليوم وأزيل من الطلب',
        ),
        (
          'cfee: the fee of the area moved',
          const FeeChanged(oldFee: 25, newFee: 20),
          'أصبحت رسوم التوصيل إلى منطقة ج 20$_nbج.م',
        ),
        (
          'ccode: the code is not applied any more',
          const CodeLost(state: null),
          'لم يعد الكود HIKA20 متاحا وأزيل من الطلب',
        ),
        (
          'cbalance: the balance is under its least use',
          const BalanceChanged(
            state: BalanceState(available: 5, minUse: 15, applied: 0, left: 5),
          ),
          'رصيدك الآن 5$_nbج.م ويستخدم الرصيد بدءا من 15$_nbج.م',
        ),
      ]) {
        testWidgets('should say «$text» when $name', (tester) async {
          // Arrange + Act
          await pump(tester, [change]);

          // Assert
          expect(titlesOf(tester), [text]);
        });
      }
    });

    group('texts of the table', () {
      for (final (name, change, text) in [
        (
          'a whole meal is sold out',
          LineOut(key: _meal.key),
          'نفدت وجبة الفرد اليوم وأزيلت من الطلب',
        ),
        (
          'a part of a meal that the menu knows is out',
          MealPartOut(key: _meal.key, itemId: 'shrimp'),
          'نفد صاروخ الجمبري اليوم وأزيلت وجبة الفرد من الطلب',
        ),
        (
          'a part of a meal that the menu does not know is out',
          MealPartOut(key: _meal.key, itemId: 'gone'),
          'نفد صنف من وجبة الفرد اليوم وأزيلت من الطلب',
        ),
        (
          'an item left the menu',
          LineGone(key: _shrimp.key),
          'لم يعد صاروخ الجمبري متاحا وأزيل من الطلب',
        ),
        (
          'a meal left the menu',
          LineGone(key: _meal.key),
          'لم تعد وجبة الفرد متاحة وأزيلت من الطلب',
        ),
        (
          'the delivery became free',
          const FeeChanged(oldFee: 25, newFee: 0),
          'أصبح التوصيل إلى منطقة ج مجانيا',
        ),
        (
          'the code takes off another amount',
          const DiscountChanged(discount: 40),
          'أصبح خصم الكود 40$_nbج.م',
        ),
        (
          'a lower balance can still be used',
          const BalanceChanged(
            state: BalanceState(
              available: 16,
              minUse: 10,
              applied: 16,
              left: 0,
            ),
          ),
          'رصيدك الآن 16$_nbج.م',
        ),
        (
          'the customer has no balance any more',
          const BalanceChanged(state: null),
          'لم يعد لديك رصيد متاح',
        ),
        (
          'the balance is spent',
          const BalanceChanged(
            state: BalanceState(available: 0, minUse: 15, applied: 0, left: 0),
          ),
          'لم يعد لديك رصيد متاح',
        ),
      ]) {
        testWidgets('should say «$text» when $name', (tester) async {
          // Arrange + Act
          await pump(tester, [change]);

          // Assert
          expect(titlesOf(tester), [text]);
        });
      }
    });

    group('names', () {
      testWidgets('should name the size when the item has more than one', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, [
          PriceChanged(key: _pizza.key, oldPrice: 170, newPrice: 180),
        ]);

        // Assert
        expect(titlesOf(tester), [
          l10n.cartPriceChanged(
            'بيتزا ميكس لحوم متوسط',
            l10n.money(180),
            l10n.money(170),
          ),
        ]);
      });

      testWidgets('should name no size when the item has only one', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, [
          PriceChanged(key: _shrimp.key, oldPrice: 85, newPrice: 90),
        ]);

        // Assert
        expect(titlesOf(tester), [
          l10n.cartPriceChanged(_shrimpName, l10n.money(90), l10n.money(85)),
        ]);
      });

      testWidgets('should name the size of a sold out item that has more '
          'than one', (tester) async {
        // Arrange + Act
        await pump(tester, [LineOut(key: _pizza.key)]);

        // Assert
        expect(titlesOf(tester), [
          'نفد بيتزا ميكس لحوم متوسط اليوم وأزيل من الطلب',
        ]);
      });

      testWidgets('should say a part of the meal is out when the menu is not '
          'here', (tester) async {
        // Arrange + Act
        await pump(tester, [
          MealPartOut(key: _meal.key, itemId: 'shrimp'),
        ], menu: null);

        // Assert
        expect(titlesOf(tester), [
          'نفد صنف من وجبة الفرد اليوم وأزيلت من الطلب',
        ]);
      });

      testWidgets('should show no alert for a line that is not in the cart', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, [
          LineOut(key: _pizza.key),
        ], cart: Cart(lines: [_shrimp]));

        // Assert
        expect(find.byType(InlineAlert), findsNothing);
      });
    });

    group('code', () {
      testWidgets('should say the least order of the code when it is under '
          'its minimum now', (tester) async {
        // Arrange + Act
        await pump(tester, [
          const CodeLost(
            state: CodeBelowMin(code: _code, minOrder: 500, left: 55),
          ),
        ]);

        // Assert
        expect(titlesOf(tester), [
          l10n.cartCodeBelowMin(_code, l10n.money(500)),
        ]);
      });

      testWidgets('should name the code of the answer when it ended', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, [
          CodeLost(
            state: CodeExpired(code: 'HIKA50', endsAt: DateTime(2026, 12)),
          ),
        ]);

        // Assert
        expect(titlesOf(tester), ['لم يعد الكود HIKA50 متاحا وأزيل من الطلب']);
      });
    });

    group('fee', () {
      testWidgets('should show no fee alert when the area has no name', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, [
          const FeeChanged(oldFee: 25, newFee: 20),
        ], areaName: null);

        // Assert
        expect(find.byType(InlineAlert), findsNothing);
      });
    });

    group('other parts', () {
      for (final (name, change) in [
        ('the area closed', const AreaClosedNow()),
        ('the area is gone', const AreaGone()),
        ('the fee is told by phone now', const FeeByPhoneNow()),
        ('the time is gone', const TimeLost(TimeLostReason.slotGone)),
        (
          'the transfer is lost',
          const TransferLost(TransferLostReason.methodOff),
        ),
      ]) {
        testWidgets('should show nothing when $name', (tester) async {
          // Arrange + Act
          await pump(tester, [change]);

          // Assert
          expect(find.byType(InlineAlert), findsNothing);
          expect(tester.getSize(find.byType(CheckoutChangeAlerts)).height, 0);
        });
      }
    });

    group('stacked', () {
      testWidgets('should show three alerts in page order when two items and '
          'the fee changed', (tester) async {
        // Arrange + Act
        await pump(tester, [
          const TimeLost(TimeLostReason.asapEnded),
          LineOut(key: _shrimp.key),
          LineGone(key: _meal.key),
          const FeeChanged(oldFee: 25, newFee: 20),
        ]);

        // Assert
        expect(titlesOf(tester), [
          'نفد صاروخ الجمبري اليوم وأزيل من الطلب',
          'لم تعد وجبة الفرد متاحة وأزيلت من الطلب',
          'أصبحت رسوم التوصيل إلى منطقة ج 20$_nbج.م',
        ]);
        final tops = [
          for (final element in find.byType(InlineAlert).evaluate())
            tester.getTopLeft(find.byWidget(element.widget)).dy,
        ];
        expect(tops, orderedEquals([...tops]..sort()));
      });

      testWidgets('should draw each alert in the warning tone', (tester) async {
        // Arrange + Act
        await pump(tester, [
          LineOut(key: _shrimp.key),
          const DiscountChanged(discount: 40),
        ]);

        // Assert
        expect(
          tester
              .widgetList<InlineAlert>(find.byType(InlineAlert))
              .map((alert) => alert.tone),
          [InlineAlertTone.warning, InlineAlertTone.warning],
        );
      });

      testWidgets('should announce each alert when it appears', (tester) async {
        // Arrange
        final handle = tester.ensureSemantics();

        // Act
        await pump(tester, [
          LineOut(key: _shrimp.key),
          const FeeChanged(oldFee: 25, newFee: 20),
          const BalanceChanged(state: null),
        ]);

        // Assert
        for (final title in titlesOf(tester)) {
          expect(
            tester.getSemantics(find.text(title)),
            isSemantics(label: title, isLiveRegion: true),
          );
        }
        handle.dispose();
      });

      testWidgets('should not overflow at 130 percent font size on a 360 '
          'wide screen', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          [
            PriceChanged(key: _pizza.key, oldPrice: 1700, newPrice: 12500),
            MealPartOut(key: _meal.key, itemId: 'shrimp'),
            const FeeChanged(oldFee: 25, newFee: 20),
            const BalanceChanged(
              state: BalanceState(
                available: 5,
                minUse: 15,
                applied: 0,
                left: 5,
              ),
            ),
          ],
          width: 360,
          textScale: 1.3,
        );

        // Assert
        expect(find.byType(InlineAlert), findsNWidgets(4));
        expect(tester.takeException(), isNull);
      });
    });
  });

  group('markedBillRowsOf', () {
    for (final (name, change, row) in [
      (
        'a price',
        const PriceChanged(key: 'k', oldPrice: 170, newPrice: 180),
        CartBillRow.subtotal,
      ),
      ('a sold out line', const LineOut(key: 'k'), CartBillRow.subtotal),
      (
        'a part of a meal',
        const MealPartOut(key: 'k', itemId: 'i'),
        CartBillRow.subtotal,
      ),
      ('a line gone', const LineGone(key: 'k'), CartBillRow.subtotal),
      ('the fee', const FeeChanged(oldFee: 25, newFee: 20), CartBillRow.fee),
      ('the fee by phone now', const FeeByPhoneNow(), CartBillRow.fee),
      ('the code', const CodeLost(state: null), CartBillRow.total),
      ('the discount', const DiscountChanged(discount: 40), CartBillRow.total),
      ('the balance', const BalanceChanged(state: null), CartBillRow.total),
    ]) {
      test('should mark ${row.name} when $name changed', () {
        // Act
        final marked = markedBillRowsOf([change]);

        // Assert
        expect(marked, {row});
      });
    }

    test('should mark no row when only the area, the time or the transfer '
        'changed', () {
      // Act
      final marked = markedBillRowsOf(const [
        AreaClosedNow(),
        AreaGone(),
        TimeLost(TimeLostReason.closed),
        TransferLost(TransferLostReason.methodOff),
      ]);

      // Assert
      expect(marked, isEmpty);
    });

    test('should mark each row once when several changes move it', () {
      // Act
      final marked = markedBillRowsOf(const [
        LineOut(key: 'a'),
        LineOut(key: 'b'),
        FeeChanged(oldFee: 25, newFee: 20),
        CodeLost(state: null),
        BalanceChanged(state: null),
      ]);

      // Assert
      expect(marked, {
        CartBillRow.subtotal,
        CartBillRow.fee,
        CartBillRow.total,
      });
    });
  });
}
