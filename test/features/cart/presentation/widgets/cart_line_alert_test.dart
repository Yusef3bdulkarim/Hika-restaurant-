import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_line_alert.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

void main() {
  const colors = HikaColors.light;
  const remove = 'إزالة';
  const itemSoldOut = 'نفد هذا الصنف اليوم ولن يحسب في الطلب';
  const soldOut = LineSoldOut(unitPrice: 190);
  const partOut = LineMealPartOut(unitPrice: 190, outItemId: 'shrimp');

  final item = ItemLine(
    itemId: 'mix',
    name: 'بيتزا ميكس لحوم',
    qty: 1,
    unitPrice: 190,
  );
  final meal = MealLine(
    mealId: 'solo',
    name: 'وجبة الفرد',
    picks: const [MealPick(itemId: 'shrimp')],
    qty: 1,
    unitPrice: 190,
  );
  const menu = Menu(
    categories: [
      MenuCategory(
        id: 'rockets',
        name: 'صواريخ',
        items: [
          MenuItem(
            id: 'shrimp',
            categoryId: 'rockets',
            name: 'صاروخ جمبري',
            sizes: [ItemSize(key: SizeKey.medium, price: 90, soldOut: true)],
            isBestSeller: false,
            isNew: false,
            soldOut: true,
          ),
        ],
      ),
    ],
    meals: [],
  );

  Future<void> pump(
    WidgetTester tester,
    CartLine line,
    LineStatus status, {
    Menu? menu,
    VoidCallback? onRemove,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            // A 360 screen, less the card margins and the line paddings.
            width: 296,
            child: CartLineAlert(
              line: line,
              status: status,
              menu: menu,
              onRemove: onRemove ?? () {},
            ),
          ),
        ),
      ),
    ),
  );

  group('CartLineAlert', () {
    group('text', () {
      testWidgets('should name the item when an item is sold out', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, item, soldOut);

        // Assert
        expect(find.text(itemSoldOut), findsOneWidget);
      });

      testWidgets('should name the meal when a whole meal is sold out', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, meal, soldOut);

        // Assert
        expect(
          find.text('نفدت هذه الوجبة اليوم ولن تحسب في الطلب'),
          findsOneWidget,
        );
      });

      testWidgets('should name the picked item when a meal part is out', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, meal, partOut, menu: menu);

        // Assert
        expect(
          find.text('نفد صاروخ جمبري اليوم ولن تحسب الوجبة في الطلب'),
          findsOneWidget,
        );
      });

      const unknownPart = 'نفد صنف من هذه الوجبة اليوم ولن تحسب في الطلب';

      testWidgets('should not name the part when the menu does not know it', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          meal,
          const LineMealPartOut(unitPrice: 190, outItemId: 'gone'),
          menu: menu,
        );

        // Assert
        expect(find.text(unknownPart), findsOneWidget);
      });

      testWidgets('should not name the part when the menu is not loaded', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, meal, partOut);

        // Assert
        expect(find.text(unknownPart), findsOneWidget);
      });

      testWidgets('should say the choice is gone when the line is removed', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, item, const LineRemoved());

        // Assert
        expect(
          find.text('لم يعد هذا الاختيار متاحا ولن يحسب في الطلب'),
          findsOneWidget,
        );
      });
    });

    group('billed line', () {
      for (final (name, status) in const [
        ('ok', LineOk(unitPrice: 190)),
        ('price changed', LinePriceChanged(unitPrice: 200, oldUnitPrice: 190)),
      ]) {
        testWidgets('should show nothing when the line is $name', (
          tester,
        ) async {
          // Arrange + Act
          await pump(tester, item, status);

          // Assert
          expect(tester.getSize(find.byType(CartLineAlert)).height, 0);
        });
      }
    });

    group('look', () {
      testWidgets('should use the warning background', (tester) async {
        // Arrange + Act
        await pump(tester, item, soldOut);

        // Assert
        final box = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(CartLineAlert),
                matching: find.byType(Container),
              )
              .first,
        );
        expect((box.decoration! as BoxDecoration).color, colors.warningBg);
      });

      testWidgets('should use the warning icon', (tester) async {
        // Arrange + Act
        await pump(tester, item, soldOut);

        // Assert
        final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
        expect(
          (icon.icon, icon.color),
          (HikaIcons.warning, colors.warningIcon),
        );
      });

      testWidgets('should not overflow when the font is 130 %', (tester) async {
        // Arrange + Act
        await pump(tester, meal, partOut, menu: menu, textScale: 1.3);

        // Assert
        expect(tester.takeException(), isNull);
      });
    });

    group('remove', () {
      testWidgets('should call onRemove when tapped', (tester) async {
        // Arrange
        var calls = 0;
        await pump(tester, item, soldOut, onRemove: () => calls++);

        // Act
        await tester.tap(find.text(remove));

        // Assert
        expect(calls, 1);
      });

      testWidgets('should line up with the icon', (tester) async {
        // Act
        await pump(tester, item, soldOut);

        // Assert
        expect(
          tester.getTopRight(find.text(remove)).dx,
          tester.getTopRight(find.byType(HikaIcon)).dx,
        );
      });

      testWidgets('should be at least 48 high', (tester) async {
        // Arrange + Act
        await pump(tester, item, soldOut);

        // Assert
        final target = find.ancestor(
          of: find.text(remove),
          matching: find.byType(GestureDetector),
        );
        expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
      });
    });

    group('semantics', () {
      testWidgets('should be a live region with the text', (tester) async {
        // Arrange + Act
        await pump(tester, item, soldOut);

        // Assert
        expect(
          tester.getSemantics(find.text(itemSoldOut)),
          isSemantics(label: itemSoldOut, isLiveRegion: true),
        );
      });

      testWidgets('should keep remove as its own button', (tester) async {
        // Arrange + Act
        await pump(tester, item, soldOut);

        // Assert
        expect(
          tester.getSemantics(find.text(remove)),
          isSemantics(label: remove, isButton: true, hasTapAction: true),
        );
      });
    });
  });
}
