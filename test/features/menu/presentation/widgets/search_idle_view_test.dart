import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_radii.dart';
import 'package:hika_app/core/theme/hika_text_styles.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/category_circle.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_link_button.dart';
import 'package:hika_app/core/widgets/hika_pressable.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/search_idle_view.dart';

MenuItem _item(String id, String name) => MenuItem(
  id: id,
  categoryId: 'cat',
  name: name,
  price: 100,
  isBestSeller: true,
  isNew: false,
  soldOut: false,
);

MenuCategory _category(String id, String name) =>
    MenuCategory(id: id, name: name, items: const []);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  const colors = HikaColors.light;
  const styles = HikaTextStyles.standard;

  const recentTitle = 'عمليات البحث الأخيرة';
  const clearAll = 'مسح الكل';
  const bestSellersTitle = 'الأكثر طلبا';
  const categoriesTitle = 'الأقسام';

  const recent = ['ميكس لحوم', 'كريب'];
  final bestSellers = [_item('b1', 'بيتزا مارجريتا'), _item('b2', 'فطير مشكل')];
  final categories = [_category('c1', 'بيتزا'), _category('c2', 'حلو')];

  late List<String> recentTaps;
  late List<String> recentRemovals;
  late int clears;
  late List<MenuItem> bestSellerTaps;
  late List<MenuCategory> categoryTaps;

  setUp(() {
    recentTaps = [];
    recentRemovals = [];
    clears = 0;
    bestSellerTaps = [];
    categoryTaps = [];
  });

  Future<void> pump(
    WidgetTester tester, {
    List<String> recent = const [],
    List<MenuItem> bestSellers = const [],
    List<MenuCategory> categories = const [],
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SearchIdleView(
          recent: recent,
          bestSellers: bestSellers,
          categories: categories,
          onRecentTap: recentTaps.add,
          onRecentRemoved: recentRemovals.add,
          onRecentCleared: () => clears++,
          onBestSellerTap: bestSellerTaps.add,
          onCategoryTap: categoryTaps.add,
        ),
      ),
    ),
  );

  void useNarrowScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Finder chip(String key) => find.byKey(ValueKey(key));

  Finder removeButton(String entry) =>
      find.bySemanticsLabel(l10n.searchRecentRemove(entry));

  Finder iconIn(Finder of) =>
      find.descendant(of: of, matching: find.byType(HikaIcon));

  BoxDecoration decorationOf(WidgetTester tester, Finder of) =>
      tester
              .widget<DecoratedBox>(
                find
                    .descendant(
                      of: of,
                      matching: find.byType(DecoratedBox),
                      matchRoot: true,
                    )
                    .first,
              )
              .decoration
          as BoxDecoration;

  group('SearchIdleView', () {
    group('blocks', () {
      testWidgets('should show the three blocks in order when each has data', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          recent: recent,
          bestSellers: bestSellers,
          categories: categories,
        );

        // Assert
        final tops = [
          for (final title in [recentTitle, bestSellersTitle, categoriesTitle])
            tester.getTopLeft(find.text(title)).dy,
        ];
        expect(tops, orderedEquals([...tops]..sort()));
        expect(tops.toSet(), hasLength(3));
      });

      testWidgets('should show nothing when every list is empty', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(find.byType(Text), findsNothing);
        expect(find.byType(HikaIcon), findsNothing);
      });

      testWidgets('should leave the recent block out when there is no recent '
          'search', (tester) async {
        // Arrange + Act
        await pump(tester, bestSellers: bestSellers, categories: categories);

        // Assert
        expect(find.text(recentTitle), findsNothing);
        expect(find.text(clearAll), findsNothing);
        expect(find.text(bestSellersTitle), findsOneWidget);
        expect(find.text(categoriesTitle), findsOneWidget);
      });

      testWidgets('should leave the best sellers block out when there is no '
          'best seller', (tester) async {
        // Arrange + Act
        await pump(tester, recent: recent, categories: categories);

        // Assert
        expect(find.text(bestSellersTitle), findsNothing);
        expect(find.text(recentTitle), findsOneWidget);
        expect(find.text(categoriesTitle), findsOneWidget);
      });

      testWidgets('should leave the categories block out when there is no '
          'category', (tester) async {
        // Arrange + Act
        await pump(tester, recent: recent, bestSellers: bestSellers);

        // Assert
        expect(find.text(categoriesTitle), findsNothing);
        expect(find.byType(CategoryCircle), findsNothing);
        expect(find.text(recentTitle), findsOneWidget);
        expect(find.text(bestSellersTitle), findsOneWidget);
      });

      for (final title in [recentTitle, bestSellersTitle, categoriesTitle]) {
        testWidgets('should read $title as a heading when its block shows', (
          tester,
        ) async {
          // Arrange + Act
          await pump(
            tester,
            recent: recent,
            bestSellers: bestSellers,
            categories: categories,
          );

          // Assert
          expect(
            tester.getSemantics(find.text(title)),
            isSemantics(label: title, isHeader: true),
          );
        });
      }

      testWidgets('should draw the titles in title style when shown', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          recent: recent,
          bestSellers: bestSellers,
          categories: categories,
        );

        // Assert
        for (final title in [recentTitle, bestSellersTitle, categoriesTitle]) {
          expect(
            tester.widget<Text>(find.text(title)).style,
            styles.title.copyWith(color: colors.textPrimary),
          );
        }
      });

      testWidgets('should start each title on the screen margin when shown', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          recent: recent,
          bestSellers: bestSellers,
          categories: categories,
        );

        // Assert
        final screenRight = tester.getSize(find.byType(SearchIdleView)).width;
        for (final title in [recentTitle, bestSellersTitle, categoriesTitle]) {
          expect(tester.getTopRight(find.text(title)).dx, screenRight - 16);
        }
      });

      testWidgets('should scroll when the blocks are taller than the screen', (
        tester,
      ) async {
        // Arrange
        tester.view.physicalSize = const Size(320, 200);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        // Act
        await pump(
          tester,
          recent: recent,
          bestSellers: bestSellers,
          categories: categories,
        );

        // Assert
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.byType(CategoryCircle).first,
          100,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byType(CategoryCircle).first.hitTestable(), findsWidgets);
      });

      testWidgets('should leave 16 under the last block when scrolled to the '
          'end', (tester) async {
        // Arrange
        tester.view.physicalSize = const Size(320, 200);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pump(
          tester,
          recent: recent,
          bestSellers: bestSellers,
          categories: categories,
        );

        // Act
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        position.jumpTo(position.maxScrollExtent);
        await tester.pump();

        // Assert
        expect(
          tester.getBottomLeft(find.byType(CategoryCircle).first).dy,
          200 - 16,
        );
      });
    });

    group('recent searches', () {
      testWidgets('should show a chip for each recent search in order', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, recent: recent);

        // Assert
        expect(find.text('ميكس لحوم'), findsOneWidget);
        expect(find.text('كريب'), findsOneWidget);
        // RTL: the first chip sits to the right of the second.
        expect(
          tester.getTopRight(chip('ميكس لحوم')).dx,
          greaterThan(tester.getTopRight(chip('كريب')).dx),
        );
      });

      testWidgets('should report the entry when a chip text is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, recent: recent);

        // Act
        await tester.tap(find.text('كريب'));

        // Assert
        expect(recentTaps, ['كريب']);
        expect(recentRemovals, isEmpty);
      });

      testWidgets('should report the removal alone when the x is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, recent: recent);

        // Act
        await tester.tap(removeButton('ميكس لحوم'));

        // Assert
        expect(recentRemovals, ['ميكس لحوم']);
        expect(recentTaps, isEmpty);
      });

      testWidgets('should report clear all once when مسح الكل is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, recent: recent);

        // Act
        await tester.tap(find.text(clearAll));

        // Assert
        expect(clears, 1);
        expect(recentTaps, isEmpty);
        expect(recentRemovals, isEmpty);
      });

      testWidgets('should end the مسح الكل text on the screen margin when '
          'shown', (tester) async {
        // Arrange + Act
        await pump(tester, recent: recent);

        // Assert
        expect(find.widgetWithText(HikaLinkButton, clearAll), findsOneWidget);
        expect(tester.getTopLeft(find.text(clearAll)).dx, 16);
      });

      testWidgets('should name the x as a button that removes the entry', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, recent: recent);

        // Assert
        expect(
          tester.getSemantics(removeButton('كريب')),
          matchesSemantics(
            label: 'حذف كريب من عمليات البحث',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
      });

      testWidgets('should read the chip text as its own button', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, recent: recent);

        // Assert
        expect(
          tester.getSemantics(find.text('كريب')),
          matchesSemantics(
            label: 'كريب',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
      });

      testWidgets('should draw the chip as a 48 high bordered pill', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, recent: recent);

        // Assert
        expect(tester.getSize(chip('كريب')).height, 48);
        final decoration = decorationOf(tester, chip('كريب'));
        expect(decoration.color, colors.surface);
        expect(decoration.borderRadius, BorderRadius.circular(HikaRadii.full));
        expect(decoration.border, Border.all(color: colors.borderStrong));
      });

      testWidgets('should give the chip text a 48 high touch area', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, recent: recent);

        // Assert
        final textButton = find.ancestor(
          of: find.text('كريب'),
          matching: find.byType(HikaPressable),
        );
        expect(tester.getSize(textButton).height, 48);
      });

      testWidgets('should give the x a 40 by 48 touch area with a small grey '
          'close icon', (tester) async {
        // Arrange + Act
        await pump(tester, recent: recent);

        // Assert
        expect(tester.getSize(removeButton('كريب')), const Size(40, 48));
        final icon = tester.widget<HikaIcon>(iconIn(chip('كريب')));
        expect(
          (icon.icon, icon.size, icon.color),
          (HikaIcons.close, 14, colors.textSecondary),
        );
      });

      testWidgets('should put the x after the text at the chip end', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, recent: recent);

        // Assert
        final chipRect = tester.getRect(chip('كريب'));
        // RTL: the text starts 14 from the right, the x ends on the left.
        expect(tester.getTopRight(find.text('كريب')).dx, chipRect.right - 14);
        expect(tester.getTopLeft(removeButton('كريب')).dx, chipRect.left);
      });

      testWidgets('should draw the chip text in label style on one line', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, recent: recent);

        // Assert
        final text = tester.widget<Text>(find.text('كريب'));
        expect((text.maxLines, text.overflow), (1, TextOverflow.ellipsis));
        expect(text.style, styles.label.copyWith(color: colors.textPrimary));
      });

      testWidgets('should keep the chips 8 apart, 4 under the title', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, recent: recent);

        // Assert
        final first = tester.getRect(chip('ميكس لحوم'));
        final second = tester.getRect(chip('كريب'));
        expect(first.left - second.right, 8);
        // The title row is as tall as the 48 high link beside the title.
        expect(first.top, 12 + 48 + 4);
      });

      testWidgets('should wrap to a new line 8 under when the chips do not '
          'fit', (tester) async {
        // Arrange
        useNarrowScreen(tester);
        const wide = ['بيتزا ميكس لحوم', 'فطير مشكل حلو'];

        // Act
        await pump(tester, recent: wide);

        // Assert
        final first = tester.getRect(chip(wide.first));
        final second = tester.getRect(chip(wide.last));
        expect(second.top, first.bottom + 8);
        expect(second.right, first.right);
      });

      testWidgets('should cut a long recent text inside its chip when the '
          'screen is 320 wide', (tester) async {
        // Arrange
        useNarrowScreen(tester);
        final long = 'بيتزا ميكس لحوم ' * 12;

        // Act
        await pump(tester, recent: [long]);

        // Assert
        expect(tester.takeException(), isNull);
        expect(tester.getSize(chip(long)), const Size(320 - 32, 48));
        expect(removeButton(long).hitTestable(), findsOneWidget);
      });
    });

    group('best sellers', () {
      testWidgets('should show a chip with the trend icon for each best '
          'seller', (tester) async {
        // Arrange + Act
        await pump(tester, bestSellers: bestSellers);

        // Assert
        for (final item in bestSellers) {
          expect(
            find.descendant(of: chip(item.id), matching: find.text(item.name)),
            findsOneWidget,
          );
          final icon = tester.widget<HikaIcon>(iconIn(chip(item.id)));
          expect(
            (icon.icon, icon.size, icon.color),
            (HikaIcons.trend, 16, colors.textSecondary),
          );
        }
      });

      testWidgets('should report the item when its chip is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, bestSellers: bestSellers);

        // Act
        await tester.tap(chip('b2'));

        // Assert
        expect(bestSellerTaps, [bestSellers[1]]);
      });

      testWidgets('should read the chip as one button named after the item', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, bestSellers: bestSellers);

        // Assert
        expect(
          tester.getSemantics(find.text('فطير مشكل')),
          matchesSemantics(
            label: 'فطير مشكل',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
      });

      testWidgets('should draw the chip as a 48 high muted pill', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, bestSellers: bestSellers);

        // Assert
        expect(tester.getSize(chip('b1')).height, 48);
        final box = tester.widget<Container>(
          find.descendant(of: chip('b1'), matching: find.byType(Container)),
        );
        final decoration = box.decoration! as BoxDecoration;
        expect(decoration.color, colors.surfaceMuted);
        expect(decoration.borderRadius, BorderRadius.circular(HikaRadii.full));
        expect(decoration.border, isNull);
      });

      testWidgets('should put the icon before the name, 14 inside the chip', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, bestSellers: bestSellers);

        // Assert
        final chipRect = tester.getRect(chip('b1'));
        final icon = tester.getRect(iconIn(chip('b1')));
        final name = tester.getRect(find.text('بيتزا مارجريتا'));
        // RTL: the icon is on the right, the name ends on the left.
        expect(icon.right, chipRect.right - 14);
        expect(icon.left - name.right, 6);
        expect(name.left, chipRect.left + 14);
      });

      testWidgets('should draw the name in label style on one line', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, bestSellers: bestSellers);

        // Assert
        final text = tester.widget<Text>(find.text('فطير مشكل'));
        expect((text.maxLines, text.overflow), (1, TextOverflow.ellipsis));
        expect(text.style, styles.label.copyWith(color: colors.textPrimary));
      });

      testWidgets('should keep the chips 8 apart, 4 under a 44 high title', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, bestSellers: bestSellers);

        // Assert
        final first = tester.getRect(chip('b1'));
        final second = tester.getRect(chip('b2'));
        expect(first.left - second.right, 8);
        expect(first.top, 20 + 44 + 4);
      });

      testWidgets('should cut a long name inside its chip when the screen is '
          '320 wide', (tester) async {
        // Arrange
        useNarrowScreen(tester);
        final long = _item('b9', 'بيتزا ميكس لحوم ' * 12);

        // Act
        await pump(tester, bestSellers: [long]);

        // Assert
        expect(tester.takeException(), isNull);
        expect(tester.getSize(chip('b9')).width, 320 - 32);
      });
    });

    group('categories', () {
      testWidgets('should show a circle for each category in order', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, categories: categories);

        // Assert
        final circles = tester
            .widgetList<CategoryCircle>(find.byType(CategoryCircle))
            .toList();
        expect([for (final c in circles) c.name], ['بيتزا', 'حلو']);
        // RTL: the first circle starts on the right screen margin.
        final screenRight = tester.getSize(find.byType(SearchIdleView)).width;
        expect(tester.getTopRight(chip('c1')).dx, screenRight - 16);
      });

      testWidgets('should pass the category photo to its circle', (
        tester,
      ) async {
        // Arrange
        const withPhoto = MenuCategory(
          id: 'c5',
          name: 'كريب',
          imageUrl: 'https://example.com/crepe.png',
          items: [],
        );

        // Act
        await pump(tester, categories: [withPhoto, ...categories]);

        // Assert
        final circles = tester
            .widgetList<CategoryCircle>(find.byType(CategoryCircle))
            .toList();
        expect(
          [for (final c in circles) c.imageUrl],
          ['https://example.com/crepe.png', null, null],
        );
      });

      testWidgets('should report the category when its circle is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, categories: categories);

        // Act
        await tester.tap(chip('c2'));

        // Assert
        expect(categoryTaps, [categories[1]]);
      });

      testWidgets('should keep the circles 12 apart, 4 under a 44 high title', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, categories: categories);

        // Assert
        final first = tester.getRect(chip('c1'));
        final second = tester.getRect(chip('c2'));
        expect(first.left - second.right, 12);
        expect(first.top, 20 + 44 + 4);
      });

      testWidgets('should scroll sideways when the circles do not fit', (
        tester,
      ) async {
        // Arrange
        useNarrowScreen(tester);
        final many = [for (var i = 0; i < 8; i++) _category('c$i', 'قسم $i')];

        // Act
        await pump(tester, categories: many);

        // Assert
        expect(tester.takeException(), isNull);
        expect(chip('c7').hitTestable(), findsNothing);
        await tester.drag(chip('c1'), const Offset(600, 0));
        await tester.pump();
        expect(chip('c7').hitTestable(), findsOneWidget);
      });
    });
  });
}
