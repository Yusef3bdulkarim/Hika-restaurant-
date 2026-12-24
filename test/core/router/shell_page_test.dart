import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/config/flavor.dart';
import 'package:hika_app/core/di/injection.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/router/app_router.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/router/shell_page.dart';
import 'package:hika_app/core/theme/hika_motion.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/core/widgets/hika_bottom_nav.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/offline_bar.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/address/presentation/bloc/addresses_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_page_bloc.dart';
import 'package:hika_app/features/checkout/domain/entities/sent_order.dart';
import 'package:hika_app/features/checkout/presentation/bloc/order_send_bloc.dart';
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:hika_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:hika_app/features/menu/presentation/bloc/menu_bloc.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/presentation/bloc/waiting_transfer_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_addresses_bloc.dart';
import '../../helpers/mock_app_config_bloc.dart';
import '../../helpers/mock_cart_bloc.dart';
import '../../helpers/mock_cart_page_bloc.dart';
import '../../helpers/mock_delivery_place_bloc.dart';
import '../../helpers/mock_home_bloc.dart';
import '../../helpers/mock_menu_bloc.dart';
import '../../helpers/mock_order_send_bloc.dart';
import '../../helpers/mock_waiting_transfer_bloc.dart';

class _MockConnectivityBloc extends Mock implements ConnectivityBloc {
  _MockConnectivityBloc(this._state);

  final ConnectivityState _state;

  @override
  ConnectivityState get state => _state;

  @override
  Stream<ConnectivityState> get stream => Stream.value(_state);

  @override
  Future<void> close() async {}
}

Future<GoRouter> pumpShell(
  WidgetTester tester,
  ConnectivityState connectivity,
) async {
  final router = createRouter(
    flavor: Flavor.prod,
    overrideInitialLocation: AppRoutes.home,
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<ConnectivityBloc>(
          create: (_) => _MockConnectivityBloc(connectivity),
        ),
        BlocProvider<AuthBloc>.value(value: _authBloc(const AuthGuest())),
        BlocProvider<CartBloc>.value(value: mockCartBloc()),
        BlocProvider<CartPageBloc>.value(value: mockCartPageBloc()),
        BlocProvider<DeliveryPlaceBloc>.value(value: mockDeliveryPlaceBloc()),
        BlocProvider<AddressesBloc>.value(value: mockAddressesBloc()),
        BlocProvider<OrderSendBloc>.value(value: mockOrderSendBloc()),
        BlocProvider<WaitingTransferBloc>.value(
          value: mockWaitingTransferBloc(),
        ),
        // The menu tab's closed banner reads it.
        BlocProvider<AppConfigBloc>.value(value: mockAppConfigBloc()),
      ],
      child: MaterialApp.router(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: HikaTheme.light(),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

/// A menu state that draws no animation: the loading shimmer never settles.
const _settledMenu = MenuState(status: ViewStatus.empty);

/// A home state that draws no animation, like [_settledMenu].
const _settledHome = HomeState(status: ViewStatus.empty);

void main() {
  // The home and menu tabs get their blocs from sl.
  setUp(
    () => sl
      ..registerFactory<HomeBloc>(() => mockHomeBloc(initial: _settledHome))
      ..registerFactory<MenuBloc>(() => mockMenuBloc(initial: _settledMenu)),
  );
  tearDown(() => sl.reset());

  group('ShellPage', () {
    testWidgets('should show no OfflineBar when ConnectivityBloc is offline', (
      tester,
    ) async {
      await pumpShell(tester, const ConnectivityOffline());

      expect(find.byType(OfflineBar), findsNothing);
    });

    testWidgets('should highlight correct tab when switching tabs', (
      tester,
    ) async {
      final router = await pumpShell(tester, const ConnectivityOnline());

      // Tap the menu tab label.
      await tester.tap(find.text('القائمة').first);
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.menu);
      expect(find.byType(HikaBottomNav), findsOneWidget);
    });
  });

  group('ShellPage gated tabs', () {
    final gated = [
      (tab: 'السلة', location: AppRoutes.auth),
      (tab: 'طلباتي', location: '${AppRoutes.auth}?reason=orders'),
      (tab: 'حسابي', location: AppRoutes.auth),
    ];

    for (final (:tab, :location) in gated) {
      testWidgets('should open $location and keep the tab when a guest taps '
          '$tab', (tester) async {
        final router = await _pumpGated(tester, _authBloc(const AuthGuest()));

        await _tapTab(tester, tab);

        expect(find.text(location), findsOneWidget);
        expect(find.byType(_StubPage), findsOneWidget);
        expect(_path(router), AppRoutes.home);
      });
    }

    testWidgets('should open one Auth when a guest taps a gated tab twice in '
        'one frame', (tester) async {
      await _pumpGated(tester, _authBloc(const AuthGuest()));
      final tab = find.descendant(
        of: find.byType(HikaBottomNav),
        matching: find.text('طلباتي'),
      );

      await tester.tap(tab);
      await tester.tap(tab);
      await tester.pumpAndSettle();

      expect(find.byType(_StubPage, skipOffstage: false), findsOneWidget);
    });

    testWidgets('should switch to the tab when Auth returns true', (
      tester,
    ) async {
      final router = await _pumpGated(tester, _authBloc(const AuthGuest()));
      await _tapTab(tester, 'حسابي');

      await tester.tap(find.byKey(_trueKey));
      await tester.pumpAndSettle();

      expect(find.byType(_StubPage), findsNothing);
      expect(_path(router), AppRoutes.account);
    });

    testWidgets('should stay on the tab when Auth returns false', (
      tester,
    ) async {
      final router = await _pumpGated(tester, _authBloc(const AuthGuest()));
      await _tapTab(tester, 'حسابي');

      await tester.tap(find.byKey(_falseKey));
      await tester.pumpAndSettle();

      expect(find.byType(_StubPage), findsNothing);
      expect(_path(router), AppRoutes.home);
    });

    testWidgets('should switch at once when signed in taps a gated tab', (
      tester,
    ) async {
      final router = await _pumpGated(tester, _authBloc(_signedIn));

      await _tapTab(tester, 'طلباتي');

      expect(find.byType(_StubPage), findsNothing);
      expect(_path(router), AppRoutes.orders);
    });

    testWidgets('should switch without Auth when a guest taps an open tab', (
      tester,
    ) async {
      final router = await _pumpGated(tester, _authBloc(const AuthGuest()));

      await _tapTab(tester, 'القائمة');

      expect(find.byType(_StubPage), findsNothing);
      expect(_path(router), AppRoutes.menu);
    });

    testWidgets('should reset a gated tab to its first page when signed in '
        'taps it while active', (tester) async {
      final router = await _pumpGated(tester, _authBloc(_signedIn));
      router.go('${AppRoutes.account}/$_child');
      await tester.pumpAndSettle();

      await _tapTab(tester, 'حسابي');

      expect(_path(router), AppRoutes.account);
    });
  });

  group('ShellPage cart badge', () {
    testWidgets('should show 0 on the cart tab when the cart is empty', (
      tester,
    ) async {
      await _pumpGated(tester, _authBloc(_signedIn));

      expect(_cartCount(tester), 0);
    });

    testWidgets('should show the pieces on the cart tab when the cart has '
        'lines', (tester) async {
      final cart = mockCartBloc(initial: _cartWith([2, 3]));

      await _pumpGated(tester, _authBloc(_signedIn), cartBloc: cart);

      expect(_cartCount(tester), 5);
    });

    testWidgets('should update the cart tab when the pieces change', (
      tester,
    ) async {
      final changes = StreamController<CartState>();
      addTearDown(changes.close);
      final cart = mockCartBloc(
        initial: _cartWith([1]),
        changes: changes.stream,
      );
      await _pumpGated(tester, _authBloc(_signedIn), cartBloc: cart);

      changes.add(_cartWith([1, 4]));
      await tester.pumpAndSettle();

      expect(_cartCount(tester), 5);
    });

    testWidgets('should pulse the cart tab when an add raises the pieces', (
      tester,
    ) async {
      // Arrange
      final changes = StreamController<CartState>();
      addTearDown(changes.close);
      final cart = mockCartBloc(
        initial: _cartWith([1]),
        changes: changes.stream,
      );
      await _pumpGated(tester, _authBloc(_signedIn), cartBloc: cart);

      // Act
      changes.add(_cartWith([1, 2]));
      await _pumpToPulsePeak(tester);

      // Assert
      expect(_badgeScale(tester), greaterThan(1));
    });

    testWidgets('should not pulse the cart tab when a load for a new account '
        'raises the pieces', (tester) async {
      // Arrange
      final changes = await _pumpCartChanges(tester);

      // Act
      changes.add(_cartWith([3]));
      await _pumpToPulsePeak(tester);

      // Assert
      expect(_badgeScale(tester), 1);
    });
  });

  group('ShellPage cart notices', () {
    final notices = [
      (notice: const CartCappedNotice(1), text: 'الحد الأقصى 20 قطعة'),
      (notice: const CartMergedNotice(1), text: 'تم دمج الصنف مع صنف مماثل'),
      (notice: const CartClearedNotice(1), text: 'تم إفراغ السلة'),
      (
        notice: const CartPromoReplacedNotice(1),
        text: 'تم استبدال الكود السابق',
      ),
      (notice: const CartSaveFailedNotice(1), text: 'تعذر تحديث السلة'),
    ];

    for (final (:notice, :text) in notices) {
      testWidgets('should show the $text snackbar when the cart gets '
          '${notice.runtimeType}', (tester) async {
        // Arrange
        final changes = await _pumpCartChanges(tester);

        // Act
        changes.add(_cartWith([1], notice: notice));
        await tester.pumpAndSettle();

        // Assert
        expect(_inSnackbar(text), findsOneWidget);
      });
    }

    testWidgets('should show the success icon when a promo code is replaced', (
      tester,
    ) async {
      // Arrange
      final changes = await _pumpCartChanges(tester);

      // Act
      changes.add(_cartWith([1], notice: const CartPromoReplacedNotice(1)));
      await tester.pumpAndSettle();

      // Assert
      final icon = tester.widget<HikaIcon>(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.byType(HikaIcon),
        ),
      );
      expect(icon.icon, HikaIcons.success);
    });

    testWidgets('should show the success icon when an edited line is merged', (
      tester,
    ) async {
      // Arrange
      final changes = await _pumpCartChanges(tester);

      // Act
      changes.add(_cartWith([1], notice: const CartMergedNotice(1)));
      await tester.pumpAndSettle();

      // Assert
      final icon = tester.widget<HikaIcon>(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.byType(HikaIcon),
        ),
      );
      expect(icon.icon, HikaIcons.success);
    });

    testWidgets('should send CartRestoreRequested when «تراجع» is tapped after '
        'a clear', (tester) async {
      // Arrange
      final changes = StreamController<CartState>();
      addTearDown(changes.close);
      final cart = mockCartBloc(changes: changes.stream);
      await _pumpGated(tester, _authBloc(_signedIn), cartBloc: cart);
      changes.add(_cartWith([], notice: const CartClearedNotice(1)));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(_inSnackbar('تراجع'));
      await tester.pumpAndSettle();

      // Assert
      verify(() => cart.add(const CartRestoreRequested())).called(1);
    });

    testWidgets('should not show it again when a later state keeps the same '
        'notice', (tester) async {
      // Arrange
      final changes = await _pumpCartChanges(tester);
      changes.add(_cartWith([1], notice: const CartCappedNotice(1)));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Act
      changes.add(_cartWith([1, 2], notice: const CartCappedNotice(1)));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets(
      'should show no snackbar when the cart gets CartOrderedNotice',
      (tester) async {
        // Arrange
        final changes = await _pumpCartChanges(tester);
        changes.add(_cartWith([1]));
        await tester.pumpAndSettle();

        // Act
        changes.add(_cartWith([], notice: const CartOrderedNotice(1, 'o1')));
        await tester.pumpAndSettle();

        // Assert
        expect(find.byType(SnackBar), findsNothing);
      },
    );

    for (final result in CartReturnResult.values) {
      testWidgets(
        'should show no snackbar when the cart gets CartReturnedNotice with '
        '${result.name}',
        (tester) async {
          // Arrange
          final changes = await _pumpCartChanges(tester);
          changes.add(_cartWith([]));
          await tester.pumpAndSettle();

          // Act
          changes.add(
            _cartWith([1], notice: CartReturnedNotice(1, 'o1', result)),
          );
          await tester.pumpAndSettle();

          // Assert
          expect(find.byType(SnackBar), findsNothing);
        },
      );
    }

    testWidgets('should show no snackbar when a line is added with no notice', (
      tester,
    ) async {
      // Arrange
      final changes = await _pumpCartChanges(tester);

      // Act
      changes.add(_cartWith([1]));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('ShellPage order notices', () {
    const arrived = 'وصل طلبك إلى المطعم';
    const show = 'عرض الطلب';
    const missing = 'لم يصل طلبك ويمكن إرساله من السلة';
    late StreamController<OrderSendState> changes;

    setUp(() {
      changes = StreamController<OrderSendState>();
      addTearDown(changes.close);
    });

    /// The order `o1`, sent with the cart of [_cartWith] `[1]`, in cash
    /// unless [isTransfer] says otherwise.
    OrderSendArrived arrivedOrder({
      required bool isWatched,
      int? number,
      bool? isTransfer = false,
    }) => OrderSendArrived(
      sent: SentOrder(id: 'o1', cart: _cartWith([1]).cart),
      number: number,
      isWatched: isWatched,
      isTransfer: isTransfer,
    );

    /// The shell over a cart in [cart].
    Future<GoRouter> pumpSend(WidgetTester tester, CartState cart) =>
        _pumpGated(
          tester,
          _authBloc(_signedIn),
          cartBloc: mockCartBloc(initial: cart),
          sendBloc: mockOrderSendBloc(changes: changes.stream),
        );

    Future<void> emitSend(WidgetTester tester, OrderSendState state) async {
      changes.add(state);
      await tester.pumpAndSettle();
    }

    testWidgets('should say it arrived when the page that sent it was left', (
      tester,
    ) async {
      // Arrange
      await pumpSend(tester, _cartWith([1]));

      // Act
      await emitSend(tester, arrivedOrder(isWatched: false));

      // Assert
      expect(_inSnackbar(arrived), findsOneWidget);
      expect(_inSnackbar(show), findsOneWidget);
      final icon = tester.widget<HikaIcon>(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.byType(HikaIcon),
        ),
      );
      expect(icon.icon, HikaIcons.success);
    });

    testWidgets('should say it arrived when the page watches it with another '
        'cart', (tester) async {
      // Arrange
      await pumpSend(tester, _cartWith([2]));

      // Act
      await emitSend(tester, arrivedOrder(isWatched: true));

      // Assert
      expect(_inSnackbar(arrived), findsOneWidget);
    });

    testWidgets('should say nothing when the page watches it with the same '
        'cart', (tester) async {
      // Arrange
      await pumpSend(tester, _cartWith([1]));

      // Act
      await emitSend(tester, arrivedOrder(isWatched: true));

      // Assert
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('should open the order with its number when «عرض الطلب» is '
        'tapped', (tester) async {
      // Arrange
      final router = await pumpSend(tester, _cartWith([1]));
      await emitSend(tester, arrivedOrder(isWatched: false, number: 1024));

      // Act
      await tester.tap(_inSnackbar(show));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('/order-placed/o1 1024'), findsOneWidget);
      expect(router.canPop(), isTrue);
    });

    testWidgets('should open the order with no number when it was found by a '
        'check', (tester) async {
      // Arrange
      await pumpSend(tester, _cartWith([1]));
      await emitSend(tester, arrivedOrder(isWatched: false));

      // Act
      await tester.tap(_inSnackbar(show));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('/order-placed/o1 null'), findsOneWidget);
    });

    for (final (name, isTransfer) in [
      ('a transfer', true),
      ('found by a check after a restart', null),
    ]) {
      testWidgets('should open the transfer page when «عرض الطلب» is tapped '
          'for an order that is $name', (tester) async {
        // Arrange
        final router = await pumpSend(tester, _cartWith([1]));
        await emitSend(
          tester,
          arrivedOrder(isWatched: false, number: 1024, isTransfer: isTransfer),
        );

        // Act
        await tester.tap(_inSnackbar(show));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('/transfer/o1'), findsOneWidget);
        expect(router.canPop(), isTrue);
      });
    }

    testWidgets('should say it is missing when the page that sent it was '
        'left', (tester) async {
      // Arrange
      await pumpSend(tester, _cartWith([1]));

      // Act
      await emitSend(tester, const OrderSendMissing(isWatched: false));

      // Assert
      expect(_inSnackbar(missing), findsOneWidget);
    });

    testWidgets('should say nothing when the page that sent it shows it is '
        'missing', (tester) async {
      // Arrange
      await pumpSend(tester, _cartWith([1]));

      // Act
      await emitSend(tester, const OrderSendMissing(isWatched: true));

      // Assert
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('should tell the app it said the arrival when it says it', (
      tester,
    ) async {
      // Arrange
      final bloc = mockOrderSendBloc(changes: changes.stream);
      await _pumpGated(
        tester,
        _authBloc(_signedIn),
        cartBloc: mockCartBloc(initial: _cartWith([1])),
        sendBloc: bloc,
      );

      // Act
      await emitSend(tester, arrivedOrder(isWatched: false));

      // Assert
      verify(() => bloc.add(const OrderSendArrivalTold('o1'))).called(1);
    });

    for (final (name, initial) in [
      (
        'its cart was handled',
        OrderSendIdle(untold: arrivedOrder(isWatched: false)),
      ),
      ('its cart is being handled', arrivedOrder(isWatched: false)),
    ]) {
      testWidgets('should say once an arrival that came before the shell was '
          'built when $name', (tester) async {
        // Arrange
        final bloc = mockOrderSendBloc(
          initial: initial,
          changes: changes.stream,
        );

        // Act
        await _pumpGated(
          tester,
          _authBloc(_signedIn),
          cartBloc: mockCartBloc(initial: const CartState(uid: 'u1')),
          sendBloc: bloc,
        );

        // Assert
        expect(_inSnackbar(arrived), findsOneWidget);
        expect(_inSnackbar(show), findsOneWidget);
        verify(() => bloc.add(const OrderSendArrivalTold('o1'))).called(1);
      });
    }

    testWidgets('should say nothing at first build when the arrival came for '
        'the page that watches it', (tester) async {
      // Arrange
      final bloc = mockOrderSendBloc(
        initial: arrivedOrder(isWatched: true),
        changes: changes.stream,
      );

      // Act
      await _pumpGated(
        tester,
        _authBloc(_signedIn),
        cartBloc: mockCartBloc(initial: const CartState(uid: 'u1')),
        sendBloc: bloc,
      );

      // Assert
      expect(find.byType(SnackBar), findsNothing);
      verifyNever(() => bloc.add(const OrderSendArrivalTold('o1')));
    });

    testWidgets('should say nothing when the order is checked or settled', (
      tester,
    ) async {
      // Arrange
      await pumpSend(tester, _cartWith([1]));

      // Act
      await emitSend(tester, const OrderSendChecking());
      await emitSend(tester, const OrderSendUnknown());
      await emitSend(tester, const OrderSendIdle());

      // Assert
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('ShellPage hold over notices', () {
    const returned = 'انتهت مدة الحجز وأعيدت الأصناف إلى السلة';
    const cancelled = 'انتهت مدة الحجز وألغي الطلب';
    const details = 'عرض التفاصيل';
    late StreamController<WaitingTransferState> changes;

    setUp(() {
      changes = StreamController<WaitingTransferState>();
      addTearDown(changes.close);
    });

    final order = Order(
      id: 'o1',
      number: 1024,
      status: OrderStatus.cancelled,
      createdAt: DateTime(2026, 12, 24, 21),
      place: const PickedUp(),
      time: null,
      lines: [ItemLine(itemId: 'i1', name: 'بيتزا', qty: 1, unitPrice: 100)],
      promoCode: null,
      total: 100,
      deliveryFee: null,
      points: null,
      payment: const CashPayment(),
      cancelledBy: CancelledBy.hold,
    );

    /// The order `o1` waits, its page shown or not.
    WaitingTransferState waiting({bool isPageShown = false}) =>
        WaitingTransferState(
          uid: 'u1',
          orderId: 'o1',
          load: TransferLoad.ready,
          isPageShown: isPageShown,
        );

    /// The hold of `o1` ended, with its [items] handled as said.
    WaitingTransferState ended(
      HoldOverItems items, {
      bool isPageShown = false,
    }) => WaitingTransferState(
      uid: 'u1',
      orderId: 'o1',
      order: order,
      load: TransferLoad.ready,
      end: TransferHoldOver(order, items),
      isPageShown: isPageShown,
    );

    Future<GoRouter> pumpHold(
      WidgetTester tester, {
      WaitingTransferState? initial,
    }) => _pumpGated(
      tester,
      _authBloc(_signedIn),
      transferBloc: mockWaitingTransferBloc(
        initial: initial ?? waiting(),
        changes: changes.stream,
      ),
    );

    Future<void> emitHold(
      WidgetTester tester,
      WaitingTransferState state,
    ) async {
      changes.add(state);
      await tester.pumpAndSettle();
    }

    for (final (items, text) in [
      (HoldOverItems.returned, returned),
      (HoldOverItems.cartBusy, cancelled),
    ]) {
      testWidgets('should say «$text» with «$details» when the hold ended '
          'with the items ${items.name} and its page not shown', (
        tester,
      ) async {
        // Arrange
        await pumpHold(tester);

        // Act
        await emitHold(tester, ended(HoldOverItems.pending));
        await emitHold(tester, ended(items));

        // Assert
        expect(_inSnackbar(text), findsOneWidget);
        expect(_inSnackbar(details), findsOneWidget);
      });
    }

    testWidgets('should say nothing while the items are on their way back or '
        'could not be put back', (tester) async {
      // Arrange
      await pumpHold(tester);

      // Act
      await emitHold(tester, ended(HoldOverItems.pending));
      await emitHold(tester, ended(HoldOverItems.failed));

      // Assert
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('should say nothing when the hold ended on its page', (
      tester,
    ) async {
      // Arrange
      await pumpHold(tester, initial: waiting(isPageShown: true));

      // Act
      await emitHold(tester, ended(HoldOverItems.pending, isPageShown: true));
      await emitHold(tester, ended(HoldOverItems.returned, isPageShown: true));

      // Assert
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('should say nothing again when its page is left after the '
        'hold ended on it', (tester) async {
      // Arrange
      await pumpHold(
        tester,
        initial: ended(HoldOverItems.returned, isPageShown: true),
      );

      // Act
      await emitHold(tester, ended(HoldOverItems.returned));

      // Assert
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('should say once a hold that ended before the shell was '
        'built', (tester) async {
      // Act
      await pumpHold(tester, initial: ended(HoldOverItems.cartBusy));

      // Assert
      expect(_inSnackbar(cancelled), findsOneWidget);
      expect(_inSnackbar(details), findsOneWidget);
    });

    testWidgets('should open the transfer page of the order when «$details» '
        'is tapped', (tester) async {
      // Arrange
      final router = await pumpHold(tester);
      await emitHold(tester, ended(HoldOverItems.returned));

      // Act
      await tester.tap(_inSnackbar(details));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('/transfer/o1'), findsOneWidget);
      expect(router.canPop(), isTrue);
    });
  });

  group('ShellPage place notices', () {
    const text = 'تم اختيار المنطقة لكن تعذر حفظها على الهاتف';
    late StreamController<DeliveryPlaceState> changes;

    setUp(() {
      changes = StreamController<DeliveryPlaceState>();
      addTearDown(changes.close);
    });

    Future<void> emitPlace(
      WidgetTester tester,
      DeliveryPlace place, {
      DeliveryPlaceNotice? notice,
    }) async {
      changes.add(
        DeliveryPlaceState(
          uid: 'u1',
          isReady: true,
          place: place,
          area: const AreaPending(),
          notice: notice,
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> pumpPlace(WidgetTester tester) => _pumpGated(
      tester,
      _authBloc(_signedIn),
      placeBloc: mockDeliveryPlaceBloc(changes: changes.stream),
    );

    Future<void> waitForSnackbarToHide(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
    }

    testWidgets('should show the error snackbar when the place is not '
        'saved', (tester) async {
      // Arrange
      await pumpPlace(tester);

      // Act
      await emitPlace(
        tester,
        const AreaPlace('area1'),
        notice: const DeliveryPlaceSaveFailedNotice(1),
      );

      // Assert
      expect(_inSnackbar(text), findsOneWidget);
      final icon = tester.widget<HikaIcon>(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.byType(HikaIcon),
        ),
      );
      expect(icon.icon, HikaIcons.error);
    });

    testWidgets('should show the snackbar again when the same place is not '
        'saved twice', (tester) async {
      // Arrange
      await pumpPlace(tester);
      await emitPlace(
        tester,
        const AreaPlace('area1'),
        notice: const DeliveryPlaceSaveFailedNotice(1),
      );
      await waitForSnackbarToHide(tester);

      // Act
      await emitPlace(
        tester,
        const AreaPlace('area1'),
        notice: const DeliveryPlaceSaveFailedNotice(2),
      );

      // Assert
      expect(_inSnackbar(text), findsOneWidget);
    });

    testWidgets('should say the address when the place that is not saved is an '
        'address', (tester) async {
      // Arrange
      await pumpPlace(tester);

      // Act
      await emitPlace(
        tester,
        const AddressPlace(addressId: 'home', areaId: 'area1'),
        notice: const DeliveryPlaceSaveFailedNotice(1),
      );

      // Assert
      expect(
        _inSnackbar('تم اختيار العنوان لكن تعذر حفظه على الهاتف'),
        findsOneWidget,
      );
    });

    testWidgets('should show no snackbar when the place is saved', (
      tester,
    ) async {
      // Arrange
      await pumpPlace(tester);

      // Act
      await emitPlace(tester, const AreaPlace('area1'));

      // Assert
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('ShellPage addresses notices', () {
    const text = 'تم حذف العنوان';
    const otherText = 'تعذر حذف العنوان';
    final undo = find.descendant(
      of: find.byType(SnackBar),
      matching: find.text('تراجع'),
    );
    late StreamController<AddressesState> changes;
    late MockAddressesBloc addressesBloc;

    setUpAll(() => registerFallbackValue(const AddressesRetried()));

    setUp(() {
      changes = StreamController<AddressesState>();
      addTearDown(changes.close);
      addressesBloc = mockAddressesBloc(changes: changes.stream);
    });

    Future<GoRouter> pumpAddresses(WidgetTester tester) =>
        _pumpGated(tester, _authBloc(_signedIn), addressesBloc: addressesBloc);

    Future<void> emit(WidgetTester tester, AddressesNotice? notice) async {
      changes.add(
        AddressesState(uid: 'u1', status: ViewStatus.empty, notice: notice),
      );
      await tester.pumpAndSettle();
    }

    Future<void> pushPage(WidgetTester tester, GoRouter router) async {
      unawaited(router.push(AppRoutes.phone));
      await tester.pumpAndSettle();
      expect(find.byType(_StubPage), findsOneWidget);
    }

    testWidgets('should restore the address when «تراجع» is tapped over a '
        'pushed page', (tester) async {
      // Arrange
      final router = await pumpAddresses(tester);
      await pushPage(tester, router);
      await emit(tester, AddressDeletedNotice(1, _deletedHome));

      // Act
      await tester.tap(undo);
      await tester.pumpAndSettle();

      // Assert
      verify(() => addressesBloc.add(AddressRestoreRequested(_deletedHome)))
          .called(1);
    });

    testWidgets('should restore the address when «تراجع» is tapped after the '
        'pushed page is closed', (tester) async {
      // Arrange
      final router = await pumpAddresses(tester);
      await pushPage(tester, router);
      await emit(tester, AddressDeletedNotice(1, _deletedHome));
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(_StubPage), findsNothing);

      // Act
      await tester.tap(undo);
      await tester.pumpAndSettle();

      // Assert
      verify(() => addressesBloc.add(AddressRestoreRequested(_deletedHome)))
          .called(1);
    });

    testWidgets('should keep the deleted message 6 seconds when the page '
        'under it is closed', (tester) async {
      // Arrange
      final router = await pumpAddresses(tester);
      await pushPage(tester, router);
      await emit(tester, AddressDeletedNotice(1, _deletedHome));
      router.pop();
      await tester.pumpAndSettle();

      // Act: pumpAndSettle took part of the 6 seconds.
      await tester.pump(const Duration(seconds: 5));

      // Assert
      expect(_inSnackbar(text), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('should show only the new message when another one comes', (
      tester,
    ) async {
      // Arrange
      await pumpAddresses(tester);
      await emit(tester, AddressDeletedNotice(1, _deletedHome));

      // Act
      await emit(
        tester,
        const AddressDeleteFailedNotice(
          2,
          id: 'work',
          wasCurrent: false,
          isOffline: false,
        ),
      );

      // Assert
      expect(_inSnackbar(text), findsNothing);
      expect(_inSnackbar(otherText), findsOneWidget);
    });

    testWidgets('should keep the message when the next state has none', (
      tester,
    ) async {
      // Arrange
      await pumpAddresses(tester);
      await emit(tester, AddressDeletedNotice(1, _deletedHome));

      // Act
      await emit(tester, null);

      // Assert
      expect(_inSnackbar(text), findsOneWidget);
    });

    testWidgets('should not show the message again when a later state keeps '
        'the same notice', (tester) async {
      // Arrange
      await pumpAddresses(tester);
      final notice = AddressDeletedNotice(1, _deletedHome);
      await emit(tester, notice);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);

      // Act
      changes.add(AddressesState(uid: 'u1', notice: notice));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('ShellPage cart pricing', () {
    late StreamController<CartState> changes;
    late MockCartPageBloc pageBloc;

    setUpAll(() => registerFallbackValue(const CartPageRetried()));

    setUp(() {
      changes = StreamController<CartState>();
      addTearDown(changes.close);
      pageBloc = mockCartPageBloc();
    });

    Future<GoRouter> pumpWith(WidgetTester tester, CartState initial) =>
        _pumpGated(
          tester,
          _authBloc(_signedIn),
          cartBloc: mockCartBloc(initial: initial, changes: changes.stream),
          cartPageBloc: pageBloc,
        );

    final added = _cartWith([1, 2]);

    for (final location in [AppRoutes.home, AppRoutes.cart]) {
      testWidgets(
        'should send the new cart once when it changes on $location',
        (tester) async {
          // Arrange
          final router = await pumpWith(tester, _cartWith([1]));
          router.go(location);
          await tester.pumpAndSettle();

          // Act
          changes.add(added);
          await tester.pumpAndSettle();

          // Assert
          verify(
            () =>
                pageBloc.add(CartPageCartChanged(uid: 'u1', cart: added.cart)),
          ).called(1);
          verifyNever(() => pageBloc.add(any()));
        },
      );
    }

    testWidgets(
      'should send the new cart when it changes under a pushed page',
      (tester) async {
        // Arrange
        final router = await pumpWith(tester, _cartWith([1]));
        unawaited(router.push(AppRoutes.auth));
        await tester.pumpAndSettle();

        // Act
        changes.add(added);
        await tester.pumpAndSettle();

        // Assert
        verify(
          () => pageBloc.add(CartPageCartChanged(uid: 'u1', cart: added.cart)),
        ).called(1);
      },
    );

    testWidgets('should send only the account when the stored cart is loaded '
        'with it', (tester) async {
      // Arrange
      await pumpWith(tester, const CartState());

      // Act
      changes.add(added);
      await tester.pumpAndSettle();

      // Assert
      verify(() => pageBloc.add(const CartPageAccountChanged(uid: 'u1')))
          .called(1);
      verifyNever(() => pageBloc.add(any()));
    });

    testWidgets('should send no account when the session is gone', (
      tester,
    ) async {
      // Arrange
      await pumpWith(tester, _cartWith([1]));

      // Act
      changes.add(const CartState());
      await tester.pumpAndSettle();

      // Assert
      verify(() => pageBloc.add(const CartPageAccountChanged(uid: null)))
          .called(1);
      verifyNever(() => pageBloc.add(any()));
    });

    testWidgets('should send nothing when only a notice comes', (tester) async {
      // Arrange
      await pumpWith(tester, _cartWith([1]));

      // Act
      changes.add(_cartWith([1], notice: const CartSaveFailedNotice(1)));
      await tester.pumpAndSettle();

      // Assert
      verifyNever(() => pageBloc.add(any()));
    });
  });

  group('ShellPage session lost', () {
    testWidgets('should show the snackbar, no sheet and send seen when the '
        'session is lost at first build', (tester) async {
      final bloc = _authBloc(_lost);

      await _pumpGated(tester, bloc);

      expect(_snackbarTitle, findsOneWidget);
      expect(_sheetBody, findsNothing);
      verify(() => bloc.add(const AuthSessionLostSeen())).called(1);
    });

    testWidgets('should open Auth when the snackbar action is tapped', (
      tester,
    ) async {
      await _pumpGated(tester, _authBloc(_lost));

      await tester.tap(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.text('تسجيل الدخول'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppRoutes.auth), findsOneWidget);
    });

    testWidgets('should show the sheet once, no snackbar and send seen when '
        'the session is lost later', (tester) async {
      final changes = StreamController<AuthState>();
      addTearDown(changes.close);
      final bloc = _authBloc(_signedIn, changes.stream);
      await _pumpGated(tester, bloc);

      changes.add(_lost);
      await tester.pumpAndSettle();

      expect(_sheetBody, findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      verify(() => bloc.add(const AuthSessionLostSeen())).called(1);
    });

    testWidgets('should show nothing and not send seen when a guest was not '
        'lost', (tester) async {
      final bloc = _authBloc(const AuthGuest());

      await _pumpGated(tester, bloc);

      expect(find.byType(SnackBar), findsNothing);
      expect(_sheetBody, findsNothing);
      verifyNever(() => bloc.add(const AuthSessionLostSeen()));
    });
  });
}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _signedIn = AuthSignedIn(AppUser(uid: 'u1', hasProfile: true));
const _lost = AuthGuest(sessionLost: true);

final _snackbarTitle = find.descendant(
  of: find.byType(SnackBar),
  matching: find.text('يلزم تسجيل الدخول مرة أخرى'),
);
final _sheetBody = find.text('السلة كما هي وبعد الدخول تكمل من نفس المكان');

/// A mock [AuthBloc] that starts in [initial], then emits [changes].
_MockAuthBloc _authBloc(
  AuthState initial, [
  Stream<AuthState> changes = const Stream.empty(),
]) {
  final bloc = _MockAuthBloc();
  whenListen(bloc, changes, initialState: initial);
  return bloc;
}

final _deletedHome = DeletedAddress(
  uid: 'u1',
  address: Address(
    id: 'home',
    label: const HomeLabel(),
    areaId: 'area1',
    description: 'بجوار مسجد النور',
    location: null,
    createdAt: DateTime.utc(2026, 12),
  ),
  wasCurrent: false,
);

const _trueKey = Key('pop-true');
const _falseKey = Key('pop-false');
const _child = 'child';

/// Stub for `/auth`, `/phone` and `/order-placed/:id`: shows its location,
/// pops `true` / `false`.
class _StubPage extends StatelessWidget {
  const _StubPage(this.location);

  final String location;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Text(location),
          TextButton(
            key: _trueKey,
            onPressed: () => Navigator.of(context).pop(true),
            child: const SizedBox.square(dimension: 48),
          ),
          TextButton(
            key: _falseKey,
            onPressed: () => Navigator.of(context).pop(false),
            child: const SizedBox.square(dimension: 48),
          ),
        ],
      ),
    );
  }
}

StatefulShellBranch _branch(String path) => StatefulShellBranch(
  routes: [
    GoRoute(
      path: path,
      builder: (_, _) => Text('page $path'),
      routes: [GoRoute(path: _child, builder: (_, _) => const Text(_child))],
    ),
  ],
);

/// Pumps [ShellPage] in a router with stub `/auth`, `/phone`,
/// `/order-placed/:id` and `/transfer/:id` pages, [authBloc], [cartBloc],
/// [cartPageBloc], [placeBloc], [addressesBloc], [sendBloc] and
/// [transferBloc] (empty or idle when null); starts on home.
Future<GoRouter> _pumpGated(
  WidgetTester tester,
  AuthBloc authBloc, {
  CartBloc? cartBloc,
  CartPageBloc? cartPageBloc,
  DeliveryPlaceBloc? placeBloc,
  AddressesBloc? addressesBloc,
  OrderSendBloc? sendBloc,
  WaitingTransferBloc? transferBloc,
}) async {
  final router = GoRouter(
    routes: [
      for (final path in [AppRoutes.auth, AppRoutes.phone])
        GoRoute(
          path: path,
          builder: (_, state) => _StubPage(state.uri.toString()),
        ),
      // Shows its extra too: the order number.
      GoRoute(
        path: AppRoutes.orderPlaced,
        name: AppRoutes.orderPlacedName,
        builder: (_, state) => _StubPage('${state.uri} ${state.extra}'),
      ),
      GoRoute(
        path: AppRoutes.transfer,
        name: AppRoutes.transferName,
        builder: (_, state) => _StubPage(state.uri.toString()),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => ShellPage(shell: shell),
        branches: [
          for (final path in [
            AppRoutes.home,
            AppRoutes.menu,
            AppRoutes.cart,
            AppRoutes.orders,
            AppRoutes.account,
          ])
            _branch(path),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: authBloc),
        BlocProvider<CartBloc>.value(value: cartBloc ?? mockCartBloc()),
        BlocProvider<CartPageBloc>.value(
          value: cartPageBloc ?? mockCartPageBloc(),
        ),
        BlocProvider<DeliveryPlaceBloc>.value(
          value: placeBloc ?? mockDeliveryPlaceBloc(),
        ),
        BlocProvider<AddressesBloc>.value(
          value: addressesBloc ?? mockAddressesBloc(),
        ),
        BlocProvider<OrderSendBloc>.value(
          value: sendBloc ?? mockOrderSendBloc(),
        ),
        BlocProvider<WaitingTransferBloc>.value(
          value: transferBloc ?? mockWaitingTransferBloc(),
        ),
      ],
      child: MaterialApp.router(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: HikaTheme.light(),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

Future<void> _tapTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(HikaBottomNav), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

String _path(GoRouter router) => router.routeInformationProvider.value.uri.path;

int _cartCount(WidgetTester tester) =>
    tester.widget<HikaBottomNav>(find.byType(HikaBottomNav)).cartCount;

/// Delivers a cart change, builds it, then stops at the badge pulse peak.
Future<void> _pumpToPulsePeak(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump(HikaMotion.moment ~/ 2);
}

/// The scale the pulse puts on the cart count.
double _badgeScale(WidgetTester tester) => tester
    .widget<Transform>(
      find
          .ancestor(
            of: find.byType(HikaCountBadge),
            matching: find.byType(Transform),
          )
          .first,
    )
    .transform
    .getMaxScaleOnAxis();

/// A signed-in cart state with one item line per quantity in [qtys].
CartState _cartWith(List<int> qtys, {CartNotice? notice}) => CartState(
  uid: 'u1',
  cart: Cart(
    lines: [
      for (final (i, qty) in qtys.indexed)
        ItemLine(itemId: 'item$i', name: 'بيتزا', qty: qty, unitPrice: 100),
    ],
  ),
  notice: notice,
);

/// Pumps the shell signed in with an empty cart; returns the cart changes.
Future<StreamController<CartState>> _pumpCartChanges(
  WidgetTester tester,
) async {
  final changes = StreamController<CartState>();
  addTearDown(changes.close);
  await _pumpGated(
    tester,
    _authBloc(_signedIn),
    cartBloc: mockCartBloc(changes: changes.stream),
  );
  return changes;
}

Finder _inSnackbar(String text) =>
    find.descendant(of: find.byType(SnackBar), matching: find.text(text));
