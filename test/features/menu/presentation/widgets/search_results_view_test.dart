import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_radii.dart';
import 'package:hika_app/core/theme/hika_text_styles.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_icon_button.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/entities/search_results.dart';
import 'package:hika_app/features/menu/domain/utils/search_text.dart';
import 'package:hika_app/features/menu/presentation/widgets/highlighted_text.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_search_row.dart';
import 'package:hika_app/features/menu/presentation/widgets/menu_item_row.dart';
import 'package:hika_app/features/menu/presentation/widgets/quick_add_button.dart';
import 'package:hika_app/features/menu/presentation/widgets/search_results_view.dart';

import '../../../../helpers/mock_cart_bloc.dart';

const _width = 400.0;

MenuItem _item(String id, {bool soldOut = false}) => MenuItem(
  id: id,
  categoryId: 'cat',
  name: 'صنف $id',
  price: 100,
  isBestSeller: false,
  isNew: false,
  soldOut: soldOut,
);

MenuItem _sized(String id) => MenuItem(
  id: id,
  categoryId: 'cat',
  name: 'صنف $id',
  sizes: const [
    ItemSize(key: SizeKey.small, price: 100, soldOut: false),
    ItemSize(key: SizeKey.large, price: 140, soldOut: false),
  ],
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

Meal _meal(String id, {bool soldOut = false}) => Meal(
  id: id,
  name: 'وجبة $id',
  price: 160,
  soldOut: soldOut,
  slots: const [],
);

/// A category with [items] items, the last one sold out.
MenuCategory _category(String id, String name, {int items = 3}) => MenuCategory(
  id: id,
  name: name,
  items: [for (var i = 1; i <= items; i++) _item('$id$i', soldOut: i == items)],
);

CategoryHit _categoryHit(
  MenuCategory category, [
  List<MatchRange> ranges = const [],
]) => CategoryHit(category: category, nameRanges: ranges);

ItemHit _itemHit(MenuItem item, [List<MatchRange> ranges = const []]) =>
    ItemHit(item: item, nameRanges: ranges);

MealHit _mealHit(Meal meal) =>
    MealHit(meal: meal, nameRanges: const [], componentRanges: const []);

SearchResults _results({
  List<CategoryHit> categories = const [],
  List<ItemHit> items = const [],
  List<MealHit> meals = const [],
  List<SearchHit> soldOut = const [],
}) => SearchResults(
  categories: categories,
  items: items,
  meals: meals,
  soldOut: soldOut,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  const colors = HikaColors.light;
  const styles = HikaTextStyles.standard;
  final now = DateTime(2026, 12, 15, 13);

  const mealsTitle = 'الوجبات';
  final pizza = _category('c1', 'بيتزا');

  late List<MenuCategory> categoryTaps;
  late List<MenuItem> itemTaps;
  late List<Meal> mealTaps;

  setUp(() {
    categoryTaps = [];
    itemTaps = [];
    mealTaps = [];
  });

  /// Pumps [results] on a [_width] wide screen, tall enough for every row
  /// unless [height] says so.
  Future<void> pump(
    WidgetTester tester,
    SearchResults results, {
    double width = _width,
    double height = 1600,
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider<CartBloc>.value(
        value: mockCartBloc(),
        child: MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SearchResultsView(
              results: results,
              now: now,
              onCategoryTap: categoryTaps.add,
              onItemTap: itemTaps.add,
              onMealTap: mealTaps.add,
            ),
          ),
        ),
      ),
    );
  }

  Finder item(String id) => find.byKey(ValueKey(('item', id)));
  Finder meal(String id) => find.byKey(ValueKey(('meal', id)));

  /// The tinted box of the row of category [id], without its margins.
  Finder categoryBox(String id) => find
      .descendant(
        of: find.byKey(ValueKey(('category', id))),
        matching: find.byType(Container),
      )
      .first;

  Finder plusIn(Finder row) =>
      find.descendant(of: row, matching: find.byType(HikaIconButton));

  List<(String?, Color?)> pieces(WidgetTester tester, String text) => [
    for (final span
        in (tester.widget<Text>(find.text(text)).textSpan! as TextSpan)
            .children!
            .cast<TextSpan>())
      (span.text, span.style?.color),
  ];

  group('SearchResultsView', () {
    group('order', () {
      testWidgets('should show the categories, the items, the meals then what '
          'is sold out', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _results(
            categories: [_categoryHit(pizza)],
            items: [_itemHit(_item('i1')), _itemHit(_item('i2'))],
            meals: [_mealHit(_meal('m1'))],
            soldOut: [
              _itemHit(_item('i3', soldOut: true)),
              _mealHit(_meal('m2', soldOut: true)),
            ],
          ),
        );

        // Assert
        final tops = [
          for (final finder in [
            categoryBox('c1'),
            item('i1'),
            item('i2'),
            find.text(mealsTitle),
            meal('m1'),
            item('i3'),
            meal('m2'),
          ])
            tester.getRect(finder).top,
        ];
        expect(tops, orderedEquals([...tops]..sort()));
        expect(tops.toSet(), hasLength(7));
      });

      testWidgets('should show a row for an item and a meal when they share '
          'an id', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _results(
            soldOut: [
              _itemHit(_item('x', soldOut: true)),
              _mealHit(_meal('x', soldOut: true)),
            ],
          ),
        );

        // Assert
        expect(tester.takeException(), isNull);
        expect(item('x'), findsOneWidget);
        expect(meal('x'), findsOneWidget);
      });

      testWidgets('should end 16 over the bottom when scrolled to the end', (
        tester,
      ) async {
        // Arrange
        await pump(
          tester,
          _results(items: [for (var i = 0; i < 3; i++) _itemHit(_item('i$i'))]),
          height: 300,
        );

        // Act
        await tester.drag(find.byType(ListView), const Offset(0, -3000));
        await tester.pumpAndSettle();

        // Assert
        expect(tester.getRect(item('i2')).bottom, 300 - 16);
      });
    });

    group('category row', () {
      testWidgets('should name the whole category and count its items, the '
          'sold out ones too', (tester) async {
        // Arrange + Act
        await pump(tester, _results(categories: [_categoryHit(pizza)]));

        // Assert
        final title = tester.widget<Text>(find.text('كل أصناف بيتزا'));
        final count = tester.widget<Text>(find.text('3 أصناف'));
        expect(
          title.style,
          styles.bodySemibold.copyWith(color: colors.textPrimary),
        );
        expect(
          count.style,
          styles.caption.copyWith(color: colors.textSecondary),
        );
      });

      testWidgets('should show the match in red where it sits in the title', (
        tester,
      ) async {
        // Arrange: «بيتزا» in «ركن البيتزا».
        final hit = _categoryHit(_category('c1', 'ركن البيتزا'), const [
          (start: 6, end: 11),
        ]);

        // Act
        await pump(tester, _results(categories: [hit]));

        // Assert
        expect(pieces(tester, 'كل أصناف ركن البيتزا'), [
          ('كل أصناف ركن ال', null),
          ('بيتزا', colors.primary),
        ]);
      });

      testWidgets('should be read as one button with the title and the count', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _results(categories: [_categoryHit(pizza)]));

        // Assert
        final row = find.bySemanticsLabel('كل أصناف بيتزا\n3 أصناف');
        expect(row, findsOneWidget);
        expect(tester.getSemantics(row).flagsCollection.isButton, isTrue);
      });

      testWidgets('should call onCategoryTap with the category when tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, _results(categories: [_categoryHit(pizza)]));

        // Act
        await tester.tap(find.text('كل أصناف بيتزا'));
        await tester.pumpAndSettle();

        // Assert
        expect(categoryTaps, [pizza]);
      });

      testWidgets('should open the category when its photo is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, _results(categories: [_categoryHit(pizza)]));

        // Act
        await tester.tapAt(tester.getCenter(find.byType(HikaNetworkImage)));
        await tester.pumpAndSettle();

        // Assert
        expect(categoryTaps, [pizza]);
      });

      testWidgets('should keep touches off the photo, the row owns the tap', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _results(categories: [_categoryHit(pizza)]));

        // Assert: a failed photo is a retry button of its own.
        expect(find.byType(HikaNetworkImage), findsOneWidget);
        expect(find.byType(HikaNetworkImage).hitTestable(), findsNothing);
      });

      testWidgets('should show the photo of the category 3 from its edge', (
        tester,
      ) async {
        // Arrange
        const url = 'https://example.com/pizza.png';
        const category = MenuCategory(
          id: 'c1',
          name: 'بيتزا',
          imageUrl: url,
          items: [],
        );

        // Act
        await pump(tester, _results(categories: [_categoryHit(category)]));

        // Assert
        final photo = tester.widget<HikaNetworkImage>(
          find.byType(HikaNetworkImage),
        );
        expect((photo.url, photo.name, photo.inset), (url, 'بيتزا', 3));
      });

      testWidgets('should be a 64 high primaryTint card on the margins, 12 '
          'from the top', (tester) async {
        // Arrange + Act
        await pump(tester, _results(categories: [_categoryHit(pizza)]));

        // Assert
        final box = tester.widget<Container>(categoryBox('c1'));
        expect(
          tester.getRect(categoryBox('c1')),
          const Rect.fromLTWH(16, 12, _width - 32, 64),
        );
        expect(
          box.decoration,
          BoxDecoration(
            color: colors.primaryTint,
            borderRadius: BorderRadius.circular(HikaRadii.md),
          ),
        );
      });

      testWidgets('should put the 48 round photo at the start and the 20 '
          'chevron at the end', (tester) async {
        // Arrange + Act
        await pump(tester, _results(categories: [_categoryHit(pizza)]));

        // Assert
        final box = tester.getRect(categoryBox('c1'));
        final photo = tester.getRect(find.byType(HikaNetworkImage));
        final chevron = find.byWidgetPredicate(
          (w) => w is HikaIcon && w.icon == HikaIcons.seeAll,
        );
        expect(
          tester.widget<HikaNetworkImage>(find.byType(HikaNetworkImage)).shape,
          const HikaImageCircle(),
        );
        // RTL: the start is the right.
        expect((box.right - photo.right, photo.size), (8, const Size(48, 48)));
        expect(tester.getRect(chevron).left - box.left, 12);
        expect(tester.getSize(chevron), const Size(20, 20));
        expect(tester.widget<HikaIcon>(chevron).color, colors.primaryDeep);
      });

      testWidgets('should keep 12 between two category rows', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _results(
            categories: [
              _categoryHit(pizza),
              _categoryHit(_category('c2', 'بيتزا حلو')),
            ],
          ),
        );

        // Assert
        expect(
          tester.getRect(categoryBox('c2')).top -
              tester.getRect(categoryBox('c1')).bottom,
          12,
        );
      });

      testWidgets('should cut a long name on one line when the screen is '
          'narrow', (tester) async {
        // Arrange
        final name = 'بيتزا ' * 12;

        // Act
        await pump(
          tester,
          _results(categories: [_categoryHit(_category('c1', name))]),
          width: 320,
        );

        // Assert
        final title = tester.widget<Text>(
          find.descendant(
            of: find.byType(HighlightedText),
            matching: find.byType(Text),
          ),
        );
        expect(tester.takeException(), isNull);
        expect((title.maxLines, title.overflow), (1, TextOverflow.ellipsis));
        expect(tester.getSize(categoryBox('c1')).height, 64);
      });
    });

    group('items', () {
      testWidgets(
        'should give the row the moment and the matches of the name',
        (tester) async {
          // Arrange
          const matches = [(start: 0, end: 3)];

          // Act
          await pump(tester, _results(items: [_itemHit(_item('i1'), matches)]));

          // Assert
          final row = tester.widget<MenuItemRow>(item('i1'));
          expect((row.now, row.nameMatches), (now, matches));
        },
      );

      testWidgets('should draw a line over the first row, 12 from the top', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _results(items: [_itemHit(_item('i1'))]));

        // Assert
        final line = tester.widget<Divider>(find.byType(Divider));
        expect(line.color, colors.border);
        expect(
          tester.getRect(find.byType(Divider)),
          const Rect.fromLTWH(0, 12, _width, 1),
        );
        expect(tester.getRect(item('i1')).top, 13);
      });

      testWidgets('should call onItemTap with the item when the row is '
          'tapped', (tester) async {
        // Arrange
        final simple = _item('i1');
        await pump(tester, _results(items: [_itemHit(simple)]));

        // Act
        await tester.tap(item('i1'));

        // Assert
        expect(itemTaps, [simple]);
      });

      testWidgets('should show the quick add when the item is simple', (
        tester,
      ) async {
        // Arrange
        final simple = _item('i1');

        // Act
        await pump(tester, _results(items: [_itemHit(simple)]));

        // Assert
        final quickAdd = tester.widget<QuickAddButton>(
          find.byType(QuickAddButton),
        );
        expect((quickAdd.item, quickAdd.now), (simple, now));
      });

      testWidgets('should call onItemTap once when the plus of a sized item '
          'is tapped', (tester) async {
        // Arrange
        final sized = _sized('i1');
        await pump(tester, _results(items: [_itemHit(sized)]));

        // Act
        await tester.tap(find.bySemanticsLabel(l10n.menuChooseSize('صنف i1')));

        // Assert
        expect(itemTaps, [sized]);
      });
    });

    group('meals', () {
      testWidgets('should title the meals الوجبات as a heading', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _results(meals: [_mealHit(_meal('m1'))]));

        // Assert
        final title = find.text(mealsTitle);
        expect(
          tester.widget<Text>(title).style,
          styles.captionSemibold.copyWith(color: colors.textSecondary),
        );
        expect(tester.getSemantics(title).flagsCollection.isHeader, isTrue);
      });

      testWidgets('should put the title 16 under the items and 8 over the '
          'line of the meals', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _results(
            items: [_itemHit(_item('i1'))],
            meals: [_mealHit(_meal('m1'))],
          ),
        );

        // Assert
        final title = tester.getRect(find.text(mealsTitle));
        final line = tester.getRect(find.byType(Divider).last);
        expect(title.right, _width - 16);
        expect(title.top - tester.getRect(item('i1')).bottom, 16);
        expect(line.top - title.bottom, 8);
        expect(tester.getRect(meal('m1')).top, line.bottom);
      });

      testWidgets('should show no meals title when only other groups have '
          'rows', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _results(
            categories: [_categoryHit(pizza)],
            items: [_itemHit(_item('i1'))],
            soldOut: [_mealHit(_meal('m1', soldOut: true))],
          ),
        );

        // Assert
        expect(find.text(mealsTitle), findsNothing);
      });

      testWidgets('should give the row its hit', (tester) async {
        // Arrange
        final hit = _mealHit(_meal('m1'));

        // Act
        await pump(tester, _results(meals: [hit]));

        // Assert
        expect(tester.widget<MealSearchRow>(meal('m1')).hit, hit);
      });

      testWidgets('should call onMealTap with the meal when the row is '
          'tapped', (tester) async {
        // Arrange
        final single = _meal('m1');
        await pump(tester, _results(meals: [_mealHit(single)]));

        // Act
        await tester.tap(meal('m1'));

        // Assert
        expect(mealTaps, [single]);
      });

      testWidgets('should call onMealTap once when the plus is tapped', (
        tester,
      ) async {
        // Arrange
        final single = _meal('m1');
        await pump(tester, _results(meals: [_mealHit(single)]));

        // Act
        await tester.tap(
          find.bySemanticsLabel(l10n.menuChooseMealParts('وجبة m1')),
        );

        // Assert
        expect(mealTaps, [single]);
      });
    });

    group('sold out', () {
      testWidgets('should show no plus on the rows', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _results(
            soldOut: [
              _itemHit(_item('i1', soldOut: true)),
              _mealHit(_meal('m1', soldOut: true)),
            ],
          ),
        );

        // Assert
        expect(plusIn(item('i1')), findsNothing);
        expect(plusIn(meal('m1')), findsNothing);
      });

      testWidgets('should still open the item and the meal when tapped', (
        tester,
      ) async {
        // Arrange
        final outItem = _item('i1', soldOut: true);
        final outMeal = _meal('m1', soldOut: true);
        await pump(
          tester,
          _results(soldOut: [_itemHit(outItem), _mealHit(outMeal)]),
        );

        // Act
        await tester.tap(item('i1'));
        await tester.tap(meal('m1'));

        // Assert
        expect(itemTaps, [outItem]);
        expect(mealTaps, [outMeal]);
      });

      for (final (name, results, lastRow) in [
        ('items', _results(items: [_itemHit(_item('a'))]), item('a')),
        ('meals', _results(meals: [_mealHit(_meal('a'))]), meal('a')),
      ]) {
        testWidgets('should leave 16 over its line when it comes after $name', (
          tester,
        ) async {
          // Arrange + Act
          await pump(
            tester,
            _results(
              items: results.items,
              meals: results.meals,
              soldOut: [_itemHit(_item('i1', soldOut: true))],
            ),
          );

          // Assert
          final line = tester.getRect(find.byType(Divider).last);
          expect(line.top - tester.getRect(lastRow).bottom, 16);
          expect(tester.getRect(item('i1')).top, line.bottom);
        });
      }

      testWidgets('should leave only the 12 of the category row when nothing '
          'is available', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _results(
            categories: [_categoryHit(pizza)],
            soldOut: [_itemHit(_item('i1', soldOut: true))],
          ),
        );

        // Assert
        expect(
          tester.getRect(find.byType(Divider)).top -
              tester.getRect(categoryBox('c1')).bottom,
          12,
        );
      });

      testWidgets('should draw no line when there are only category rows', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _results(categories: [_categoryHit(pizza)]));

        // Assert
        expect(find.byType(Divider), findsNothing);
      });
    });
  });
}
