import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_system_bars.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_search_field.dart';
import 'package:hika_app/core/widgets/skeleton.dart';
import 'package:hika_app/core/widgets/state_views.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/fly_to_cart.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/entities/search_results.dart';
import 'package:hika_app/features/menu/presentation/bloc/search_bloc.dart';
import 'package:hika_app/features/menu/presentation/pages/search_page.dart';
import 'package:hika_app/features/menu/presentation/widgets/menu_skeleton.dart';
import 'package:hika_app/features/menu/presentation/widgets/search_idle_view.dart';
import 'package:hika_app/features/menu/presentation/widgets/search_no_results.dart';
import 'package:hika_app/features/menu/presentation/widgets/search_results_view.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_cart_bloc.dart';
import '../../../../helpers/mock_search_bloc.dart';
import '../../../../helpers/system_bars.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

/// A signed-in account: the quick add passes the gate.
AuthBloc _signedIn() {
  final bloc = _MockAuthBloc();
  whenListen(
    bloc,
    const Stream<AuthState>.empty(),
    initialState: const AuthSignedIn(AppUser(uid: 'u1', hasProfile: true)),
  );
  return bloc;
}

MenuItem _item(String id) => MenuItem(
  id: id,
  categoryId: 'cat',
  name: 'صنف $id',
  price: 100,
  isBestSeller: true,
  isNew: false,
  soldOut: false,
);

const _sized = MenuItem(
  id: 'i2',
  categoryId: 'cat',
  name: 'صنف i2',
  sizes: [
    ItemSize(key: SizeKey.small, price: 100, soldOut: false),
    ItemSize(key: SizeKey.large, price: 140, soldOut: false),
  ],
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

/// One row of each kind: category c1, items i1 (simple) and i2 (sized),
/// meal m1.
final _results = SearchResults(
  categories: const [
    CategoryHit(
      category: MenuCategory(id: 'c1', name: 'بيتزا', items: [_sized]),
      nameRanges: [],
    ),
  ],
  items: [
    ItemHit(item: _item('i1'), nameRanges: const []),
    const ItemHit(item: _sized, nameRanges: []),
  ],
  meals: const [
    MealHit(
      meal: Meal(
        id: 'm1',
        name: 'وجبة m1',
        price: 160,
        soldOut: false,
        slots: [],
      ),
      nameRanges: [],
      componentRanges: [],
    ),
  ],
  soldOut: const [],
);

/// A state with the menu loaded: nothing on screen moves.
SearchState _ready({
  ViewStatus status = ViewStatus.success,
  String query = '',
  SearchResults results = SearchResults.empty,
  List<String> recent = const [],
  List<MenuItem> bestSellers = const [],
  List<MenuCategory> categories = const [],
}) => SearchState(
  status: status,
  query: query,
  results: results,
  recent: recent,
  bestSellers: bestSellers,
  categories: categories,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  const placeholder = 'البحث في القائمة';
  const recent = ['ميكس لحوم', 'كريب'];
  const categories = [MenuCategory(id: 'c1', name: 'بيتزا', items: [])];

  setUpAll(() {
    registerFallbackValue(const SearchStarted());
    registerFallbackValue(const CartUserChanged(null));
  });

  /// Pumps [SearchPage] pushed over a `home` page that holds the cart tab,
  /// on a router whose item and meal pages show the pushed id. Returns the
  /// bloc and the router.
  Future<(MockSearchBloc, GoRouter)> pump(
    WidgetTester tester, [
    SearchState? state,
    CartBloc? cart,
  ]) async {
    final initial = state ?? _ready();
    final bloc = mockSearchBloc(initial: initial);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Column(
            children: [
              const Text('home'),
              SizedBox(key: cartTabKey, width: 64, height: 32),
            ],
          ),
        ),
        GoRoute(
          path: AppRoutes.menu,
          name: AppRoutes.menuName,
          builder: (context, state) => const Text('menu'),
        ),
        GoRoute(
          path: AppRoutes.search,
          builder: (context, state) => BlocProvider<SearchBloc>.value(
            value: bloc,
            child: const SearchPage(),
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
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: _signedIn()),
          BlocProvider<CartBloc>.value(value: cart ?? mockCartBloc()),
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
    unawaited(router.push(AppRoutes.search));
    if (initial.status case ViewStatus.initial || ViewStatus.loading) {
      // The loading shimmer never settles: wait for the push slide only.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    } else {
      await tester.pumpAndSettle();
    }
    return (bloc, router);
  }

  TextEditingController controllerOf(WidgetTester tester) =>
      tester.widget<HikaSearchField>(find.byType(HikaSearchField)).controller;

  SearchIdleView idleView(WidgetTester tester) =>
      tester.widget<SearchIdleView>(find.byType(SearchIdleView));

  group('SearchPage', () {
    group('header', () {
      testWidgets('should ask for dark status bar icons', (tester) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(systemBarStyle(tester), HikaSystemBars.onLight);
      });

      testWidgets('should focus the field with the keyboard open when the '
          'page opens', (tester) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        final field = tester.state<EditableTextState>(
          find.byType(EditableText),
        );
        expect(field.widget.focusNode.hasFocus, isTrue);
        expect(tester.testTextInput.isVisible, isTrue);
      });

      testWidgets('should show the placeholder when nothing is typed', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(find.text(placeholder), findsOneWidget);
      });

      testWidgets('should name the field البحث في القائمة when read', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        final node = tester.getSemantics(find.byType(TextField));
        expect(node.label, startsWith(placeholder));
        expect(node.flagsCollection.isTextField, isTrue);
      });

      testWidgets('should put back before the field in a 64 high header', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        final back = tester.getRect(find.bySemanticsLabel(l10n.appBarBack));
        final field = tester.getRect(find.byType(HikaSearchField));
        final screen = tester.getSize(find.byType(SearchPage));
        // RTL: back on the right, 4 from the edge and 4 from the field.
        expect(back.right, screen.width - 4);
        expect(back.left - field.right, 4);
        expect(field.left, 16);
        expect(field.top, 8);
        expect(tester.getTopLeft(find.byType(SearchIdleView)).dy, 64);
      });

      testWidgets('should keep the header under the status bar when the '
          'screen has a top inset', (tester) async {
        // Arrange
        tester.view.devicePixelRatio = 1;
        tester.view.padding = const FakeViewPadding(top: 40);
        addTearDown(tester.view.reset);

        // Act
        await pump(tester);

        // Assert
        expect(tester.getTopLeft(find.byType(HikaSearchField)).dy, 40 + 8);
      });

      testWidgets('should send the typed text when the field changes', (
        tester,
      ) async {
        // Arrange
        final (bloc, _) = await pump(tester);

        // Act
        await tester.enterText(find.byType(TextField), 'بيتزا');

        // Assert
        verify(() => bloc.add(const SearchQueryChanged('بيتزا'))).called(1);
      });

      testWidgets('should send an empty query when the field is cleared', (
        tester,
      ) async {
        // Arrange
        final (bloc, _) = await pump(tester);
        await tester.enterText(find.byType(TextField), 'بيتزا');
        await tester.pump();

        // Act
        await tester.tap(find.bySemanticsLabel(l10n.searchClear));
        await tester.pump();

        // Assert
        verify(() => bloc.add(const SearchQueryChanged(''))).called(1);
        expect(controllerOf(tester).text, isEmpty);
      });

      testWidgets('should send SearchSubmitted when the search key is '
          'pressed', (tester) async {
        // Arrange
        final (bloc, _) = await pump(tester);
        await tester.enterText(find.byType(TextField), 'بيتزا');

        // Act
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pump();

        // Assert
        verify(() => bloc.add(const SearchSubmitted())).called(1);
      });

      testWidgets('should return to the page under it when back is tapped', (
        tester,
      ) async {
        // Arrange
        final (_, router) = await pump(tester);

        // Act
        await tester.tap(find.bySemanticsLabel(l10n.appBarBack));
        await tester.pumpAndSettle();

        // Assert
        expect(find.byType(SearchPage), findsNothing);
        expect(find.text('home'), findsOneWidget);
        expect(router.state.uri.path, '/');
      });

      testWidgets('should dispose the field controller when the page closes', (
        tester,
      ) async {
        // Arrange
        await pump(tester);
        final controller = controllerOf(tester);

        // Act
        await tester.tap(find.bySemanticsLabel(l10n.appBarBack));
        await tester.pumpAndSettle();

        // Assert
        expect(() => controller.addListener(() {}), throwsFlutterError);
      });
    });

    group('before typing', () {
      testWidgets('should give the idle view the recent searches and the '
          'categories when there is no query', (tester) async {
        // Arrange + Act
        await pump(tester, _ready(recent: recent, categories: categories));

        // Assert
        expect(idleView(tester).recent, recent);
        expect(idleView(tester).categories, categories);
      });

      testWidgets('should give the idle view the first 6 best sellers when '
          'there are more', (tester) async {
        // Arrange
        final items = [for (var i = 0; i < 8; i++) _item('b$i')];

        // Act
        await pump(tester, _ready(bestSellers: items));

        // Assert
        expect(idleView(tester).bestSellers, items.take(6));
      });

      testWidgets('should keep the idle view when the query is one letter', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _ready(query: 'ب', recent: recent));

        // Assert
        expect(find.byType(SearchIdleView), findsOneWidget);
        expect(find.text('كريب'), findsOneWidget);
      });

      testWidgets('should hide the idle view when the query is long enough '
          'to search', (tester) async {
        // Arrange + Act
        await pump(tester, _ready(query: 'بي', recent: recent));

        // Assert
        expect(find.byType(SearchIdleView), findsNothing);
        expect(find.text('كريب'), findsNothing);
      });

      testWidgets('should show the idle view again when the query gets '
          'short', (tester) async {
        // Arrange
        final changes = StreamController<SearchState>();
        addTearDown(changes.close);
        final bloc = mockSearchBloc(
          initial: _ready(query: 'بي', recent: recent),
          changes: changes.stream,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: HikaTheme.light(),
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: BlocProvider<SearchBloc>.value(
              value: bloc,
              child: const SearchPage(),
            ),
          ),
        );

        // Act
        changes.add(_ready(query: 'ب', recent: recent));
        await tester.pump();
        await tester.pump();

        // Assert
        expect(find.byType(SearchIdleView), findsOneWidget);
      });
    });

    group('recent searches', () {
      testWidgets('should fill the field with the cursor at the end when a '
          'recent search is tapped', (tester) async {
        // Arrange
        await pump(tester, _ready(recent: recent));

        // Act
        await tester.tap(find.text('ميكس لحوم'));
        await tester.pump();

        // Assert
        final value = controllerOf(tester).value;
        expect(value.text, 'ميكس لحوم');
        expect(value.selection, const TextSelection.collapsed(offset: 9));
      });

      testWidgets('should search the recent text without saving it again '
          'when it is tapped', (tester) async {
        // Arrange
        final (bloc, _) = await pump(tester, _ready(recent: recent));

        // Act
        await tester.tap(find.text('ميكس لحوم'));
        await tester.pump();

        // Assert
        verify(() => bloc.add(const SearchQueryChanged('ميكس لحوم'))).called(1);
        verifyNever(() => bloc.add(any(that: isA<SearchRecentEvent>())));
      });

      testWidgets('should send RecentSearchRemoved with the entry when its x '
          'is tapped', (tester) async {
        // Arrange
        final (bloc, _) = await pump(tester, _ready(recent: recent));

        // Act
        await tester.tap(
          find.bySemanticsLabel(l10n.searchRecentRemove('كريب')),
        );

        // Assert
        verify(() => bloc.add(const RecentSearchRemoved('كريب'))).called(1);
        verifyNever(() => bloc.add(any(that: isA<SearchQueryChanged>())));
      });

      testWidgets('should send RecentSearchesCleared when مسح الكل is tapped', (
        tester,
      ) async {
        // Arrange
        final (bloc, _) = await pump(tester, _ready(recent: recent));

        // Act
        await tester.tap(find.text(l10n.searchRecentClearAll));

        // Assert
        verify(() => bloc.add(const RecentSearchesCleared())).called(1);
      });
    });

    group('best sellers', () {
      testWidgets('should push the item page when a best seller chip is '
          'tapped', (tester) async {
        // Arrange
        final (_, router) = await pump(
          tester,
          _ready(bestSellers: [_item('b1'), _item('b2')]),
        );

        // Act
        await tester.tap(find.text('صنف b2'));
        await tester.pumpAndSettle();

        // Assert
        expect(router.state.uri.path, '/item/b2');
        expect(find.text('item b2'), findsOneWidget);
      });

      testWidgets('should not save a recent search when a best seller chip '
          'is tapped', (tester) async {
        // Arrange
        final (bloc, _) = await pump(
          tester,
          _ready(bestSellers: [_item('b1')]),
        );

        // Act
        await tester.tap(find.text('صنف b1'));
        await tester.pumpAndSettle();

        // Assert
        verifyNever(() => bloc.add(any()));
      });
    });

    group('categories', () {
      testWidgets('should go to the menu at the category when its circle is '
          'tapped', (tester) async {
        // Arrange
        final (_, router) = await pump(tester, _ready(categories: categories));

        // Act
        await tester.tap(find.byKey(const ValueKey('c1')));
        await tester.pumpAndSettle();

        // Assert: `go`, so the search page is gone.
        expect(router.state.uri.toString(), '/menu?category=c1');
        expect(router.canPop(), isFalse);
      });

      testWidgets('should not save a recent search when a category circle is '
          'tapped', (tester) async {
        // Arrange
        final (bloc, _) = await pump(tester, _ready(categories: categories));

        // Act
        await tester.tap(find.byKey(const ValueKey('c1')));
        await tester.pumpAndSettle();

        // Assert
        verifyNever(() => bloc.add(any()));
      });
    });

    group('menu states', () {
      for (final status in ViewStatus.values) {
        testWidgets('should keep the field on top when the status is $status', (
          tester,
        ) async {
          // Arrange + Act
          await pump(tester, _ready(status: status));

          // Assert
          expect(tester.getTopLeft(find.byType(HikaSearchField)).dy, 8);
        });
      }

      for (final status in [ViewStatus.initial, ViewStatus.loading]) {
        testWidgets('should show 3 shining row skeletons when the status is '
            '$status', (tester) async {
          // Arrange + Act
          await pump(tester, _ready(status: status, recent: recent));

          // Assert
          expect(
            find.descendant(
              of: find.byType(HikaShimmer),
              matching: find.byType(MenuRowSkeleton),
            ),
            findsNWidgets(3),
          );
          expect(find.byType(SearchIdleView), findsNothing);
        });
      }

      testWidgets('should start the skeletons 12 under the header with a line '
          'over them', (tester) async {
        // Arrange + Act
        await pump(tester, _ready(status: ViewStatus.loading));

        // Assert
        final box = find
            .ancestor(
              of: find.byType(MenuRowSkeleton).first,
              matching: find.byType(DecoratedBox),
            )
            .first;
        expect(tester.getTopLeft(box).dy, 64 + 12);
        expect(
          tester.widget<DecoratedBox>(box).decoration,
          BoxDecoration(
            border: Border(top: BorderSide(color: HikaColors.light.border)),
          ),
        );
      });

      testWidgets('should not scroll the skeletons when they are dragged', (
        tester,
      ) async {
        // Arrange: shorter than the 3 rows.
        tester.view.physicalSize = const Size(360, 300);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pump(tester, _ready(status: ViewStatus.loading));
        final first = find.byType(MenuRowSkeleton).first;
        final top = tester.getTopLeft(first).dy;

        // Act
        await tester.dragFrom(const Offset(180, 200), const Offset(0, -60));
        await tester.pump();

        // Assert
        expect(tester.getTopLeft(first).dy, top);
      });

      testWidgets('should show the skeletons when a text is typed before the '
          'menu loads', (tester) async {
        // Arrange + Act
        await pump(tester, _ready(status: ViewStatus.loading, query: 'بيتزا'));

        // Assert
        expect(find.byType(MenuRowSkeleton), findsNWidgets(3));
        expect(find.byType(SearchNoResults), findsNothing);
      });

      testWidgets('should show the offline screen with the menu message when '
          'there is no net and no saved menu', (tester) async {
        // Arrange + Act
        await pump(tester, _ready(status: ViewStatus.offlineEmpty));

        // Assert
        expect(find.byType(OfflineFullScreen), findsOneWidget);
        expect(find.text(l10n.menuOfflineMessage), findsOneWidget);
      });

      testWidgets('should show the error screen with the menu texts when the '
          'menu failed', (tester) async {
        // Arrange + Act
        await pump(tester, _ready(status: ViewStatus.error));

        // Assert
        expect(find.byType(ErrorFullScreen), findsOneWidget);
        expect(find.text(l10n.menuErrorTitle), findsOneWidget);
        expect(find.text(l10n.menuErrorMessage), findsOneWidget);
      });

      for (final status in [ViewStatus.offlineEmpty, ViewStatus.error]) {
        testWidgets('should send SearchRetried once when retry is tapped on '
            '$status', (tester) async {
          // Arrange
          final (bloc, _) = await pump(tester, _ready(status: status));

          // Act
          await tester.tap(find.text(l10n.retry));
          await tester.pump();

          // Assert
          verify(() => bloc.add(const SearchRetried())).called(1);
        });
      }

      for (final status in [
        ViewStatus.success,
        ViewStatus.refreshing,
        ViewStatus.offlineCached,
        ViewStatus.empty,
      ]) {
        testWidgets('should show the idle view when nothing is typed and the '
            'status is $status', (tester) async {
          // Arrange + Act
          await pump(tester, _ready(status: status, recent: recent));

          // Assert
          expect(find.byType(SearchIdleView), findsOneWidget);
        });
      }

      for (final status in [
        ViewStatus.success,
        ViewStatus.refreshing,
        ViewStatus.offlineCached,
      ]) {
        testWidgets('should show the results when the status is $status', (
          tester,
        ) async {
          // Arrange + Act
          await pump(
            tester,
            _ready(status: status, query: 'بيتزا', results: _results),
          );

          // Assert
          expect(
            tester
                .widget<SearchResultsView>(find.byType(SearchResultsView))
                .results,
            _results,
          );
          expect(find.byType(SearchNoResults), findsNothing);
        });
      }

      testWidgets('should show no results when the menu is empty and a text '
          'is typed', (tester) async {
        // Arrange + Act
        await pump(tester, _ready(status: ViewStatus.empty, query: 'بيتزا'));

        // Assert
        expect(find.byType(SearchNoResults), findsOneWidget);
      });
    });

    group('results', () {
      final found = _ready(query: 'بيتزا', results: _results);

      Finder row(String kind, String id) => find.byKey(ValueKey((kind, id)));

      testWidgets('should price the results for this moment', (tester) async {
        // Arrange + Act
        await pump(tester, found);

        // Assert
        final view = tester.widget<SearchResultsView>(
          find.byType(SearchResultsView),
        );
        expect(
          DateTime.now().difference(view.now).abs(),
          lessThan(const Duration(minutes: 1)),
        );
      });

      for (final (name, target, path) in [
        ('an item row', () => row('item', 'i1'), '/item/i1'),
        (
          'the plus of a sized item',
          () => find.bySemanticsLabel(l10n.menuChooseSize('صنف i2')),
          '/item/i2',
        ),
        ('a meal row', () => row('meal', 'm1'), '/meal/m1'),
        (
          'the plus of a meal',
          () => find.bySemanticsLabel(l10n.menuChooseMealParts('وجبة m1')),
          '/meal/m1',
        ),
      ]) {
        testWidgets('should save the search and push $path when $name is '
            'tapped', (tester) async {
          // Arrange
          final (bloc, router) = await pump(tester, found);

          // Act
          await tester.tap(target());
          await tester.pumpAndSettle();

          // Assert
          verify(() => bloc.add(const SearchResultOpened())).called(1);
          expect(router.state.uri.path, path);
        });
      }

      testWidgets('should save the search and go to the menu at the category '
          'when a category row is tapped', (tester) async {
        // Arrange
        final (bloc, router) = await pump(tester, found);

        // Act
        await tester.tap(row('category', 'c1'));
        await tester.pumpAndSettle();

        // Assert: `go`, so the search page is gone.
        verify(() => bloc.add(const SearchResultOpened())).called(1);
        expect(router.state.uri.toString(), '/menu?category=c1');
        expect(router.canPop(), isFalse);
      });

      testWidgets('should add to the cart and stay on the page when the plus '
          'of a simple item is tapped', (tester) async {
        // Arrange
        final cart = mockCartBloc();
        final (bloc, router) = await pump(tester, found, cart);

        // Act
        await tester.tap(find.bySemanticsLabel(l10n.menuAddItem('صنف i1')));
        await tester.pumpAndSettle();

        // Assert
        verify(() => cart.add(any(that: isA<CartLineAdded>()))).called(1);
        verifyNever(() => bloc.add(any()));
        expect(router.state.uri.path, AppRoutes.search);
      });

      testWidgets('should fly nothing when a simple item is added, the cart '
          'tab is under the page', (tester) async {
        // Arrange
        await pump(tester, found);
        final ovens = find.byWidgetPredicate(
          (w) => w is HikaIcon && w.icon == HikaIcons.oven,
        );
        final before = ovens.evaluate().length;

        // Act
        await tester.tap(find.bySemanticsLabel(l10n.menuAddItem('صنف i1')));
        await tester.pump();
        await tester.pump();

        // Assert: the flier of an item with no photo is an oven icon.
        expect(cartTabKey.currentContext, isNotNull);
        expect(ovens, findsNWidgets(before));
      });
    });

    group('no results', () {
      testWidgets('should name the typed text without the spaces around it', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _ready(query: '  برجر '));

        // Assert
        expect(find.text('لم نجد برجر في القائمة'), findsOneWidget);
      });

      testWidgets('should offer every best seller when there are more than '
          'the chips show', (tester) async {
        // Arrange
        final items = [for (var i = 0; i < 8; i++) _item('b$i')];

        // Act
        await pump(tester, _ready(query: 'برجر', bestSellers: items));

        // Assert
        expect(
          tester
              .widget<SearchNoResults>(find.byType(SearchNoResults))
              .bestSellers,
          items,
        );
      });

      testWidgets('should push the item page without saving the search when a '
          'card is tapped', (tester) async {
        // Arrange
        final (bloc, router) = await pump(
          tester,
          _ready(query: 'برجر', bestSellers: [_item('b1')]),
        );

        // Act
        await tester.tap(find.byKey(const ValueKey('b1')));
        await tester.pumpAndSettle();

        // Assert
        expect(router.state.uri.path, '/item/b1');
        verifyNever(() => bloc.add(any()));
      });

      testWidgets(
        'should go to the menu tab when عرض القائمة كاملة is tapped',
        (tester) async {
          // Arrange
          final (_, router) = await pump(tester, _ready(query: 'برجر'));

          // Act
          await tester.tap(find.text(l10n.searchShowFullMenu));
          await tester.pumpAndSettle();

          // Assert: `go`, so the search page is gone.
          expect(find.text('menu'), findsOneWidget);
          expect(router.canPop(), isFalse);
        },
      );
    });
  });
}
