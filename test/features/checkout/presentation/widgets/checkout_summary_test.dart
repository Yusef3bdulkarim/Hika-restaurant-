import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_motion.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/core/widgets/inline_error_block.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_bill.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_bill_card.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_bill_skeleton.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/order_change.dart';
import 'package:hika_app/features/checkout/presentation/bloc/checkout_bloc.dart';
import 'package:hika_app/features/checkout/presentation/bloc/order_send_bloc.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_summary.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

const _title = 'ملخص الطلب';
const _subtotalLabel = 'المجموع';
const _codeLabel = 'خصم الكود';
const _feeLabel = 'رسوم التوصيل';
const _balanceLabel = 'الرصيد';
const _totalLabel = 'الإجمالي';
const _feeByPhone = 'يحددها المطعم عند التواصل';
const _feeLaterCart = 'تحدد بعد اختيار المنطقة';
const _feeLaterCheckout = 'تحدد بعد إضافة العنوان';
const _allOut = 'نفدت كل الأصناف في طلبك اليوم';
const _priceError = 'تعذر تحديث الأسعار';
const _retry = 'إعادة المحاولة';
const _editCart = 'تعديل السلة';

const _pizzaName = 'بيتزا ميكس لحوم';
const _mealName = 'وجبة الفرد';
const _feteerName = 'فطير مشلتت';
const _addonName = 'بطاطس بالجبن';
const _colaName = 'كولا';
const _mediumName = 'متوسط';
const _code = 'HIKA20';
const _areaName = 'منطقة ج';

/// 150 + 20 is 170, the price of [_pizza].
ItemLine _pizza({int qty = 1, int unitPrice = 170}) => ItemLine(
  itemId: 'mix',
  name: _pizzaName,
  qty: qty,
  unitPrice: unitPrice,
  size: SizeKey.medium,
  addonIds: const ['potato'],
);

/// A meal with one pick, the cola.
final _meal = MealLine(
  mealId: 'solo',
  name: _mealName,
  picks: const [MealPick(itemId: 'cola')],
  qty: 1,
  unitPrice: 190,
);

/// An item with one size and no choices.
final _feteer = ItemLine(
  itemId: 'feteer',
  name: _feteerName,
  qty: 1,
  unitPrice: 85,
);

/// 170 + 190 + 85 is 445, the subtotal of the design.
final _threeLines = [_pizza(), _meal, _feteer];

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
            ItemSize(key: SizeKey.medium, price: 150, soldOut: false),
            ItemSize(key: SizeKey.large, price: 200, soldOut: false),
          ],
          addons: [Addon(id: 'potato', name: _addonName, price: 20)],
          isBestSeller: false,
          isNew: false,
          soldOut: false,
        ),
        MenuItem(
          id: 'feteer',
          categoryId: 'pizza',
          name: _feteerName,
          sizes: [ItemSize(key: SizeKey.medium, price: 85, soldOut: false)],
          isBestSeller: false,
          isNew: false,
          soldOut: false,
        ),
        MenuItem(
          id: 'cola',
          categoryId: 'pizza',
          name: _colaName,
          sizes: [ItemSize(key: SizeKey.medium, price: 20, soldOut: false)],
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

const _priced = DeliveryPriced(areaId: 'a', fee: 25, isFree: false);
const _balance = BalanceState(available: 17, minUse: 10, applied: 17, left: 0);

/// The bill of the design: 445 − 50 + the fee − 17.
FullBill _full({
  CartDelivery? delivery = _priced,
  Points? points = const Points(points: 260, value: 13),
  required int total,
}) => FullBill(
  preview: CartPreview(
    lines: const {},
    subtotal: 445,
    code: const CodeApplied(code: 'HIKA50', discount: 50),
    codeRule: null,
    freeDelivery: null,
    balance: _balance,
    points: points,
    earn: null,
    deliveryFee: switch (delivery) {
      DeliveryPriced(:final fee) => fee,
      _ => null,
    },
    delivery: delivery,
    savings: 50,
    total: total,
  ),
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final pointsDelivery = l10n.cartPoints(260, '260', l10n.money(13));
  final pointsPickup = l10n.checkoutPointsPickup(260, '260', l10n.money(13));

  /// Pumps the summary on a [width] wide screen, in a scroll as in the page,
  /// and collects the taps on «تعديل السلة» and on «إعادة المحاولة».
  Future<({List<void> edits, List<void> retries})> pump(
    WidgetTester tester, {
    List<CartLine>? lines,
    CartBill? bill,
    CheckoutLoad pricing = CheckoutLoad.ready,
    CheckoutMethod method = CheckoutMethod.delivery,
    bool hasPlace = true,
    Menu? menu = _menu,
    bool isAllOut = false,
    double width = 360,
    double textScale = 1,
    bool reduceMotion = false,
    List<OrderChange> changes = const [],
    Cart? cart,
    OrderSendState send = const OrderSendIdle(),
  }) async {
    final edits = <void>[];
    final retries = <void>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduceMotion,
          ),
          child: Material(
            child: SingleChildScrollView(
              child: Center(
                child: SizedBox(
                  width: width,
                  child: CheckoutSummary(
                    lines: lines ?? _threeLines,
                    bill: bill,
                    pricing: pricing,
                    method: method,
                    hasPlace: hasPlace,
                    menu: menu,
                    isAllOut: isAllOut,
                    onRetry: () => retries.add(null),
                    onEditCart: () => edits.add(null),
                    changes: changes,
                    cart: cart ?? Cart(lines: _threeLines, promoCode: _code),
                    areaName: _areaName,
                    send: send,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return (edits: edits, retries: retries);
  }

  /// Every text of the summary, from the title down.
  List<String?> textsOf(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(find.byType(Text))) text.data,
  ];

  /// Opens or closes the items row.
  Future<void> toggle(WidgetTester tester) async {
    await tester.tap(find.text(l10n.checkoutItems(3)));
    await tester.pumpAndSettle();
  }

  group('CheckoutSummary', () {
    group('bill', () {
      testWidgets('should show the rows of the design with 403 when the '
          'order is delivered', (tester) async {
        await pump(tester, bill: _full(total: 403));

        expect(textsOf(tester), [
          _title,
          l10n.checkoutItems(3),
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
          pointsDelivery,
          _editCart,
        ]);
      });

      testWidgets('should show 378 with no fee row when the order is picked '
          'up', (tester) async {
        await pump(
          tester,
          bill: _full(delivery: null, total: 378),
          method: CheckoutMethod.pickup,
        );

        expect(textsOf(tester), [
          _title,
          l10n.checkoutItems(3),
          _subtotalLabel,
          l10n.money(445),
          _codeLabel,
          l10n.moneyOff(50),
          _balanceLabel,
          l10n.moneyOff(17),
          _totalLabel,
          l10n.money(378),
          pointsPickup,
          _editCart,
        ]);
      });

      testWidgets('should show 378 with the fee by phone when the area is '
          'told by phone', (tester) async {
        await pump(
          tester,
          bill: _full(delivery: const DeliveryByPhone(areaId: 'd'), total: 378),
        );

        expect(textsOf(tester), containsAllInOrder([_feeLabel, _feeByPhone]));
        expect(
          textsOf(tester),
          containsAllInOrder([_totalLabel, l10n.money(378)]),
        );
      });

      testWidgets('should show the fee later text of checkout when there is '
          'no place', (tester) async {
        await pump(
          tester,
          bill: _full(delivery: null, total: 378),
          hasPlace: false,
        );

        expect(
          textsOf(tester),
          containsAllInOrder([_feeLabel, _feeLaterCheckout]),
        );
        expect(find.text(_feeLaterCart), findsNothing);
      });

      testWidgets('should show the fee later text of the cart when a place '
          'is chosen but the fee is not known', (tester) async {
        await pump(tester, bill: _full(delivery: null, total: 378));

        expect(textsOf(tester), containsAllInOrder([_feeLabel, _feeLaterCart]));
        expect(find.text(_feeLaterCheckout), findsNothing);
      });

      testWidgets('should show a local bill with its subtotal and total', (
        tester,
      ) async {
        await pump(
          tester,
          bill: LocalBill(subtotal: 445, unavailable: const {}),
          hasPlace: false,
        );

        expect(textsOf(tester), [
          _title,
          l10n.checkoutItems(3),
          _subtotalLabel,
          l10n.money(445),
          _feeLabel,
          _feeLaterCheckout,
          _totalLabel,
          l10n.money(445),
          _editCart,
        ]);
      });
    });

    group('points', () {
      testWidgets('should say after pickup when the order is picked up', (
        tester,
      ) async {
        await pump(
          tester,
          bill: _full(delivery: null, total: 378),
          method: CheckoutMethod.pickup,
        );

        expect(find.text(pointsPickup), findsOneWidget);
        expect(find.text(pointsDelivery), findsNothing);
      });

      testWidgets('should show no points line when the order earns none', (
        tester,
      ) async {
        await pump(tester, bill: _full(points: null, total: 403));

        expect(find.textContaining('ستكسب'), findsNothing);
      });
    });

    group('items row', () {
      for (final (count, text) in [
        (1, 'صنف واحد'),
        (2, 'صنفان'),
        (3, '3 أصناف'),
        (11, '11 صنفا'),
        (100, '100 صنف'),
      ]) {
        testWidgets('should count the given lines as «$text» when there are '
            '$count', (tester) async {
          await pump(
            tester,
            lines: [for (var i = 0; i < count; i++) _feteer],
            bill: _full(total: 403),
          );

          expect(find.text(text), findsOneWidget);
        });
      }

      testWidgets('should count the given lines only, so a sold out line '
          'the caller left out is not listed or counted', (tester) async {
        await pump(tester, lines: [_pizza(), _meal], bill: _full(total: 403));
        await tester.tap(find.text('صنفان'));
        await tester.pumpAndSettle();

        expect(find.text(_pizzaName), findsOneWidget);
        expect(find.text(_mealName), findsOneWidget);
        expect(find.text(_feteerName), findsNothing);
      });

      testWidgets('should open the lines on a tap and close them on the '
          'next', (tester) async {
        await pump(tester, bill: _full(total: 403));
        expect(find.text(_pizzaName), findsNothing);

        await toggle(tester);
        expect(find.text(_pizzaName), findsOneWidget);
        expect(find.text(_mealName), findsOneWidget);
        expect(find.text(_feteerName), findsOneWidget);

        await toggle(tester);
        expect(find.text(_pizzaName), findsNothing);
      });

      testWidgets('should read as a closed button, then as an open one', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pump(tester, bill: _full(total: 403));
        final row = find.text(l10n.checkoutItems(3));

        expect(
          tester.getSemantics(row),
          isSemantics(
            isButton: true,
            hasExpandedState: true,
            isExpanded: false,
          ),
        );

        await toggle(tester);
        expect(
          tester.getSemantics(row),
          isSemantics(isButton: true, hasExpandedState: true, isExpanded: true),
        );
        semantics.dispose();
      });

      testWidgets('should grow over the base motion when motion is on', (
        tester,
      ) async {
        await pump(tester, bill: _full(total: 403));

        expect(
          tester.widget<AnimatedSize>(find.byType(AnimatedSize)).duration,
          HikaMotion.base,
        );
      });

      testWidgets('should open at once when reduced motion is on', (
        tester,
      ) async {
        await pump(tester, bill: _full(total: 403), reduceMotion: true);

        expect(find.byType(AnimatedSize), findsNothing);

        await tester.tap(find.text(l10n.checkoutItems(3)));
        await tester.pump();
        expect(find.text(_pizzaName), findsOneWidget);
        expect(
          tester
              .widget<AnimatedRotation>(find.byType(AnimatedRotation))
              .duration,
          Duration.zero,
        );
      });
    });

    group('line rows', () {
      testWidgets('should show quantity, name, choices and the price of all '
          'the pieces at the billed price', (tester) async {
        await pump(
          tester,
          lines: [_pizza(qty: 2, unitPrice: 180)],
          bill: _full(total: 403),
        );
        await tester.tap(find.text('صنف واحد'));
        await tester.pumpAndSettle();

        expect(
          textsOf(tester),
          containsAllInOrder([
            '2',
            _pizzaName,
            l10n.menuMealComponentsJoin(_mediumName, _addonName),
            l10n.money(360),
          ]),
        );
      });

      testWidgets('should show the picks of a meal as its choices', (
        tester,
      ) async {
        await pump(tester, lines: [_meal], bill: _full(total: 403));
        await tester.tap(find.text('صنف واحد'));
        await tester.pumpAndSettle();

        expect(
          textsOf(tester),
          containsAllInOrder(['1', _mealName, _colaName, l10n.money(190)]),
        );
      });

      testWidgets('should show no choices line when the item has none', (
        tester,
      ) async {
        await pump(tester, lines: [_feteer], bill: _full(total: 403));
        await tester.tap(find.text('صنف واحد'));
        await tester.pumpAndSettle();

        expect(
          textsOf(tester),
          containsAllInOrder(['1', _feteerName, l10n.money(85)]),
        );
        expect(find.text(_mediumName), findsNothing);
      });

      testWidgets('should show no choices line while the menu is not here', (
        tester,
      ) async {
        await pump(
          tester,
          lines: [_pizza()],
          bill: _full(total: 403),
          menu: null,
        );
        await tester.tap(find.text('صنف واحد'));
        await tester.pumpAndSettle();

        expect(find.text(_pizzaName), findsOneWidget);
        expect(find.text(_mediumName), findsNothing);
        expect(find.textContaining(_addonName), findsNothing);
      });
    });

    group('states', () {
      testWidgets('should show the bars of the cart while there is no bill', (
        tester,
      ) async {
        await pump(tester, pricing: CheckoutLoad.loading);

        expect(find.byType(CartBillSkeleton), findsOneWidget);
        expect(find.byType(CartBillRows), findsNothing);
        expect(find.text(_editCart), findsOneWidget);
      });

      testWidgets('should show the price error box over the bill when the '
          'pricing failed', (tester) async {
        await pump(
          tester,
          bill: _full(total: 403),
          pricing: CheckoutLoad.failed,
        );

        expect(find.byType(InlineErrorBlock), findsOneWidget);
        expect(
          textsOf(tester),
          containsAllInOrder([_priceError, _retry, _totalLabel]),
        );
      });

      testWidgets('should show the price error box alone when the pricing '
          'failed with no bill', (tester) async {
        await pump(tester, pricing: CheckoutLoad.failed);

        expect(find.byType(InlineErrorBlock), findsOneWidget);
        expect(find.byType(CartBillSkeleton), findsNothing);
        expect(find.byType(CartBillFrame), findsNothing);
      });

      testWidgets('should call onRetry once when the retry of the box is '
          'tapped', (tester) async {
        final taps = await pump(tester, pricing: CheckoutLoad.failed);

        await tester.tap(find.text(_retry));

        expect(taps.retries, hasLength(1));
        expect(taps.edits, isEmpty);
      });

      testWidgets('should show the last bill with no box when offline', (
        tester,
      ) async {
        await pump(
          tester,
          bill: _full(total: 403),
          pricing: CheckoutLoad.offline,
        );

        expect(find.byType(InlineErrorBlock), findsNothing);
        expect(find.text(l10n.money(403)), findsOneWidget);
      });

      testWidgets('should show the all out alert alone when every item is '
          'out', (tester) async {
        await pump(
          tester,
          lines: const [],
          bill: _full(total: 403),
          isAllOut: true,
        );

        expect(find.byType(InlineAlert), findsOneWidget);
        expect(textsOf(tester), [_title, _allOut]);
        expect(find.byType(CartBillFrame), findsNothing);
      });
    });

    group('changes', () {
      /// The yellow of a marked row, inside the card: the alerts over it
      /// are yellow too.
      final yellow = find.descendant(
        of: find.byType(CartBillFrame),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color ==
                  HikaColors.light.warningBg,
        ),
      );

      /// Whether [text] sits on a yellow row.
      bool isMarked(WidgetTester tester, String text) => tester
          .widgetList(yellow)
          .any(
            (box) => tester
                .getRect(find.byWidget(box))
                .contains(tester.getCenter(find.text(text))),
          );

      final priceAlert = l10n.cartPriceChanged(
        '$_pizzaName $_mediumName',
        l10n.money(180),
        l10n.money(170),
      );
      const feeAlert = 'أصبحت رسوم التوصيل إلى منطقة ج 20\u00A0ج.م';

      testWidgets('should show the alert over the card and the bill of the '
          'design when a fee changed', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          bill: _full(
            delivery: const DeliveryPriced(areaId: 'a', fee: 20, isFree: false),
            total: 398,
          ),
          changes: const [FeeChanged(oldFee: 25, newFee: 20)],
        );

        // Assert
        expect(textsOf(tester), [
          _title,
          feeAlert,
          l10n.checkoutItems(3),
          _subtotalLabel,
          l10n.money(445),
          _codeLabel,
          l10n.moneyOff(50),
          _feeLabel,
          l10n.money(20),
          _balanceLabel,
          l10n.moneyOff(17),
          _totalLabel,
          l10n.money(398),
          pointsDelivery,
          _editCart,
        ]);
        expect(
          tester.getBottomLeft(find.byType(InlineAlert)).dy,
          lessThan(tester.getTopLeft(find.byType(CartBillFrame)).dy),
        );
      });

      for (final (name, change, marked, plain) in [
        (
          'a price changed',
          PriceChanged(key: _pizza().key, oldPrice: 170, newPrice: 180),
          _subtotalLabel,
          [_feeLabel, _totalLabel],
        ),
        (
          'an item is out',
          LineOut(key: _feteer.key),
          _subtotalLabel,
          [_feeLabel, _totalLabel],
        ),
        (
          'the fee changed',
          const FeeChanged(oldFee: 25, newFee: 20),
          _feeLabel,
          [_subtotalLabel, _totalLabel],
        ),
        (
          'the fee is told by phone now',
          const FeeByPhoneNow(),
          _feeLabel,
          [_subtotalLabel, _totalLabel],
        ),
        (
          'the code is lost',
          const CodeLost(state: null),
          _totalLabel,
          [_subtotalLabel, _feeLabel],
        ),
        (
          'the balance changed',
          const BalanceChanged(state: null),
          _totalLabel,
          [_subtotalLabel, _feeLabel],
        ),
      ]) {
        testWidgets('should draw $marked alone on yellow when $name', (
          tester,
        ) async {
          // Arrange + Act
          await pump(tester, bill: _full(total: 403), changes: [change]);

          // Assert
          expect(yellow, findsOneWidget);
          expect(isMarked(tester, marked), isTrue);
          for (final label in plain) {
            expect(isMarked(tester, label), isFalse);
          }
        });
      }

      testWidgets('should stack the alerts in page order with their rows on '
          'yellow when items and the fee changed', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          bill: _full(total: 403),
          changes: [
            PriceChanged(key: _pizza().key, oldPrice: 170, newPrice: 180),
            LineGone(key: _meal.key),
            const FeeChanged(oldFee: 25, newFee: 20),
          ],
        );

        // Assert
        expect(
          tester
              .widgetList<InlineAlert>(find.byType(InlineAlert))
              .map((alert) => alert.title),
          [priceAlert, 'لم تعد وجبة الفرد متاحة وأزيلت من الطلب', feeAlert],
        );
        expect(yellow, findsNWidgets(2));
        expect(isMarked(tester, _subtotalLabel), isTrue);
        expect(isMarked(tester, _feeLabel), isTrue);
      });

      testWidgets('should show no alert and no yellow row when nothing '
          'changed', (tester) async {
        // Arrange + Act
        await pump(tester, bill: _full(total: 403));

        // Assert
        expect(find.byType(InlineAlert), findsNothing);
        expect(yellow, findsNothing);
      });

      testWidgets('should show the all out alert alone when every item is '
          'out after a change', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          lines: const [],
          bill: _full(total: 403),
          isAllOut: true,
          changes: [
            LineOut(key: _pizza().key),
            LineOut(key: _meal.key),
            LineOut(key: _feteer.key),
          ],
        );

        // Assert
        expect(textsOf(tester), [_title, _allOut]);
      });

      testWidgets('should not overflow at 130 percent font size on a 360 '
          'wide screen with stacked alerts and the lines open', (tester) async {
        // Arrange
        await pump(
          tester,
          bill: _full(total: 403),
          textScale: 1.3,
          changes: [
            PriceChanged(key: _pizza().key, oldPrice: 1700, newPrice: 12500),
            MealPartOut(key: _meal.key, itemId: 'cola'),
            const FeeChanged(oldFee: 25, newFee: 20),
            const CodeLost(
              state: CodeBelowMin(code: _code, minOrder: 500, left: 55),
            ),
            const BalanceChanged(
              state: BalanceState(
                available: 5,
                minUse: 15,
                applied: 0,
                left: 5,
              ),
            ),
          ],
        );

        // Act
        await tester.ensureVisible(find.text(l10n.checkoutItems(3)));
        await toggle(tester);

        // Assert
        expect(find.text(_feteerName), findsOneWidget);
        expect(find.byType(InlineAlert), findsNWidgets(5));
        expect(tester.takeException(), isNull);
      });
    });

    group('send', () {
      const missing = 'لم يصل الطلب';

      testWidgets('should show the send alert under the title and over the '
          'change alerts when the order is missing', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          bill: _full(total: 398),
          changes: const [FeeChanged(oldFee: 25, newFee: 20)],
          send: const OrderSendMissing(isWatched: true),
        );

        // Assert
        final texts = textsOf(tester);
        expect(texts.take(4), [
          _title,
          missing,
          'لم يسجل الطلب ولم يخصم أي مبلغ',
          'أصبحت رسوم التوصيل إلى منطقة ج 20\u00A0ج.م',
        ]);
      });

      testWidgets('should show no send alert when every item is out', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          lines: const [],
          bill: _full(total: 403),
          isAllOut: true,
          send: const OrderSendMissing(isWatched: true),
        );

        // Assert
        expect(textsOf(tester), [_title, _allOut]);
      });
    });

    group('edit cart', () {
      testWidgets('should call onEditCart once when «تعديل السلة» is tapped', (
        tester,
      ) async {
        final taps = await pump(tester, bill: _full(total: 403));

        await tester.tap(find.text(_editCart));

        expect(taps.edits, hasLength(1));
        expect(taps.retries, isEmpty);
      });
    });

    testWidgets('should not overflow at 130 percent font size on a 360 wide '
        'screen with the lines open', (tester) async {
      await pump(
        tester,
        lines: [_pizza(qty: 12, unitPrice: 1700), _meal, _feteer],
        bill: _full(total: 403),
        pricing: CheckoutLoad.failed,
        textScale: 1.3,
      );
      await toggle(tester);

      expect(tester.takeException(), isNull);
    });
  });
}
