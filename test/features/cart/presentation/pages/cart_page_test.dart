import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/core/widgets/state_views.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_bill.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_menu_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_page_bloc.dart';
import 'package:hika_app/features/cart/presentation/pages/cart_page.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_bill_card.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_bill_skeleton.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_empty_view.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_footer.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_line_alert.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_line_row.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_price_alert.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_price_error.dart';
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_app_config_bloc.dart';
import '../../../../helpers/mock_cart_bloc.dart';
import '../../../../helpers/mock_cart_page_bloc.dart';

class _MockCartMenuBloc extends MockBloc<CartMenuEvent, CartMenuState>
    implements CartMenuBloc {}

class _MockConnectivityBloc
    extends MockBloc<ConnectivityEvent, ConnectivityState>
    implements ConnectivityBloc {}

const _clear = 'إفراغ السلة';
const _yourOrder = 'طلبك';
const _addMore = 'إضافة أصناف أخرى';
const _billTitle = 'الفاتورة';
const _loadFailed = 'تعذر تحميل السلة';
const _retry = 'إعادة المحاولة';
const _remove = 'إزالة';
const _checkout = 'إتمام الطلب';
const _offline = 'لا يوجد اتصال بالإنترنت';

ItemLine _pizza({int qty = 2}) => ItemLine(
  itemId: 'mix',
  name: 'بيتزا ميكس لحوم',
  qty: qty,
  unitPrice: 170,
  size: SizeKey.medium,
);

ItemLine _sauce({int qty = 1}) =>
    ItemLine(itemId: 'ranch', name: 'صوص رانش', qty: qty, unitPrice: 30);

Cart _cart({int pizzas = 2, int sauces = 1}) => Cart(
  lines: [
    _pizza(qty: pizzas),
    _sauce(qty: sauces),
  ],
);

const _ranch = MenuItem(
  id: 'ranch',
  categoryId: 'sauces',
  name: 'صوص رانش',
  price: 30,
  isBestSeller: true,
  isNew: false,
  soldOut: false,
);

const _menu = Menu(
  categories: [
    MenuCategory(
      id: 'pizza',
      name: 'بيتزا',
      items: [
        MenuItem(
          id: 'mix',
          categoryId: 'pizza',
          name: 'بيتزا ميكس لحوم',
          sizes: [
            ItemSize(key: SizeKey.medium, price: 170, soldOut: false),
            ItemSize(key: SizeKey.large, price: 220, soldOut: false),
          ],
          isBestSeller: false,
          isNew: false,
          soldOut: false,
        ),
      ],
    ),
    MenuCategory(id: 'sauces', name: 'صوصات', items: [_ranch]),
  ],
  meals: [],
);

FullBill _bill({Map<String, LineStatus> lines = const {}}) => FullBill(
  preview: CartPreview(
    lines: lines,
    subtotal: 370,
    code: null,
    freeDelivery: null,
    balance: null,
    points: null,
    deliveryFee: null,
    savings: 0,
    total: 370,
  ),
);

/// The answer of the server for [cart].
CartPageState _priced(
  Cart cart, {
  CartPricing pricing = CartPricing.ready,
  Map<String, LineStatus> statuses = const {},
}) => CartPageState(
  cart: cart,
  pricing: pricing,
  bill: _bill(lines: statuses),
  statuses: statuses,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  setUpAll(() {
    registerFallbackValue(const CartCleared());
    registerFallbackValue(const CartPageRetried());
  });

  late MockCartBloc cartBloc;
  late MockCartPageBloc pageBloc;
  late GoRouter router;

  Future<void> pump(
    WidgetTester tester, {
    required CartState cart,
    CartPageState? page,
    CartMenuState menu = const CartMenuState(menu: _menu),
    Stream<CartState> cartChanges = const Stream.empty(),
    Stream<CartPageState> pageChanges = const Stream.empty(),
    ConnectivityState connection = const ConnectivityOnline(),
    Stream<ConnectivityState> connectionChanges = const Stream.empty(),
    ValueNotifier<bool>? visible,
    bool closed = false,
    Size size = const Size(360, 1600),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher
      ..textScaleFactorTestValue = textScale
      // The skeleton shines for ever, so it would never settle.
      ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    cartBloc = mockCartBloc(initial: cart, changes: cartChanges);
    pageBloc = mockCartPageBloc(
      initial: page ?? _priced(cart.cart),
      changes: pageChanges,
    );
    final menuBloc = _MockCartMenuBloc();
    whenListen(
      menuBloc,
      const Stream<CartMenuState>.empty(),
      initialState: menu,
    );
    final connectivityBloc = _MockConnectivityBloc();
    whenListen(connectivityBloc, connectionChanges, initialState: connection);
    final shown = visible ?? ValueNotifier(true);
    if (visible == null) addTearDown(shown.dispose);
    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => BlocProvider<CartMenuBloc>.value(
            value: menuBloc,
            // As go_router does for a tab that is not the open one.
            child: ValueListenableBuilder(
              valueListenable: shown,
              builder: (_, enabled, child) =>
                  TickerMode(enabled: enabled, child: child!),
              child: const CartPage(),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.menu,
          name: AppRoutes.menuName,
          builder: (_, _) => const Text('menu tab'),
        ),
        GoRoute(
          path: AppRoutes.item,
          name: AppRoutes.itemName,
          builder: (_, state) => Text('item ${state.pathParameters['id']}'),
        ),
        GoRoute(
          path: AppRoutes.offers,
          name: AppRoutes.offersName,
          builder: (_, _) => const Text('offers page'),
        ),
        GoRoute(
          path: AppRoutes.checkout,
          name: AppRoutes.checkoutName,
          builder: (_, _) => const Text('checkout page'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<CartBloc>.value(value: cartBloc),
          BlocProvider<CartPageBloc>.value(value: pageBloc),
          BlocProvider<ConnectivityBloc>.value(value: connectivityBloc),
          BlocProvider<AppConfigBloc>.value(
            value: mockAppConfigBloc(
              initial: AppConfigLoaded(
                AppConfig(
                  minSupportedVersion: '1.0.0',
                  latestVersion: '1.0.0',
                  isUnderMaintenance: false,
                  closedNow: closed,
                ),
              ),
            ),
          ),
        ],
        child: MaterialApp.router(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    // Not settled: the spinner of the main button never ends.
    await tester.pump();
  }

  CartState loaded(Cart cart) => CartState(uid: 'u1', cart: cart);

  Finder rowOf(CartLine line) =>
      find.byWidgetPredicate((w) => w is CartLineRow && w.line.key == line.key);

  Finder inRow(CartLine line, Finder matching) =>
      find.descendant(of: rowOf(line), matching: matching);

  CartFooter footerOf(WidgetTester tester) =>
      tester.widget<CartFooter>(find.byType(CartFooter));

  group('CartPage', () {
    group('header', () {
      testWidgets('should show the title and the clear button when there are '
          'lines', (tester) async {
        // Arrange + Act
        await pump(tester, cart: loaded(_cart()));

        // Assert
        expect(find.text(l10n.navCart), findsOneWidget);
        expect(find.text(_clear), findsOneWidget);
      });

      testWidgets('should leave out the clear button when the cart is empty', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, cart: loaded(Cart.empty));

        // Assert
        expect(find.text(l10n.navCart), findsOneWidget);
        expect(find.text(_clear), findsNothing);
      });

      testWidgets('should clear the cart when the clear button is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, cart: loaded(_cart()));

        // Act
        await tester.tap(find.text(_clear));

        // Assert
        verify(() => cartBloc.add(const CartCleared())).called(1);
      });
    });

    group('priced cart', () {
      testWidgets('should show the lines card, the bill and the footer in '
          'order', (tester) async {
        // Arrange + Act
        await pump(tester, cart: loaded(_cart()));

        // Assert
        final tops = [
          for (final finder in [
            find.text(_yourOrder),
            rowOf(_pizza()),
            rowOf(_sauce()),
            find.text(_addMore),
            find.text(_billTitle),
            find.byType(CartBillCard),
            find.byType(CartFooter),
          ])
            tester.getTopLeft(finder).dy,
        ];
        expect(tops, [...tops]..sort());
      });

      testWidgets('should show no alert when nothing is wrong', (tester) async {
        // Arrange + Act
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          page: _priced(
            cart,
            statuses: {
              _pizza().key: const LineOk(unitPrice: 170),
              _sauce().key: const LineOk(unitPrice: 30),
            },
          ),
        );

        // Assert
        expect(find.byType(InlineAlert), findsNothing);
        expect(find.byType(CartLineAlert), findsNothing);
      });

      testWidgets('should give the footer the bill of the cart', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, cart: loaded(_cart()));

        // Assert
        expect(footerOf(tester).bill, _bill());
      });

      testWidgets('should name the choices of a line from the live menu', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, cart: loaded(_cart()));

        // Assert
        expect(inRow(_pizza(), find.text(l10n.itemSizeMedium)), findsOneWidget);
      });

      testWidgets('should strike the price before the offer when an item is on '
          'offer', (tester) async {
        // Arrange
        final sauce = ItemLine(
          itemId: 'ranch',
          name: 'صوص رانش',
          qty: 2,
          unitPrice: 30,
        );
        final menu = Menu(
          categories: [
            MenuCategory(
              id: 'sauces',
              name: 'صوصات',
              items: [
                MenuItem(
                  id: 'ranch',
                  categoryId: 'sauces',
                  name: 'صوص رانش',
                  price: 40,
                  discount: ItemDiscount(
                    percent: 25,
                    endsAt: DateTime.now().add(const Duration(days: 1)),
                  ),
                  isBestSeller: false,
                  isNew: false,
                  soldOut: false,
                ),
              ],
            ),
          ],
          meals: const [],
        );

        // Act
        await pump(
          tester,
          cart: loaded(Cart(lines: [sauce])),
          menu: CartMenuState(menu: menu),
        );

        // Assert
        expect(inRow(sauce, find.text(l10n.money(60))), findsOneWidget);
        expect(inRow(sauce, find.text(l10n.money(80))), findsOneWidget);
      });

      testWidgets('should go to the Menu tab when «إضافة أصناف أخرى» is '
          'tapped', (tester) async {
        // Arrange
        await pump(tester, cart: loaded(_cart()));

        // Act
        await tester.tap(find.text(_addMore));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('menu tab'), findsOneWidget);
      });

      testWidgets('should send the checkout tap when the main button is '
          'tapped', (tester) async {
        // Arrange
        await pump(tester, cart: loaded(_cart()));

        // Act
        await tester.tap(find.text(_checkout));

        // Assert
        verify(() => pageBloc.add(const CartCheckoutTapped())).called(1);
      });
    });

    group('cart being priced', () {
      testWidgets('should show the skeleton and no total when there is no '
          'bill', (tester) async {
        // Arrange + Act
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          page: CartPageState(cart: cart, pricing: CartPricing.pricing),
        );

        // Assert
        expect(find.byType(CartBillSkeleton), findsOneWidget);
        expect(find.byType(CartBillCard), findsNothing);
        expect(footerOf(tester).bill, isNull);
      });

      testWidgets('should show the skeleton and no total when the bill is of '
          'another cart', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          cart: loaded(_cart(pizzas: 3)),
          page: _priced(_cart()),
        );

        // Assert
        expect(find.byType(CartBillSkeleton), findsOneWidget);
        expect(find.byType(CartBillCard), findsNothing);
        expect(footerOf(tester).bill, isNull);
      });

      testWidgets('should keep the strip of the last answer in the footer when '
          'the bill is of another cart', (tester) async {
        // Arrange
        const strip = FreeDeliveryLeft(left: 75, progress: 0.85);
        final priced = _cart();

        // Act
        await pump(
          tester,
          cart: loaded(_cart(pizzas: 3)),
          page: CartPageState(
            cart: priced,
            pricing: CartPricing.ready,
            bill: _bill(),
            strip: strip,
          ),
        );

        // Assert
        expect(footerOf(tester).bill, isNull);
        expect(footerOf(tester).strip, strip);
      });

      testWidgets('should keep the line alert when the cart is priced again', (
        tester,
      ) async {
        // Arrange + Act
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          page: CartPageState(
            cart: cart,
            pricing: CartPricing.pricing,
            statuses: {_sauce().key: const LineSoldOut(unitPrice: 30)},
          ),
        );

        // Assert
        expect(inRow(_sauce(), find.byType(CartLineAlert)), findsOneWidget);
      });

      testWidgets('should show the spinner of the button when a checkout tap '
          'waits', (tester) async {
        // Arrange + Act
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          page: CartPageState(
            cart: cart,
            pricing: CartPricing.pricing,
            checkoutPending: true,
          ),
        );

        // Assert
        expect(footerOf(tester).checkoutPending, isTrue);
      });
    });

    group('offline', () {
      testWidgets('should show the local bill and no banner', (tester) async {
        // Arrange
        final cart = _cart();
        final bill = LocalBill(subtotal: 370, unavailable: const {});

        // Act
        await pump(
          tester,
          cart: loaded(cart),
          page: CartPageState(
            cart: cart,
            pricing: CartPricing.offline,
            bill: bill,
          ),
        );

        // Assert
        expect(
          tester.widget<CartBillCard>(find.byType(CartBillCard)).bill,
          bill,
        );
        expect(find.byType(InlineAlert), findsNothing);
      });
    });

    group('price error', () {
      testWidgets('should show the banner over the last bill', (tester) async {
        // Arrange + Act
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          page: _priced(cart, pricing: CartPricing.failed),
        );

        // Assert
        expect(find.byType(CartPriceError), findsOneWidget);
        expect(find.byType(CartBillCard), findsOneWidget);
      });

      testWidgets('should price again when the retry is tapped', (
        tester,
      ) async {
        // Arrange
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          page: _priced(cart, pricing: CartPricing.failed),
        );

        // Act
        await tester.tap(find.text(_retry));

        // Assert
        verify(() => pageBloc.add(const CartPageRetried())).called(1);
      });
    });

    group('alerts', () {
      testWidgets('should name the new price over the lines when a price '
          'changed', (tester) async {
        // Arrange + Act
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          page: _priced(
            cart,
            statuses: {
              _pizza().key: const LinePriceChanged(
                unitPrice: 180,
                oldUnitPrice: 170,
              ),
            },
          ),
        );

        // Assert
        expect(
          find.text(
            l10n.cartPriceChanged(
              'بيتزا ميكس لحوم ${l10n.itemSizeMedium}',
              l10n.money(180),
              l10n.money(170),
            ),
          ),
          findsOneWidget,
        );
        expect(
          tester.getTopLeft(find.byType(CartPriceAlert)).dy,
          lessThan(tester.getTopLeft(find.text(_yourOrder)).dy),
        );
      });

      testWidgets('should give no alert box to a line when only its price '
          'changed', (tester) async {
        // Arrange + Act
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          page: _priced(
            cart,
            statuses: {
              _pizza().key: const LinePriceChanged(
                unitPrice: 180,
                oldUnitPrice: 170,
              ),
            },
          ),
        );

        // Assert
        expect(tester.widget<CartLineRow>(rowOf(_pizza())).alert, isNull);
      });

      testWidgets('should remove the line when «إزالة» of its alert is '
          'tapped', (tester) async {
        // Arrange
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          page: _priced(
            cart,
            statuses: {_pizza().key: const LineSoldOut(unitPrice: 170)},
          ),
        );

        // Act
        await tester.tap(find.text(_remove));

        // Assert
        verify(() => cartBloc.add(CartLineQtyChanged(_pizza().key, 0)))
            .called(1);
      });

      testWidgets('should turn the main button off when no line can be '
          'ordered', (tester) async {
        // Arrange + Act
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          page: _priced(
            cart,
            statuses: {
              _pizza().key: const LineSoldOut(unitPrice: 170),
              _sauce().key: const LineRemoved(),
            },
          ),
        );

        // Assert
        expect(footerOf(tester).nothingToOrder, isTrue);
      });
    });

    group('closed', () {
      testWidgets('should show the neutral banner over the lines when the '
          'restaurant is closed', (tester) async {
        // Arrange + Act
        await pump(tester, cart: loaded(_cart()), closed: true);

        // Assert
        final banner = find.byType(InlineAlert);
        expect(
          tester.widget<InlineAlert>(banner).tone,
          InlineAlertTone.neutral,
        );
        expect(find.text(l10n.menuClosedTitle), findsOneWidget);
        expect(
          tester.getTopLeft(banner).dy,
          lessThan(tester.getTopLeft(find.text(_yourOrder)).dy),
        );
      });

      testWidgets('should keep the space of the design around the banner', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, cart: loaded(_cart()), closed: true);

        // Assert: 56 header, then 8 over the banner and 20 under it.
        final banner = tester.getRect(find.byType(InlineAlert));
        expect(banner.top, 56 + 8);
        expect(tester.getTopLeft(find.text(_yourOrder)).dy - banner.bottom, 20);
      });
    });

    group('quantity', () {
      testWidgets('should send one more when plus is tapped', (tester) async {
        // Arrange
        await pump(tester, cart: loaded(_cart()));

        // Act
        await tester.tap(
          inRow(_pizza(), find.bySemanticsLabel(l10n.qtyIncrease)),
        );

        // Assert
        verify(() => cartBloc.add(CartLineQtyChanged(_pizza().key, 3)))
            .called(1);
      });

      testWidgets('should send one less when minus is tapped', (tester) async {
        // Arrange
        await pump(tester, cart: loaded(_cart()));

        // Act
        await tester.tap(
          inRow(_pizza(), find.bySemanticsLabel(l10n.qtyDecrease)),
        );

        // Assert
        verify(() => cartBloc.add(CartLineQtyChanged(_pizza().key, 1)))
            .called(1);
      });

      testWidgets('should send zero when the trash is tapped', (tester) async {
        // Arrange
        await pump(tester, cart: loaded(_cart()));

        // Act
        await tester.tap(
          inRow(_sauce(), find.bySemanticsLabel(l10n.qtyRemove)),
        );

        // Assert
        verify(() => cartBloc.add(CartLineQtyChanged(_sauce().key, 0)))
            .called(1);
      });

      testWidgets('should only say the max when plus is tapped at 20', (
        tester,
      ) async {
        // Arrange
        await pump(tester, cart: loaded(_cart(pizzas: maxLineQty)));

        // Act
        await tester.tap(
          inRow(_pizza(), find.bySemanticsLabel(l10n.qtyIncrease)),
        );
        await tester.pump();

        // Assert
        expect(find.text('الحد الأقصى 20 قطعة'), findsOneWidget);
        verifyNever(() => cartBloc.add(any(that: isA<CartLineQtyChanged>())));
      });

      testWidgets('should build only the changed line again when a quantity '
          'changes', (tester) async {
        // Arrange
        final carts = StreamController<CartState>();
        final pages = StreamController<CartPageState>();
        addTearDown(carts.close);
        addTearDown(pages.close);
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          cartChanges: carts.stream,
          pageChanges: pages.stream,
        );
        final pizzaBefore = tester.widget(rowOf(_pizza()));
        final sauceBefore = tester.widget(rowOf(_sauce()));

        // Act
        final changed = _cart(pizzas: 3);
        carts.add(loaded(changed));
        pages.add(CartPageState(cart: changed, pricing: CartPricing.pricing));
        await tester.pumpAndSettle();

        // Assert: a widget that was not built again is the same instance.
        expect(tester.widget(rowOf(_pizza())), isNot(same(pizzaBefore)));
        expect(tester.widget(rowOf(_sauce())), same(sauceBefore));
      });

      testWidgets('should drop the row when its line is removed', (
        tester,
      ) async {
        // Arrange
        final carts = StreamController<CartState>();
        addTearDown(carts.close);
        await pump(tester, cart: loaded(_cart()), cartChanges: carts.stream);

        // Act
        carts.add(loaded(Cart(lines: [_sauce()])));
        await tester.pumpAndSettle();

        // Assert
        expect(rowOf(_pizza()), findsNothing);
        expect(rowOf(_sauce()), findsOneWidget);
      });
    });

    group('empty', () {
      testWidgets('should show only the empty view when the cart has no '
          'lines', (tester) async {
        // Arrange + Act
        await pump(tester, cart: loaded(Cart.empty));

        // Assert
        expect(find.byType(CartEmptyView), findsOneWidget);
        expect(find.byType(CartFooter), findsNothing);
      });

      testWidgets('should show the empty view when the lines are cleared', (
        tester,
      ) async {
        // Arrange
        final carts = StreamController<CartState>();
        addTearDown(carts.close);
        await pump(tester, cart: loaded(_cart()), cartChanges: carts.stream);

        // Act
        carts.add(loaded(Cart.empty));
        await tester.pumpAndSettle();

        // Assert
        expect(find.byType(CartEmptyView), findsOneWidget);
        expect(find.byType(CartLineRow), findsNothing);
      });

      testWidgets('should go to the Menu tab when its button is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, cart: loaded(Cart.empty));

        // Act
        await tester.tap(find.text(l10n.cartEmptyAction));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('menu tab'), findsOneWidget);
      });

      testWidgets('should open the item page when a best seller is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(
          tester,
          cart: loaded(Cart.empty),
          menu: const CartMenuState(menu: _menu, bestSellers: [_ranch]),
        );

        // Act
        await tester.tap(find.text(l10n.money(30)));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('item ranch'), findsOneWidget);
      });

      testWidgets('should open the Offers page when the offers line is '
          'tapped', (tester) async {
        // Arrange
        await pump(
          tester,
          cart: loaded(Cart.empty),
          menu: const CartMenuState(menu: _menu, hasOffers: true),
        );

        // Act
        await tester.tap(find.text(l10n.cartEmptyOffers));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('offers page'), findsOneWidget);
      });
    });

    group('load failed', () {
      const failed = CartState(uid: 'u1', loadFailed: true);

      testWidgets('should show the error and not the empty view', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, cart: failed);

        // Assert
        expect(find.byType(ErrorFullScreen), findsOneWidget);
        expect(find.text(_loadFailed), findsOneWidget);
        expect(find.text('حاول مرة أخرى'), findsOneWidget);
        expect(find.byType(CartEmptyView), findsNothing);
        expect(find.text(_clear), findsNothing);
      });

      testWidgets('should read the cart again when the retry is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, cart: failed);

        // Act
        await tester.tap(find.text(_retry));

        // Assert
        verify(() => cartBloc.add(const CartReloaded())).called(1);
      });
    });

    group('shown and hidden', () {
      late StreamController<CartState> carts;
      late ValueNotifier<bool> visible;

      setUp(() {
        carts = StreamController<CartState>.broadcast();
        visible = ValueNotifier(true);
        addTearDown(carts.close);
        addTearDown(visible.dispose);
      });

      testWidgets('should open the pricing once with the cart when the page is '
          'shown', (tester) async {
        // Arrange + Act
        final cart = _cart();
        await pump(tester, cart: loaded(cart));

        // Assert
        verify(
          () =>
              pageBloc.add(CartPageOpened(uid: 'u1', cart: cart, online: true)),
        ).called(1);
        verifyNever(() => pageBloc.add(any()));
      });

      testWidgets('should not open the pricing again when the page is built '
          'again', (tester) async {
        // Arrange
        await pump(tester, cart: loaded(_cart()));
        clearInteractions(pageBloc);

        // Act
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        await tester.pump();

        // Assert
        verifyNever(() => pageBloc.add(any()));
      });

      testWidgets('should send nothing when the page is built hidden', (
        tester,
      ) async {
        // Arrange
        visible.value = false;

        // Act
        await pump(tester, cart: loaded(_cart()), visible: visible);

        // Assert
        verifyNever(() => pageBloc.add(any()));
      });

      testWidgets('should leave the cart change to the shell when the account '
          'is the same', (tester) async {
        // Arrange
        await pump(tester, cart: loaded(_cart()), cartChanges: carts.stream);
        clearInteractions(pageBloc);

        // Act
        carts.add(loaded(_cart(pizzas: 3)));
        await tester.pump();

        // Assert
        verifyNever(() => pageBloc.add(any()));
      });

      testWidgets('should open the pricing again when only the account '
          'changes', (tester) async {
        // Arrange
        final cart = _cart();
        await pump(tester, cart: loaded(cart), cartChanges: carts.stream);
        clearInteractions(pageBloc);

        // Act
        carts.add(CartState(uid: 'u2', cart: cart));
        await tester.pump();

        // Assert
        verify(
          () =>
              pageBloc.add(CartPageOpened(uid: 'u2', cart: cart, online: true)),
        ).called(1);
        verifyNever(() => pageBloc.add(any()));
      });

      testWidgets('should send nothing when the account changes while the page '
          'is hidden', (tester) async {
        // Arrange
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          cartChanges: carts.stream,
          visible: visible,
        );
        visible.value = false;
        await tester.pump();
        clearInteractions(pageBloc);

        // Act
        carts.add(CartState(uid: 'u2', cart: cart));
        await tester.pump();

        // Assert
        verifyNever(() => pageBloc.add(any()));
      });

      testWidgets('should send nothing when only a notice comes', (
        tester,
      ) async {
        // Arrange
        final cart = _cart();
        await pump(tester, cart: loaded(cart), cartChanges: carts.stream);
        clearInteractions(pageBloc);

        // Act
        carts.add(
          CartState(
            uid: 'u1',
            cart: cart,
            notice: const CartSaveFailedNotice(1),
          ),
        );
        await tester.pump();

        // Assert
        verifyNever(() => pageBloc.add(any()));
      });

      testWidgets('should send nothing when the cart changes while the page is '
          'hidden', (tester) async {
        // Arrange
        await pump(
          tester,
          cart: loaded(_cart()),
          cartChanges: carts.stream,
          visible: visible,
        );
        visible.value = false;
        await tester.pump();
        clearInteractions(pageBloc);

        // Act
        carts.add(loaded(_cart(pizzas: 3)));
        await tester.pump();

        // Assert
        verifyNever(() => pageBloc.add(any()));
      });

      testWidgets('should open the pricing with the current cart when the page '
          'is shown again', (tester) async {
        // Arrange
        await pump(
          tester,
          cart: loaded(_cart()),
          cartChanges: carts.stream,
          visible: visible,
        );
        visible.value = false;
        await tester.pump();
        final changed = _cart(pizzas: 3);
        carts.add(loaded(changed));
        await tester.pump();
        clearInteractions(pageBloc);

        // Act
        visible.value = true;
        await tester.pump();

        // Assert
        verify(
          () => pageBloc.add(
            CartPageOpened(uid: 'u1', cart: changed, online: true),
          ),
        ).called(1);
        verifyNever(() => pageBloc.add(any()));
      });
    });

    group('new prices', () {
      const newPrice = LinePriceChanged(unitPrice: 180, oldUnitPrice: 170);
      final accepted = CartPricesAccepted({_pizza().key: 180});

      late ValueNotifier<bool> visible;

      setUp(() {
        visible = ValueNotifier(true);
        addTearDown(visible.dispose);
      });

      Future<void> hide(WidgetTester tester) async {
        visible.value = false;
        await tester.pump();
      }

      testWidgets('should accept only the changed prices once when the page is '
          'left', (tester) async {
        // Arrange
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          page: _priced(
            cart,
            statuses: {
              _pizza().key: newPrice,
              _sauce().key: const LineOk(unitPrice: 30),
            },
          ),
          visible: visible,
        );

        // Act
        await hide(tester);

        // Assert
        verify(() => cartBloc.add(accepted)).called(1);
      });

      testWidgets('should accept nothing while the page is still shown', (
        tester,
      ) async {
        // Arrange + Act
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          page: _priced(cart, statuses: {_pizza().key: newPrice}),
        );

        // Assert
        verifyNever(() => cartBloc.add(any()));
      });

      testWidgets('should accept nothing when no price changed', (
        tester,
      ) async {
        // Arrange
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          page: _priced(
            cart,
            statuses: {_sauce().key: const LineSoldOut(unitPrice: 30)},
          ),
          visible: visible,
        );

        // Act
        await hide(tester);

        // Assert
        verifyNever(() => cartBloc.add(any()));
      });

      testWidgets('should leave out a line that is no longer in the cart', (
        tester,
      ) async {
        // Arrange
        await pump(
          tester,
          cart: loaded(Cart(lines: [_sauce()])),
          page: _priced(_cart(), statuses: {_pizza().key: newPrice}),
          visible: visible,
        );

        // Act
        await hide(tester);

        // Assert
        verifyNever(() => cartBloc.add(any()));
      });

      testWidgets('should leave out a line that has another price since', (
        tester,
      ) async {
        // Arrange
        final cart = Cart(lines: [_pizza().withUnitPrice(190), _sauce()]);
        await pump(
          tester,
          cart: loaded(cart),
          page: _priced(_cart(), statuses: {_pizza().key: newPrice}),
          visible: visible,
        );

        // Act
        await hide(tester);

        // Assert
        verifyNever(() => cartBloc.add(any()));
      });

      testWidgets('should accept them when the page is removed while shown', (
        tester,
      ) async {
        // Arrange
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          page: _priced(cart, statuses: {_pizza().key: newPrice}),
        );

        // Act
        await tester.pumpWidget(const SizedBox());

        // Assert
        verify(() => cartBloc.add(accepted)).called(1);
      });

      testWidgets('should not accept them again when the page is removed while '
          'hidden', (tester) async {
        // Arrange
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          page: _priced(cart, statuses: {_pizza().key: newPrice}),
          visible: visible,
        );
        await hide(tester);
        clearInteractions(cartBloc);

        // Act
        await tester.pumpWidget(const SizedBox());

        // Assert
        verifyNever(() => cartBloc.add(any()));
      });

      testWidgets(
        'should show no price alert when the cart has the new price',
        (tester) async {
          // Arrange + Act: the statuses are still the ones of the last visit.
          await pump(
            tester,
            cart: loaded(Cart(lines: [_pizza().withUnitPrice(180), _sauce()])),
            page: _priced(_cart(), statuses: {_pizza().key: newPrice}),
          );

          // Assert
          expect(find.byType(CartPriceAlert), findsNothing);
        },
      );
    });

    group('connection', () {
      late StreamController<ConnectivityState> connections;
      late ValueNotifier<bool> visible;

      setUp(() {
        connections = StreamController<ConnectivityState>.broadcast();
        visible = ValueNotifier(true);
        addTearDown(connections.close);
        addTearDown(visible.dispose);
      });

      testWidgets('should open the pricing offline when there is no '
          'connection', (tester) async {
        // Arrange + Act
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          connection: const ConnectivityOffline(),
        );

        // Assert
        verify(
          () => pageBloc.add(
            CartPageOpened(uid: 'u1', cart: cart, online: false),
          ),
        ).called(1);
      });

      testWidgets('should open the pricing online when the connection is not '
          'known yet', (tester) async {
        // Arrange + Act
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          connection: const ConnectivityInitial(),
        );

        // Assert
        verify(
          () =>
              pageBloc.add(CartPageOpened(uid: 'u1', cart: cart, online: true)),
        ).called(1);
      });

      testWidgets('should tell when the connection is lost', (tester) async {
        // Arrange
        await pump(
          tester,
          cart: loaded(_cart()),
          connectionChanges: connections.stream,
        );

        // Act
        connections.add(const ConnectivityOffline());
        await tester.pump();

        // Assert
        verify(() => pageBloc.add(const CartPageOnlineChanged(online: false)))
            .called(1);
      });

      testWidgets('should tell when the connection is back', (tester) async {
        // Arrange
        await pump(
          tester,
          cart: loaded(_cart()),
          connection: const ConnectivityOffline(),
          connectionChanges: connections.stream,
        );

        // Act
        connections.add(const ConnectivityOnline());
        await tester.pump();

        // Assert
        verify(() => pageBloc.add(const CartPageOnlineChanged(online: true)))
            .called(1);
      });

      testWidgets('should send nothing when the unknown connection turns out '
          'to be online', (tester) async {
        // Arrange
        await pump(
          tester,
          cart: loaded(_cart()),
          connection: const ConnectivityInitial(),
          connectionChanges: connections.stream,
        );
        clearInteractions(pageBloc);

        // Act
        connections.add(const ConnectivityOnline());
        await tester.pump();

        // Assert
        verifyNever(() => pageBloc.add(any()));
      });

      testWidgets('should tell when the connection changes while the page is '
          'hidden', (tester) async {
        // Arrange
        await pump(
          tester,
          cart: loaded(_cart()),
          connectionChanges: connections.stream,
          visible: visible,
        );
        visible.value = false;
        await tester.pump();
        clearInteractions(pageBloc);

        // Act
        connections.add(const ConnectivityOffline());
        await tester.pump();

        // Assert
        verify(() => pageBloc.add(const CartPageOnlineChanged(online: false)))
            .called(1);
        verifyNever(() => pageBloc.add(any()));
      });
    });

    group('checkout outcome', () {
      const open = (result: CheckoutResult.open, seq: 1);
      const offline = (result: CheckoutResult.offline, seq: 1);

      late StreamController<CartPageState> pages;
      late ValueNotifier<bool> visible;

      setUp(() {
        pages = StreamController<CartPageState>.broadcast();
        visible = ValueNotifier(true);
        addTearDown(pages.close);
        addTearDown(visible.dispose);
      });

      Future<void> pumpPage(WidgetTester tester) => pump(
        tester,
        cart: loaded(_cart()),
        pageChanges: pages.stream,
        visible: visible,
      );

      Future<void> answer(WidgetTester tester, CheckoutOutcome outcome) async {
        pages.add(_priced(_cart()).copyWith(outcome: outcome));
        await tester.pumpAndSettle();
      }

      Future<void> show(WidgetTester tester, {required bool shown}) async {
        visible.value = shown;
        await tester.pumpAndSettle();
      }

      testWidgets('should open the checkout when the answer is open', (
        tester,
      ) async {
        // Arrange
        await pumpPage(tester);

        // Act
        await answer(tester, open);

        // Assert
        expect(find.text('checkout page'), findsOneWidget);
      });

      testWidgets('should not open the checkout again when the state changes '
          'with the same answer', (tester) async {
        // Arrange
        await pumpPage(tester);
        await answer(tester, open);
        router.pop();
        await tester.pumpAndSettle();

        // Act
        pages.add(
          _priced(
            _cart(),
            pricing: CartPricing.pricing,
          ).copyWith(outcome: open),
        );
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('checkout page'), findsNothing);
      });

      testWidgets('should not open the checkout when the answer comes while '
          'the page is hidden', (tester) async {
        // Arrange
        await pumpPage(tester);
        await show(tester, shown: false);

        // Act
        await answer(tester, open);

        // Assert
        expect(find.text('checkout page'), findsNothing);
      });

      testWidgets('should not open the checkout when the page is shown again '
          'after an answer it missed', (tester) async {
        // Arrange
        await pumpPage(tester);
        await show(tester, shown: false);
        await answer(tester, open);

        // Act
        await show(tester, shown: true);

        // Assert
        expect(find.text('checkout page'), findsNothing);
      });

      testWidgets('should say there is no connection when the answer is '
          'offline', (tester) async {
        // Arrange
        await pumpPage(tester);

        // Act
        await answer(tester, offline);

        // Assert
        expect(find.text(_offline), findsOneWidget);
        expect(find.text('checkout page'), findsNothing);
      });

      testWidgets('should say nothing when the offline answer comes while the '
          'page is hidden', (tester) async {
        // Arrange
        await pumpPage(tester);
        await show(tester, shown: false);

        // Act
        await answer(tester, offline);

        // Assert
        expect(find.text(_offline), findsNothing);
      });

      testWidgets('should send the checkout tap again when the retry is '
          'tapped', (tester) async {
        // Arrange
        await pumpPage(tester);
        await answer(tester, offline);

        // Act
        await tester.tap(find.text(_retry));

        // Assert
        verify(() => pageBloc.add(const CartCheckoutTapped())).called(1);
      });

      testWidgets('should send nothing when the retry is tapped after the page '
          'is left', (tester) async {
        // Arrange
        await pumpPage(tester);
        await answer(tester, offline);
        await show(tester, shown: false);

        // Act
        await tester.tap(find.text(_retry));

        // Assert
        verifyNever(() => pageBloc.add(const CartCheckoutTapped()));
      });
    });

    testWidgets('should scroll to the end of the bill when the font is 130 % '
        'on 360 × 640', (tester) async {
      // Arrange
      await pump(
        tester,
        cart: loaded(_cart()),
        size: const Size(360, 640),
        textScale: 1.3,
      );

      // Act
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();

      // Assert: 24 under the bill. An overflow would fail the test by itself.
      expect(
        tester.getTopLeft(find.byType(CartFooter)).dy -
            tester.getBottomLeft(find.byType(CartBillCard)).dy,
        24,
      );
    });
  });
}
