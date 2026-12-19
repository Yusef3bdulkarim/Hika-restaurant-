import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/config/flavor.dart';
import 'package:hika_app/core/dev/design_gallery/design_gallery_page.dart';
import 'package:hika_app/core/di/injection.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/launcher/url_launcher_service.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/router/app_router.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/router/not_found_page.dart';
import 'package:hika_app/core/router/placeholder_tab_page.dart';
import 'package:hika_app/core/router/shell_page.dart';
import 'package:hika_app/core/theme/hika_motion.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/category_circle.dart';
import 'package:hika_app/core/widgets/hika_bottom_nav.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
import 'package:hika_app/features/app_config/presentation/bloc/welcome_bloc.dart';
import 'package:hika_app/features/app_config/presentation/pages/force_update_page.dart';
import 'package:hika_app/features/app_config/presentation/pages/maintenance_page.dart';
import 'package:hika_app/features/app_config/presentation/pages/splash_page.dart';
import 'package:hika_app/features/app_config/presentation/pages/welcome_page.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/auth/presentation/bloc/phone_bloc.dart';
import 'package:hika_app/features/auth/presentation/bloc/sign_in_bloc.dart';
import 'package:hika_app/features/auth/presentation/pages/auth_page.dart';
import 'package:hika_app/features/auth/presentation/pages/phone_page.dart';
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
import 'package:hika_app/features/cart/presentation/widgets/cart_bill_card.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_bill_skeleton.dart';
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:hika_app/features/home/domain/entities/home_content.dart';
import 'package:hika_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:hika_app/features/home/presentation/pages/home_page.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/utils/menu_sections.dart';
import 'package:hika_app/features/menu/presentation/bloc/item_details_bloc.dart';
import 'package:hika_app/features/menu/presentation/bloc/meal_details_bloc.dart';
import 'package:hika_app/features/menu/presentation/bloc/menu_bloc.dart';
import 'package:hika_app/features/menu/presentation/bloc/search_bloc.dart';
import 'package:hika_app/features/menu/presentation/pages/item_details_page.dart';
import 'package:hika_app/features/menu/presentation/pages/meal_details_page.dart';
import 'package:hika_app/features/menu/presentation/pages/menu_page.dart';
import 'package:hika_app/features/menu/presentation/pages/search_page.dart';
import 'package:hika_app/features/offers/presentation/bloc/offers_bloc.dart';
import 'package:hika_app/features/offers/presentation/pages/offers_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_cart_bloc.dart';
import '../../helpers/mock_cart_page_bloc.dart';
import '../../helpers/mock_home_bloc.dart';
import '../../helpers/mock_item_details_bloc.dart';
import '../../helpers/mock_meal_details_bloc.dart';
import '../../helpers/mock_menu_bloc.dart';
import '../../helpers/mock_offers_bloc.dart';
import '../../helpers/mock_search_bloc.dart';

class _MockConnectivityBloc extends Mock implements ConnectivityBloc {
  @override
  ConnectivityState get state => const ConnectivityInitial();

  @override
  Stream<ConnectivityState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

class _MockSignInBloc extends MockBloc<SignInEvent, SignInState>
    implements SignInBloc {}

class _MockPhoneBloc extends MockBloc<PhoneEvent, PhoneState>
    implements PhoneBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

/// App-wide in the app (`App`); the auth and phone pages need it above them.
_MockAuthBloc _guestAuthBloc() {
  final bloc = _MockAuthBloc();
  whenListen(
    bloc,
    const Stream<AuthState>.empty(),
    initialState: const AuthGuest(),
  );
  return bloc;
}

class _MockPreviewCart extends Mock implements PreviewCart {}

class _MockLoadLastBill extends Mock implements LoadLastBill {}

class _MockCartMenuBloc extends MockBloc<CartMenuEvent, CartMenuState>
    implements CartMenuBloc {}

/// A server answer with nothing but a [total].
ApiResult<CartPreview> _previewOf(int total) => ApiSuccess(
  CartPreview(
    lines: const {},
    subtotal: total,
    code: null,
    freeDelivery: null,
    balance: null,
    points: null,
    deliveryFee: null,
    savings: 0,
    total: total,
  ),
);

/// The cart of [uid] with two sauces.
CartState _cartOf(String uid) => CartState(
  uid: uid,
  cart: Cart(
    lines: [ItemLine(itemId: 'ranch', name: 'صوص رانش', qty: 2, unitPrice: 30)],
  ),
);

class _MockUrlLauncherService extends Mock implements UrlLauncherService {}

class _MockSplashBloc extends MockBloc<SplashEvent, SplashState>
    implements SplashBloc {}

class _MockWelcomeBloc extends MockBloc<WelcomeEvent, WelcomeState>
    implements WelcomeBloc {}

class _MockAppConfigBloc extends MockBloc<AppConfigEvent, AppConfigState>
    implements AppConfigBloc {}

/// App-wide in the app (`App`); the maintenance page reads it.
_MockAppConfigBloc _initialAppConfigBloc() {
  final bloc = _MockAppConfigBloc();
  whenListen(
    bloc,
    const Stream<AppConfigState>.empty(),
    initialState: const AppConfigInitial(),
  );
  return bloc;
}

/// Pumps halfway through the route transition started by the last navigation.
Future<void> _pumpToMiddle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(HikaMotion.slowIn ~/ 2);
}

/// True when some `FadeTransition` above [finder] is partly faded in.
bool _isFading(WidgetTester tester, Finder finder) => tester
    .widgetList<FadeTransition>(
      find.ancestor(of: finder, matching: find.byType(FadeTransition)),
    )
    .any((fade) => fade.opacity.value > 0 && fade.opacity.value < 1);

/// A menu state that draws no animation: the loading shimmer never settles.
const _settledMenu = MenuState(status: ViewStatus.empty);

/// A home state that draws no animation, like [_settledMenu].
const _settledHome = HomeState(status: ViewStatus.empty);

/// A category that fills more than the screen.
CategorySection _longCategory(String id) {
  final items = [
    for (var i = 0; i < 20; i++)
      MenuItem(
        id: '$id-$i',
        categoryId: id,
        name: 'صنف $id $i',
        price: 100,
        isBestSeller: false,
        isNew: false,
        soldOut: false,
      ),
  ];
  return CategorySection(
    category: MenuCategory(id: id, name: 'قسم $id', items: items),
    items: items,
  );
}

/// Two long categories, c1 then c2.
final _longMenu = MenuState(
  status: ViewStatus.success,
  sections: [_longCategory('c1'), _longCategory('c2')],
);

/// An item state that draws no animation (removed): the loading shimmer never
/// settles. It keeps the round back button.
const _settledItem = ItemDetailsState(status: ViewStatus.empty);

/// A meal state that draws no animation (removed), like [_settledItem].
const _settledMeal = MealDetailsState(status: ViewStatus.empty);

/// A search state that draws no animation, like [_settledMenu].
const _settledSearch = SearchState(status: ViewStatus.success);

/// An offers state that draws no animation, like [_settledMenu].
const _settledOffers = OffersState(status: ViewStatus.empty);

void main() {
  // The home and menu tabs and the item, meal, search and offers pages get
  // their blocs from sl.
  setUp(
    () => sl
      ..registerFactory<HomeBloc>(() => mockHomeBloc(initial: _settledHome))
      ..registerFactory<MenuBloc>(() => mockMenuBloc(initial: _settledMenu))
      ..registerFactory<ItemDetailsBloc>(
        () => mockItemDetailsBloc(initial: _settledItem),
      )
      ..registerFactory<MealDetailsBloc>(
        () => mockMealDetailsBloc(initial: _settledMeal),
      )
      ..registerFactory<SearchBloc>(
        () => mockSearchBloc(initial: _settledSearch),
      )
      ..registerFactory<OffersBloc>(
        () => mockOffersBloc(initial: _settledOffers),
      ),
  );
  tearDown(() => sl.reset());

  Future<GoRouter> pumpRouter(
    WidgetTester tester,
    Flavor flavor, {
    String initialLocation = AppRoutes.home,
    CartState cart = const CartState(),
    Stream<CartState> cartChanges = const Stream.empty(),
    CartPageBloc? cartPageBloc,
  }) async {
    final router = createRouter(
      flavor: flavor,
      overrideInitialLocation: initialLocation,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ConnectivityBloc>(
            create: (_) => _MockConnectivityBloc(),
          ),
          BlocProvider<AuthBloc>.value(value: _guestAuthBloc()),
          BlocProvider<AppConfigBloc>.value(value: _initialAppConfigBloc()),
          BlocProvider<CartBloc>.value(
            value: mockCartBloc(initial: cart, changes: cartChanges),
          ),
          BlocProvider<CartPageBloc>.value(
            value: cartPageBloc ?? mockCartPageBloc(),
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

  /// Made in the test and not in `setUp`, so its events run on the test clock.
  CartPageBloc realPageBloc(PreviewCart previewCart, LoadLastBill lastBill) {
    final bloc = CartPageBloc(previewCart, lastBill);
    // Not awaited: the pumped clock is gone by then.
    addTearDown(() => unawaited(bloc.close()));
    return bloc;
  }

  group('createRouter', () {
    testWidgets('should show the started home page when navigating to /', (
      tester,
    ) async {
      final homeBloc = mockHomeBloc(initial: _settledHome);
      sl
        ..unregister<HomeBloc>()
        ..registerFactory<HomeBloc>(() => homeBloc);

      await pumpRouter(tester, Flavor.prod);

      expect(find.byType(ShellPage), findsOneWidget);
      expect(find.byType(HomePage), findsOneWidget);
      verify(() => homeBloc.add(const HomeStarted())).called(1);
    });

    testWidgets('should show the started menu page when navigating to /menu', (
      tester,
    ) async {
      final menuBloc = mockMenuBloc(initial: _settledMenu);
      sl
        ..unregister<MenuBloc>()
        ..registerFactory<MenuBloc>(() => menuBloc);
      final router = await pumpRouter(tester, Flavor.prod);

      router.go(AppRoutes.menu);
      await tester.pumpAndSettle();

      expect(find.byType(MenuPage), findsOneWidget);
      verify(() => menuBloc.add(const MenuStarted())).called(1);
    });

    testWidgets('should keep home state when switching to menu and back', (
      tester,
    ) async {
      final router = await pumpRouter(tester, Flavor.prod);

      router.go(AppRoutes.menu);
      await tester.pumpAndSettle();
      router.go(AppRoutes.home);
      await tester.pumpAndSettle();

      expect(find.text('الرئيسية'), findsWidgets);
    });

    testWidgets('should show dev gallery in dev flavor', (tester) async {
      final router = await pumpRouter(tester, Flavor.dev);

      router.go(AppRoutes.devGallery);
      await tester.pumpAndSettle();

      expect(find.byType(DesignGalleryPage), findsOneWidget);
    });

    testWidgets('should show not-found page when path is invalid', (
      tester,
    ) async {
      final router = await pumpRouter(tester, Flavor.prod);

      router.go('/nope');
      await tester.pumpAndSettle();

      expect(find.byType(NotFoundPage), findsOneWidget);
    });

    testWidgets(
      'should show not-found page when gallery path is opened in prod',
      (tester) async {
        final router = await pumpRouter(tester, Flavor.prod);

        router.go(AppRoutes.devGallery);
        await tester.pumpAndSettle();

        expect(find.byType(NotFoundPage), findsOneWidget);
        expect(find.byType(DesignGalleryPage), findsNothing);
      },
    );

    testWidgets('should show back button when page is pushed', (tester) async {
      final router = await pumpRouter(tester, Flavor.prod);

      unawaited(router.push('/detail'));
      await tester.pumpAndSettle();

      // HikaAppBar shows the back button when ModalRoute.canPop is true.
      expect(find.bySemanticsLabel('رجوع'), findsOneWidget);
    });

    testWidgets('should pop pushed page when back is tapped', (tester) async {
      final router = await pumpRouter(tester, Flavor.prod);

      unawaited(router.push('/detail'));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('رجوع'));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
      expect(find.bySemanticsLabel('رجوع'), findsNothing);
    });

    testWidgets('should show the item page started with the path id', (
      tester,
    ) async {
      // Arrange
      final itemBloc = mockItemDetailsBloc(initial: _settledItem);
      sl
        ..unregister<ItemDetailsBloc>()
        ..registerFactory<ItemDetailsBloc>(() => itemBloc);
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(
        router.pushNamed(AppRoutes.itemName, pathParameters: {'id': 'x1'}),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(ItemDetailsPage), findsOneWidget);
      verify(() => itemBloc.add(const ItemDetailsStarted('x1'))).called(1);
    });

    testWidgets('should show the meal page started with the path id', (
      tester,
    ) async {
      // Arrange
      final mealBloc = mockMealDetailsBloc(initial: _settledMeal);
      sl
        ..unregister<MealDetailsBloc>()
        ..registerFactory<MealDetailsBloc>(() => mealBloc);
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(
        router.pushNamed(AppRoutes.mealName, pathParameters: {'id': 'm1'}),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(MealDetailsPage), findsOneWidget);
      verify(() => mealBloc.add(const MealDetailsStarted('m1'))).called(1);
    });

    for (final name in [AppRoutes.itemName, AppRoutes.mealName]) {
      testWidgets(
        'should cover the bottom nav when $name is pushed from menu',
        (tester) async {
          // Arrange
          final router = await pumpRouter(tester, Flavor.prod);
          router.go(AppRoutes.menu);
          await tester.pumpAndSettle();

          // Act
          unawaited(router.pushNamed(name, pathParameters: {'id': 'x1'}));
          await tester.pumpAndSettle();

          // Assert
          expect(router.state.uri.path, '/$name/x1');
          expect(find.byType(HikaBottomNav), findsNothing);
          expect(find.byType(MenuPage), findsNothing);
        },
      );

      testWidgets('should return to menu when back is tapped on $name', (
        tester,
      ) async {
        // Arrange
        final router = await pumpRouter(tester, Flavor.prod);
        router.go(AppRoutes.menu);
        await tester.pumpAndSettle();
        unawaited(router.pushNamed(name, pathParameters: {'id': 'x1'}));
        await tester.pumpAndSettle();

        // Act
        await tester.tap(find.bySemanticsLabel('رجوع'));
        await tester.pumpAndSettle();

        // Assert
        expect(router.state.uri.path, AppRoutes.menu);
        expect(find.byType(MenuPage), findsOneWidget);
        expect(find.byType(HikaBottomNav), findsOneWidget);
      });
    }

    testWidgets('should show the started search page when search is pushed', (
      tester,
    ) async {
      // Arrange
      final searchBloc = mockSearchBloc(initial: _settledSearch);
      sl
        ..unregister<SearchBloc>()
        ..registerFactory<SearchBloc>(() => searchBloc);
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(router.pushNamed(AppRoutes.searchName));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(SearchPage), findsOneWidget);
      verify(() => searchBloc.add(const SearchStarted())).called(1);
    });

    testWidgets('should cover the bottom nav with the search page when the '
        'menu search button is tapped', (tester) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);
      router.go(AppRoutes.menu);
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.bySemanticsLabel('البحث في القائمة'));
      await tester.pumpAndSettle();

      // Assert
      expect(router.state.uri.path, AppRoutes.search);
      expect(find.byType(SearchPage), findsOneWidget);
      expect(find.byType(HikaBottomNav), findsNothing);
      expect(find.byType(MenuPage), findsNothing);
    });

    testWidgets('should return to menu when back is tapped on search', (
      tester,
    ) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);
      router.go(AppRoutes.menu);
      await tester.pumpAndSettle();
      unawaited(router.pushNamed(AppRoutes.searchName));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.bySemanticsLabel('رجوع'));
      await tester.pumpAndSettle();

      // Assert
      expect(router.state.uri.path, AppRoutes.menu);
      expect(find.byType(SearchPage), findsNothing);
      expect(find.byType(MenuPage), findsOneWidget);
      expect(find.byType(HikaBottomNav), findsOneWidget);
    });

    testWidgets('should show the started offers page over the bottom nav when '
        'offers is pushed', (tester) async {
      // Arrange
      final offersBloc = mockOffersBloc(initial: _settledOffers);
      sl
        ..unregister<OffersBloc>()
        ..registerFactory<OffersBloc>(() => offersBloc);
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(router.pushNamed(AppRoutes.offersName));
      await tester.pumpAndSettle();

      // Assert
      expect(router.state.uri.path, AppRoutes.offers);
      expect(find.byType(OffersPage), findsOneWidget);
      expect(find.byType(HikaBottomNav), findsNothing);
      verify(() => offersBloc.add(const OffersStarted())).called(1);
    });

    testWidgets('should have no offers button on home when the flavor is dev', (
      tester,
    ) async {
      // Arrange + Act
      await pumpRouter(tester, Flavor.dev);

      // Assert
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.text('العروض'), findsNothing);
    });
  });

  group('createRouter menu category', () {
    setUp(
      () => sl
        ..unregister<MenuBloc>()
        ..registerFactory<MenuBloc>(() => mockMenuBloc(initial: _longMenu)),
    );

    Finder navTab(String label) => find.descendant(
      of: find.byType(HikaBottomNav),
      matching: find.text(label),
    );

    TabController tabsOf(WidgetTester tester) =>
        tester.widget<TabBar>(find.byType(TabBar)).controller!;

    ScrollController listOf(WidgetTester tester) => tester
        .widget<CustomScrollView>(find.byType(CustomScrollView))
        .controller!;

    testWidgets('should open the menu at the category when /menu has a '
        'category', (tester) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      router.go('/menu?category=c2');
      await tester.pumpAndSettle();

      // Assert
      expect(tabsOf(tester).index, 1);
      expect(listOf(tester).offset, greaterThan(0));
      expect(router.state.uri.toString(), AppRoutes.menu);
    });

    testWidgets('should show the open menu at the category when a category '
        'is tapped on search', (tester) async {
      // Arrange
      sl
        ..unregister<SearchBloc>()
        ..registerFactory<SearchBloc>(
          () => mockSearchBloc(
            initial: SearchState(
              status: ViewStatus.success,
              categories: [_longCategory('c2').category],
            ),
          ),
        );
      final router = await pumpRouter(tester, Flavor.prod);
      router.go(AppRoutes.menu);
      await tester.pumpAndSettle();
      final menu = tester.state(find.byType(MenuPage));
      unawaited(router.pushNamed(AppRoutes.searchName));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.byType(CategoryCircle));
      await tester.pumpAndSettle();

      // Assert: the same menu page, not a new one.
      expect(find.byType(SearchPage), findsNothing);
      expect(tester.state(find.byType(MenuPage)), same(menu));
      expect(tabsOf(tester).index, 1);
    });

    for (final (tile, name, atTop) in [
      (const MealsTile(soldOut: false), 'الوجبات', true),
      (const AllMenuTile(), 'كل القائمة', false),
    ]) {
      testWidgets(
        'should ${atTop ? 'scroll the menu to its top' : 'keep the '
                  'menu where it was left'} when «$name» is tapped on home',
        (tester) async {
          // Arrange
          sl
            ..unregister<HomeBloc>()
            ..registerFactory<HomeBloc>(
              () => mockHomeBloc(
                initial: HomeState(
                  status: ViewStatus.success,
                  content: HomeContent(
                    banners: const [],
                    tiles: [tile],
                    bestSellers: const [],
                    meals: const [],
                    newItems: const [],
                    offers: const [],
                  ),
                  builtAt: DateTime(2026, 12, 17),
                ),
              ),
            );
          final router = await pumpRouter(tester, Flavor.prod);
          router.go('/menu?category=c2');
          await tester.pumpAndSettle();
          final left = listOf(tester).offset;
          await tester.tap(navTab('الرئيسية'));
          await tester.pumpAndSettle();

          // Act
          await tester.tap(find.text(name).last);
          await tester.pumpAndSettle();

          // Assert
          expect(router.state.uri.toString(), AppRoutes.menu);
          expect(listOf(tester).offset, atTop ? 0 : left);
        },
      );
    }

    testWidgets('should keep the menu offset when switching to home and '
        'back after a category was opened', (tester) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);
      router.go('/menu?category=c2');
      await tester.pumpAndSettle();
      listOf(tester).jumpTo(listOf(tester).offset + 100);
      await tester.pumpAndSettle();
      final offset = listOf(tester).offset;

      // Act
      await tester.tap(navTab('الرئيسية'));
      await tester.pumpAndSettle();
      await tester.tap(navTab('القائمة'));
      await tester.pumpAndSettle();

      // Assert
      expect(listOf(tester).offset, offset);
    });
  });

  group('createRouter cart', () {
    final cart = _cartOf('u1');
    final request = (uid: 'u1', cart: cart.cart, useBalance: false);

    late _MockPreviewCart previewCart;
    late _MockCartMenuBloc menuBloc;
    late _MockLoadLastBill loadLastBill;

    // The real page bloc: the calls it makes follow go_router's tabs.
    setUp(() {
      previewCart = _MockPreviewCart();
      when(() => previewCart(request)).thenAnswer((_) async => _previewOf(60));
      loadLastBill = _MockLoadLastBill();
      when(() => loadLastBill(request)).thenAnswer(
        (_) async => ApiSuccess(LocalBill(subtotal: 60, unavailable: const {})),
      );
      menuBloc = _MockCartMenuBloc();
      whenListen(
        menuBloc,
        const Stream<CartMenuState>.empty(),
        initialState: const CartMenuState(),
      );
      sl.registerFactory<CartMenuBloc>(() => menuBloc);
    });

    Future<GoRouter> pumpCart(WidgetTester tester) async {
      final router = await pumpRouter(
        tester,
        Flavor.prod,
        cart: cart,
        cartPageBloc: realPageBloc(previewCart, loadLastBill),
      );
      router.go(AppRoutes.cart);
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('should show the cart page in the shell when navigating to '
        '/cart', (tester) async {
      // Arrange + Act
      await pumpCart(tester);

      // Assert
      expect(find.byType(CartPage), findsOneWidget);
      expect(find.byType(HikaBottomNav), findsOneWidget);
    });

    testWidgets('should start the cart menu once when navigating to /cart', (
      tester,
    ) async {
      // Arrange + Act
      await pumpCart(tester);

      // Assert
      verify(() => menuBloc.add(const CartMenuStarted())).called(1);
    });

    testWidgets('should price the cart once when navigating to /cart', (
      tester,
    ) async {
      // Arrange + Act
      await pumpCart(tester);

      // Assert
      verify(() => previewCart(request)).called(1);
    });

    testWidgets('should price the cart once more when switching to another '
        'tab and back', (tester) async {
      // Arrange
      final router = await pumpCart(tester);
      clearInteractions(previewCart);

      // Act
      router.go(AppRoutes.menu);
      await tester.pumpAndSettle();
      router.go(AppRoutes.cart);
      await tester.pumpAndSettle();

      // Assert
      verify(() => previewCart(request)).called(1);
    });

    testWidgets('should price the cart once more when a page pushed over it '
        'is popped', (tester) async {
      // Arrange
      final router = await pumpCart(tester);
      clearInteractions(previewCart);

      // Act
      unawaited(router.pushNamed(AppRoutes.offersName));
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(CartPage), findsOneWidget);
      verify(() => previewCart(request)).called(1);
    });

    testWidgets('should open checkout over the bottom nav with a back button '
        'when «إتمام الطلب» is tapped', (tester) async {
      // Arrange
      final router = await pumpCart(tester);

      // Act
      await tester.tap(find.text('إتمام الطلب'));
      await tester.pumpAndSettle();

      // Assert
      expect(router.state.uri.path, AppRoutes.checkout);
      expect(
        find.descendant(
          of: find.byType(PlaceholderTabPage),
          matching: find.bySemanticsLabel('رجوع'),
        ),
        findsOneWidget,
      );
      expect(find.byType(HikaBottomNav), findsNothing);
    });

    testWidgets('should return to the cart when back is tapped on checkout', (
      tester,
    ) async {
      // Arrange
      final router = await pumpCart(tester);
      unawaited(router.pushNamed(AppRoutes.checkoutName));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.bySemanticsLabel('رجوع'));
      await tester.pumpAndSettle();

      // Assert
      expect(router.state.uri.path, AppRoutes.cart);
      expect(find.byType(CartPage), findsOneWidget);
    });
  });

  group('createRouter cart priced in the background', () {
    const debounce = Duration(milliseconds: 400);
    const emptyCart = CartState(uid: 'u1');

    /// One per call, in order: a call waits until its answer is given.
    late List<Completer<ApiResult<CartPreview>>> calls;
    late List<String> pricedUids;
    late _MockPreviewCart previewCart;
    late StreamController<CartState> changes;
    late _MockLoadLastBill loadLastBill;

    setUpAll(
      () =>
          registerFallbackValue((uid: '', cart: Cart.empty, useBalance: false)),
    );

    setUp(() {
      calls = [];
      pricedUids = [];
      previewCart = _MockPreviewCart();
      when(() => previewCart(any())).thenAnswer((invocation) {
        final request =
            invocation.positionalArguments.single
                as ({String uid, Cart cart, bool useBalance});
        pricedUids.add(request.uid);
        calls.add(Completer());
        return calls.last.future;
      });
      loadLastBill = _MockLoadLastBill();
      when(() => loadLastBill(any())).thenAnswer(
        (_) async => ApiSuccess(LocalBill(subtotal: 60, unavailable: const {})),
      );
      changes = StreamController<CartState>();
      addTearDown(changes.close);
      sl.registerFactory<CartMenuBloc>(() {
        final bloc = _MockCartMenuBloc();
        whenListen(
          bloc,
          const Stream<CartMenuState>.empty(),
          initialState: const CartMenuState(),
        );
        return bloc;
      });
    });

    Future<GoRouter> pumpHome(WidgetTester tester, CartState cart) =>
        pumpRouter(
          tester,
          Flavor.prod,
          cart: cart,
          cartChanges: changes.stream,
          cartPageBloc: realPageBloc(previewCart, loadLastBill),
        );

    /// Delivers [cart] and waits out the debounce.
    Future<void> change(WidgetTester tester, CartState cart) async {
      changes.add(cart);
      await tester.pump();
      await tester.pump(debounce);
    }

    Future<void> answerLast(WidgetTester tester, int total) async {
      calls.last.complete(_previewOf(total));
      await tester.pump();
      await tester.pump();
    }

    /// The total of the bill on the screen, null when there is none.
    int? shownTotal(WidgetTester tester) {
      final cards = tester.widgetList<CartBillCard>(find.byType(CartBillCard));
      return switch (cards.firstOrNull?.bill) {
        FullBill(:final preview) => preview.total,
        _ => null,
      };
    }

    testWidgets('should price the cart once after the debounce when a line is '
        'added on home', (tester) async {
      // Arrange
      await pumpHome(tester, emptyCart);

      // Act
      changes.add(_cartOf('u1'));
      await tester.pump();
      await tester.pump(debounce - const Duration(milliseconds: 1));
      final early = calls.length;
      await tester.pump(const Duration(milliseconds: 1));

      // Assert
      expect((early, calls.length), (0, 1));
    });

    testWidgets('should show the bill on the first frame of the cart when it '
        'was priced before', (tester) async {
      // Arrange
      final router = await pumpHome(tester, emptyCart);
      await change(tester, _cartOf('u1'));
      await answerLast(tester, 60);

      // Act
      router.go(AppRoutes.cart);
      await tester.pump();

      // Assert
      expect(find.byType(CartPage), findsOneWidget);
      expect(find.byType(CartBillSkeleton), findsNothing);
      expect(shownTotal(tester), 60);
    });

    testWidgets('should keep the bill on the screen when the visit checks it '
        'again', (tester) async {
      // Arrange
      final router = await pumpHome(tester, emptyCart);
      await change(tester, _cartOf('u1'));
      await answerLast(tester, 60);

      // Act
      router.go(AppRoutes.cart);
      await tester.pump();
      await tester.pump();

      // Assert: the second call has no answer yet.
      expect(calls, hasLength(2));
      expect(shownTotal(tester), 60);
    });

    testWidgets('should show the running answer with no second call when the '
        'cart opens before it', (tester) async {
      // Arrange
      final router = await pumpHome(tester, emptyCart);
      await change(tester, _cartOf('u1'));

      // Act
      router.go(AppRoutes.cart);
      await tester.pump();
      await tester.pump(debounce);
      await answerLast(tester, 60);

      // Assert
      expect(calls, hasLength(1));
      expect(shownTotal(tester), 60);
    });

    testWidgets('should not price the stored cart when it is loaded at start', (
      tester,
    ) async {
      // Arrange
      await pumpHome(tester, const CartState());

      // Act
      await change(tester, _cartOf('u1'));

      // Assert
      expect(calls, isEmpty);
    });

    testWidgets('should price the stored cart once when it is loaded with the '
        'cart tab open', (tester) async {
      // Arrange
      final router = await pumpHome(tester, const CartState());
      router.go(AppRoutes.cart);
      await tester.pumpAndSettle();

      // Act
      await change(tester, _cartOf('u1'));
      await answerLast(tester, 60);

      // Assert
      expect(pricedUids, ['u1']);
      expect(shownTotal(tester), 60);
    });

    group('account changes to one with an equal cart, with the cart tab open', () {
      Future<void> arrange(WidgetTester tester) async {
        final router = await pumpHome(tester, _cartOf('u1'));
        router.go(AppRoutes.cart);
        await tester.pump();
        await tester.pump();
        await answerLast(tester, 60);
        expect(shownTotal(tester), 60);
      }

      testWidgets('should not show the old bill when the next frame is drawn', (
        tester,
      ) async {
        // Arrange
        await arrange(tester);

        // Act
        changes.add(_cartOf('u2'));
        // With a duration: the change is delivered first, then one frame drawn.
        await tester.pump(Duration.zero);

        // Assert
        expect(shownTotal(tester), isNull);
      });

      testWidgets('should show the bill of the new account when its answer '
          'comes', (tester) async {
        // Arrange
        await arrange(tester);

        // Act
        await change(tester, _cartOf('u2'));
        await answerLast(tester, 50);

        // Assert
        expect(pricedUids, ['u1', 'u2']);
        expect(shownTotal(tester), 50);
      });
    });
  });

  group('createRouter auth', () {
    const general = 'سجل دخولك عشان تستمتع بكل مميزات هيكا';
    const orders = 'سجل دخولك عشان تتابع طلباتك';

    setUp(() {
      sl
        ..registerFactory<SignInBloc>(() {
          final bloc = _MockSignInBloc();
          whenListen(
            bloc,
            const Stream<SignInState>.empty(),
            initialState: const SignInIdle(),
          );
          return bloc;
        })
        ..registerLazySingleton<UrlLauncherService>(
          _MockUrlLauncherService.new,
        );
    });

    tearDown(() => sl.reset());

    testWidgets('should show the orders subtitle when the reason is orders', (
      tester,
    ) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(router.push('${AppRoutes.auth}?reason=orders'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AuthPage), findsOneWidget);
      expect(find.text(orders), findsOneWidget);
    });

    testWidgets('should show the general subtitle when the reason is unknown', (
      tester,
    ) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(router.push('${AppRoutes.auth}?reason=bad'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AuthPage), findsOneWidget);
      expect(find.text(general), findsOneWidget);
      expect(find.text(orders), findsNothing);
    });
  });

  group('createRouter phone', () {
    setUp(() {
      sl.registerFactory<PhoneBloc>(() {
        final bloc = _MockPhoneBloc();
        whenListen(
          bloc,
          const Stream<PhoneState>.empty(),
          initialState: const PhoneIdle(),
        );
        return bloc;
      });
    });

    tearDown(() => sl.reset());

    testWidgets('should show the phone page when /phone is pushed', (
      tester,
    ) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(router.push(AppRoutes.phone));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(PhonePage), findsOneWidget);
    });
  });

  group('createRouter transitions', () {
    setUp(() {
      sl
        ..registerFactory<SplashBloc>(() {
          final bloc = _MockSplashBloc();
          whenListen(
            bloc,
            const Stream<SplashState>.empty(),
            initialState: const SplashLoading(),
          );
          return bloc;
        })
        ..registerFactory<WelcomeBloc>(() {
          final bloc = _MockWelcomeBloc();
          whenListen(
            bloc,
            const Stream<WelcomeState>.empty(),
            initialState: const WelcomeInitial(),
          );
          return bloc;
        })
        ..registerFactory<SignInBloc>(() {
          final bloc = _MockSignInBloc();
          whenListen(
            bloc,
            const Stream<SignInState>.empty(),
            initialState: const SignInIdle(),
          );
          return bloc;
        })
        ..registerLazySingleton<UrlLauncherService>(
          _MockUrlLauncherService.new,
        );
    });

    tearDown(() => sl.reset());

    for (final (from, to, page) in [
      (AppRoutes.home, AppRoutes.splash, SplashPage),
      (AppRoutes.splash, AppRoutes.welcome, WelcomePage),
      (AppRoutes.welcome, AppRoutes.home, ShellPage),
      (AppRoutes.home, AppRoutes.forceUpdate, ForceUpdatePage),
      (AppRoutes.home, AppRoutes.maintenance, MaintenancePage),
    ]) {
      testWidgets('should fade with no slide when going from $from to $to', (
        tester,
      ) async {
        // Arrange
        final router = await pumpRouter(
          tester,
          Flavor.prod,
          initialLocation: from,
        );

        // Act
        router.go(to);
        await _pumpToMiddle(tester);

        // Assert
        expect(tester.getTopLeft(find.byType(page)), Offset.zero);
        expect(_isFading(tester, find.byType(page)), isTrue);
      });
    }

    testWidgets('should slide in from the left when a detail page is pushed', (
      tester,
    ) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(router.push('/detail'));
      await _pumpToMiddle(tester);

      // Assert
      final detail = tester.getTopLeft(find.byType(PlaceholderTabPage).last);
      expect(detail.dx, lessThan(0));
      expect(detail.dy, 0);
    });

    testWidgets('should rise from the bottom when auth is pushed', (
      tester,
    ) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(router.push(AppRoutes.auth));
      await _pumpToMiddle(tester);

      // Assert
      final auth = tester.getTopLeft(find.byType(AuthPage));
      expect(auth.dx, 0);
      expect(auth.dy, greaterThan(0));
    });
  });
}
