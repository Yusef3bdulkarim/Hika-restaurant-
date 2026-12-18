import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_system_bars.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_icon_button.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/utils/menu_sections.dart';
import 'package:hika_app/features/menu/presentation/bloc/menu_bloc.dart';
import 'package:hika_app/features/menu/presentation/pages/menu_page.dart';
import 'package:hika_app/features/menu/presentation/widgets/best_seller_card.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_card.dart';
import 'package:hika_app/features/menu/presentation/widgets/menu_item_row.dart';
import 'package:hika_app/features/menu/presentation/widgets/menu_section_header.dart';
import 'package:hika_app/features/menu/presentation/widgets/menu_skeleton.dart';
import 'package:hika_app/features/menu/presentation/widgets/quick_add_button.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_app_config_bloc.dart';
import '../../../../helpers/mock_cart_bloc.dart';
import '../../../../helpers/mock_menu_bloc.dart';
import '../../../../helpers/system_bars.dart';

MenuItem _item(String id, {bool soldOut = false}) => MenuItem(
  id: id,
  categoryId: 'cat',
  name: 'صنف $id',
  price: 100,
  isBestSeller: false,
  isNew: false,
  soldOut: soldOut,
);

Meal _meal(String id) =>
    Meal(id: id, name: 'وجبة $id', price: 160, soldOut: false, slots: const []);

CategorySection _category(String name, List<MenuItem> items) => CategorySection(
  category: MenuCategory(id: name, name: name, items: items),
  items: items,
);

List<MenuItem> _items(int count, {String prefix = 'i'}) => [
  for (var i = 0; i < count; i++) _item('$prefix$i'),
];

/// A short first section, then two long ones: each long one fills more than
/// the screen, so its start can reach the top of the list.
List<MenuSection> _tabsMenu() => [
  _category('بيتزا', _items(2, prefix: 'p')),
  _category('فطير', _items(20, prefix: 'f')),
  _category('حلو', _items(20, prefix: 'h')),
];

/// Meals, then a long category many screens tall, then a last one: the last
/// tab is far from the first.
List<MenuSection> _farMenu() => [
  MealsSection([_meal('m1')], const []),
  _category('بيتزا', _items(40, prefix: 'p')),
  _category('حلو', _items(20, prefix: 'h')),
];

MenuState _content(List<MenuSection> sections) =>
    MenuState(status: ViewStatus.success, sections: sections);

/// The address of the menu at [category], plain `/menu` when null.
String _menuAt(String? category) => Uri(
  path: AppRoutes.menu,
  queryParameters: category == null ? null : {'category': category},
).toString();

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  /// Pumps [MenuPage] over a mock bloc and returns the bloc. One frame only:
  /// the loading shimmer never settles. No config by default: no banner.
  Future<MockMenuBloc> pump(
    WidgetTester tester,
    MenuState initial, {
    Stream<MenuState> changes = const Stream.empty(),
    bool reduceMotion = false,
    AppConfigState config = const AppConfigInitial(),
  }) async {
    final bloc = mockMenuBloc(initial: initial, changes: changes);
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<MenuBloc>.value(value: bloc),
            BlocProvider<CartBloc>.value(value: mockCartBloc()),
            BlocProvider<AppConfigBloc>.value(
              value: mockAppConfigBloc(initial: config),
            ),
          ],
          child: const MenuPage(),
        ),
      ),
    );
    return bloc;
  }

  /// Tall enough for every section of a small menu to be built.
  void useTallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  List<String> headerTitles(WidgetTester tester) => [
    for (final h in tester.widgetList<MenuSectionHeader>(
      find.byType(MenuSectionHeader),
    ))
      h.title,
  ];

  Finder headerText(String title, String text) => find.descendant(
    of: find.widgetWithText(MenuSectionHeader, title),
    matching: find.text(text),
  );

  Finder header(String title) => find.widgetWithText(MenuSectionHeader, title);

  Finder tab(String label) =>
      find.descendant(of: find.byType(TabBar), matching: find.text(label));

  TabController tabsOf(WidgetTester tester) =>
      tester.widget<TabBar>(find.byType(TabBar)).controller!;

  ScrollController listOf(WidgetTester tester) => tester
      .widget<CustomScrollView>(find.byType(CustomScrollView))
      .controller!;

  double listTop(WidgetTester tester) =>
      tester.getTopLeft(find.byType(CustomScrollView)).dy;

  /// How far below the top of the list [title]'s section starts.
  double sectionGap(WidgetTester tester, String title) =>
      tester.getTopLeft(header(title)).dy - listTop(tester);

  /// Drags the list by [dy] and holds still before letting go, so it does
  /// not fling, then lets it settle.
  Future<void> dragList(WidgetTester tester, double dy) async {
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(CustomScrollView)),
    );
    // Past the touch slop first, so the list follows the whole [dy].
    final slop = dy.sign * kDragSlopDefault;
    await gesture.moveBy(Offset(0, slop));
    await gesture.moveBy(Offset(0, dy - slop));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  group('MenuPage', () {
    group('header', () {
      testWidgets('should ask for dark status bar icons', (tester) async {
        // Arrange + Act
        await pump(tester, const MenuState());

        // Assert
        expect(systemBarStyle(tester), HikaSystemBars.onLight);
      });

      testWidgets('should show the القائمة title as a heading when built', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, const MenuState());

        // Assert
        expect(find.text('القائمة'), findsOneWidget);
        expect(
          tester.getSemantics(find.text('القائمة')),
          isSemantics(label: 'القائمة', isHeader: true),
        );
      });

      for (final status in ViewStatus.values) {
        testWidgets('should show the search button after the title when the '
            'status is $status', (tester) async {
          // Arrange + Act
          await pump(tester, MenuState(status: status));

          // Assert
          final search = find.bySemanticsLabel(l10n.searchInMenu);
          expect(
            tester.getSemantics(search),
            matchesSemantics(
              label: 'البحث في القائمة',
              isButton: true,
              hasEnabledState: true,
              isEnabled: true,
              hasTapAction: true,
            ),
          );
          final icon = tester.widget<HikaIcon>(
            find.descendant(of: search, matching: find.byType(HikaIcon)),
          );
          expect(icon.icon, HikaIcons.search);
          // RTL: the title starts on the right margin, the button ends 4
          // from the left edge.
          final screen = tester.getSize(find.byType(MenuPage)).width;
          expect(tester.getTopRight(find.text('القائمة')).dx, screen - 16);
          expect(tester.getTopLeft(search).dx, 4);
        });
      }
    });

    group('states', () {
      for (final status in [ViewStatus.initial, ViewStatus.loading]) {
        testWidgets('should show the skeleton when the status is $status', (
          tester,
        ) async {
          // Arrange + Act
          await pump(tester, MenuState(status: status));

          // Assert
          expect(find.byType(MenuSkeleton), findsOneWidget);
        });
      }

      testWidgets('should show the closed banner over the skeleton when '
          'closed by hand', (tester) async {
        // Arrange
        const config = AppConfigLoaded(
          AppConfig(
            minSupportedVersion: '1.0.0',
            latestVersion: '1.0.0',
            isUnderMaintenance: false,
            closedNow: true,
          ),
        );

        // Act
        await pump(tester, const MenuState(), config: config);

        // Assert
        expect(find.text(l10n.menuClosedTitle), findsOneWidget);
        expect(
          tester.getBottomLeft(find.byType(InlineAlert)).dy,
          lessThanOrEqualTo(tester.getTopLeft(find.byType(MenuSkeleton)).dy),
        );
      });

      for (final status in [
        ViewStatus.success,
        ViewStatus.refreshing,
        ViewStatus.offlineCached,
      ]) {
        testWidgets('should not show the skeleton when the status is $status', (
          tester,
        ) async {
          // Arrange
          final state = MenuState(
            status: status,
            sections: [
              _category('بيتزا', [_item('p1')]),
            ],
          );

          // Act
          await pump(tester, state);

          // Assert
          expect(find.byType(MenuSkeleton), findsNothing);
        });
      }

      testWidgets('should show the empty title and message with no button '
          'when the menu is empty', (tester) async {
        // Arrange + Act
        await pump(tester, const MenuState(status: ViewStatus.empty));

        // Assert
        expect(find.text(l10n.menuEmptyTitle), findsOneWidget);
        expect(find.text(l10n.menuEmptyMessage), findsOneWidget);
        expect(find.byType(HikaButton), findsNothing);
        expect(find.byType(MenuSkeleton), findsNothing);
      });

      testWidgets('should show the offline title and menu message when '
          'offline with no menu', (tester) async {
        // Arrange + Act
        await pump(tester, const MenuState(status: ViewStatus.offlineEmpty));

        // Assert
        expect(find.text(l10n.offlineTitle), findsOneWidget);
        expect(find.text(l10n.menuOfflineMessage), findsOneWidget);
        expect(find.text(l10n.retry), findsOneWidget);
      });

      testWidgets('should show the menu error title and message when the '
          'status is error', (tester) async {
        // Arrange + Act
        await pump(tester, const MenuState(status: ViewStatus.error));

        // Assert
        expect(find.text(l10n.menuErrorTitle), findsOneWidget);
        expect(find.text(l10n.menuErrorMessage), findsOneWidget);
        expect(find.text(l10n.retry), findsOneWidget);
      });

      for (final status in [ViewStatus.offlineEmpty, ViewStatus.error]) {
        testWidgets('should send MenuRetried once when retry is tapped on '
            '$status', (tester) async {
          // Arrange
          final bloc = await pump(tester, MenuState(status: status));

          // Act
          await tester.tap(find.text(l10n.retry));
          await tester.pump();

          // Assert
          verify(() => bloc.add(const MenuRetried())).called(1);
        });
      }
    });

    group('sections', () {
      testWidgets('should show the sections in the bloc order when it has '
          'content', (tester) async {
        // Arrange
        useTallScreen(tester);
        final state = _content([
          MealsSection([_meal('m1')], const []),
          BestSellersSection([_item('b1')]),
          _category('بيتزا', [_item('p1')]),
          _category('فطير', [_item('f1')]),
        ]);

        // Act
        await pump(tester, state);

        // Assert
        expect(headerTitles(tester), [
          'الوجبات',
          'الأكثر طلبا',
          'بيتزا',
          'فطير',
        ]);
      });

      testWidgets('should draw a card or row for each entry when it has '
          'content', (tester) async {
        // Arrange
        useTallScreen(tester);
        final state = _content([
          MealsSection([_meal('m1'), _meal('m2')], const []),
          BestSellersSection([_item('b1'), _item('b2'), _item('b3')]),
          _category('بيتزا', [_item('p1'), _item('p2')]),
        ]);

        // Act
        await pump(tester, state);

        // Assert
        expect(find.byType(MealCard), findsNWidgets(2));
        expect(find.byType(BestSellerCard), findsNWidgets(3));
        expect(find.byType(MenuItemRow), findsNWidgets(2));
        expect(find.byKey(const ValueKey('p2')), findsOneWidget);
      });

      for (final status in [
        ViewStatus.initial,
        ViewStatus.loading,
        ViewStatus.empty,
        ViewStatus.offlineEmpty,
        ViewStatus.error,
      ]) {
        testWidgets('should show no section when the status is $status', (
          tester,
        ) async {
          // Arrange
          final state = MenuState(
            status: status,
            sections: [
              _category('بيتزا', [_item('p1')]),
            ],
          );

          // Act
          await pump(tester, state);

          // Assert
          expect(find.byType(CustomScrollView), findsNothing);
          expect(find.byType(MenuSectionHeader), findsNothing);
        });
      }

      for (final status in [ViewStatus.refreshing, ViewStatus.offlineCached]) {
        testWidgets('should keep the sections when the status is $status', (
          tester,
        ) async {
          // Arrange
          final state = MenuState(
            status: status,
            sections: [
              _category('بيتزا', [_item('p1')]),
            ],
          );

          // Act
          await pump(tester, state);

          // Assert
          expect(headerTitles(tester), ['بيتزا']);
        });
      }

      testWidgets('should show the new sections when the menu changes', (
        tester,
      ) async {
        // Arrange
        final first = _content([
          _category('بيتزا', [_item('p1')]),
        ]);
        final next = _content([
          _category('فطير', [_item('f1'), _item('f2')]),
        ]);
        await pump(tester, first, changes: Stream.value(next));

        // Act
        await tester.pump();

        // Assert
        expect(headerTitles(tester), ['فطير']);
        expect(find.byType(MenuItemRow), findsNWidgets(2));
      });

      testWidgets('should read the title and count as one heading when a '
          'section has a count', (tester) async {
        // Arrange
        final handle = tester.ensureSemantics();
        final state = _content([
          _category('بيتزا', [_item('p1'), _item('p2')]),
        ]);

        // Act
        await pump(tester, state);

        // Assert
        expect(
          tester.getSemantics(
            find.descendant(
              of: find.byType(MenuSectionHeader),
              matching: find.text('بيتزا'),
            ),
          ),
          isSemantics(label: 'بيتزا\nصنفان', isHeader: true),
        );
        handle.dispose();
      });
    });

    group('section tabs', () {
      testWidgets('should show one tab per section in the bloc order when it '
          'has content', (tester) async {
        // Arrange
        final state = _content([
          MealsSection([_meal('m1')], const []),
          BestSellersSection([_item('b1')]),
          _category('بيتزا', [_item('p1')]),
        ]);

        // Act
        await pump(tester, state);

        // Assert
        expect(
          [
            for (final t in tester.widgetList<Text>(
              find.descendant(
                of: find.byType(TabBar),
                matching: find.byType(Text),
              ),
            ))
              t.data,
          ],
          ['الوجبات', 'الأكثر طلبا', 'بيتزا'],
        );
        expect(tabsOf(tester).index, 0);
      });

      testWidgets('should scroll the third section to the top when its tab '
          'is tapped', (tester) async {
        // Arrange
        await pump(tester, _content(_tabsMenu()));

        // Act
        await tester.tap(tab('حلو'));
        await tester.pumpAndSettle();

        // Assert
        expect(sectionGap(tester, 'حلو'), closeTo(0, 0.5));
        expect(tabsOf(tester).index, 2);
      });

      testWidgets('should jump to the section in one frame when animations '
          'are off', (tester) async {
        // Arrange
        await pump(tester, _content(_tabsMenu()), reduceMotion: true);

        // Act
        await tester.tap(tab('حلو'));
        await tester.pump();

        // Assert
        expect(sectionGap(tester, 'حلو'), closeTo(0, 0.5));
      });

      testWidgets('should make the section at the top the active tab when the '
          'list is dragged', (tester) async {
        // Arrange
        await pump(tester, _content(_tabsMenu()));

        // Act
        await dragList(tester, -(sectionGap(tester, 'فطير') + 100));

        // Assert
        expect(tabsOf(tester).index, 1);
      });

      testWidgets('should make the last tab active when the list reaches its '
          'end', (tester) async {
        // Arrange: the short last section never reaches the top.
        await pump(
          tester,
          _content([
            _category('بيتزا', _items(20, prefix: 'p')),
            _category('فطير', _items(1, prefix: 'f')),
          ]),
        );

        // Act
        await dragList(tester, -10000);

        // Assert
        expect(sectionGap(tester, 'فطير'), greaterThan(0));
        expect(tabsOf(tester).index, 1);
      });

      /// Taps the third tab and stops its scroll halfway, inside the second
      /// section; returns the offset there.
      Future<double> tapThirdTabHalfway(WidgetTester tester) async {
        await pump(tester, _content(_tabsMenu()));
        await tester.tap(tab('حلو'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        return listOf(tester).offset;
      }

      testWidgets('should stay where the drag left it when the list is '
          'dragged during a tab scroll', (tester) async {
        // Arrange
        final midway = await tapThirdTabHalfway(tester);

        // Act
        await dragList(tester, 100);

        // Assert
        expect(listOf(tester).offset, closeTo(midway - 100, 0.5));
      });

      testWidgets('should move the active tab with the scroll again when the '
          'list is dragged during a tab scroll', (tester) async {
        // Arrange
        await tapThirdTabHalfway(tester);

        // Act
        await dragList(tester, 100);

        // Assert
        expect(tabsOf(tester).index, 1);
      });

      testWidgets('should never build a row in the middle of the gap when a '
          'far tab is tapped', (tester) async {
        // Arrange
        await pump(tester, _content(_farMenu()));
        final middle = find.text('صنف p20', skipOffstage: false);
        var built = false;

        // Act
        await tester.tap(tab('حلو'));
        for (var frame = 0; frame < 60; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          built = built || middle.evaluate().isNotEmpty;
        }

        // Assert
        expect(built, isFalse);
      });

      testWidgets('should land the far section at the top when a far tab '
          'down is tapped', (tester) async {
        // Arrange
        await pump(tester, _content(_farMenu()));

        // Act
        await tester.tap(tab('حلو'));
        await tester.pumpAndSettle();

        // Assert
        expect(sectionGap(tester, 'حلو'), closeTo(0, 0.5));
        expect(tabsOf(tester).index, 2);
      });

      testWidgets('should land the first section at the top when a far tab '
          'up is tapped', (tester) async {
        // Arrange
        await pump(tester, _content(_farMenu()));
        await tester.tap(tab('حلو'));
        await tester.pumpAndSettle();

        // Act
        await tester.tap(tab('الوجبات'));
        await tester.pumpAndSettle();

        // Assert
        expect(sectionGap(tester, 'الوجبات'), closeTo(0, 0.5));
        expect(tabsOf(tester).index, 0);
      });

      testWidgets('should still animate after the first frame when a far tab '
          'is tapped', (tester) async {
        // Arrange
        await pump(tester, _content(_farMenu()));

        // Act
        await tester.tap(tab('حلو'));
        await tester.pump();
        final firstFrame = listOf(tester).offset;
        await tester.pumpAndSettle();

        // Assert
        expect(firstFrame, lessThan(listOf(tester).offset - 0.5));
      });

      testWidgets('should keep the tab controller and the scroll offset when '
          'the menu changes with the same tab count', (tester) async {
        // Arrange
        final changes = StreamController<MenuState>();
        addTearDown(changes.close);
        await pump(tester, _content(_tabsMenu()), changes: changes.stream);
        await dragList(tester, -(sectionGap(tester, 'فطير') + 100));
        final tabs = tabsOf(tester);
        final offset = listOf(tester).offset;

        // Act
        changes.add(
          _content([
            _category('بيتزا', _items(2, prefix: 'p')),
            _category('فطير', _items(20, prefix: 'f')),
            _category('حلو', _items(21, prefix: 'h')),
          ]),
        );
        await tester.pump();
        await tester.pump();

        // Assert
        expect(tabsOf(tester), same(tabs));
        expect(listOf(tester).offset, offset);
        expect(tabs.index, 1);
      });

      testWidgets('should use a new tab controller with the new length when '
          'the tab count changes', (tester) async {
        // Arrange
        final changes = StreamController<MenuState>();
        addTearDown(changes.close);
        await pump(tester, _content(_tabsMenu()), changes: changes.stream);
        final old = tabsOf(tester);

        // Act
        changes.add(_content(_tabsMenu().take(2).toList()));
        await tester.pump();
        await tester.pump();

        // Assert
        expect(tabsOf(tester), isNot(same(old)));
        expect(tabsOf(tester).length, 2);
      });

      testWidgets('should keep the active tab in range when the active last '
          'section is removed', (tester) async {
        // Arrange
        final changes = StreamController<MenuState>();
        addTearDown(changes.close);
        await pump(tester, _content(_tabsMenu()), changes: changes.stream);
        await tester.tap(tab('حلو'));
        await tester.pumpAndSettle();

        // Act
        changes.add(_content(_tabsMenu().take(2).toList()));
        await tester.pumpAndSettle();

        // Assert
        expect(tester.takeException(), isNull);
        expect(tabsOf(tester).index, 1);
      });
    });

    group('opening at a category', () {
      /// Pumps [MenuPage] at `/menu` of a router that gives it the `category`
      /// of the address, over a menu bloc in [initial] then [changes], opens
      /// [category] (plain `/menu` when null) and returns the router. Frames
      /// are left to the test: the loading shimmer never settles.
      Future<GoRouter> pumpAt(
        WidgetTester tester, {
        required MenuState initial,
        String? category,
        Stream<MenuState> changes = const Stream.empty(),
        bool reduceMotion = false,
      }) async {
        final bloc = mockMenuBloc(initial: initial, changes: changes);
        final router = GoRouter(
          initialLocation: _menuAt(category),
          routes: [
            GoRoute(
              path: AppRoutes.menu,
              name: AppRoutes.menuName,
              builder: (context, state) => BlocProvider<MenuBloc>.value(
                value: bloc,
                child: MenuPage(
                  initialCategoryId: state.uri.queryParameters['category'],
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<CartBloc>.value(value: mockCartBloc()),
              BlocProvider<AppConfigBloc>.value(value: mockAppConfigBloc()),
            ],
            child: MaterialApp.router(
              theme: HikaTheme.light(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(disableAnimations: reduceMotion),
                child: child!,
              ),
              locale: const Locale('ar'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        return router;
      }

      /// A menu stream the test feeds by hand.
      StreamController<MenuState> menuChanges() {
        final changes = StreamController<MenuState>();
        addTearDown(changes.close);
        return changes;
      }

      for (final (name, category, index) in [
        ('next', 'فطير', 1),
        ('last', 'حلو', 2),
      ]) {
        testWidgets('should land on the $name section when the page opens at '
            'its category', (tester) async {
          // Arrange + Act
          await pumpAt(
            tester,
            initial: _content(_tabsMenu()),
            category: category,
          );
          await tester.pumpAndSettle();

          // Assert
          expect(sectionGap(tester, category), closeTo(0, 0.5));
          expect(tabsOf(tester).index, index);
        });
      }

      testWidgets('should land on the section when its category is many '
          'screens down', (tester) async {
        // Arrange + Act
        await pumpAt(tester, initial: _content(_farMenu()), category: 'حلو');
        await tester.pumpAndSettle();

        // Assert
        expect(sectionGap(tester, 'حلو'), closeTo(0, 0.5));
        expect(tabsOf(tester).index, 2);
      });

      testWidgets('should stand on the section in the first frame when the '
          'page opens at a far category', (tester) async {
        // Arrange + Act: one frame only.
        await pumpAt(tester, initial: _content(_farMenu()), category: 'حلو');

        // Assert
        expect(sectionGap(tester, 'حلو'), closeTo(0, 0.5));
      });

      testWidgets('should stand on the section in the next frame with no '
          'animation when the menu is already on screen', (tester) async {
        // Arrange
        final router = await pumpAt(tester, initial: _content(_farMenu()));
        await tester.pumpAndSettle();

        // Act
        router.go(_menuAt('حلو'));
        await tester.pump();

        // Assert
        expect(sectionGap(tester, 'حلو'), closeTo(0, 0.5));
        expect(tabsOf(tester).index, 2);
        expect(tester.hasRunningAnimations, isFalse);
      });

      testWidgets('should stand on the newer section when a second category '
          'is opened right after the first', (tester) async {
        // Arrange
        final router = await pumpAt(tester, initial: _content(_farMenu()));
        await tester.pumpAndSettle();
        router.go(_menuAt('بيتزا'));
        await tester.pump();

        // Act
        router.go(_menuAt('حلو'));
        await tester.pump();

        // Assert
        expect(sectionGap(tester, 'حلو'), closeTo(0, 0.5));
        expect(tabsOf(tester).index, 2);
      });

      testWidgets('should keep the list where it is dragged after it opened '
          'at a category', (tester) async {
        // Arrange
        await pumpAt(tester, initial: _content(_tabsMenu()), category: 'فطير');
        await tester.pumpAndSettle();
        final landed = listOf(tester).offset;

        // Act
        await dragList(tester, 100);
        await tester.pumpAndSettle();

        // Assert
        expect(listOf(tester).offset, lessThan(landed - 50));
      });

      testWidgets('should stay on the section when a category is opened '
          'during a fling', (tester) async {
        // Arrange
        final router = await pumpAt(tester, initial: _content(_farMenu()));
        await tester.pumpAndSettle();
        await tester.fling(
          find.byType(CustomScrollView),
          const Offset(0, -600),
          3000,
        );
        await tester.pump(const Duration(milliseconds: 50));

        // Act
        router.go(_menuAt('حلو'));
        await tester.pumpAndSettle();

        // Assert
        expect(sectionGap(tester, 'حلو'), closeTo(0, 0.5));
      });

      testWidgets('should stay on the section when a category is opened '
          'during a tab tap scroll', (tester) async {
        // Arrange
        final router = await pumpAt(tester, initial: _content(_tabsMenu()));
        await tester.pumpAndSettle();
        await tester.tap(tab('حلو'));
        await tester.pump(const Duration(milliseconds: 30));

        // Act
        router.go(_menuAt('فطير'));
        await tester.pumpAndSettle();

        // Assert
        expect(sectionGap(tester, 'فطير'), closeTo(0, 0.5));
        expect(tabsOf(tester).index, 1);
      });

      testWidgets('should move the tab bar to the tab with no slide when the '
          'tab is off screen', (tester) async {
        // Arrange: more tabs than the bar shows, the last one off screen.
        final router = await pumpAt(
          tester,
          initial: _content([
            for (var i = 0; i < 12; i++)
              _category('قسم طويل $i', _items(12, prefix: 'c$i')),
          ]),
        );
        await tester.pumpAndSettle();
        final bar = find.descendant(
          of: find.byType(TabBar),
          matching: find.byType(Scrollable),
        );

        // Act
        router.go(_menuAt('قسم طويل 11'));
        await tester.pump();

        // Assert
        expect(tester.hasRunningAnimations, isFalse);
        expect(tester.state<ScrollableState>(bar).position.pixels, isNonZero);
      });

      testWidgets('should stay at the top when the page opens with no '
          'category', (tester) async {
        // Arrange + Act
        await pumpAt(tester, initial: _content(_tabsMenu()));
        await tester.pumpAndSettle();

        // Assert
        expect(listOf(tester).offset, 0);
        expect(tabsOf(tester).index, 0);
      });

      testWidgets('should go to plain /menu when a category was opened', (
        tester,
      ) async {
        // Arrange + Act
        final router = await pumpAt(
          tester,
          initial: _content(_tabsMenu()),
          category: 'فطير',
        );
        await tester.pumpAndSettle();

        // Assert
        expect(router.state.uri.toString(), AppRoutes.menu);
      });

      testWidgets('should jump to the section with no animation when '
          'animations are off', (tester) async {
        // Arrange
        final router = await pumpAt(
          tester,
          initial: _content(_tabsMenu()),
          reduceMotion: true,
        );
        await tester.pumpAndSettle();

        // Act: one frame takes the category, the next shows the jump.
        router.go(_menuAt('حلو'));
        await tester.pump();
        await tester.pump();

        // Assert
        expect(sectionGap(tester, 'حلو'), closeTo(0, 0.5));
      });

      testWidgets('should land on the section when the menu loads after the '
          'page opened', (tester) async {
        // Arrange
        final changes = menuChanges();
        await pumpAt(
          tester,
          initial: const MenuState(status: ViewStatus.loading),
          category: 'حلو',
          changes: changes.stream,
        );
        await tester.pump(const Duration(seconds: 1));

        // Act
        changes.add(_content(_tabsMenu()));
        await tester.pumpAndSettle();

        // Assert
        expect(sectionGap(tester, 'حلو'), closeTo(0, 0.5));
      });

      testWidgets('should land on the section when the menu loads after an '
          'error', (tester) async {
        // Arrange
        final changes = menuChanges();
        await pumpAt(
          tester,
          initial: const MenuState(status: ViewStatus.error),
          category: 'حلو',
          changes: changes.stream,
        );
        await tester.pumpAndSettle();

        // Act
        changes.add(_content(_tabsMenu()));
        await tester.pumpAndSettle();

        // Assert
        expect(sectionGap(tester, 'حلو'), closeTo(0, 0.5));
      });

      testWidgets('should stay at the top when the menu comes back from an '
          'error after the category was opened', (tester) async {
        // Arrange
        final changes = menuChanges();
        await pumpAt(
          tester,
          initial: _content(_tabsMenu()),
          category: 'حلو',
          changes: changes.stream,
        );
        await tester.pumpAndSettle();
        changes.add(const MenuState(status: ViewStatus.error));
        await tester.pumpAndSettle();

        // Act
        changes.add(_content(_tabsMenu()));
        await tester.pumpAndSettle();

        // Assert
        expect(listOf(tester).offset, 0);
      });

      testWidgets('should keep the offset when the menu changes after the '
          'category was opened', (tester) async {
        // Arrange
        final changes = menuChanges();
        await pumpAt(
          tester,
          initial: _content(_tabsMenu()),
          category: 'فطير',
          changes: changes.stream,
        );
        await tester.pumpAndSettle();
        await dragList(tester, -200);
        final offset = listOf(tester).offset;

        // Act
        changes.add(
          _content([
            _category('بيتزا', _items(2, prefix: 'p')),
            _category('فطير', _items(20, prefix: 'f')),
            _category('حلو', _items(21, prefix: 'h')),
          ]),
        );
        await tester.pumpAndSettle();

        // Assert
        expect(listOf(tester).offset, offset);
      });

      testWidgets('should go back to the top when the category is not on the '
          'menu', (tester) async {
        // Arrange
        final router = await pumpAt(
          tester,
          initial: _content(_tabsMenu()),
          category: 'حلو',
        );
        await tester.pumpAndSettle();

        // Act
        router.go(_menuAt('مشروبات'));
        await tester.pumpAndSettle();

        // Assert
        expect(listOf(tester).offset, 0);
        expect(tabsOf(tester).index, 0);
      });

      testWidgets('should land on the section again when its category is '
          'opened twice', (tester) async {
        // Arrange: the list is left inside the section, its tab still active.
        final router = await pumpAt(
          tester,
          initial: _content(_tabsMenu()),
          category: 'فطير',
        );
        await tester.pumpAndSettle();
        await dragList(tester, -200);

        // Act
        router.go(_menuAt('فطير'));
        await tester.pumpAndSettle();

        // Assert
        expect(sectionGap(tester, 'فطير'), closeTo(0, 0.5));
        expect(tabsOf(tester).index, 1);
      });
    });

    group('category count', () {
      for (final (count, text) in [
        (1, 'صنف واحد'),
        (2, 'صنفان'),
        (5, '5 أصناف'),
        (13, '13 صنفا'),
        (100, '100 صنف'),
      ]) {
        testWidgets('should show $text when the category has $count items', (
          tester,
        ) async {
          // Arrange
          final state = _content([_category('بيتزا', _items(count))]);

          // Act
          await pump(tester, state);

          // Assert
          expect(headerText('بيتزا', text), findsOneWidget);
        });
      }

      testWidgets('should count sold out items too when some are sold out', (
        tester,
      ) async {
        // Arrange
        final state = _content([
          _category('بيتزا', [_item('p1'), _item('p2', soldOut: true)]),
        ]);

        // Act
        await pump(tester, state);

        // Assert
        expect(headerText('بيتزا', 'صنفان'), findsOneWidget);
      });
    });

    group('meals count', () {
      for (final (count, text) in [
        (1, 'وجبة واحدة'),
        (2, 'وجبتان'),
        (3, '3 وجبات'),
      ]) {
        testWidgets('should show $text when there are $count meals', (
          tester,
        ) async {
          // Arrange
          final state = _content([
            MealsSection([
              for (var i = 0; i < count; i++) _meal('m$i'),
            ], const []),
          ]);

          // Act
          await pump(tester, state);

          // Assert
          expect(headerText('الوجبات', text), findsOneWidget);
        });
      }
    });

    group('best sellers', () {
      testWidgets('should show the title alone when it has items', (
        tester,
      ) async {
        // Arrange
        final state = _content([
          BestSellersSection([_item('b1'), _item('b2')]),
        ]);

        // Act
        await pump(tester, state);

        // Assert
        final header = find.widgetWithText(MenuSectionHeader, 'الأكثر طلبا');
        expect(
          find.descendant(of: header, matching: find.byType(Text)),
          findsOneWidget,
        );
      });
    });

    group('best sellers under meals', () {
      List<String> tabLabels(WidgetTester tester) => [
        for (final t in tester.widgetList<Text>(
          find.descendant(of: find.byType(TabBar), matching: find.byType(Text)),
        ))
          t.data!,
      ];

      /// Meals with best sellers under them, then a category taller than the
      /// screen, so the best sellers header can reach the top of the list.
      List<MenuSection> mealsWithBestSellers() => [
        MealsSection([_meal('m1')], [_item('b1')]),
        _category('بيتزا', _items(20, prefix: 'p')),
      ];

      testWidgets('should show no الأكثر طلبا tab when the meals section has '
          'best sellers', (tester) async {
        // Act
        await pump(tester, _content(mealsWithBestSellers()));

        // Assert
        expect(tabLabels(tester), ['الوجبات', 'بيتزا']);
      });

      testWidgets('should show the الأكثر طلبا header and card under the meals '
          'when the meals section has best sellers', (tester) async {
        // Arrange
        useTallScreen(tester);

        // Act
        await pump(tester, _content(mealsWithBestSellers()));

        // Assert
        expect(headerTitles(tester), ['الوجبات', 'الأكثر طلبا', 'بيتزا']);
        expect(find.byType(MealCard), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is BestSellerCard && w.key == const ValueKey('b1'),
          ),
          findsOneWidget,
        );
      });

      testWidgets('should show no الأكثر طلبا header when the meals section '
          'has no best sellers', (tester) async {
        // Act
        await pump(
          tester,
          _content([
            MealsSection([_meal('m1')], const []),
            _category('بيتزا', [_item('p1')]),
          ]),
        );

        // Assert
        expect(headerTitles(tester), ['الوجبات', 'بيتزا']);
        expect(find.byType(BestSellerCard), findsNothing);
      });

      testWidgets('should keep الوجبات active when the best sellers row is at '
          'the top', (tester) async {
        // Arrange
        await pump(tester, _content(mealsWithBestSellers()));

        // Act
        await dragList(tester, -(sectionGap(tester, 'الأكثر طلبا') + 10));

        // Assert
        expect(sectionGap(tester, 'الأكثر طلبا'), lessThan(0));
        expect(sectionGap(tester, 'بيتزا'), greaterThan(0));
        expect(tabsOf(tester).index, 0);
      });

      testWidgets('should show a الأكثر طلبا tab when there are no meals', (
        tester,
      ) async {
        // Act
        await pump(
          tester,
          _content([
            BestSellersSection([_item('b1')]),
            _category('بيتزا', [_item('p1')]),
          ]),
        );

        // Assert
        expect(tabLabels(tester), ['الأكثر طلبا', 'بيتزا']);
      });
    });

    group('sold out line', () {
      testWidgets('should show the line when every item is sold out', (
        tester,
      ) async {
        // Arrange
        final state = _content([
          _category('بيتزا', [
            _item('p1', soldOut: true),
            _item('p2', soldOut: true),
          ]),
        ]);

        // Act
        await pump(tester, state);

        // Assert
        expect(headerText('بيتزا', l10n.menuCategorySoldOut), findsOneWidget);
      });

      testWidgets('should not show the line when one item is left', (
        tester,
      ) async {
        // Arrange
        final state = _content([
          _category('بيتزا', [_item('p1'), _item('p2', soldOut: true)]),
        ]);

        // Act
        await pump(tester, state);

        // Assert
        expect(find.text(l10n.menuCategorySoldOut), findsNothing);
      });
    });

    group('opening details', () {
      setUpAll(() => registerFallbackValue(const CartUserChanged(null)));

      /// Pumps [MenuPage] at `/` of a router whose item and meal pages show
      /// the pushed id, over [cart], and returns the router.
      Future<GoRouter> pumpRouted(
        WidgetTester tester,
        List<MenuSection> sections, {
        CartBloc? cart,
      }) async {
        useTallScreen(tester);
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => BlocProvider<MenuBloc>.value(
                value: mockMenuBloc(initial: _content(sections)),
                child: const MenuPage(),
              ),
            ),
            GoRoute(
              path: AppRoutes.item,
              name: AppRoutes.itemName,
              builder: (context, state) =>
                  Text('item ${state.pathParameters['id']}'),
            ),
            GoRoute(
              path: AppRoutes.meal,
              name: AppRoutes.mealName,
              builder: (context, state) =>
                  Text('meal ${state.pathParameters['id']}'),
            ),
            GoRoute(
              path: AppRoutes.search,
              name: AppRoutes.searchName,
              builder: (context, state) => const Text('search'),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<CartBloc>.value(value: cart ?? mockCartBloc()),
              BlocProvider<AppConfigBloc>.value(value: mockAppConfigBloc()),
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
        await tester.pumpAndSettle();
        return router;
      }

      String pathOf(GoRouter router) => router.state.uri.path;

      Finder plusIn(String id) => find.descendant(
        of: find.byKey(ValueKey(id)),
        matching: find.byType(HikaIconButton),
      );

      const sized = MenuItem(
        id: 'i1',
        categoryId: 'cat',
        name: 'صنف i1',
        sizes: [
          ItemSize(key: SizeKey.small, price: 100, soldOut: false),
          ItemSize(key: SizeKey.large, price: 140, soldOut: false),
        ],
        isBestSeller: false,
        isNew: false,
        soldOut: false,
      );

      const flavored = MenuItem(
        id: 'i2',
        categoryId: 'cat',
        name: 'صنف i2',
        price: 100,
        flavors: FlavorGroup(
          count: 2,
          options: [
            FlavorOption(id: 'f1', name: 'فراولة'),
            FlavorOption(id: 'f2', name: 'مانجو'),
          ],
        ),
        isBestSeller: false,
        isNew: false,
        soldOut: false,
      );

      testWidgets('should push /search when the search button is tapped', (
        tester,
      ) async {
        // Arrange
        final router = await pumpRouted(tester, [
          _category('بيتزا', [_item('i1')]),
        ]);

        // Act
        await tester.tap(find.bySemanticsLabel(l10n.searchInMenu));
        await tester.pumpAndSettle();

        // Assert
        expect(pathOf(router), '/search');
        expect(find.text('search'), findsOneWidget);
      });

      testWidgets('should push /item/i1 when the row is tapped', (
        tester,
      ) async {
        // Arrange
        final router = await pumpRouted(tester, [
          _category('بيتزا', [_item('i1')]),
        ]);

        // Act
        await tester.tap(find.byKey(const ValueKey('i1')));
        await tester.pumpAndSettle();

        // Assert
        expect(pathOf(router), '/item/i1');
        expect(find.text('item i1'), findsOneWidget);
      });

      testWidgets('should push the item page when a sold out row is tapped', (
        tester,
      ) async {
        // Arrange
        final router = await pumpRouted(tester, [
          _category('بيتزا', [_item('i1', soldOut: true)]),
        ]);

        // Act
        await tester.tap(find.byKey(const ValueKey('i1')));
        await tester.pumpAndSettle();

        // Assert
        expect(pathOf(router), '/item/i1');
      });

      testWidgets('should push /item/b1 when a best seller card is tapped', (
        tester,
      ) async {
        // Arrange
        final router = await pumpRouted(tester, [
          BestSellersSection([_item('b1')]),
        ]);

        // Act
        await tester.tap(find.byKey(const ValueKey('b1')));
        await tester.pumpAndSettle();

        // Assert
        expect(pathOf(router), '/item/b1');
      });

      testWidgets('should push the item page and add no cart line when the '
          'sized plus is tapped', (tester) async {
        // Arrange
        final cart = mockCartBloc();
        final router = await pumpRouted(tester, [
          _category('بيتزا', [sized]),
        ], cart: cart);

        // Act
        await tester.tap(find.bySemanticsLabel(l10n.menuChooseSize('صنف i1')));
        await tester.pumpAndSettle();

        // Assert
        expect(pathOf(router), '/item/i1');
        verifyNever(() => cart.add(any(that: isA<CartLineAdded>())));
      });

      testWidgets('should label the plus choose flavors when a one size item '
          'has flavors', (tester) async {
        // Arrange + Act
        await pumpRouted(tester, [
          _category('حلو', [flavored]),
        ]);

        // Assert
        expect(
          find.bySemanticsLabel(l10n.menuChooseFlavors('صنف i2')),
          findsOneWidget,
        );
      });

      testWidgets('should push /item/i2 when the flavors plus is tapped', (
        tester,
      ) async {
        // Arrange
        final router = await pumpRouted(tester, [
          _category('حلو', [flavored]),
        ]);

        // Act
        await tester.tap(plusIn('i2'));
        await tester.pumpAndSettle();

        // Assert
        expect(pathOf(router), '/item/i2');
      });

      testWidgets('should show the quick add when the item is simple', (
        tester,
      ) async {
        // Arrange + Act
        await pumpRouted(tester, [
          _category('بيتزا', [_item('i1')]),
          BestSellersSection([_item('b1')]),
        ]);

        // Assert
        for (final id in ['i1', 'b1']) {
          expect(
            find.descendant(
              of: find.byKey(ValueKey(id)),
              matching: find.byType(QuickAddButton),
            ),
            findsOneWidget,
          );
        }
      });

      testWidgets('should push /meal/m1 when the meal plus is tapped', (
        tester,
      ) async {
        // Arrange
        final router = await pumpRouted(tester, [
          MealsSection([_meal('m1')], const []),
        ]);

        // Act
        await tester.tap(
          find.bySemanticsLabel(l10n.menuChooseMealParts('وجبة m1')),
        );
        await tester.pumpAndSettle();

        // Assert
        expect(pathOf(router), '/meal/m1');
        expect(find.text('meal m1'), findsOneWidget);
      });

      testWidgets('should push /meal/m1 when the meal card is tapped', (
        tester,
      ) async {
        // Arrange
        final router = await pumpRouted(tester, [
          MealsSection([_meal('m1')], const []),
        ]);

        // Act
        await tester.tap(find.text('وجبة m1').last);
        await tester.pumpAndSettle();

        // Assert
        expect(pathOf(router), '/meal/m1');
      });

      testWidgets('should push /item/i1 when a screen reader taps the row', (
        tester,
      ) async {
        // Arrange
        final router = await pumpRouted(tester, [
          _category('بيتزا', [_item('i1')]),
        ]);

        // Act
        tester.semantics.tap(
          find.semantics.byLabel(['صنف i1', l10n.money(100)].join('\n')),
        );
        await tester.pumpAndSettle();

        // Assert
        expect(pathOf(router), '/item/i1');
      });
    });
  });
}
