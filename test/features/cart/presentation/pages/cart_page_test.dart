import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/launcher/url_launcher_service.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_spinner.dart';
import 'package:hika_app/core/widgets/hika_switch.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/core/widgets/qty_stepper.dart';
import 'package:hika_app/core/widgets/state_views.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/usecases/start_areas_sync.dart';
import 'package:hika_app/features/address/domain/usecases/watch_delivery_areas.dart';
import 'package:hika_app/features/address/presentation/bloc/addresses_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/areas_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:hika_app/features/address/presentation/widgets/address_card.dart';
import 'package:hika_app/features/address/presentation/widgets/area_row.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_bill.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/domain/usecases/load_last_bill.dart';
import 'package:hika_app/features/cart/domain/usecases/preview_cart.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_menu_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_page_bloc.dart';
import 'package:hika_app/features/cart/presentation/pages/cart_page.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_area_closed_alert.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_balance_panel.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_bill_card.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_bill_skeleton.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_code_box.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_code_section.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_discounts_card.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_empty_view.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_footer.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_line_alert.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_line_row.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_place_row.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_price_alert.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_price_error.dart';
import 'package:hika_app/features/cart/presentation/widgets/cross_sell_card.dart';
import 'package:hika_app/features/cart/presentation/widgets/cross_sell_row.dart';
import 'package:hika_app/features/cart/presentation/widgets/keep_below_in_place.dart';
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/entities/menu_tile.dart';
import 'package:hika_app/features/offers/domain/entities/offers.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_addresses_bloc.dart';
import '../../../../helpers/mock_app_config_bloc.dart';
import '../../../../helpers/mock_cart_bloc.dart';
import '../../../../helpers/mock_cart_page_bloc.dart';
import '../../../../helpers/mock_delivery_place_bloc.dart';

class _MockCartMenuBloc extends MockBloc<CartMenuEvent, CartMenuState>
    implements CartMenuBloc {}

class _MockConnectivityBloc
    extends MockBloc<ConnectivityEvent, ConnectivityState>
    implements ConnectivityBloc {}

class _MockPreviewCart extends Mock implements PreviewCart {}

class _MockLoadLastBill extends Mock implements LoadLastBill {}

class _MockWatchDeliveryAreas extends Mock implements WatchDeliveryAreas {}

class _MockStartAreasSync extends Mock implements StartAreasSync {}

class _MockUrlLauncherService extends Mock implements UrlLauncherService {}

/// Sets the code at once, with no storage.
class _FakeCartBloc extends Bloc<CartEvent, CartState> implements CartBloc {
  _FakeCartBloc(super.initialState) {
    on<CartPromoCodeSet>(
      (event, emit) => emit(
        CartState(uid: state.uid, cart: state.cart.withPromoCode(event.code)),
      ),
    );
  }
}

const _clear = 'إفراغ السلة';
const _yourOrder = 'أصنافك';
const _addMore = 'إضافة أصناف أخرى';
const _billTitle = 'الفاتورة';
const _loadFailed = 'تعذر تحميل السلة';
const _retry = 'إعادة المحاولة';
const _remove = 'إزالة';
const _checkout = 'إتمام الطلب';
const _offline = 'لا يوجد اتصال بالإنترنت';
const _discounts = 'الخصومات';
const _codeHint = 'أدخل كود الخصم';
const _apply = 'تطبيق';
const _notFound = 'هذا الكود غير موجود';
const _code = 'HIKA20';
const _crossSell = 'أضف إلى طلبك';
const _pick = 'اختيار';
const _change = 'تغيير';
const _changeArea = 'تغيير المنطقة';
const _areasTitle = 'إلى أين التوصيل';
const _notListed = 'منطقتي غير موجودة';
const _call = 'الاتصال بالمطعم';
const _pickup = 'استلام من الفرع';
const _feeLater = 'تحدد بعد اختيار المنطقة';
const _phone = '+201000000000';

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

MenuItem _extra(String id, String name, int price) => MenuItem(
  id: id,
  categoryId: 'sides',
  name: name,
  price: price,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
  showInCart: true,
);

final _can = _extra('can', 'كانز', 20);
final _fries = _extra('fries', 'باكيت بطاطس', 30);

final _canLine = ItemLine(itemId: 'can', name: 'كانز', qty: 1, unitPrice: 20);

final _codeOffer = CodeOffer(
  code: PromoCode(
    code: _code,
    value: const PercentOff(20),
    endsAt: DateTime(2026, 12, 20, 23),
  ),
  lastDay: DateTime.utc(2026, 12, 20),
  daysLeft: 1,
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

FullBill _bill({Map<String, LineStatus> lines = const {}, Points? points}) =>
    FullBill(
      preview: CartPreview(
        lines: lines,
        subtotal: 370,
        code: null,
        codeRule: null,
        freeDelivery: null,
        balance: null,
        points: points,
        earn: null,
        deliveryFee: null,
        delivery: null,
        savings: 0,
        total: 370,
      ),
    );

/// The stored place was read, and nothing is chosen.
const _noPlace = DeliveryPlaceState(uid: 'u1', isReady: true);

DeliveryArea _area(
  String id,
  String name, {
  AreaFee fee = const FixedFee(amount: 25, minutes: 45),
  bool isOpen = true,
}) => DeliveryArea(
  id: id,
  name: name,
  group: AreaGroup.city,
  fee: fee,
  isOpen: isOpen,
  center: const GeoLocation(lat: 30, lng: 31),
  limitKm: 1,
);

final _station = _area('station', 'المحطة');
final _closedStation = _area('station', 'المحطة', isOpen: false);
final _market = _area(
  'market',
  'السوق',
  fee: const FixedFee(amount: 35, minutes: 45),
);
final _village = _area('village', 'العزبة', fee: const FeeByPhone(minutes: 60));

/// The place is [area] alone, or an address in it when there is a [label].
DeliveryPlaceState _placeIn(DeliveryArea area, {AddressLabel? label}) =>
    DeliveryPlaceState(
      uid: 'u1',
      isReady: true,
      place: label == null
          ? AreaPlace(area.id)
          : AddressPlace(addressId: 'a1', areaId: area.id),
      address: label == null
          ? null
          : Address(
              id: 'a1',
              label: label,
              areaId: area.id,
              description: 'بجوار المسجد',
              location: null,
              createdAt: DateTime(2026),
            ),
      area: AreaFound(area),
    );

const _pendingPlace = DeliveryPlaceState(
  uid: 'u1',
  isReady: true,
  place: AreaPlace('station'),
  area: AreaPending(),
);

const _missingPlace = DeliveryPlaceState(
  uid: 'u1',
  isReady: true,
  place: AreaPlace('station'),
  area: AreaMissing(),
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
    registerFallbackValue(const CartMenuStarted());
    registerFallbackValue(const DeliveryPlaceUserChanged(null));
  });

  late MockCartBloc cartBloc;
  late MockCartPageBloc pageBloc;
  late _MockCartMenuBloc menuBloc;
  late MockDeliveryPlaceBloc placeBloc;
  late MockAddressesBloc addressesBloc;
  late _MockUrlLauncherService launcher;
  late GoRouter router;

  /// The `extra` the item or meal page was opened with.
  Object? openedExtra;

  /// The query the checkout was opened with.
  Map<String, String>? checkoutQuery;

  /// [realCart] and [realPage] take the place of the mocks.
  Future<void> pump(
    WidgetTester tester, {
    required CartState cart,
    CartPageState? page,
    CartMenuState menu = const CartMenuState(menu: _menu),
    Stream<CartState> cartChanges = const Stream.empty(),
    Stream<CartPageState> pageChanges = const Stream.empty(),
    Stream<CartMenuState> menuChanges = const Stream.empty(),
    ConnectivityState connection = const ConnectivityOnline(),
    Stream<ConnectivityState> connectionChanges = const Stream.empty(),
    ValueNotifier<bool>? visible,
    bool closed = false,
    Size size = const Size(360, 1600),
    double textScale = 1,
    CartBloc? realCart,
    CartPageBloc? realPage,
    DeliveryPlaceState place = _noPlace,
    Stream<DeliveryPlaceState> placeChanges = const Stream.empty(),
    AddressesState addresses = const AddressesState(),
    List<DeliveryArea> areas = const [],
    String? restaurantPhone,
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
    menuBloc = _MockCartMenuBloc();
    whenListen(menuBloc, menuChanges, initialState: menu);
    final connectivityBloc = _MockConnectivityBloc();
    whenListen(connectivityBloc, connectionChanges, initialState: connection);
    placeBloc = mockDeliveryPlaceBloc(initial: place, changes: placeChanges);
    addressesBloc = mockAddressesBloc(initial: addresses);
    final watchAreas = _MockWatchDeliveryAreas();
    when(watchAreas.call).thenAnswer((_) => Stream.value(ApiSuccess(areas)));
    launcher = _MockUrlLauncherService();
    final shown = visible ?? ValueNotifier(true);
    if (visible == null) addTearDown(shown.dispose);
    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => MultiBlocProvider(
            providers: [
              BlocProvider<CartMenuBloc>.value(value: menuBloc),
              BlocProvider<AreasBloc>(
                create: (_) =>
                    AreasBloc(watchAreas, _MockStartAreasSync())
                      ..add(const AreasStarted()),
              ),
            ],
            // As go_router does for a tab that is not the open one.
            child: ValueListenableBuilder(
              valueListenable: shown,
              builder: (_, enabled, child) =>
                  TickerMode(enabled: enabled, child: child!),
              child: CartPage(launcher: launcher),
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
          builder: (_, state) {
            openedExtra = state.extra;
            return Text('item ${state.pathParameters['id']}');
          },
        ),
        GoRoute(
          path: AppRoutes.meal,
          name: AppRoutes.mealName,
          builder: (_, state) {
            openedExtra = state.extra;
            return Text('meal ${state.pathParameters['id']}');
          },
        ),
        GoRoute(
          path: AppRoutes.offers,
          name: AppRoutes.offersName,
          builder: (_, _) => const Text('offers page'),
        ),
        GoRoute(
          path: AppRoutes.checkout,
          name: AppRoutes.checkoutName,
          builder: (_, state) {
            checkoutQuery = state.uri.queryParameters;
            return const Text('checkout page');
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<CartBloc>.value(value: realCart ?? cartBloc),
          BlocProvider<CartPageBloc>.value(value: realPage ?? pageBloc),
          BlocProvider<ConnectivityBloc>.value(value: connectivityBloc),
          BlocProvider<DeliveryPlaceBloc>.value(value: placeBloc),
          BlocProvider<AddressesBloc>.value(value: addressesBloc),
          BlocProvider<AppConfigBloc>.value(
            value: mockAppConfigBloc(
              initial: AppConfigLoaded(
                AppConfig(
                  minSupportedVersion: '1.0.0',
                  latestVersion: '1.0.0',
                  isUnderMaintenance: false,
                  restaurantPhone: restaurantPhone,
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

      testWidgets('should keep the space of the design around the error', (
        tester,
      ) async {
        // Arrange + Act
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          page: _priced(cart, pricing: CartPricing.failed),
        );

        // Assert: 56 header, then 8 over the alert and 8 to the delivery row.
        final alert = tester.getRect(find.byType(InlineAlert));
        expect(alert.top, 56 + 8);
        expect(
          tester.getTopLeft(find.byType(CartPlaceRow)).dy - alert.bottom,
          8,
        );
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

      group('when the cart is priced again', () {
        final cart = _cart();

        /// The page after a failed pricing, then through [next].
        Future<void> pumpThrough(
          WidgetTester tester,
          List<CartPricing> next,
        ) async {
          final pages = StreamController<CartPageState>.broadcast();
          addTearDown(pages.close);
          await pump(
            tester,
            cart: loaded(cart),
            page: _priced(cart, pricing: CartPricing.failed),
            pageChanges: pages.stream,
          );
          for (final pricing in next) {
            pages.add(_priced(cart, pricing: pricing));
            await tester.pump(Duration.zero);
          }
        }

        testWidgets('should stay when there is no answer yet', (tester) async {
          // Arrange + Act
          await pumpThrough(tester, [CartPricing.pricing]);

          // Assert
          expect(find.byType(CartPriceError), findsOneWidget);
        });

        for (final end in [
          CartPricing.ready,
          CartPricing.offline,
          CartPricing.idle,
        ]) {
          testWidgets('should go when the pricing ends as ${end.name}', (
            tester,
          ) async {
            // Arrange + Act
            await pumpThrough(tester, [CartPricing.pricing, end]);

            // Assert
            expect(find.byType(CartPriceError), findsNothing);
          });
        }
      });

      testWidgets('should not show when the first pricing runs', (
        tester,
      ) async {
        // Arrange + Act
        final cart = _cart();
        await pump(
          tester,
          cart: loaded(cart),
          page: CartPageState(cart: cart, pricing: CartPricing.pricing),
        );

        // Assert
        expect(find.byType(CartPriceError), findsNothing);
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

    group('edit', () {
      const rocketSlot = 'الصاروخ';
      const shrimp = MenuItem(
        id: 'shrimp',
        categoryId: 'rockets',
        name: 'صاروخ جمبري',
        price: 90,
        isBestSeller: false,
        isNew: false,
        soldOut: true,
      );
      const option = MealOption(item: shrimp, priceDiff: 0);
      const menu = Menu(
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
                  ItemSize(key: SizeKey.medium, price: 170, soldOut: true),
                  ItemSize(key: SizeKey.large, price: 220, soldOut: false),
                ],
                isBestSeller: false,
                isNew: false,
                soldOut: false,
              ),
            ],
          ),
          MenuCategory(id: 'sauces', name: 'صوصات', items: [_ranch]),
          MenuCategory(id: 'rockets', name: 'صواريخ', items: [shrimp]),
        ],
        meals: [
          Meal(
            id: 'm1',
            name: 'وجبة هيكا',
            price: 200,
            soldOut: false,
            slots: [
              MealSlot(
                name: rocketSlot,
                fixed: false,
                options: [option],
                defaultOption: option,
              ),
            ],
          ),
        ],
      );
      final meal = MealLine(
        mealId: 'm1',
        name: 'وجبة هيكا',
        picks: const [MealPick(itemId: 'shrimp')],
        qty: 1,
        unitPrice: 200,
      );
      const partOut = LineMealPartOut(unitPrice: 200, outItemId: 'shrimp');

      setUp(() => openedExtra = null);

      Future<void> pumpLine(
        WidgetTester tester,
        CartLine line, {
        LineStatus? status,
      }) {
        final cart = Cart(lines: [line]);
        return pump(
          tester,
          cart: loaded(cart),
          page: _priced(cart, statuses: {line.key: ?status}),
          menu: const CartMenuState(menu: menu),
        );
      }

      /// Opens the details sheet of the only line.
      Future<void> openDetails(WidgetTester tester) async {
        await tester.tap(find.text(l10n.cartLineDetails));
        await tester.pumpAndSettle();
      }

      testWidgets('should open the details sheet and no page when «عرض '
          'التفاصيل» is tapped', (tester) async {
        // Arrange
        await pumpLine(tester, _pizza());

        // Act
        await openDetails(tester);

        // Assert
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.text('الحجم متوسط'), findsOneWidget);
        expect(openedExtra, isNull);
      });

      testWidgets('should open one sheet when the link is tapped twice at '
          'once', (tester) async {
        // Arrange
        await pumpLine(tester, _pizza());
        final link = find.text(l10n.cartLineDetails);

        // Act
        await tester.tap(link);
        await tester.tap(link, warnIfMissed: false);
        await tester.pumpAndSettle();

        // Assert
        expect(find.byType(BottomSheet, skipOffstage: false), findsOneWidget);
      });

      testWidgets('should close the sheet and open one item page with the line '
          'when «تعديل» is tapped twice at once', (tester) async {
        // Arrange
        await pumpLine(tester, _pizza());
        await openDetails(tester);
        final edit = find.text(l10n.cartEditLine);

        // Act
        await tester.tap(edit);
        await tester.tap(edit, warnIfMissed: false);
        await tester.pumpAndSettle();

        // Assert
        expect(find.byType(BottomSheet, skipOffstage: false), findsNothing);
        expect(find.text('item mix', skipOffstage: false), findsOneWidget);
        expect(openedExtra, _pizza());
      });

      for (final (name, cart) in [
        ('left the cart', Cart(lines: [_sauce()])),
        ('went with the whole cart', Cart.empty),
      ]) {
        testWidgets('should only close the sheet when «تعديل» is tapped and '
            'the line $name', (tester) async {
          // Arrange
          final changes = StreamController<CartState>();
          addTearDown(changes.close);
          await pump(
            tester,
            cart: loaded(Cart(lines: [_pizza()])),
            cartChanges: changes.stream,
            menu: const CartMenuState(menu: menu),
          );
          await openDetails(tester);
          changes.add(loaded(cart));
          await tester.pumpAndSettle();

          // Act
          await tester.tap(find.text(l10n.cartEditLine));
          await tester.pumpAndSettle();

          // Assert
          expect(find.byType(BottomSheet), findsNothing);
          expect(find.byType(CartPage), findsOneWidget);
          expect(openedExtra, isNull);
        });
      }

      testWidgets('should open the page with the line as it is now when it '
          'changed under the sheet', (tester) async {
        // Arrange
        final changes = StreamController<CartState>();
        addTearDown(changes.close);
        await pump(
          tester,
          cart: loaded(Cart(lines: [_pizza()])),
          cartChanges: changes.stream,
          menu: const CartMenuState(menu: menu),
        );
        await openDetails(tester);
        changes.add(loaded(Cart(lines: [_pizza(qty: 5)])));
        await tester.pumpAndSettle();

        // Act
        await tester.tap(find.text(l10n.cartEditLine));
        await tester.pumpAndSettle();

        // Assert
        expect(openedExtra, _pizza(qty: 5));
      });

      testWidgets('should open the meal page with the line and no part when '
          '«تعديل» is tapped', (tester) async {
        // Arrange
        await pumpLine(tester, meal, status: partOut);
        await openDetails(tester);

        // Act
        await tester.tap(find.text(l10n.cartEditLine));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('meal m1'), findsOneWidget);
        expect(openedExtra, (line: meal, outItemId: null));
      });

      testWidgets('should open the meal page with the line and the part when '
          'the fix of the part is tapped', (tester) async {
        // Arrange
        await pumpLine(tester, meal, status: partOut);

        // Act
        await tester.tap(find.text(l10n.mealSlotChangeLabel(rocketSlot)));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('meal m1'), findsOneWidget);
        expect(openedExtra, (line: meal, outItemId: 'shrimp'));
      });

      testWidgets('should open the item page with the line when the fix of the '
          'size is tapped', (tester) async {
        // Arrange
        await pumpLine(
          tester,
          _pizza(),
          status: const LineSoldOut(unitPrice: 170),
        );

        // Act
        await tester.tap(find.text(l10n.cartChangeSize));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('item mix'), findsOneWidget);
        expect(openedExtra, _pizza());
      });

      testWidgets(
        'should have no «عرض التفاصيل» when the line has nothing to choose',
        (tester) async {
          // Arrange + Act
          await pumpLine(tester, _sauce());

          // Assert
          expect(rowOf(_sauce()), findsOneWidget);
          expect(find.text(l10n.cartLineDetails), findsNothing);
        },
      );

      testWidgets('should have only «إزالة» when the line was removed from the '
          'menu', (tester) async {
        // Arrange + Act
        await pumpLine(tester, _pizza(), status: const LineRemoved());

        // Assert
        expect(find.text(_remove), findsOneWidget);
        expect(find.text(l10n.cartLineDetails), findsNothing);
        expect(find.text(l10n.cartChangeSize), findsNothing);
      });
    });

    group('closed', () {
      testWidgets('should say nothing about it when the restaurant is closed', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, cart: loaded(_cart()), closed: true);

        // Assert
        expect(find.byType(InlineAlert), findsNothing);
        expect(find.text(l10n.menuClosedTitle), findsNothing);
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

      testWidgets('should open the Offers page when «كل العروض» is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(
          tester,
          cart: loaded(Cart.empty),
          menu: CartMenuState(menu: _menu, offer: _codeOffer),
        );

        // Act
        await tester.tap(find.text(l10n.cartEmptyOffersAll));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('offers page'), findsOneWidget);
      });

      testWidgets('should open the category on the menu when its tile is '
          'tapped', (tester) async {
        // Arrange
        await pump(
          tester,
          cart: loaded(Cart.empty),
          menu: const CartMenuState(
            menu: _menu,
            tiles: [
              CategoryTile(categoryId: 'pizza', name: 'بيتزا', soldOut: false),
            ],
          ),
        );

        // Act
        await tester.tap(find.bySemanticsLabel('بيتزا'));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('menu tab'), findsOneWidget);
        expect(router.state.uri.queryParameters, {'category': 'pizza'});
      });

      testWidgets('should show only the card when a code came before the '
          'menu', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          cart: loaded(Cart.empty),
          menu: CartMenuState(offer: _codeOffer),
        );

        // Assert
        expect(find.text(l10n.cartEmptyMessage), findsOneWidget);
        expect(find.text(l10n.cartEmptyOffersTitle), findsNothing);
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

      testWidgets('should open one checkout when two answers come in the same '
          'frame', (tester) async {
        // Arrange
        await pumpPage(tester);

        // Act
        pages
          ..add(_priced(_cart()).copyWith(outcome: open))
          ..add(
            _priced(_cart())
                .copyWith(outcome: (result: CheckoutResult.open, seq: 2)),
          );
        await tester.pumpAndSettle();
        router.pop();
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('checkout page'), findsNothing);
        expect(find.byType(CartPage), findsOneWidget);
      });

      testWidgets('should open the checkout again when the answer comes after '
          'the first one closed', (tester) async {
        // Arrange
        await pumpPage(tester);
        await answer(tester, open);
        router.pop();
        await tester.pumpAndSettle();

        // Act
        await answer(tester, (result: CheckoutResult.open, seq: 2));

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

    group('discounts', () {
      const balance = BalanceState(
        available: 17,
        minUse: 15,
        applied: 0,
        left: 17,
      );
      const points = Points(points: 260, value: 13);
      const applied = CodeApplied(code: _code, discount: 50);
      final discount = l10n.offerAmountOff(l10n.money(50));
      final field = find.byType(TextField);

      late StreamController<CartState> carts;
      late StreamController<CartPageState> pages;
      late StreamController<ConnectivityState> connections;
      late ValueNotifier<bool> visible;

      setUp(() {
        carts = StreamController<CartState>.broadcast();
        pages = StreamController<CartPageState>.broadcast();
        connections = StreamController<ConnectivityState>.broadcast();
        visible = ValueNotifier(true);
        addTearDown(carts.close);
        addTearDown(pages.close);
        addTearDown(connections.close);
        addTearDown(visible.dispose);
      });

      Cart coded([String code = _code]) => _cart().withPromoCode(code);

      /// The state of [cart], with what the answer for it says.
      CartPageState answered(
        Cart cart, {
        CodeState? code,
        BalanceState? balance,
        CartPricing pricing = CartPricing.ready,
        CartBill? bill,
        Map<String, LineStatus> statuses = const {},
      }) => CartPageState(
        cart: cart,
        pricing: pricing,
        bill: bill ?? _bill(),
        statuses: statuses,
        answer: (
          cart: cart,
          useBalance: false,
          code: code,
          balance: balance,
          delivery: null,
        ),
      );

      CartPageState unchecked(Cart cart, CartPricing pricing) =>
          CartPageState(cart: cart, pricing: pricing);

      Future<void> pumpPage(
        WidgetTester tester, {
        Cart? cart,
        CartPageState? page,
        ConnectivityState connection = const ConnectivityOnline(),
        double textScale = 1,
      }) => pump(
        tester,
        cart: loaded(cart ?? _cart()),
        page: page,
        cartChanges: carts.stream,
        pageChanges: pages.stream,
        connection: connection,
        connectionChanges: connections.stream,
        visible: visible,
        textScale: textScale,
      );

      // Not pumpAndSettle: the spinner of «تطبيق» never ends.
      Future<void> settle(WidgetTester tester) async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }

      Future<void> typeCode(WidgetTester tester) async {
        await tester.enterText(field, _code);
        await tester.pump();
      }

      Future<void> tapText(WidgetTester tester, String text) async {
        await tester.tap(find.text(text));
        await settle(tester);
      }

      Future<void> send(WidgetTester tester, CartPageState state) async {
        pages.add(state);
        await settle(tester);
      }

      Future<void> sendCart(WidgetTester tester, Cart cart) async {
        carts.add(loaded(cart));
        await tester.pump();
        await tester.pump();
      }

      Future<void> goOnline(WidgetTester tester) async {
        connections.add(const ConnectivityOnline());
        await tester.pump();
      }

      Future<void> hide(WidgetTester tester) async {
        visible.value = false;
        await tester.pump();
      }

      CartBalancePanel panelOf(WidgetTester tester) =>
          tester.widget<CartBalancePanel>(find.byType(CartBalancePanel));

      String textOf(WidgetTester tester) =>
          tester.widget<TextField>(field).controller!.text;

      bool hasFocus(WidgetTester tester) =>
          tester.widget<TextField>(field).focusNode!.hasFocus;

      group('card', () {
        testWidgets('should be between the lines and the bill when there are '
            'lines', (tester) async {
          // Arrange + Act
          await pumpPage(tester);

          // Assert
          final tops = [
            for (final finder in [
              find.text(_addMore),
              find.text(_discounts),
              find.byType(CartDiscountsCard),
              find.text(_billTitle),
            ])
              tester.getTopLeft(finder).dy,
          ];
          expect(tops, [...tops]..sort());
        });

        testWidgets('should be as wide as the bill when shown', (tester) async {
          // Arrange + Act
          await pumpPage(tester);

          // Assert
          final card = tester.getRect(find.byType(CartDiscountsCard));
          final bill = tester.getRect(find.byType(CartBillCard));
          expect((card.left, card.right), (bill.left, bill.right));
        });

        testWidgets('should not be there when the cart is empty', (
          tester,
        ) async {
          // Arrange + Act
          await pumpPage(tester, cart: Cart(promoCode: _code));

          // Assert
          expect(find.text(_discounts), findsNothing);
          expect(find.byType(CartDiscountsCard), findsNothing);
        });

        testWidgets('should not be there when the cart could not be read', (
          tester,
        ) async {
          // Arrange + Act
          await pump(
            tester,
            cart: const CartState(uid: 'u1', loadFailed: true),
          );

          // Assert
          expect(find.byType(CartDiscountsCard), findsNothing);
        });

        testWidgets('should have no switch when no answer told a balance', (
          tester,
        ) async {
          // Arrange + Act
          await pumpPage(tester);

          // Assert
          expect(find.byType(HikaSwitch), findsNothing);
        });

        testWidgets('should have no panel when there is no balance and no '
            'points', (tester) async {
          // Arrange + Act
          await pumpPage(tester, page: answered(_cart()));

          // Assert
          expect(find.byType(CartBalancePanel), findsNothing);
        });

        testWidgets('should show the points when the bill earns some', (
          tester,
        ) async {
          // Arrange + Act
          await pumpPage(
            tester,
            page: answered(_cart(), bill: _bill(points: points)),
          );

          // Assert
          expect(panelOf(tester).points, points);
        });

        testWidgets('should keep the points when a full bill is priced again', (
          tester,
        ) async {
          // Arrange + Act
          await pumpPage(
            tester,
            page: answered(
              _cart(),
              pricing: CartPricing.pricing,
              bill: _bill(points: points),
            ),
          );

          // Assert
          final panel = panelOf(tester);
          expect((panel.points, panel.isPointsPending), (points, false));
        });

        for (final (name, page) in [
          ('the cart is priced', unchecked(_cart(), CartPricing.pricing)),
          (
            'the bill is of another cart',
            answered(_cart(pizzas: 3), bill: _bill(points: points)),
          ),
        ]) {
          testWidgets('should show a bar in place of the points when $name', (
            tester,
          ) async {
            // Arrange + Act
            await pumpPage(tester, page: page);

            // Assert
            final panel = panelOf(tester);
            expect((panel.points, panel.isPointsPending), (null, true));
          });
        }

        for (final (name, bill) in [
          ('a full bill', _bill(points: points)),
          ('a local bill', LocalBill(subtotal: 370, unavailable: const {})),
        ]) {
          testWidgets('should show no points when offline with $name', (
            tester,
          ) async {
            // Arrange + Act
            await pumpPage(
              tester,
              page: answered(
                _cart(),
                balance: balance,
                pricing: CartPricing.offline,
                bill: bill,
              ),
            );

            // Assert
            final panel = panelOf(tester);
            expect((panel.points, panel.isPointsPending), (null, false));
          });
        }

        testWidgets('should show the switch when the answer has a balance', (
          tester,
        ) async {
          // Arrange + Act
          await pumpPage(tester, page: answered(_cart(), balance: balance));

          // Assert
          expect(
            find.text(l10n.cartBalanceYours(l10n.money(17))),
            findsOneWidget,
          );
        });

        testWidgets('should show the discount when the code is applied', (
          tester,
        ) async {
          // Arrange + Act
          await pumpPage(
            tester,
            cart: coded(),
            page: answered(coded(), code: applied),
          );

          // Assert
          expect(find.text(discount), findsOneWidget);
        });

        testWidgets('should keep the discount when the cart is priced again', (
          tester,
        ) async {
          // Arrange
          final changed = _cart(pizzas: 3).withPromoCode(_code);

          // Act
          await pumpPage(
            tester,
            cart: changed,
            page: CartPageState(
              cart: changed,
              pricing: CartPricing.pricing,
              answer: answered(coded(), code: applied).answer,
            ),
          );

          // Assert
          expect(find.text(discount), findsOneWidget);
        });

        testWidgets('should show no discount when the bill is a local one', (
          tester,
        ) async {
          // Arrange + Act
          await pumpPage(
            tester,
            cart: coded(),
            page: answered(
              coded(),
              code: applied,
              pricing: CartPricing.offline,
              bill: LocalBill(subtotal: 370, unavailable: const {}),
            ),
          );

          // Assert
          expect(find.byType(CartCodeOnCart), findsOneWidget);
          expect(find.text(discount), findsNothing);
        });

        testWidgets('should say what the balance takes off when the answer is '
            'for the switch on', (tester) async {
          // Arrange
          final cart = _cart();

          // Act
          await pumpPage(
            tester,
            page: CartPageState(
              cart: cart,
              pricing: CartPricing.ready,
              bill: _bill(),
              useBalance: true,
              answer: (
                cart: cart,
                useBalance: true,
                code: null,
                balance: const BalanceState(
                  available: 17,
                  minUse: 15,
                  applied: 17,
                  left: 0,
                ),
                delivery: null,
              ),
            ),
          );

          // Assert
          expect(
            find.text(l10n.cartBalanceOff(l10n.money(17))),
            findsOneWidget,
          );
        });

        testWidgets('should fit when the font is 130 % at 360 wide', (
          tester,
        ) async {
          // Arrange + Act
          await pumpPage(
            tester,
            cart: coded(),
            page: answered(
              coded(),
              code: const CodeBelowMin(code: _code, minOrder: 400, left: 30),
              balance: balance,
              bill: _bill(points: const Points(points: 12460, value: 623)),
            ),
            textScale: 1.3,
          );

          // Assert
          expect(find.byType(CartBalancePanel), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      });

      group('actions', () {
        testWidgets('should send the typed code with no «replaced» when '
            '«تطبيق» is tapped', (tester) async {
          // Arrange
          await pumpPage(tester);
          await typeCode(tester);

          // Act
          await tapText(tester, _apply);

          // Assert
          verify(
            () => cartBloc.add(
              const CartPromoCodeSet(_code, announceReplaced: false),
            ),
          ).called(1);
        });

        testWidgets('should send the code when the connection is not known '
            'yet', (tester) async {
          // Arrange
          await pumpPage(tester, connection: const ConnectivityInitial());
          await typeCode(tester);

          // Act
          await tapText(tester, _apply);

          // Assert
          verify(() => cartBloc.add(any(that: isA<CartPromoCodeSet>())))
              .called(1);
        });

        testWidgets('should keep checking in the field when the code is on the '
            'cart a frame before its pricing starts', (tester) async {
          // Arrange
          await pumpPage(tester);
          await typeCode(tester);
          await tester.tap(find.text(_apply));

          // Act
          await sendCart(tester, coded());
          await send(tester, unchecked(coded(), CartPricing.pricing));

          // Assert
          expect(
            find.descendant(
              of: find.byType(CartCodeSection),
              matching: find.byType(HikaSpinner),
            ),
            findsOneWidget,
          );
        });

        testWidgets('should take the code off when «إزالة» is tapped', (
          tester,
        ) async {
          // Arrange
          await pumpPage(
            tester,
            cart: coded(),
            page: answered(coded(), code: applied),
          );

          // Act
          await tapText(tester, _remove);

          // Assert
          verify(() => cartBloc.add(const CartPromoCodeSet(null))).called(1);
        });

        testWidgets('should take the code off when «إزالة» is tapped offline', (
          tester,
        ) async {
          // Arrange
          await pumpPage(
            tester,
            cart: coded(),
            page: unchecked(coded(), CartPricing.offline),
            connection: const ConnectivityOffline(),
          );

          // Act
          await tapText(tester, _remove);

          // Assert
          verify(() => cartBloc.add(const CartPromoCodeSet(null))).called(1);
          expect(find.text(_offline), findsNothing);
        });

        testWidgets('should send the new position when the switch is tapped', (
          tester,
        ) async {
          // Arrange
          await pumpPage(tester, page: answered(_cart(), balance: balance));

          // Act
          await tester.tap(find.byType(HikaSwitch));

          // Assert
          verify(() => pageBloc.add(const CartBalanceToggled(true))).called(1);
        });
      });

      group('offline', () {
        Future<void> applyOffline(WidgetTester tester) async {
          await pumpPage(tester, connection: const ConnectivityOffline());
          await typeCode(tester);
          await tapText(tester, _apply);
        }

        Future<void> toggleOffline(WidgetTester tester) async {
          await pumpPage(
            tester,
            page: answered(_cart(), balance: balance),
            connection: const ConnectivityOffline(),
          );
          await tester.tap(find.byType(HikaSwitch));
          await settle(tester);
        }

        testWidgets('should say it and send nothing when «تطبيق» is tapped', (
          tester,
        ) async {
          // Arrange + Act
          await applyOffline(tester);

          // Assert
          expect(find.text(_offline), findsOneWidget);
          verifyNever(() => cartBloc.add(any()));
        });

        testWidgets('should keep the text in the field when «تطبيق» is '
            'tapped', (tester) async {
          // Arrange + Act
          await applyOffline(tester);

          // Assert
          expect(textOf(tester), _code);
        });

        testWidgets('should send the same code when the retry is tapped back '
            'online', (tester) async {
          // Arrange
          await applyOffline(tester);
          await goOnline(tester);

          // Act
          await tapText(tester, _retry);

          // Assert
          verify(
            () => cartBloc.add(
              const CartPromoCodeSet(_code, announceReplaced: false),
            ),
          ).called(1);
        });

        testWidgets('should say it again and send nothing when the retry is '
            'tapped still offline', (tester) async {
          // Arrange
          await applyOffline(tester);

          // Act
          await tapText(tester, _retry);
          await settle(tester);

          // Assert
          expect(find.text(_offline), findsOneWidget);
          verifyNever(() => cartBloc.add(any()));
        });

        testWidgets('should send nothing when the retry is tapped after the '
            'page is left', (tester) async {
          // Arrange
          await applyOffline(tester);
          await goOnline(tester);
          await hide(tester);

          // Act
          await tapText(tester, _retry);

          // Assert
          verifyNever(() => cartBloc.add(any()));
        });

        testWidgets('should say it and send nothing when the switch is '
            'tapped', (tester) async {
          // Arrange + Act
          await toggleOffline(tester);

          // Assert
          expect(find.text(_offline), findsOneWidget);
          verifyNever(() => pageBloc.add(any(that: isA<CartBalanceToggled>())));
        });

        testWidgets('should leave the switch off when it is tapped', (
          tester,
        ) async {
          // Arrange + Act
          await toggleOffline(tester);

          // Assert
          expect(
            tester.widget<HikaSwitch>(find.byType(HikaSwitch)).value,
            isFalse,
          );
        });

        testWidgets('should send the same position when the retry of the '
            'switch is tapped back online', (tester) async {
          // Arrange
          await toggleOffline(tester);
          await goOnline(tester);

          // Act
          await tapText(tester, _retry);

          // Assert
          verify(() => pageBloc.add(const CartBalanceToggled(true))).called(1);
        });
      });

      group('network fails after «تطبيق»', () {
        final failedOffline = unchecked(coded(), CartPricing.offline);

        /// «تطبيق», then the code is on the cart and being priced.
        Future<void> applyOnline(WidgetTester tester) async {
          await pumpPage(tester);
          await typeCode(tester);
          await tester.tap(find.text(_apply));
          await sendCart(tester, coded());
          await send(tester, unchecked(coded(), CartPricing.pricing));
        }

        testWidgets('should say it over the code when the pricing ends '
            'offline', (tester) async {
          // Arrange
          await applyOnline(tester);

          // Act
          await send(tester, failedOffline);

          // Assert
          expect(find.text(_offline), findsOneWidget);
          expect(find.byType(CartCodeOnCart), findsOneWidget);
        });

        testWidgets('should price again when the retry is tapped', (
          tester,
        ) async {
          // Arrange
          await applyOnline(tester);
          await send(tester, failedOffline);

          // Act
          await tapText(tester, _retry);

          // Assert
          verify(() => pageBloc.add(const CartPageRetried())).called(1);
        });

        testWidgets('should send nothing when the retry is tapped after the '
            'page is left', (tester) async {
          // Arrange
          await applyOnline(tester);
          await send(tester, failedOffline);
          await hide(tester);

          // Act
          await tapText(tester, _retry);

          // Assert
          verifyNever(() => pageBloc.add(const CartPageRetried()));
        });

        testWidgets('should not say it again when a later pricing of the code '
            'ends offline', (tester) async {
          // Arrange
          await applyOnline(tester);
          await send(tester, failedOffline);
          await tester.pump(const Duration(seconds: 5));
          await settle(tester);

          // Act
          await send(tester, unchecked(coded(), CartPricing.pricing));
          await send(tester, failedOffline);

          // Assert
          expect(find.text(_offline), findsNothing);
        });

        testWidgets('should say nothing when the code was answered and a later '
            'pricing ends offline', (tester) async {
          // Arrange
          await applyOnline(tester);
          await send(tester, answered(coded(), code: applied));

          // Act
          await send(tester, failedOffline);

          // Assert
          expect(find.text(_offline), findsNothing);
        });

        testWidgets('should say nothing when the same refused code is sent '
            'again and a later pricing ends offline', (tester) async {
          // Arrange
          await pumpPage(
            tester,
            cart: coded(),
            page: answered(coded(), code: const CodeNotFound(code: _code)),
          );
          await tapText(tester, _apply);

          // Act
          await send(tester, failedOffline);

          // Assert
          expect(find.text(_offline), findsNothing);
        });

        testWidgets('should say nothing when the code comes from Offers', (
          tester,
        ) async {
          // Arrange
          await pumpPage(
            tester,
            cart: coded(),
            page: unchecked(coded(), CartPricing.pricing),
          );

          // Act
          await send(tester, failedOffline);

          // Assert
          expect(find.text(_offline), findsNothing);
        });

        testWidgets('should show only the price error when the server could '
            'not price the cart', (tester) async {
          // Arrange
          await applyOnline(tester);

          // Act
          await send(tester, unchecked(coded(), CartPricing.failed));

          // Assert
          expect(find.text(_offline), findsNothing);
          expect(find.byType(CartPriceError), findsOneWidget);
        });

        testWidgets('should say nothing when the page is left before the '
            'pricing ends', (tester) async {
          // Arrange
          await applyOnline(tester);
          await hide(tester);

          // Act
          await send(tester, failedOffline);

          // Assert
          expect(find.text(_offline), findsNothing);
        });

        testWidgets(
          'should say it again when the code is removed and the retry '
          'ends offline',
          (tester) async {
            // Arrange
            await applyOnline(tester);
            await send(tester, failedOffline);
            await sendCart(tester, _cart());
            await send(tester, unchecked(_cart(), CartPricing.offline));
            await tapText(tester, _retry);

            // Act
            await send(tester, unchecked(_cart(), CartPricing.pricing));
            await send(tester, unchecked(_cart(), CartPricing.offline));

            // Assert
            expect(find.text(_offline), findsOneWidget);
          },
        );

        testWidgets('should say nothing when a pricing after the failed retry '
            'ends offline', (tester) async {
          // Arrange
          await applyOnline(tester);
          await send(tester, failedOffline);
          await tapText(tester, _retry);
          await send(tester, unchecked(coded(), CartPricing.pricing));
          await send(tester, failedOffline);
          await tester.pump(const Duration(seconds: 5));
          await settle(tester);

          // Act
          await send(tester, unchecked(coded(), CartPricing.pricing));
          await send(tester, failedOffline);

          // Assert
          expect(find.text(_offline), findsNothing);
        });

        testWidgets('should say nothing when the retry is tapped on a priced '
            'cart and a later pricing ends offline', (tester) async {
          // Arrange
          await applyOnline(tester);
          await send(tester, failedOffline);
          await send(tester, answered(coded(), code: applied));
          await tapText(tester, _retry);

          // Act
          await send(tester, failedOffline);

          // Assert
          expect(find.text(_offline), findsNothing);
        });

        testWidgets('should say nothing when the code was not saved and comes '
            'later from elsewhere', (tester) async {
          // Arrange
          await pumpPage(tester);
          await typeCode(tester);
          await tester.tap(find.text(_apply));
          carts.add(
            CartState(
              uid: 'u1',
              cart: _cart(),
              notice: const CartSaveFailedNotice(1),
            ),
          );
          await settle(tester);

          // Act
          await sendCart(tester, coded());
          await send(tester, failedOffline);

          // Assert
          expect(find.text(_offline), findsNothing);
        });
      });

      group('leaving', () {
        const notFound = CodeNotFound(code: _code);

        for (final (name, state) in <(String, CodeState)>[
          ('not found', notFound),
          ('expired', CodeExpired(code: _code, endsAt: DateTime(2026, 10, 15))),
          ('already used', const CodeUsed(code: _code)),
        ]) {
          testWidgets('should drop the code once when it is $name', (
            tester,
          ) async {
            // Arrange
            await pumpPage(
              tester,
              cart: coded(),
              page: answered(coded(), code: state),
            );

            // Act
            await hide(tester);

            // Assert
            verify(() => cartBloc.add(const CartPromoCodeSet(null))).called(1);
          });
        }

        for (final (name, page) in [
          ('applied', answered(coded(), code: applied)),
          (
            'below its min',
            answered(
              coded(),
              code: const CodeBelowMin(code: _code, minOrder: 400, left: 30),
            ),
          ),
          ('not checked yet', unchecked(coded(), CartPricing.offline)),
          (
            'not the one that was refused',
            answered(coded('OLD10'), code: const CodeNotFound(code: 'OLD10')),
          ),
        ]) {
          testWidgets('should keep the code when it is $name', (tester) async {
            // Arrange
            await pumpPage(tester, cart: coded(), page: page);

            // Act
            await hide(tester);

            // Assert
            verifyNever(() => cartBloc.add(any()));
          });
        }

        testWidgets('should drop a refused code when the page is removed while '
            'shown', (tester) async {
          // Arrange
          await pumpPage(
            tester,
            cart: coded(),
            page: answered(coded(), code: notFound),
          );

          // Act
          await tester.pumpWidget(const SizedBox());

          // Assert
          verify(() => cartBloc.add(const CartPromoCodeSet(null))).called(1);
        });

        testWidgets('should not drop it again when the page is removed while '
            'hidden', (tester) async {
          // Arrange
          await pumpPage(
            tester,
            cart: coded(),
            page: answered(coded(), code: notFound),
          );
          await hide(tester);
          clearInteractions(cartBloc);

          // Act
          await tester.pumpWidget(const SizedBox());

          // Assert
          verifyNever(() => cartBloc.add(any()));
        });
      });

      group('footer', () {
        final footer = find.byType(CartFooter);

        Future<void> setKeyboard(WidgetTester tester, double height) async {
          tester.view.viewInsets = FakeViewPadding(bottom: height);
          await tester.pump();
          await tester.pump();
        }

        Future<void> focusField(WidgetTester tester) async {
          await pumpPage(tester);
          await tester.tap(field);
          await tester.pump();
          await tester.pump();
        }

        testWidgets('should be there when the page opens and nothing is '
            'tapped', (tester) async {
          // Arrange + Act
          await pumpPage(tester);
          await settle(tester);

          // Assert
          expect(hasFocus(tester), isFalse);
          expect(footer, findsOneWidget);
        });

        testWidgets('should stay when the code is removed and the field comes '
            'back', (tester) async {
          // Arrange
          await pumpPage(
            tester,
            cart: coded(),
            page: answered(coded(), code: applied),
          );

          // Act
          await tapText(tester, _remove);
          await sendCart(tester, _cart());

          // Assert
          expect(hasFocus(tester), isFalse);
          expect(footer, findsOneWidget);
        });

        testWidgets('should be hidden when the code field has the focus', (
          tester,
        ) async {
          // Arrange + Act
          await focusField(tester);

          // Assert
          expect(hasFocus(tester), isTrue);
          expect(footer, findsNothing);
        });

        testWidgets('should be back when the field loses the focus', (
          tester,
        ) async {
          // Arrange
          await focusField(tester);

          // Act
          FocusManager.instance.primaryFocus!.unfocus();
          await tester.pump();
          await tester.pump();

          // Assert
          expect(footer, findsOneWidget);
        });

        testWidgets('should stay hidden when the keyboard opens after the '
            'focus', (tester) async {
          // Arrange
          await focusField(tester);

          // Act
          await setKeyboard(tester, 0);
          await setKeyboard(tester, 120);
          await setKeyboard(tester, 300);

          // Assert
          expect(hasFocus(tester), isTrue);
          expect(footer, findsNothing);
        });

        testWidgets('should be back when the keyboard closes and the field '
            'kept the focus', (tester) async {
          // Arrange
          await focusField(tester);
          await setKeyboard(tester, 300);

          // Act
          await setKeyboard(tester, 0);

          // Assert
          expect(hasFocus(tester), isFalse);
          expect(footer, findsOneWidget);
        });

        testWidgets('should hide again when the field is focused after the '
            'keyboard closed', (tester) async {
          // Arrange
          await focusField(tester);
          await setKeyboard(tester, 300);
          await setKeyboard(tester, 0);

          // Act
          await tester.tap(field);
          await tester.pump();
          await setKeyboard(tester, 300);

          // Assert
          expect(hasFocus(tester), isTrue);
          expect(footer, findsNothing);
        });

        testWidgets('should be there when lines come back to a cart emptied '
            'with the field focused', (tester) async {
          // Arrange
          await focusField(tester);
          await sendCart(tester, Cart.empty);

          // Act
          await sendCart(tester, _cart());

          // Assert
          expect(footer, findsOneWidget);
        });
      });

      group('left with the field focused', () {
        Future<void> show(WidgetTester tester) async {
          visible.value = true;
          await settle(tester);
        }

        testWidgets('should take the focus off the field when the page is '
            'hidden', (tester) async {
          // Arrange
          await pumpPage(tester);
          await typeCode(tester);

          // Act
          await hide(tester);

          // Assert
          expect(hasFocus(tester), isFalse);
        });

        testWidgets('should close the keyboard when the page is hidden', (
          tester,
        ) async {
          // Arrange
          await pumpPage(tester);
          await typeCode(tester);

          // Act
          await hide(tester);

          // Assert
          expect(tester.testTextInput.hasAnyClients, isFalse);
        });

        testWidgets(
          'should have the footer back when the page is shown again',
          (tester) async {
            // Arrange
            await pumpPage(tester);
            await typeCode(tester);
            await hide(tester);

            // Act
            await show(tester);

            // Assert
            expect(find.byType(CartFooter), findsOneWidget);
          },
        );

        testWidgets('should keep the typed text when the page is shown again', (
          tester,
        ) async {
          // Arrange
          await pumpPage(tester);
          await typeCode(tester);
          await hide(tester);

          // Act
          await show(tester);

          // Assert
          expect(textOf(tester), _code);
        });

        testWidgets('should leave the focus of the page over it when a page is '
            'pushed', (tester) async {
          // Arrange
          await pumpPage(tester);
          await typeCode(tester);
          final pushed = FocusNode();
          addTearDown(pushed.dispose);

          // Act
          unawaited(
            Navigator.of(tester.element(field)).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  body: TextField(focusNode: pushed, autofocus: true),
                ),
              ),
            ),
          );
          await settle(tester);
          await settle(tester);

          // Assert
          expect(pushed.hasFocus, isTrue);
        });
      });

      group('typed text', () {
        testWidgets('should not build the code part again when a quantity '
            'changes', (tester) async {
          // Arrange
          await pumpPage(tester);
          await typeCode(tester);
          final section = find.byType(CartCodeSection);
          final before = tester.widget(section);

          // Act
          final changed = _cart(pizzas: 3);
          await sendCart(tester, changed);
          await send(tester, unchecked(changed, CartPricing.pricing));

          // Assert: a widget that was not built again is the same instance.
          expect(tester.widget(section), same(before));
        });

        for (final (name, next) in [
          (
            'a quantity changes',
            unchecked(_cart(pizzas: 3), CartPricing.pricing),
          ),
          ('the balance panel comes', answered(_cart(), balance: balance)),
          (
            'the price error comes',
            answered(_cart(), pricing: CartPricing.failed),
          ),
          (
            'a price alert comes',
            answered(
              _cart(),
              statuses: {
                _pizza().key: const LinePriceChanged(
                  unitPrice: 180,
                  oldUnitPrice: 170,
                ),
              },
            ),
          ),
        ]) {
          testWidgets('should stay with the focus when $name', (tester) async {
            // Arrange
            await pumpPage(tester);
            await typeCode(tester);

            // Act
            await sendCart(tester, next.cart);
            await send(tester, next);

            // Assert
            expect(textOf(tester), _code);
            expect(hasFocus(tester), isTrue);
          });
        }
      });

      group('with the real pricing', () {
        late _FakeCartBloc realCart;
        late Completer<ApiResult<CartPreview>> answer;

        setUpAll(
          () => registerFallbackValue((
            uid: '',
            cart: Cart.empty,
            useBalance: false,
            areaId: null,
          )),
        );

        ApiResult<CartPreview> priced(CodeState? code) => ApiSuccess(
          CartPreview(
            lines: const {},
            subtotal: 370,
            code: code,
            codeRule: null,
            freeDelivery: null,
            balance: null,
            points: null,
            earn: null,
            deliveryFee: null,
            delivery: null,
            savings: 0,
            total: 370,
          ),
        );

        /// The page on a priced cart, then «تطبيق»: the pricing of the code
        /// waits for [answer].
        Future<void> applyCode(WidgetTester tester) async {
          final previewCart = _MockPreviewCart();
          when(() => previewCart(any())).thenAnswer((_) async => priced(null));
          final loadLastBill = _MockLoadLastBill();
          when(() => loadLastBill(any())).thenAnswer(
            (_) async =>
                ApiSuccess(LocalBill(subtotal: 370, unavailable: const {})),
          );
          final cart = realCart = _FakeCartBloc(loaded(_cart()));
          final page = CartPageBloc(previewCart, loadLastBill)
            ..add(const CartPageAreaChanged(uid: 'u1', areaId: null));
          // As the shell does.
          final changes = cart.stream.listen(
            (state) =>
                page.add(CartPageCartChanged(uid: state.uid, cart: state.cart)),
          );
          addTearDown(() {
            unawaited(changes.cancel());
            unawaited(cart.close());
            unawaited(page.close());
          });
          await pump(tester, cart: cart.state, realCart: cart, realPage: page);
          await settle(tester);

          answer = Completer();
          when(() => previewCart(any())).thenAnswer((_) => answer.future);
          await typeCode(tester);
          await tester.tap(find.text(_apply));
          // Frame by frame: one wrong frame turns «تطبيق» into «إزالة».
          for (var i = 0; i < 5; i++) {
            await tester.pump();
          }
        }

        final spinner = find.descendant(
          of: find.byType(CartCodeSection),
          matching: find.byType(HikaSpinner),
        );

        testWidgets('should show the spinner in the field when «تطبيق» is '
            'tapped', (tester) async {
          // Arrange + Act
          await applyCode(tester);

          // Assert
          expect(realCart.state.cart.promoCode, _code);
          expect(spinner, findsOneWidget);
          expect(find.byType(CartCodeOnCart), findsNothing);
        });

        testWidgets('should show the code with the discount when it is '
            'applied', (tester) async {
          // Arrange
          await applyCode(tester);

          // Act
          answer.complete(priced(applied));
          await settle(tester);

          // Assert
          expect(find.byType(CartCodeOnCart), findsOneWidget);
          expect(find.text(discount), findsOneWidget);
          expect(spinner, findsNothing);
        });

        testWidgets('should keep the code in the field with the reason when it '
            'is refused', (tester) async {
          // Arrange
          await applyCode(tester);

          // Act
          answer.complete(priced(const CodeNotFound(code: _code)));
          await settle(tester);

          // Assert
          expect(find.text(_notFound), findsOneWidget);
          expect(textOf(tester), _code);
        });

        testWidgets('should show the code and the message when the network '
            'fails', (tester) async {
          // Arrange
          await applyCode(tester);

          // Act
          answer.complete(const ApiFailure(NetworkFailure()));
          await settle(tester);

          // Assert
          expect(find.byType(CartCodeOnCart), findsOneWidget);
          expect(find.text(_offline), findsOneWidget);
        });

        testWidgets('should show the message again when the retry fails too', (
          tester,
        ) async {
          // Arrange
          await applyCode(tester);
          answer.complete(const ApiFailure(NetworkFailure()));
          await settle(tester);

          // Act
          await tapText(tester, _retry);
          await settle(tester);

          // Assert
          expect(find.text(_offline), findsOneWidget);
        });

        testWidgets(
          'should start with an empty field when the page is left with a '
          'refused code and opened again',
          (tester) async {
            // Arrange
            await applyCode(tester);
            answer.complete(priced(const CodeNotFound(code: _code)));
            await settle(tester);

            // Act
            unawaited(router.pushNamed(AppRoutes.offersName));
            await tester.pumpAndSettle();
            router.pop();
            await tester.pumpAndSettle();

            // Assert
            expect(realCart.state.cart.promoCode, isNull);
            expect(textOf(tester), isEmpty);
            expect(find.text(_codeHint), findsOneWidget);
            expect(hasFocus(tester), isFalse);
          },
        );
      });
    });

    group('extras', () {
      final withExtras = CartMenuState(menu: _menu, crossSell: [_can, _fries]);

      late StreamController<CartState> carts;
      late StreamController<CartPageState> pages;
      late StreamController<CartMenuState> menus;
      late ValueNotifier<bool> visible;

      setUp(() {
        carts = StreamController<CartState>.broadcast();
        pages = StreamController<CartPageState>.broadcast();
        menus = StreamController<CartMenuState>.broadcast();
        visible = ValueNotifier(true);
        addTearDown(carts.close);
        addTearDown(pages.close);
        addTearDown(menus.close);
        addTearDown(visible.dispose);
      });

      final row = find.byType(CrossSellRow);
      final canCard = find.byWidgetPredicate(
        (w) => w is CrossSellCard && w.item == _can,
      );

      /// The page on [cart] with the extras, following [carts], [pages],
      /// [menus] and [visible].
      Future<void> pumpPage(
        WidgetTester tester, {
        CartState? cart,
        CartPageState? page,
        CartMenuState? menu,
        Size size = const Size(360, 640),
        bool closed = false,
      }) => pump(
        tester,
        cart: cart ?? loaded(_cart()),
        page: page,
        menu: menu ?? withExtras,
        cartChanges: carts.stream,
        pageChanges: pages.stream,
        menuChanges: menus.stream,
        visible: visible,
        size: size,
        closed: closed,
      );

      /// Delivers [cart], then draws one frame.
      Future<void> sendCart(WidgetTester tester, Cart cart) async {
        carts.add(loaded(cart));
        await tester.pump(Duration.zero);
      }

      ScrollPosition position(WidgetTester tester) =>
          tester.state<ScrollableState>(find.byType(Scrollable).first).position;

      /// Checks that the extras were asked for once, with [cart].
      void expectOneRequest(Cart cart) {
        verify(() => menuBloc.add(CartCrossSellRequested(cart))).called(1);
        verifyNever(() => menuBloc.add(any()));
      }

      group('place', () {
        testWidgets('should be between the lines and the discounts when there '
            'are extras', (tester) async {
          // Arrange + Act
          await pumpPage(tester, size: const Size(360, 1600));

          // Assert
          final tops = [
            for (final finder in [
              find.text(_addMore),
              find.text(_crossSell),
              canCard,
              find.text(_discounts),
            ])
              tester.getTopLeft(finder).dy,
          ];
          expect(tops, [...tops]..sort());
        });

        for (final (name, menu) in [
          ('there are extras', withExtras),
          ('there are no extras', const CartMenuState(menu: _menu)),
        ]) {
          testWidgets('should keep 20 over the discounts title when $name', (
            tester,
          ) async {
            // Arrange + Act
            await pumpPage(tester, menu: menu, size: const Size(360, 1600));

            // Assert: without its own space, the row ends with the cards.
            final above = menu.crossSell.isEmpty
                ? tester.getBottomLeft(find.byType(KeepBelowInPlace)).dy
                : tester.getBottomLeft(row).dy - 8;
            expect(tester.getTopLeft(find.text(_discounts)).dy - above, 20);
          });
        }

        testWidgets('should have no title when there are no extras', (
          tester,
        ) async {
          // Arrange + Act
          await pumpPage(tester, menu: const CartMenuState(menu: _menu));

          // Assert
          expect(find.text(_crossSell), findsNothing);
        });

        testWidgets('should not be there when the cart is empty', (
          tester,
        ) async {
          // Arrange + Act
          await pumpPage(tester, cart: loaded(Cart.empty));

          // Assert
          expect(row, findsNothing);
        });

        testWidgets('should come with the menu when it is loaded after the '
            'page opened', (tester) async {
          // Arrange
          await pumpPage(tester, menu: const CartMenuState());

          // Act
          menus.add(withExtras);
          await tester.pumpAndSettle();

          // Assert
          expect(canCard, findsOneWidget);
        });

        final cart = _cart();
        for (final (name, page, closed) in [
          ('the restaurant is closed', _priced(cart), true),
          (
            'there is no connection',
            CartPageState(
              cart: cart,
              pricing: CartPricing.offline,
              bill: LocalBill(subtotal: 370, unavailable: const {}),
            ),
            false,
          ),
          (
            'the cart could not be priced',
            _priced(cart, pricing: CartPricing.failed),
            false,
          ),
          (
            'the cart is being priced',
            CartPageState(cart: cart, pricing: CartPricing.pricing),
            false,
          ),
          (
            'a line is sold out',
            _priced(
              cart,
              statuses: {_sauce().key: const LineSoldOut(unitPrice: 30)},
            ),
            false,
          ),
        ]) {
          testWidgets('should be there when $name', (tester) async {
            // Arrange + Act
            await pumpPage(tester, page: page, closed: closed);

            // Assert
            expect(canCard, findsOneWidget);
          });
        }
      });

      testWidgets('should open the item page when a card is tapped', (
        tester,
      ) async {
        // Arrange
        await pumpPage(tester, size: const Size(360, 1600));

        // Act
        await tester.tap(
          find.descendant(of: canCard, matching: find.text(l10n.money(20))),
        );
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('item can'), findsOneWidget);
      });

      testWidgets('should price the same extras again when the page is shown '
          'again', (tester) async {
        // Arrange
        await pumpPage(tester);
        visible.value = false;
        await tester.pumpAndSettle();
        final before = tester.widget(row);

        // Act
        visible.value = true;
        await tester.pumpAndSettle();

        // Assert: a new row takes a new `now`.
        expect(tester.widget(row), isNot(same(before)));
      });

      testWidgets('should not build the lines again when the extras change', (
        tester,
      ) async {
        // Arrange
        await pumpPage(tester);
        final before = tester.widget(rowOf(_pizza()));

        // Act
        menus.add(CartMenuState(menu: _menu, crossSell: [_fries]));
        await tester.pumpAndSettle();

        // Assert
        expect(canCard, findsNothing);
        expect(tester.widget(rowOf(_pizza())), same(before));
      });

      group('request', () {
        testWidgets('should be sent once with the cart when the page is shown '
            'with lines', (tester) async {
          // Arrange + Act
          await pumpPage(tester);

          // Assert
          expectOneRequest(_cart());
        });

        testWidgets('should not be sent when the page is shown with an empty '
            'cart', (tester) async {
          // Arrange + Act
          await pumpPage(tester, cart: loaded(Cart.empty));

          // Assert
          verifyNever(() => menuBloc.add(any()));
        });

        testWidgets('should not be sent when the page is built hidden', (
          tester,
        ) async {
          // Arrange
          visible.value = false;

          // Act
          await pumpPage(tester);

          // Assert
          verifyNever(() => menuBloc.add(any()));
        });

        testWidgets('should be sent once more with the current cart when the '
            'page is shown again', (tester) async {
          // Arrange
          await pumpPage(tester);
          visible.value = false;
          await tester.pump();
          final changed = Cart(lines: [..._cart().lines, _canLine]);
          await sendCart(tester, changed);
          clearInteractions(menuBloc);

          // Act
          visible.value = true;
          await tester.pump();

          // Assert
          expectOneRequest(changed);
        });

        testWidgets('should not be sent when a line is added to a cart with '
            'lines', (tester) async {
          // Arrange
          await pumpPage(tester);
          clearInteractions(menuBloc);

          // Act
          await sendCart(tester, Cart(lines: [..._cart().lines, _canLine]));

          // Assert
          verifyNever(() => menuBloc.add(any()));
        });

        testWidgets('should not be sent when the cart is cleared', (
          tester,
        ) async {
          // Arrange
          await pumpPage(tester);
          clearInteractions(menuBloc);

          // Act
          await sendCart(tester, Cart.empty);

          // Assert
          verifyNever(() => menuBloc.add(any()));
        });

        testWidgets('should be sent once when the cleared lines come back', (
          tester,
        ) async {
          // Arrange
          await pumpPage(tester);
          await sendCart(tester, Cart.empty);
          clearInteractions(menuBloc);

          // Act
          await sendCart(tester, _cart());

          // Assert
          expectOneRequest(_cart());
        });

        testWidgets('should be sent once when the stored cart is loaded after '
            'the page opened', (tester) async {
          // Arrange
          await pumpPage(tester, cart: const CartState());

          // Act
          await sendCart(tester, _cart());

          // Assert
          expectOneRequest(_cart());
        });

        testWidgets('should not be sent when an empty cart gets lines while '
            'the page is hidden', (tester) async {
          // Arrange
          visible.value = false;
          await pumpPage(tester, cart: loaded(Cart.empty));

          // Act
          await sendCart(tester, _cart());

          // Assert
          verifyNever(() => menuBloc.add(any()));
        });

        testWidgets('should be sent once when the account changes', (
          tester,
        ) async {
          // Arrange
          await pumpPage(tester);
          clearInteractions(menuBloc);

          // Act
          carts.add(CartState(uid: 'u2', cart: _cart()));
          await tester.pump(Duration.zero);

          // Assert
          expectOneRequest(_cart());
        });
      });

      group('steady', () {
        Future<void> addCan(WidgetTester tester) =>
            sendCart(tester, Cart(lines: [..._cart().lines, _canLine]));

        testWidgets('should have the card at the same place on the next frame '
            'when its line is added', (tester) async {
          // Arrange
          await pumpPage(tester);
          // Under the delivery row, the cards start below the screen.
          position(tester).jumpTo(200);
          await tester.pump();
          final before = tester.getTopLeft(canCard);

          // Act
          await addCan(tester);

          // Assert
          expect(rowOf(_canLine), findsOneWidget);
          expect(tester.getTopLeft(canCard), before);
        });

        testWidgets('should have the card at the same place when its line is '
            'added and a failed cart is priced again', (tester) async {
          // Arrange
          await pumpPage(
            tester,
            page: _priced(_cart(), pricing: CartPricing.failed),
          );
          // Under the alert, the row starts below the screen.
          position(tester).jumpTo(200);
          await tester.pump();
          final before = tester.getTopLeft(canCard);
          final withCan = Cart(lines: [..._cart().lines, _canLine]);

          // Act
          await addCan(tester);
          pages.add(_priced(withCan, pricing: CartPricing.pricing));
          await tester.pump(Duration.zero);

          // Assert
          expect(tester.getTopLeft(canCard), before);
        });

        testWidgets('should keep the card with its stepper when its line is '
            'added', (tester) async {
          // Arrange
          await pumpPage(tester);

          // Act
          await addCan(tester);

          // Assert
          expect(
            find.descendant(of: canCard, matching: find.byType(QtyStepper)),
            findsOneWidget,
          );
        });

        testWidgets('should not scroll when a line is removed', (tester) async {
          // Arrange
          await pumpPage(tester);
          position(tester).jumpTo(40);
          await tester.pump();

          // Act
          await sendCart(tester, Cart(lines: [_pizza()]));

          // Assert
          expect(rowOf(_sauce()), findsNothing);
          expect(position(tester).pixels, 40);
        });

        testWidgets('should not scroll when a quantity changes', (
          tester,
        ) async {
          // Arrange
          await pumpPage(tester);
          position(tester).jumpTo(40);
          await tester.pump();

          // Act
          await sendCart(tester, _cart(pizzas: 3));

          // Assert
          expect(position(tester).pixels, 40);
        });

        testWidgets('should not scroll when the alert of a line comes', (
          tester,
        ) async {
          // Arrange
          await pumpPage(tester);
          position(tester).jumpTo(40);
          await tester.pump();

          // Act
          pages.add(
            _priced(
              _cart(),
              statuses: {_sauce().key: const LineSoldOut(unitPrice: 30)},
            ),
          );
          await tester.pump(Duration.zero);

          // Assert
          expect(find.byType(CartLineAlert), findsOneWidget);
          expect(position(tester).pixels, 40);
        });

        testWidgets('should stay at the top when the page fits the screen', (
          tester,
        ) async {
          // Arrange
          await pumpPage(tester, size: const Size(360, 1600));

          // Act
          await addCan(tester);

          // Assert
          expect(position(tester).maxScrollExtent, 0);
          expect(position(tester).pixels, 0);
        });

        testWidgets('should start at the top when an empty cart gets lines', (
          tester,
        ) async {
          // Arrange
          await pumpPage(tester, cart: loaded(Cart.empty));

          // Act
          await sendCart(tester, _cart());

          // Assert
          expect(position(tester).pixels, 0);
        });
      });
    });

    group('delivery place', () {
      final row = find.byType(CartPlaceRow);

      FullBill billWith(
        CartDelivery? delivery, {
        int total = 370,
        FreeDelivery? freeDelivery,
      }) => FullBill(
        preview: CartPreview(
          lines: const {},
          subtotal: 370,
          code: null,
          codeRule: null,
          freeDelivery: freeDelivery,
          balance: null,
          points: null,
          earn: null,
          deliveryFee: null,
          delivery: delivery,
          savings: 0,
          total: total,
        ),
      );

      /// The page on [place], with the [bill] of the server.
      Future<void> pumpPlace(
        WidgetTester tester,
        DeliveryPlaceState place, {
        CartBill? bill,
        CartPricing pricing = CartPricing.ready,
        Map<String, LineStatus> statuses = const {},
        Stream<CartPageState> pageChanges = const Stream.empty(),
        Stream<DeliveryPlaceState> placeChanges = const Stream.empty(),
        AddressesState addresses = const AddressesState(),
        ValueNotifier<bool>? visible,
        String? restaurantPhone = _phone,
      }) => pump(
        tester,
        cart: loaded(_cart()),
        page: CartPageState(
          cart: _cart(),
          pricing: pricing,
          bill: bill ?? _bill(),
          statuses: statuses,
        ),
        pageChanges: pageChanges,
        place: place,
        placeChanges: placeChanges,
        visible: visible,
        addresses: addresses,
        areas: [_station, _market, _village],
        restaurantPhone: restaurantPhone,
      );

      Future<void> tapText(WidgetTester tester, String text) async {
        await tester.tap(find.text(text));
        await tester.pumpAndSettle();
      }

      /// Taps over the sheet.
      Future<void> closeSheet(WidgetTester tester) async {
        await tester.tapAt(const Offset(180, 10));
        await tester.pumpAndSettle();
      }

      Finder inBill(String text) => find.descendant(
        of: find.byType(CartBillCard),
        matching: find.text(text, findRichText: true),
      );

      group('variants', () {
        Finder inPlace(String text) =>
            find.descendant(of: row, matching: find.text(text));

        testWidgets('should ask for the area when none is chosen', (
          tester,
        ) async {
          // Arrange + Act
          await pumpPlace(tester, _noPlace);

          // Assert
          expect(inPlace('اختيار منطقة التوصيل'), findsOneWidget);
          expect(inPlace('لحساب رسوم التوصيل'), findsOneWidget);
          expect(inPlace(_pick), findsOneWidget);
          expect(inBill(_feeLater), findsOneWidget);
          expect(find.byType(CartAreaClosedAlert), findsNothing);
        });

        testWidgets('should show the address, its area and the fee when an '
            'address is the place', (tester) async {
          // Arrange + Act
          await pumpPlace(
            tester,
            _placeIn(_station, label: const HomeLabel()),
            bill: billWith(
              const DeliveryPriced(areaId: 'station', fee: 25, isFree: false),
              total: 395,
            ),
          );

          // Assert
          expect(inPlace('التوصيل إلى البيت'), findsOneWidget);
          expect(inPlace('المحطة'), findsOneWidget);
          expect(inPlace(l10n.cartPlaceFee(l10n.money(25))), findsOneWidget);
          expect(inPlace(_change), findsOneWidget);
          expect(inBill(l10n.money(25)), findsOneWidget);
          expect(inBill(l10n.money(395)), findsOneWidget);
        });

        testWidgets('should show the alert over a row with no choice when the '
            'area is closed', (tester) async {
          // Arrange + Act
          await pumpPlace(
            tester,
            _placeIn(_closedStation),
            bill: billWith(const DeliveryClosed(areaId: 'station')),
          );

          // Assert
          expect(find.text('توقف التوصيل إلى المحطة الآن'), findsOneWidget);
          expect(inPlace('اختيار منطقة التوصيل'), findsOneWidget);
          expect(inBill(_feeLater), findsOneWidget);
        });

        testWidgets(
          'should keep the fee in the row when the delivery is free',
          (tester) async {
            // Arrange + Act
            await pumpPlace(
              tester,
              _placeIn(_station),
              bill: billWith(
                const DeliveryPriced(areaId: 'station', fee: 25, isFree: true),
                freeDelivery: const FreeDelivery(minOrder: 300, left: 0),
              ),
            );

            // Assert
            expect(inPlace('التوصيل إلى المحطة'), findsOneWidget);
            expect(inPlace(l10n.cartPlaceFee(l10n.money(25))), findsOneWidget);
            expect(
              inBill('${l10n.money(25)} ${l10n.cartDeliveryFree}'),
              findsOneWidget,
            );
          },
        );

        testWidgets('should say the restaurant tells the fee, with none in the '
            'total, when the area is by phone', (tester) async {
          // Arrange + Act
          await pumpPlace(
            tester,
            _placeIn(_village),
            bill: billWith(const DeliveryByPhone(areaId: 'village')),
          );

          // Assert
          expect(
            inPlace('رسوم التوصيل يحددها المطعم عند التواصل'),
            findsOneWidget,
          );
          expect(inBill('يحددها المطعم عند التواصل'), findsOneWidget);
          // The items, and the total.
          expect(inBill(l10n.money(370)), findsNWidgets(2));
        });

        testWidgets('should show the new fee and the snackbar when the fee '
            'changed', (tester) async {
          // Arrange
          final pages = StreamController<CartPageState>();
          addTearDown(pages.close);
          await pumpPlace(
            tester,
            _placeIn(_market, label: const WorkLabel()),
            pageChanges: pages.stream,
          );

          // Act
          pages.add(
            CartPageState(
              cart: _cart(),
              pricing: CartPricing.ready,
              bill: billWith(
                const DeliveryPriced(areaId: 'market', fee: 35, isFree: false),
                total: 405,
              ),
              feeChange: (from: 25, to: 35),
            ),
          );
          await tester.pumpAndSettle();

          // Assert
          expect(inPlace('التوصيل إلى العمل'), findsOneWidget);
          expect(inPlace(l10n.cartPlaceFee(l10n.money(35))), findsOneWidget);
          expect(inBill(l10n.money(35)), findsOneWidget);
          expect(
            find.text('تغيرت رسوم التوصيل إلى ${l10n.money(35)}'),
            findsOneWidget,
          );
        });
      });

      group('layout', () {
        testWidgets('should be under the price error, the price alert and the '
            'closed alert, and over the lines, when all are there', (
          tester,
        ) async {
          // Arrange + Act
          await pumpPlace(
            tester,
            _placeIn(_closedStation),
            pricing: CartPricing.failed,
            statuses: {
              _pizza().key: const LinePriceChanged(
                unitPrice: 180,
                oldUnitPrice: 170,
              ),
            },
          );

          // Assert
          final tops = [
            for (final finder in [
              find.byType(CartPriceError),
              find.byType(CartPriceAlert),
              find.byType(CartAreaClosedAlert),
              row,
              find.text(_yourOrder),
            ])
              tester.getTopLeft(finder).dy,
          ];
          expect(tops, [...tops]..sort());
        });

        testWidgets('should keep the space of the design around the row when '
            'there is no alert', (tester) async {
          // Arrange + Act
          await pumpPlace(tester, _noPlace);

          // Assert: 56 header, 8 over the row, 16 beside it, 20 under it.
          final rect = tester.getRect(row);
          expect((rect.left, rect.top, rect.right), (16, 56 + 8, 360 - 16));
          expect(tester.getTopLeft(find.text(_yourOrder)).dy - rect.bottom, 20);
        });

        testWidgets('should keep the space of the design around the closed '
            'alert when the area is closed', (tester) async {
          // Arrange + Act
          await pumpPlace(tester, _placeIn(_closedStation));

          // Assert
          final alert = tester.getRect(find.byType(InlineAlert));
          expect((alert.left, alert.top, alert.right), (16, 56 + 8, 360 - 16));
          expect(tester.getTopLeft(row).dy - alert.bottom, 8);
        });

        testWidgets('should have no row and no alert when the cart is empty', (
          tester,
        ) async {
          // Arrange + Act
          await pump(
            tester,
            cart: loaded(Cart.empty),
            place: _placeIn(_closedStation),
          );

          // Assert
          expect(row, findsNothing);
          expect(find.byType(CartAreaClosedAlert), findsNothing);
        });

        testWidgets('should follow the live area when it closes and opens', (
          tester,
        ) async {
          // Arrange
          final places = StreamController<DeliveryPlaceState>();
          addTearDown(places.close);
          await pumpPlace(
            tester,
            _placeIn(_station),
            placeChanges: places.stream,
          );
          final alert = find.byType(CartAreaClosedAlert);

          // Act
          places.add(_placeIn(_closedStation));
          await tester.pumpAndSettle();
          final whenClosed = alert.evaluate().length;
          places.add(_placeIn(_station));
          await tester.pumpAndSettle();

          // Assert
          expect((whenClosed, alert.evaluate().length), (1, 0));
        });
      });

      group('fee of a bill with the items only', () {
        final cases = [
          (name: 'no area is chosen', place: _noPlace, hasArea: false),
          (name: 'an area is chosen', place: _placeIn(_station), hasArea: true),
          (
            name: 'the data of the area is not here',
            place: _pendingPlace,
            hasArea: true,
          ),
          (
            name: 'the area is closed',
            place: _placeIn(_closedStation),
            hasArea: false,
          ),
          (name: 'the area was removed', place: _missingPlace, hasArea: false),
        ];
        for (final (:name, :place, :hasArea) in cases) {
          final says = hasArea ? 'wait for the connection' : 'ask for the area';
          testWidgets('should $says when $name', (tester) async {
            // Arrange + Act
            await pumpPlace(
              tester,
              place,
              bill: LocalBill(subtotal: 370, unavailable: const {}),
              pricing: CartPricing.offline,
            );

            // Assert
            expect(
              inBill(hasArea ? 'تحدد عند عودة الاتصال' : _feeLater),
              findsOneWidget,
            );
          });
        }
      });

      group('picker', () {
        final currentArea = find.byWidgetPredicate(
          (w) => w is AreaRow && w.isCurrent,
        );

        final openers = [
          (name: 'the row', place: _placeIn(_station), button: _change),
          (
            name: 'the closed alert',
            place: _placeIn(_closedStation),
            button: _changeArea,
          ),
        ];
        for (final (:name, :place, :button) in openers) {
          testWidgets(
            'should open with the current area when $name is tapped',
            (tester) async {
              // Arrange
              await pumpPlace(tester, place);

              // Act
              await tapText(tester, button);

              // Assert
              expect(find.text(_areasTitle), findsOneWidget);
              expect(tester.widget<AreaRow>(currentArea).area, _station);
            },
          );
        }

        testWidgets('should open with no current area when none is chosen', (
          tester,
        ) async {
          // Arrange
          await pumpPlace(tester, _noPlace);

          // Act
          await tapText(tester, _pick);

          // Assert
          expect(find.byType(AreaRow), findsNWidgets(3));
          expect(currentArea, findsNothing);
        });

        testWidgets('should open when the data of the area is not here', (
          tester,
        ) async {
          // Arrange
          await pumpPlace(tester, _pendingPlace);

          // Act
          await tapText(tester, _change);

          // Assert
          expect(find.text(_areasTitle), findsOneWidget);
        });

        testWidgets('should open once when the row and the alert are tapped at '
            'once', (tester) async {
          // Arrange
          await pumpPlace(tester, _placeIn(_closedStation));

          // Act
          await tester.tap(find.text(_pick));
          await tester.tap(find.text(_pick), warnIfMissed: false);
          await tester.tap(find.text(_changeArea), warnIfMissed: false);
          await tester.pumpAndSettle();

          // Assert
          expect(find.byType(BottomSheet, skipOffstage: false), findsOneWidget);
        });

        testWidgets('should send only the new place when another area is '
            'picked', (tester) async {
          // Arrange
          await pumpPlace(tester, _placeIn(_station));
          clearInteractions(pageBloc);
          await tapText(tester, _change);

          // Act
          await tapText(tester, 'السوق');

          // Assert
          final sent = verify(() => placeBloc.add(captureAny())).captured;
          expect(sent, const [DeliveryPlaceChosen(AreaPlace('market'))]);
          verifyNever(() => pageBloc.add(any()));
          expect(find.text(_areasTitle), findsNothing);
        });

        final currents = [
          (name: 'an area', place: _placeIn(_station)),
          (
            name: 'an address',
            place: _placeIn(_station, label: const HomeLabel()),
          ),
        ];
        for (final (:name, :place) in currents) {
          testWidgets('should send nothing when the area of the place is '
              'picked and the place is $name', (tester) async {
            // Arrange
            await pumpPlace(tester, place);
            clearInteractions(pageBloc);
            await tapText(tester, _change);

            // Act
            await tester.tap(currentArea);
            await tester.pumpAndSettle();

            // Assert
            verifyNever(() => placeBloc.add(any()));
            verifyNever(() => pageBloc.add(any()));
            expect(find.text(_areasTitle), findsNothing);
          });
        }

        testWidgets('should send nothing when it is closed with no choice', (
          tester,
        ) async {
          // Arrange
          await pumpPlace(tester, _placeIn(_station));
          await tapText(tester, _change);

          // Act
          await closeSheet(tester);

          // Assert
          expect(find.text(_areasTitle), findsNothing);
          verifyNever(() => placeBloc.add(any()));
        });

        testWidgets('should call the restaurant when the call is chosen', (
          tester,
        ) async {
          // Arrange
          await pumpPlace(tester, _noPlace);
          when(() => launcher.dial(any()))
              .thenAnswer((_) async => const ApiSuccess(null));
          await tapText(tester, _pick);
          await tapText(tester, _notListed);

          // Act
          await tapText(tester, _call);

          // Assert
          verify(() => launcher.dial(_phone)).called(1);
          verifyNever(() => placeBloc.add(any()));
        });

        testWidgets(
          'should say it on the cart when the call cannot be opened',
          (tester) async {
            // Arrange
            await pumpPlace(tester, _noPlace);
            when(() => launcher.dial(any()))
                .thenAnswer((_) async => const ApiFailure(LaunchFailure()));
            await tapText(tester, _pick);
            await tapText(tester, _notListed);

            // Act
            await tapText(tester, _call);

            // Assert
            expect(find.text(l10n.callOpenFailed), findsOneWidget);
          },
        );

        testWidgets('should have no call when the config has no phone', (
          tester,
        ) async {
          // Arrange
          await pumpPlace(tester, _noPlace, restaurantPhone: null);
          await tapText(tester, _pick);

          // Act
          await tapText(tester, _notListed);

          // Assert
          expect(find.text(_call), findsNothing);
          expect(find.text(_pickup), findsOneWidget);
        });

        testWidgets('should open the checkout as a pickup and keep the place '
            'when the pickup is chosen while the cart is priced', (
          tester,
        ) async {
          // Arrange
          checkoutQuery = null;
          await pumpPlace(
            tester,
            _placeIn(_station),
            pricing: CartPricing.pricing,
          );
          await tapText(tester, _change);
          await tapText(tester, _notListed);

          // Act
          await tapText(tester, _pickup);

          // Assert
          expect(find.text('checkout page'), findsOneWidget);
          expect(checkoutQuery, {'method': 'pickup'});
          verifyNever(() => placeBloc.add(any()));
        });

        testWidgets('should throw nothing when the page goes while it is '
            'open', (tester) async {
          // Arrange
          await pumpPlace(tester, _placeIn(_station));
          await tapText(tester, _change);

          // Act
          router.go(AppRoutes.menu);
          await tester.pumpAndSettle();

          // Assert
          expect(find.text('menu tab'), findsOneWidget);
          expect(find.byType(CartPage, skipOffstage: false), findsNothing);
          expect(tester.takeException(), isNull);
        });
      });

      group('saved addresses', () {
        const sheetTitle = 'التوصيل إلى';
        const areaOnly = 'اختيار المنطقة فقط';
        final atHome = _placeIn(_station, label: const HomeLabel());

        SavedAddress saved(String id, AddressLabel label, DeliveryArea area) =>
            SavedAddress(
              address: Address(
                id: id,
                label: label,
                areaId: area.id,
                description: 'بجوار المسجد',
                location: null,
                createdAt: DateTime(2026),
              ),
              area: AreaFound(area),
            );

        /// «البيت», one more in its area, and one in another.
        final addresses = AddressesState(
          uid: 'u1',
          status: ViewStatus.success,
          addresses: [
            saved('a1', const HomeLabel(), _station),
            saved('a2', const OtherLabel('بيت العائلة'), _station),
            saved('a3', const WorkLabel(), _market),
          ],
        );

        final sheet = find.byType(BottomSheet, skipOffstage: false);

        void tapRow(WidgetTester tester) =>
            tester.widget<CartPlaceRow>(row).onTap();

        final openers = [
          (name: 'the row', place: atHome, button: _change),
          (
            name: 'the closed alert',
            place: _placeIn(_closedStation, label: const HomeLabel()),
            button: _changeArea,
          ),
        ];
        for (final (:name, :place, :button) in openers) {
          testWidgets('should open in place of the areas when $name is '
              'tapped', (tester) async {
            // Arrange
            await pumpPlace(tester, place, addresses: addresses);

            // Act
            await tapText(tester, button);

            // Assert
            expect(find.text(sheetTitle), findsOneWidget);
            expect(find.byType(AddressCard), findsNWidgets(3));
            expect(find.text(_areasTitle), findsNothing);
          });

          for (final (status, why) in const [
            (ViewStatus.empty, 'there is none'),
            (ViewStatus.loading, 'they are loading'),
            (ViewStatus.offlineEmpty, 'the phone is offline with none'),
            (ViewStatus.error, 'they could not be read'),
          ]) {
            testWidgets('should open the areas at once when $name is tapped '
                'and $why', (tester) async {
              // Arrange
              await pumpPlace(
                tester,
                place,
                addresses: AddressesState(uid: 'u1', status: status),
              );

              // Act
              await tapText(tester, button);

              // Assert
              expect(find.text(_areasTitle), findsOneWidget);
              expect(find.text(sheetTitle), findsNothing);
            });
          }
        }

        testWidgets('should open when the addresses came after the page', (
          tester,
        ) async {
          // Arrange
          await pumpPlace(tester, atHome);
          when(() => addressesBloc.state).thenReturn(addresses);

          // Act
          await tapText(tester, _change);

          // Assert
          expect(find.text(sheetTitle), findsOneWidget);
        });

        testWidgets('should open once when the row is tapped twice at once', (
          tester,
        ) async {
          // Arrange
          await pumpPlace(tester, atHome, addresses: addresses);

          // Act
          tapRow(tester);
          tapRow(tester);
          await tester.pumpAndSettle();

          // Assert
          expect(sheet, findsOneWidget);
        });

        testWidgets('should open only the areas when the row is tapped as the '
            'sheet closes for them', (tester) async {
          // Arrange
          await pumpPlace(tester, atHome, addresses: addresses);
          await tapText(tester, _change);

          // Act
          await tester.tap(find.text(areaOnly));
          tapRow(tester);
          await tester.pumpAndSettle();

          // Assert
          expect(sheet, findsOneWidget);
          expect(find.text(_areasTitle), findsOneWidget);
        });

        testWidgets('should send only the address, with its area, when a card '
            'is tapped', (tester) async {
          // Arrange
          await pumpPlace(tester, atHome, addresses: addresses);
          clearInteractions(pageBloc);
          await tapText(tester, _change);

          // Act
          await tapText(tester, 'العمل');

          // Assert
          final sent = verify(() => placeBloc.add(captureAny())).captured;
          expect(sent, const [
            DeliveryPlaceChosen(
              AddressPlace(addressId: 'a3', areaId: 'market'),
            ),
          ]);
          verifyNever(() => pageBloc.add(any()));
          expect(sheet, findsNothing);
        });

        testWidgets('should send nothing when the address left the list just '
            'before the tap', (tester) async {
          // Arrange
          await pumpPlace(tester, atHome, addresses: addresses);
          await tapText(tester, _change);
          when(() => addressesBloc.state)
              .thenReturn(const AddressesState(status: ViewStatus.empty));

          // Act
          await tapText(tester, 'العمل');

          // Assert
          verifyNever(() => placeBloc.add(any()));
          expect(sheet, findsNothing);
        });

        testWidgets('should send nothing when the current address is tapped', (
          tester,
        ) async {
          // Arrange
          await pumpPlace(tester, atHome, addresses: addresses);
          await tapText(tester, _change);

          // Act
          await tapText(tester, 'البيت');

          // Assert
          verifyNever(() => placeBloc.add(any()));
          expect(sheet, findsNothing);
        });

        testWidgets('should open again when it was closed with no choice', (
          tester,
        ) async {
          // Arrange
          await pumpPlace(tester, atHome, addresses: addresses);
          await tapText(tester, _change);
          await closeSheet(tester);

          // Act
          await tapText(tester, _change);

          // Assert
          verifyNever(() => placeBloc.add(any()));
          expect(find.text(sheetTitle), findsOneWidget);
        });

        testWidgets('should send the area alone when it is picked after '
            '«اختيار المنطقة فقط»', (tester) async {
          // Arrange
          await pumpPlace(tester, atHome, addresses: addresses);
          await tapText(tester, _change);
          await tapText(tester, areaOnly);

          // Act
          await tapText(tester, 'السوق');

          // Assert
          final sent = verify(() => placeBloc.add(captureAny())).captured;
          expect(sent, const [DeliveryPlaceChosen(AreaPlace('market'))]);
          expect(sheet, findsNothing);
        });

        testWidgets('should end in the cart with nothing sent when the areas '
            'after it are closed', (tester) async {
          // Arrange
          await pumpPlace(tester, atHome, addresses: addresses);
          await tapText(tester, _change);
          await tapText(tester, areaOnly);

          // Act
          await closeSheet(tester);

          // Assert
          verifyNever(() => placeBloc.add(any()));
          expect(sheet, findsNothing);
        });

        testWidgets('should open again when the areas after it were closed', (
          tester,
        ) async {
          // Arrange
          await pumpPlace(tester, atHome, addresses: addresses);
          await tapText(tester, _change);
          await tapText(tester, areaOnly);
          await closeSheet(tester);

          // Act
          await tapText(tester, _change);

          // Assert
          expect(find.text(sheetTitle), findsOneWidget);
        });

        testWidgets('should throw nothing when the page goes while it is '
            'open', (tester) async {
          // Arrange
          await pumpPlace(tester, atHome, addresses: addresses);
          await tapText(tester, _change);

          // Act
          router.go(AppRoutes.menu);
          await tester.pumpAndSettle();

          // Assert
          expect(find.byType(CartPage, skipOffstage: false), findsNothing);
          expect(sheet, findsNothing);
          verifyNever(() => placeBloc.add(any()));
          expect(tester.takeException(), isNull);
        });

        group('over a fee change', () {
          final message = find.text('تغيرت رسوم التوصيل إلى ${l10n.money(35)}');

          /// The open sheet, with a new fee in the bill under it.
          Future<void> pumpChanged(WidgetTester tester) async {
            final pages = StreamController<CartPageState>();
            addTearDown(pages.close);
            await pumpPlace(
              tester,
              atHome,
              addresses: addresses,
              pageChanges: pages.stream,
            );
            await tapText(tester, _change);
            pages.add(
              CartPageState(
                cart: _cart(),
                pricing: CartPricing.ready,
                bill: billWith(
                  const DeliveryPriced(
                    areaId: 'station',
                    fee: 35,
                    isFree: false,
                  ),
                  total: 405,
                ),
                feeChange: (from: 25, to: 35),
              ),
            );
            await tester.pumpAndSettle();
          }

          testWidgets('should not let it be said when it is open', (
            tester,
          ) async {
            // Arrange + Act
            await pumpChanged(tester);

            // Assert
            expect(message, findsNothing);
            verifyNever(() => pageBloc.add(const CartFeeChangeSeen()));
          });

          final ends = [
            (name: 'it is closed with no choice', end: closeSheet),
            (
              name: 'an address in the same area is picked',
              end: (WidgetTester tester) => tapText(tester, 'بيت العائلة'),
            ),
            (
              name: 'the areas after it are closed',
              end: (WidgetTester tester) async {
                await tapText(tester, areaOnly);
                await closeSheet(tester);
              },
            ),
          ];
          for (final (:name, :end) in ends) {
            testWidgets('should let it be said once when $name', (
              tester,
            ) async {
              // Arrange
              await pumpChanged(tester);

              // Act
              await end(tester);

              // Assert
              expect(message, findsOneWidget);
              verify(() => pageBloc.add(const CartFeeChangeSeen())).called(1);
            });
          }

          testWidgets('should leave it to the next bill when an address in '
              'another area is picked', (tester) async {
            // Arrange
            await pumpChanged(tester);

            // Act
            await tapText(tester, 'العمل');

            // Assert
            expect(message, findsNothing);
            verifyNever(() => pageBloc.add(const CartFeeChangeSeen()));
          });
        });
      });

      group('fee change', () {
        final message = find.text('تغيرت رسوم التوصيل إلى ${l10n.money(35)}');
        final bill35 = billWith(
          const DeliveryPriced(areaId: 'station', fee: 35, isFree: false),
          total: 405,
        );

        late StreamController<CartPageState> pages;
        late ValueNotifier<bool> visible;

        setUp(() {
          pages = StreamController<CartPageState>();
          visible = ValueNotifier(true);
          addTearDown(pages.close);
          addTearDown(visible.dispose);
        });

        CartPageState changed({
          CartPricing pricing = CartPricing.ready,
          CartBill? bill,
        }) => CartPageState(
          cart: _cart(),
          pricing: pricing,
          bill: bill ?? bill35,
          feeChange: (from: 25, to: 35),
        );

        Future<void> pumpPage(WidgetTester tester) => pumpPlace(
          tester,
          _placeIn(_station),
          pageChanges: pages.stream,
          visible: visible,
        );

        Future<void> send(WidgetTester tester, CartPageState state) async {
          pages.add(state);
          await tester.pumpAndSettle();
        }

        void expectToldOnce() {
          expect(message, findsOneWidget);
          verify(() => pageBloc.add(const CartFeeChangeSeen())).called(1);
        }

        void expectNotTold() {
          expect(message, findsNothing);
          verifyNever(() => pageBloc.add(const CartFeeChangeSeen()));
        }

        testWidgets('should be said once, with no icon, when the new bill '
            'comes', (tester) async {
          // Arrange
          await pumpPage(tester);

          // Act
          await send(tester, changed());

          // Assert
          expectToldOnce();
          expect(
            find.descendant(
              of: find.byType(SnackBar),
              matching: find.byType(HikaIcon),
            ),
            findsNothing,
          );
        });

        testWidgets('should not be said again when it is seen', (tester) async {
          // Arrange
          await pumpPage(tester);
          await send(tester, changed());
          await tester.pump(const Duration(seconds: 5));
          await tester.pumpAndSettle();
          clearInteractions(pageBloc);

          // Act
          await send(tester, changed().copyWith(clearFeeChange: true));

          // Assert
          expectNotTold();
        });

        testWidgets('should be dropped when the place picked with the new fee '
            'could not be saved', (tester) async {
          // Arrange
          await pumpPage(tester);
          when(() => placeBloc.state).thenReturn(
            DeliveryPlaceState(
              uid: 'u1',
              isReady: true,
              place: AreaPlace(_station.id),
              area: AreaFound(_station),
              notice: const DeliveryPlaceSaveFailedNotice(1),
            ),
          );

          // Act
          await send(tester, changed());

          // Assert
          expect(message, findsNothing);
          verify(() => pageBloc.add(const CartFeeChangeSeen())).called(1);
        });

        testWidgets('should not be said when the cart is still being priced', (
          tester,
        ) async {
          // Arrange
          await pumpPage(tester);

          // Act
          await send(tester, changed(pricing: CartPricing.pricing));

          // Assert
          expectNotTold();
        });

        testWidgets('should be said once when that pricing ends', (
          tester,
        ) async {
          // Arrange
          await pumpPage(tester);
          await send(tester, changed(pricing: CartPricing.pricing));

          // Act
          await send(tester, changed());

          // Assert
          expectToldOnce();
        });

        testWidgets('should not be said when that pricing ends with the old '
            'fee', (tester) async {
          // Arrange
          await pumpPage(tester);
          await send(tester, changed(pricing: CartPricing.pricing));

          // Act
          await send(tester, _priced(_cart()));

          // Assert
          expectNotTold();
        });

        testWidgets('should be said when the pricing fails and the bill on the '
            'screen has the new fee', (tester) async {
          // Arrange
          await pumpPage(tester);

          // Act
          await send(tester, changed(pricing: CartPricing.failed));

          // Assert
          expectToldOnce();
        });

        testWidgets('should not be said when the bill on the screen has no '
            'fee', (tester) async {
          // Arrange
          await pumpPage(tester);

          // Act
          await send(
            tester,
            changed(
              pricing: CartPricing.offline,
              bill: LocalBill(subtotal: 370, unavailable: const {}),
            ),
          );

          // Assert
          expectNotTold();
        });

        testWidgets('should not be said when the page is hidden', (
          tester,
        ) async {
          // Arrange
          await pumpPage(tester);
          visible.value = false;
          await tester.pumpAndSettle();

          // Act
          await send(tester, changed());

          // Assert
          expectNotTold();
        });

        testWidgets('should be said once when the page is shown again on the '
            'kept bill', (tester) async {
          // Arrange
          await pumpPage(tester);
          visible.value = false;
          await tester.pumpAndSettle();
          await send(tester, changed());

          // Act
          visible.value = true;
          await tester.pumpAndSettle();

          // Assert
          expectToldOnce();
        });

        final sheets = [
          (name: 'the areas sheet', button: _change),
          (name: 'the details sheet of a line', button: l10n.cartLineDetails),
        ];
        for (final (:name, :button) in sheets) {
          testWidgets(
            'should not be said when the new bill comes under $name',
            (tester) async {
              // Arrange
              await pumpPage(tester);
              await tapText(tester, button);

              // Act
              await send(tester, changed());

              // Assert
              expectNotTold();
            },
          );

          testWidgets('should be said once when $name over it is closed', (
            tester,
          ) async {
            // Arrange
            await pumpPage(tester);
            await tapText(tester, button);
            await send(tester, changed());

            // Act
            await closeSheet(tester);

            // Assert
            expectToldOnce();
          });
        }

        testWidgets('should be left to the next bill when another area is '
            'picked over it', (tester) async {
          // Arrange
          await pumpPage(tester);
          await tapText(tester, _change);
          await send(tester, changed());

          // Act
          await tapText(tester, 'السوق');

          // Assert
          expectNotTold();
        });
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
