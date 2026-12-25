import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_spacing.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_logo.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/fly_to_cart.dart';
import 'package:hika_app/features/home/domain/entities/home_banner.dart';
import 'package:hika_app/features/home/domain/entities/home_content.dart';
import 'package:hika_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:hika_app/features/home/presentation/pages/home_page.dart';
import 'package:hika_app/features/home/presentation/widgets/home_alert.dart';
import 'package:hika_app/features/home/presentation/widgets/home_banners.dart';
import 'package:hika_app/features/home/presentation/widgets/home_points_card.dart';
import 'package:hika_app/features/home/presentation/widgets/home_rows.dart';
import 'package:hika_app/features/home/presentation/widgets/home_skeleton.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/entities/menu_tile.dart';
import 'package:hika_app/features/menu/presentation/widgets/category_tiles.dart';
import 'package:hika_app/features/offers/domain/entities/offers.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/presentation/bloc/waiting_transfer_bloc.dart';
import 'package:hika_app/features/orders/presentation/widgets/hold_timer.dart';
import 'package:hika_app/features/orders/presentation/widgets/waiting_transfer_card.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_app_config_bloc.dart';
import '../../../../helpers/mock_cart_bloc.dart';
import '../../../../helpers/mock_home_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockWaitingTransferBloc
    extends MockBloc<WaitingTransferEvent, WaitingTransferState>
    implements WaitingTransferBloc {}

final _now = DateTime(2026, 12, 17, 20);

/// One price and no flavors, so «إضافة» adds it at once.
final _crepe = MenuItem(
  id: 'crepe',
  categoryId: 'crepe',
  name: 'كريب فراخ',
  price: 100,
  discount: ItemDiscount(percent: 10, endsAt: DateTime(2026, 12, 19)),
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

const _mix = MenuItem(
  id: 'mix',
  categoryId: 'pizza',
  name: 'بيتزا ميكس لحوم',
  price: 170,
  isBestSeller: true,
  isNew: false,
  soldOut: false,
);

const _feteer = MenuItem(
  id: 'feteer',
  categoryId: 'feteer',
  name: 'فطير حلو فور سيزون',
  price: 180,
  isBestSeller: false,
  isNew: true,
  soldOut: false,
);

const _single = Meal(
  id: 'single',
  name: 'وجبة الفرد',
  price: 160,
  soldOut: false,
  slots: [],
);

ShownBanner _banner(BannerTarget target) =>
    ShownBanner(id: 'b', title: 'كومبو السهرة', target: target);

const _tiles = [
  MealsTile(soldOut: false),
  CategoryTile(categoryId: 'pizza', name: 'بيتزا', soldOut: false),
  CategoryTile(categoryId: 'crepe', name: 'كريب', soldOut: true),
  AllMenuTile(),
];

HomeState _state({
  List<ShownBanner>? banners,
  List<MenuTile> tiles = _tiles,
  List<MenuItem> bestSellers = const [_mix],
  List<Meal> meals = const [_single],
  List<MenuItem> newItems = const [_feteer],
  List<Offer>? offers,
}) => HomeState(
  status: ViewStatus.success,
  content: HomeContent(
    banners: banners ?? [_banner(const MealBannerTarget('night'))],
    tiles: tiles,
    bestSellers: bestSellers,
    meals: meals,
    newItems: newItems,
    offers:
        offers ??
        [
          ItemOffer(
            item: _crepe,
            lastDay: DateTime.utc(2026, 12, 19),
            daysLeft: 2,
          ),
        ],
  ),
  builtAt: _now,
);

/// Closed by hand, so the alert does not depend on the clock.
const _closed = AppConfigLoaded(
  AppConfig(
    minSupportedVersion: '1.0.0',
    latestVersion: '1.0.0',
    isUnderMaintenance: false,
    closedNow: true,
  ),
);
const _closedAlert = 'يمكن الطلب لوقت لاحق';
const _transferOrderId = 'order-1';
const _holdUpload = 'رفع الإيصال';
const _retry = 'إعادة المحاولة';

/// An order that waits for its transfer, its hold ending [left] from now.
WaitingTransferState _waitingTransfer({
  Duration left = const Duration(minutes: 30),
}) => WaitingTransferState(
  uid: 'u1',
  orderId: _transferOrderId,
  order: Order(
    id: _transferOrderId,
    number: 1024,
    status: OrderStatus.awaitingReceipt,
    createdAt: _now,
    place: const PickedUp(),
    time: null,
    lines: [ItemLine(itemId: 'i1', name: 'صنف', qty: 1, unitPrice: 403)],
    promoCode: null,
    total: 403,
    deliveryFee: null,
    points: null,
    payment: TransferPayment(
      method: PaymentMethod.vodafoneCash,
      account: const VodafoneCashAccount(number: '01012345678', name: 'هيكا'),
      holdUntil: DateTime.now().add(left),
      reviewMinutes: 10,
      isHoldExtended: false,
      uploadFile: null,
      isReceiptSent: false,
    ),
    cancelledBy: null,
  ),
  load: TransferLoad.ready,
);

_MockWaitingTransferBloc _transferBloc(WaitingTransferState state) {
  final bloc = _MockWaitingTransferBloc();
  whenListen(
    bloc,
    const Stream<WaitingTransferState>.empty(),
    initialState: state,
  );
  return bloc;
}

void main() {
  setUpAll(() {
    registerFallbackValue(const CartUserChanged(null));
    registerFallbackValue(const LoadAppConfig());
  });

  /// The page over a cart tab; every other route shows its own address. The
  /// screen is high enough for the whole page, unless [height] is given.
  Future<void> pump(
    WidgetTester tester, {
    required HomeState state,
    MockHomeBloc? bloc,
    MockAppConfigBloc? configBloc,
    MockCartBloc? cartBloc,
    AuthState auth = const AuthSignedIn(AppUser(uid: 'u1', hasProfile: true)),
    Stream<AuthState> authChanges = const Stream.empty(),
    double height = 2400,
    double width = 375,
    double textScale = 1,
    WaitingTransferBloc? transferBloc,
    ValueChanged<String>? onOpenTransfer,
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final homeBloc = bloc ?? mockHomeBloc(initial: state);
    final authBloc = _MockAuthBloc();
    whenListen(authBloc, authChanges, initialState: auth);
    Widget address(BuildContext _, GoRouterState state) =>
        Scaffold(body: Text('at ${state.uri}'));
    final router = GoRouter(
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => Column(
            children: [
              Expanded(
                child: BlocProvider<HomeBloc>.value(
                  value: homeBloc,
                  child: HomePage(onOpenTransfer: onOpenTransfer),
                ),
              ),
              SizedBox(key: cartTabKey, width: 64, height: 32),
            ],
          ),
        ),
        for (final (path, name) in [
          (AppRoutes.item, AppRoutes.itemName),
          (AppRoutes.meal, AppRoutes.mealName),
          (AppRoutes.menu, AppRoutes.menuName),
          (AppRoutes.offers, AppRoutes.offersName),
        ])
          GoRoute(path: path, name: name, builder: address),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<CartBloc>.value(value: cartBloc ?? mockCartBloc()),
          BlocProvider<AppConfigBloc>.value(
            value: configBloc ?? mockAppConfigBloc(initial: _closed),
          ),
          if (transferBloc != null)
            BlocProvider<WaitingTransferBloc>.value(value: transferBloc),
        ],
        child: MaterialApp.router(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  double topOf(WidgetTester tester, Finder finder) =>
      tester.getTopLeft(finder).dy;

  group('HomePage content', () {
    testWidgets('should show the blocks in the design order', (tester) async {
      // Arrange + Act
      await pump(tester, state: _state());

      // Assert
      final tops = [
        for (final finder in [
          find.text('البحث في القائمة'),
          find.text(_closedAlert),
          find.byType(HomeBanners),
          find.byType(HomePointsCard),
          find.byType(CategoryTiles),
          find.byType(HomeBestSellers),
          find.byType(HomeMeals),
          find.byType(HomeNewItems),
          find.byType(HomeOffers),
        ])
          topOf(tester, finder),
      ];
      expect(tops, [...tops]..sort());
      expect(tops.toSet(), hasLength(9));
    });

    testWidgets('should leave an empty block out with its title and no gap', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        state: _state(
          bestSellers: const [],
          meals: const [],
          newItems: const [],
        ),
      );

      // Assert
      expect(find.text('الأكثر طلبا'), findsNothing);
      expect(find.byType(HomeMeals), findsNothing);
      expect(find.byType(HomeNewItems), findsNothing);
      expect(
        topOf(tester, find.byType(HomeOffers)),
        tester.getBottomLeft(find.byType(CategoryTiles)).dy,
      );
    });

    testWidgets('should move the points card up to the alert when there are '
        'no banners', (tester) async {
      // Arrange + Act
      await pump(tester, state: _state(banners: const []));

      // Assert
      expect(find.byType(HomeBanners), findsNothing);
      expect(
        topOf(tester, find.byType(HomePointsCard)),
        tester.getBottomLeft(find.byType(HomeAlert)).dy,
      );
    });

    testWidgets('should leave the offers out when there are none', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, state: _state(offers: const []));

      // Assert
      expect(find.text('العروض'), findsNothing);
      expect(find.text('عرض الكل'), findsNothing);
    });

    for (final (name, auth) in <(String, AuthState)>[
      ('not known yet', const AuthUnknown()),
      ('a guest', const AuthGuest()),
      (
        'signed in with no phone yet',
        const AuthNeedsPhone(AppUser(uid: 'u1', hasProfile: false)),
      ),
    ]) {
      testWidgets('should show the guest points card when the customer is '
          '$name', (tester) async {
        // Arrange + Act
        await pump(tester, state: _state(), auth: auth);

        // Assert
        expect(find.text('إنشاء حساب'), findsOneWidget);
        expect(find.text('نقاطك'), findsNothing);
      });
    }

    testWidgets('should show the first time points card when the customer is '
        'signed in', (tester) async {
      // Arrange + Act
      await pump(tester, state: _state());

      // Assert
      expect(find.text('نقاطك'), findsOneWidget);
      expect(find.text('إنشاء حساب'), findsNothing);
    });

    testWidgets('should change the points card when the customer signs in', (
      tester,
    ) async {
      // Arrange
      await pump(
        tester,
        state: _state(),
        auth: const AuthGuest(),
        authChanges: Stream.value(
          const AuthSignedIn(AppUser(uid: 'u1', hasProfile: true)),
        ),
      );

      // Act
      await tester.pump();

      // Assert
      expect(find.text('نقاطك'), findsOneWidget);
    });

    testWidgets('should keep the search pill at the top when scrolled', (
      tester,
    ) async {
      // Arrange
      await pump(tester, state: _state(), height: 700);

      // Act
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await tester.pump();

      // Assert
      expect(find.text('أهلا بك'), findsNothing);
      expect(topOf(tester, find.text('البحث في القائمة')), lessThan(60));
    });

    testWidgets('should fit with no overflow when the text is 130 %', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, state: _state(), height: 3200, textScale: 1.3);

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.byType(HomeOffers), findsOneWidget);
    });
  });

  group('HomePage navigation', () {
    const menuAtPizza = 'at /menu?category=pizza';

    for (final (target, address) in <(BannerTarget, String)>[
      (const ItemBannerTarget('tuna'), 'at /item/tuna'),
      (const MealBannerTarget('night'), 'at /meal/night'),
      (const CategoryBannerTarget('pizza'), menuAtPizza),
      (const OffersBannerTarget(), 'at /offers'),
    ]) {
      testWidgets('should go $address when a ${target.runtimeType} banner is '
          'tapped', (tester) async {
        // Arrange
        await pump(tester, state: _state(banners: [_banner(target)]));

        // Act
        await tester.tap(find.byType(HomeBanners));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text(address), findsOneWidget);
      });
    }

    for (final (tile, address) in [
      ('الوجبات', 'at /menu?category=__top__'),
      ('بيتزا', menuAtPizza),
      ('كريب', 'at /menu?category=crepe'),
      ('كل القائمة', 'at /menu'),
    ]) {
      testWidgets('should go $address when the «$tile» tile is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, state: _state());

        // Act
        await tester.tap(
          find
              .descendant(
                of: find.byType(CategoryTiles),
                matching: find.text(tile),
              )
              .last,
        );
        await tester.pumpAndSettle();

        // Assert
        expect(find.text(address), findsOneWidget);
      });
    }

    for (final (name, target, address) in [
      ('best seller', find.text('بيتزا ميكس لحوم'), 'at /item/mix'),
      ('meal', find.text('وجبة الفرد'), 'at /meal/single'),
      ('offer ticket', find.text('كريب فراخ'), 'at /item/crepe'),
      ('«عرض الكل»', find.text('عرض الكل'), 'at /offers'),
    ]) {
      testWidgets('should go $address when the $name is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, state: _state());

        // Act
        // A photo placeholder shows the name too, before the name under it.
        await tester.tap(target.last);
        await tester.pumpAndSettle();

        // Assert
        expect(find.text(address), findsOneWidget);
      });
    }

    testWidgets('should fly the item to the cart tab when «إضافة» on a ticket '
        'is tapped', (tester) async {
      // Arrange
      final cart = mockCartBloc();
      await pump(tester, state: _state(), cartBloc: cart);
      // The flier fades, over the faded photo of the sold out tile.
      int faded() => tester.widgetList(find.byType(Opacity)).length;
      final before = faded();

      // Act
      await tester.tap(find.text('إضافة'));
      await tester.pump();
      await tester.pump();

      // Assert
      expect(faded(), before + 1);
      verify(() => cart.add(any(that: isA<CartLineAdded>()))).called(1);
      await tester.pumpAndSettle();
    });
  });

  group('HomePage states', () {
    final pill = find.text('البحث في القائمة');
    final skeleton = find.byType(HomeSkeleton);

    for (final status in [ViewStatus.initial, ViewStatus.loading]) {
      testWidgets('should show the skeleton under the header when the status '
          'is ${status.name}', (tester) async {
        // Arrange + Act
        await pump(tester, state: HomeState(status: status));

        // Assert
        expect(topOf(tester, skeleton), greaterThan(topOf(tester, pill)));
        expect(find.byType(HomeAlert), findsNothing);
      });
    }

    testWidgets('should not move the skeleton when it is dragged', (
      tester,
    ) async {
      // Arrange
      await pump(
        tester,
        state: const HomeState(status: ViewStatus.loading),
        height: 500,
      );
      final before = topOf(tester, skeleton);

      // Act
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pump();

      // Assert
      expect(topOf(tester, skeleton), before);
    });

    for (final (status, title, message) in [
      (
        ViewStatus.offlineEmpty,
        'لا يوجد اتصال بالإنترنت',
        'ستظهر القائمة عند عودة الاتصال',
      ),
      (ViewStatus.error, 'تعذر تحميل القائمة', 'نعمل على حل المشكلة'),
      (ViewStatus.empty, 'لا توجد أصناف الآن', 'ستظهر الأصناف هنا عند إضافتها'),
    ]) {
      testWidgets('should say «$title» under the header with no alert when '
          'the status is ${status.name}', (tester) async {
        // Arrange + Act
        await pump(tester, state: HomeState(status: status), height: 700);

        // Assert
        expect(
          topOf(tester, find.text(title)),
          greaterThan(topOf(tester, pill)),
        );
        expect(find.text(message), findsOneWidget);
        expect(find.byType(HomeAlert), findsNothing);
      });
    }

    for (final status in [ViewStatus.offlineEmpty, ViewStatus.error]) {
      testWidgets('should ask again when retry is tapped and the status is '
          '${status.name}', (tester) async {
        // Arrange
        final bloc = mockHomeBloc(initial: HomeState(status: status));
        await pump(tester, state: bloc.state, bloc: bloc, height: 700);

        // Act
        await tester.tap(find.text(_retry));

        // Assert
        verify(() => bloc.add(const HomeRetried())).called(1);
      });
    }

    testWidgets('should have no retry button when the menu is empty', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, state: const HomeState(status: ViewStatus.empty));

      // Assert
      expect(find.text(_retry), findsNothing);
    });

    testWidgets('should keep the page still when the error fits the screen', (
      tester,
    ) async {
      // Arrange
      await pump(
        tester,
        state: const HomeState(status: ViewStatus.error),
        height: 700,
      );
      final before = topOf(tester, find.text(_retry));

      // Act
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -100));
      await tester.pumpAndSettle();

      // Assert
      expect(topOf(tester, find.text(_retry)), before);
    });

    testWidgets('should scroll to the retry button when the screen is short '
        'and the text is 130 %', (tester) async {
      // Arrange
      final bloc = mockHomeBloc(
        initial: const HomeState(status: ViewStatus.error),
      );
      await pump(
        tester,
        state: bloc.state,
        bloc: bloc,
        height: 480,
        textScale: 1.3,
      );

      // Act
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_retry));

      // Assert
      expect(tester.takeException(), isNull);
      verify(() => bloc.add(const HomeRetried())).called(1);
    });

    testWidgets('should show the blocks when the data comes after the '
        'skeleton', (tester) async {
      // Arrange
      final changes = StreamController<HomeState>();
      addTearDown(changes.close);
      await pump(
        tester,
        state: const HomeState(),
        bloc: mockHomeBloc(changes: changes.stream),
      );

      // Act
      changes.add(_state());
      await tester.pump();
      await tester.pump();

      // Assert
      expect(skeleton, findsNothing);
      expect(find.byType(CategoryTiles), findsOneWidget);
    });
  });

  group('HomePage refresh', () {
    final circle = find.byType(RefreshProgressIndicator);

    /// Pulls the page down and waits until the circle has stopped.
    Future<void> pull(WidgetTester tester) async {
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 300),
        1000,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    /// The config bloc, and the `done` of each refresh it was asked for.
    (MockAppConfigBloc, List<Completer<void>>) config() {
      final bloc = mockAppConfigBloc(initial: _closed);
      final asked = <Completer<void>>[];
      when(() => bloc.add(any())).thenAnswer((call) {
        final event = call.positionalArguments.single as AppConfigRefreshed;
        asked.add(event.done!);
      });
      return (bloc, asked);
    }

    for (final status in [
      ViewStatus.success,
      ViewStatus.empty,
      ViewStatus.offlineEmpty,
      ViewStatus.error,
    ]) {
      testWidgets('should work the page out again and read the config when '
          'pulled and the status is ${status.name}', (tester) async {
        // Arrange
        final bloc = mockHomeBloc(
          initial: status.hasContent ? _state() : HomeState(status: status),
        );
        final (configBloc, asked) = config();
        await pump(
          tester,
          state: bloc.state,
          bloc: bloc,
          configBloc: configBloc,
          height: 700,
        );

        // Act
        await pull(tester);

        // Assert
        verify(() => bloc.add(const HomeRefreshed())).called(1);
        expect(asked, hasLength(1));
        asked.single.complete();
        await tester.pumpAndSettle();
      });
    }

    testWidgets('should hide the circle when the config was read', (
      tester,
    ) async {
      // Arrange
      final (configBloc, asked) = config();
      await pump(tester, state: _state(), configBloc: configBloc, height: 700);
      await pull(tester);
      expect(circle, findsOneWidget);

      // Act
      asked.single.complete();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      // Assert
      expect(circle, findsNothing);
    });

    testWidgets('should hide the circle after 5 seconds when the config read '
        'takes longer', (tester) async {
      // Arrange
      final (configBloc, _) = config();
      await pump(tester, state: _state(), configBloc: configBloc, height: 700);
      await pull(tester);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 500));
      expect(circle, findsOneWidget);

      // Act: the limit passes, then the circle shrinks.
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Assert
      expect(circle, findsNothing);
    });

    testWidgets('should stop the circle under the status bar', (tester) async {
      // Arrange
      tester.view.padding = const FakeViewPadding(top: 47);
      final (configBloc, asked) = config();
      await pump(tester, state: _state(), configBloc: configBloc, height: 700);

      // Act
      await pull(tester);

      // Assert
      expect(topOf(tester, circle), greaterThanOrEqualTo(47));
      asked.single.complete();
      await tester.pumpAndSettle();
    });

    // iOS pages bounce by default: the greeting would move down with the
    // finger and leave a gap under the pinned strip.
    testWidgets(
      'should keep the header whole while the page is pulled on iOS',
      (tester) async {
        // Arrange
        final (configBloc, _) = config();
        await pump(
          tester,
          state: _state(),
          configBloc: configBloc,
          height: 700,
        );
        final greeting = find.byType(HikaLogoBadge);
        final before = topOf(tester, greeting);

        // Act
        final finger = await tester.startGesture(const Offset(180, 400));
        await finger.moveBy(const Offset(0, 40));
        await finger.moveBy(const Offset(0, 40));
        await tester.pump();

        // Assert
        expect(topOf(tester, greeting), before);
        await finger.up();
        await tester.pumpAndSettle();
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets('should refresh when pulled on iOS', (tester) async {
      // Arrange
      final bloc = mockHomeBloc(initial: _state());
      final (configBloc, asked) = config();
      await pump(
        tester,
        state: bloc.state,
        bloc: bloc,
        configBloc: configBloc,
        height: 700,
      );

      // Act
      await pull(tester);

      // Assert
      verify(() => bloc.add(const HomeRefreshed())).called(1);
      asked.single.complete();
      await tester.pumpAndSettle();
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('should not refresh when the skeleton is pulled', (
      tester,
    ) async {
      // Arrange
      final bloc = mockHomeBloc();
      await pump(tester, state: bloc.state, bloc: bloc, height: 700);

      // Act
      await pull(tester);

      // Assert
      verifyNever(() => bloc.add(const HomeRefreshed()));
    });

    const leave = [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ];
    const comeBack = [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ];

    void send(WidgetTester tester, List<AppLifecycleState> states) =>
        states.forEach(tester.binding.handleAppLifecycleStateChanged);

    testWidgets('should work the page out again when the user returns to the '
        'app', (tester) async {
      // Arrange
      final bloc = mockHomeBloc(initial: _state());
      await pump(tester, state: bloc.state, bloc: bloc);
      send(tester, leave);
      verifyNever(() => bloc.add(const HomeRefreshed()));

      // Act
      send(tester, comeBack);

      // Assert
      verify(() => bloc.add(const HomeRefreshed())).called(1);
    });

    testWidgets('should stop following the app when the page is gone', (
      tester,
    ) async {
      // Arrange
      final bloc = mockHomeBloc(initial: _state());
      await pump(tester, state: bloc.state, bloc: bloc);
      await tester.pumpWidget(const SizedBox());

      // Act
      send(tester, leave);
      send(tester, comeBack);

      // Assert
      expect(tester.takeException(), isNull);
      verifyNever(() => bloc.add(const HomeRefreshed()));
    });
  });

  group('HomePage waiting transfer', () {
    void ignore(String _) {}

    testWidgets('should show the card between the alert and the banners '
        'when an order waits for its transfer', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        state: _state(),
        transferBloc: _transferBloc(_waitingTransfer()),
        onOpenTransfer: ignore,
      );

      // Assert
      expect(find.text(_holdUpload), findsOneWidget);
      final alert = tester.getBottomLeft(find.text(_closedAlert)).dy;
      final card = topOf(tester, find.text(_holdUpload));
      expect(card, greaterThan(alert));
      expect(card, lessThan(topOf(tester, find.byType(HomeBanners))));
    });

    for (final status in [ViewStatus.refreshing, ViewStatus.offlineCached]) {
      testWidgets('should show the card once between the alert and the '
          'banners when the status is ${status.name}', (tester) async {
        // Arrange
        final content = _state();
        final state = HomeState(
          status: status,
          content: content.content,
          builtAt: content.builtAt,
        );

        // Act
        await pump(
          tester,
          state: state,
          transferBloc: _transferBloc(_waitingTransfer()),
          onOpenTransfer: ignore,
        );

        // Assert
        expect(find.text(_holdUpload), findsOneWidget);
        final alert = tester.getBottomLeft(find.text(_closedAlert)).dy;
        final card = topOf(tester, find.text(_holdUpload));
        expect(card, greaterThan(alert));
        expect(card, lessThan(topOf(tester, find.byType(HomeBanners))));
      });
    }

    for (final (status, title) in [
      (ViewStatus.offlineEmpty, 'لا يوجد اتصال بالإنترنت'),
      (ViewStatus.error, 'تعذر تحميل القائمة'),
      (ViewStatus.empty, 'لا توجد أصناف الآن'),
    ]) {
      testWidgets('should show the card between the header and «$title» when '
          'the status is ${status.name}', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          state: HomeState(status: status),
          height: 900,
          transferBloc: _transferBloc(_waitingTransfer()),
          onOpenTransfer: ignore,
        );

        // Assert
        expect(tester.takeException(), isNull);
        final card = topOf(tester, find.text(_holdUpload));
        expect(card, greaterThan(topOf(tester, find.text('البحث في القائمة'))));
        expect(
          topOf(tester, find.text(title)),
          greaterThan(tester.getBottomLeft(find.text(_holdUpload)).dy),
        );
      });
    }

    testWidgets('should show the card over the skeleton when the page loads', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        state: const HomeState(status: ViewStatus.loading),
        transferBloc: _transferBloc(_waitingTransfer()),
        onOpenTransfer: ignore,
      );

      // Assert
      expect(
        topOf(tester, find.byType(HomeSkeleton)),
        greaterThan(tester.getBottomLeft(find.text(_holdUpload)).dy),
      );
    });

    testWidgets('should leave the card out with no gap when no order waits', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        state: _state(),
        transferBloc: _transferBloc(const WaitingTransferState(uid: 'u1')),
        onOpenTransfer: ignore,
      );

      // Assert
      // Zero high, so it is not on the screen for a finder.
      final card = find.byType(WaitingTransferCard, skipOffstage: false);
      expect(card, findsOneWidget);
      expect(find.text(_holdUpload, skipOffstage: false), findsNothing);
      expect(tester.getSize(card).height, 0);
      expect(
        topOf(tester, find.byType(HomeBanners)),
        tester.getBottomLeft(find.byType(InlineAlert)).dy + HikaSpacing.lg,
      );
    });

    testWidgets('should have no card when the page has no way to the '
        'transfer page', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        state: _state(),
        transferBloc: _transferBloc(_waitingTransfer()),
      );

      // Assert
      expect(find.byType(WaitingTransferCard), findsNothing);
    });

    testWidgets('should open the transfer page of the order once when the '
        'button is tapped', (tester) async {
      // Arrange
      final opened = <String>[];
      await pump(
        tester,
        state: _state(),
        transferBloc: _transferBloc(_waitingTransfer()),
        onOpenTransfer: opened.add,
      );

      // Act
      await tester.tap(find.text(_holdUpload));
      await tester.pump();

      // Assert
      expect(opened, [_transferOrderId]);
    });

    testWidgets('should not build the rest of the page again when the '
        'countdown ticks', (tester) async {
      // Arrange
      await pump(
        tester,
        state: _state(),
        transferBloc: _transferBloc(
          _waitingTransfer(left: const Duration(minutes: 5)),
        ),
        onOpenTransfer: ignore,
      );
      final banners = tester.widget(find.byType(HomeBanners));
      final points = tester.widget(find.byType(HomePointsCard));

      // Act
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      // Assert
      expect(find.byType(HoldCountdown), findsOneWidget);
      expect(
        identical(tester.widget(find.byType(HomeBanners)), banners),
        isTrue,
      );
      expect(
        identical(tester.widget(find.byType(HomePointsCard)), points),
        isTrue,
      );
    });

    testWidgets('should fit with no overflow when the text is 130 % on a 360 '
        'wide screen with the card', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        state: _state(),
        height: 3200,
        width: 360,
        textScale: 1.3,
        transferBloc: _transferBloc(
          _waitingTransfer(left: const Duration(minutes: 5)),
        ),
        onOpenTransfer: ignore,
      );

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.byType(HoldCountdown), findsOneWidget);
    });
  });
}
