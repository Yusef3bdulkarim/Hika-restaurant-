import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_search_field.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/bloc/search_bloc.dart';
import 'package:hika_app/features/menu/presentation/pages/search_page.dart';
import 'package:hika_app/features/menu/presentation/widgets/search_idle_view.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_search_bloc.dart';

MenuItem _item(String id) => MenuItem(
  id: id,
  categoryId: 'cat',
  name: 'صنف $id',
  price: 100,
  isBestSeller: true,
  isNew: false,
  soldOut: false,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  const placeholder = 'البحث في القائمة';
  const recent = ['ميكس لحوم', 'كريب'];
  const categories = [MenuCategory(id: 'c1', name: 'بيتزا', items: [])];

  setUpAll(() => registerFallbackValue(const SearchStarted()));

  /// Pumps [SearchPage] pushed over a `home` page, on a router whose item
  /// page shows the pushed id. Returns the bloc and the router.
  Future<(MockSearchBloc, GoRouter)> pump(
    WidgetTester tester, [
    SearchState state = const SearchState(),
  ]) async {
    final bloc = mockSearchBloc(initial: state);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (context, state) => const Text('home')),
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
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    unawaited(router.push(AppRoutes.search));
    await tester.pumpAndSettle();
    return (bloc, router);
  }

  TextEditingController controllerOf(WidgetTester tester) =>
      tester.widget<HikaSearchField>(find.byType(HikaSearchField)).controller;

  SearchIdleView idleView(WidgetTester tester) =>
      tester.widget<SearchIdleView>(find.byType(SearchIdleView));

  group('SearchPage', () {
    group('header', () {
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
        await pump(
          tester,
          const SearchState(recent: recent, categories: categories),
        );

        // Assert
        expect(idleView(tester).recent, recent);
        expect(idleView(tester).categories, categories);
      });

      testWidgets('should give the idle view the first 6 best sellers when '
          'there are more', (tester) async {
        // Arrange
        final items = [for (var i = 0; i < 8; i++) _item('b$i')];

        // Act
        await pump(tester, SearchState(bestSellers: items));

        // Assert
        expect(idleView(tester).bestSellers, items.take(6));
      });

      testWidgets('should keep the idle view when the query is one letter', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, const SearchState(query: 'ب', recent: recent));

        // Assert
        expect(find.byType(SearchIdleView), findsOneWidget);
        expect(find.text('كريب'), findsOneWidget);
      });

      testWidgets('should hide the idle view when the query is long enough '
          'to search', (tester) async {
        // Arrange + Act
        await pump(tester, const SearchState(query: 'بي', recent: recent));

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
          initial: const SearchState(query: 'بي', recent: recent),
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
        changes.add(const SearchState(query: 'ب', recent: recent));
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
        await pump(tester, const SearchState(recent: recent));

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
        final (bloc, _) = await pump(tester, const SearchState(recent: recent));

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
        final (bloc, _) = await pump(tester, const SearchState(recent: recent));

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
        final (bloc, _) = await pump(tester, const SearchState(recent: recent));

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
          SearchState(bestSellers: [_item('b1'), _item('b2')]),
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
          SearchState(bestSellers: [_item('b1')]),
        );

        // Act
        await tester.tap(find.text('صنف b1'));
        await tester.pumpAndSettle();

        // Assert
        verifyNever(() => bloc.add(any()));
      });
    });
  });
}
