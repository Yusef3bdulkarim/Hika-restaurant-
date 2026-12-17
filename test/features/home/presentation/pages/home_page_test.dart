import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/fly_to_cart.dart';
import 'package:hika_app/features/home/domain/entities/home_banner.dart';
import 'package:hika_app/features/home/domain/entities/home_content.dart';
import 'package:hika_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:hika_app/features/home/presentation/pages/home_page.dart';
import 'package:hika_app/features/home/presentation/widgets/category_tiles.dart';
import 'package:hika_app/features/home/presentation/widgets/home_alert.dart';
import 'package:hika_app/features/home/presentation/widgets/home_banners.dart';
import 'package:hika_app/features/home/presentation/widgets/home_rows.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/offers/domain/entities/offers.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_app_config_bloc.dart';
import '../../../../helpers/mock_cart_bloc.dart';
import '../../../../helpers/mock_home_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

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
  List<HomeTile> tiles = _tiles,
  List<MenuItem> bestSellers = const [_mix],
  List<Meal> meals = const [_single],
  List<Offer>? offers,
}) => HomeState(
  status: ViewStatus.success,
  content: HomeContent(
    banners: banners ?? [_banner(const MealBannerTarget('night'))],
    tiles: tiles,
    bestSellers: bestSellers,
    meals: meals,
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

void main() {
  setUpAll(() => registerFallbackValue(const CartUserChanged(null)));

  /// The page over a cart tab; every other route shows its own address. The
  /// screen is high enough for the whole page, unless [height] is given.
  Future<void> pump(
    WidgetTester tester, {
    required HomeState state,
    MockHomeBloc? bloc,
    MockAppConfigBloc? configBloc,
    MockCartBloc? cartBloc,
    double height = 2400,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(375, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final homeBloc = bloc ?? mockHomeBloc(initial: state);
    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const AuthSignedIn(AppUser(uid: 'u1', hasProfile: true)),
    );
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
                  child: const HomePage(),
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
          find.byType(CategoryTiles),
          find.byType(HomeBestSellers),
          find.byType(HomeMeals),
          find.byType(HomeOffers),
        ])
          topOf(tester, finder),
      ];
      expect(tops, [...tops]..sort());
      expect(tops.toSet(), hasLength(7));
    });

    testWidgets('should leave an empty block out with its title and no gap', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        state: _state(bestSellers: const [], meals: const []),
      );

      // Assert
      expect(find.text('الأكثر طلبا'), findsNothing);
      expect(find.byType(HomeMeals), findsNothing);
      expect(
        topOf(tester, find.byType(HomeOffers)),
        tester.getBottomLeft(find.byType(CategoryTiles)).dy,
      );
    });

    testWidgets('should move the categories up to the alert when there are '
        'no banners', (tester) async {
      // Arrange + Act
      await pump(tester, state: _state(banners: const []));

      // Assert
      expect(find.byType(HomeBanners), findsNothing);
      expect(
        topOf(tester, find.byType(HomeSection).first),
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
}
