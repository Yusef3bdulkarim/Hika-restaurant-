import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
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
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_menu_bloc.dart';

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

List<MenuItem> _items(int count) => [
  for (var i = 0; i < count; i++) _item('i$i'),
];

MenuState _content(List<MenuSection> sections) =>
    MenuState(status: ViewStatus.success, sections: sections);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  /// Pumps [MenuPage] over a mock bloc and returns the bloc. One frame only:
  /// the loading shimmer never settles.
  Future<MockMenuBloc> pump(
    WidgetTester tester,
    MenuState initial, {
    Stream<MenuState> changes = const Stream.empty(),
  }) async {
    final bloc = mockMenuBloc(initial: initial, changes: changes);
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider<MenuBloc>.value(
          value: bloc,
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

  group('MenuPage', () {
    group('header', () {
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
          MealsSection([_meal('m1')]),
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
          MealsSection([_meal('m1'), _meal('m2')]),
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
          tester.getSemantics(find.text('بيتزا')),
          isSemantics(label: 'بيتزا\nصنفان', isHeader: true),
        );
        handle.dispose();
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
            MealsSection([for (var i = 0; i < count; i++) _meal('m$i')]),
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
  });
}
