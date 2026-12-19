import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_price_alert.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

const _sausage = 'بيتزا سجق';

ItemLine _line({String itemId = 'sausage', int qty = 1}) => ItemLine(
  itemId: itemId,
  name: _sausage,
  qty: qty,
  unitPrice: 170,
  size: SizeKey.medium,
);

Menu _menu(List<SizeKey> sizes) => Menu(
  categories: [
    MenuCategory(
      id: 'pizza',
      name: 'بيتزا',
      items: [
        MenuItem(
          id: 'sausage',
          categoryId: 'pizza',
          name: _sausage,
          sizes: [
            for (final size in sizes)
              ItemSize(key: size, price: 180, soldOut: false),
          ],
          isBestSeller: false,
          isNew: false,
          soldOut: false,
        ),
      ],
    ),
  ],
  meals: const [],
);

void main() {
  final nbsp = String.fromCharCode(0xA0);
  const changed = LinePriceChanged(unitPrice: 180, oldUnitPrice: 170);
  final twoSizes = _menu(const [SizeKey.medium, SizeKey.large]);

  Future<void> pump(
    WidgetTester tester, {
    required List<CartLine> lines,
    required Map<String, LineStatus> statuses,
    Menu? menu,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Align(
        alignment: Alignment.topCenter,
        child: CartPriceAlert(lines: lines, statuses: statuses, menu: menu),
      ),
    ),
  );

  Future<void> pumpOne(WidgetTester tester, CartLine line, {Menu? menu}) =>
      pump(tester, lines: [line], statuses: {line.key: changed}, menu: menu);

  String titleOf(WidgetTester tester) =>
      tester.widget<InlineAlert>(find.byType(InlineAlert)).title;

  group('CartPriceAlert', () {
    group('one change', () {
      testWidgets('should name the size when the item has more than one', (
        tester,
      ) async {
        // Arrange + Act
        await pumpOne(tester, _line(), menu: twoSizes);

        // Assert
        expect(
          titleOf(tester),
          'أصبح سعر بيتزا سجق متوسط 180$nbspج.م بدلا من 170$nbspج.م',
        );
      });

      testWidgets('should leave the size out when the item has only one', (
        tester,
      ) async {
        // Arrange + Act
        await pumpOne(tester, _line(), menu: _menu(const [SizeKey.medium]));

        // Assert
        expect(
          titleOf(tester),
          'أصبح سعر بيتزا سجق 180$nbspج.م بدلا من 170$nbspج.م',
        );
      });

      testWidgets('should say only the name when the line is a meal', (
        tester,
      ) async {
        // Arrange
        final meal = MealLine(
          mealId: 'solo',
          name: 'وجبة الفرد',
          picks: const [MealPick(itemId: 'sausage', size: SizeKey.medium)],
          qty: 1,
          unitPrice: 170,
        );

        // Act
        await pumpOne(tester, meal, menu: twoSizes);

        // Assert
        expect(
          titleOf(tester),
          'أصبح سعر وجبة الفرد 180$nbspج.م بدلا من 170$nbspج.م',
        );
      });

      testWidgets('should keep the prices of one piece when there are more', (
        tester,
      ) async {
        // Arrange + Act
        await pumpOne(tester, _line(qty: 3), menu: twoSizes);

        // Assert
        expect(
          titleOf(tester),
          'أصبح سعر بيتزا سجق متوسط 180$nbspج.م بدلا من 170$nbspج.م',
        );
      });

      testWidgets('should name the changed line when the others are not', (
        tester,
      ) async {
        // Arrange
        final line = _line();
        final other = ItemLine(
          itemId: 'cola',
          name: 'كولا',
          qty: 1,
          unitPrice: 20,
        );

        // Act
        await pump(
          tester,
          lines: [other, line],
          statuses: {other.key: const LineOk(unitPrice: 20), line.key: changed},
          menu: twoSizes,
        );

        // Assert
        expect(titleOf(tester), contains('بيتزا سجق متوسط'));
      });
    });

    group('many changes', () {
      for (final (count, text) in [
        (2, 'تغيرت أسعار صنفين في السلة'),
        (3, 'تغيرت أسعار 3 أصناف في السلة'),
        (11, 'تغيرت أسعار 11 صنفا في السلة'),
      ]) {
        testWidgets('should count them in the right plural when $count', (
          tester,
        ) async {
          // Arrange
          final lines = [
            for (var i = 0; i < count; i++) _line(itemId: 'item$i'),
          ];

          // Act
          await pump(
            tester,
            lines: lines,
            statuses: {for (final line in lines) line.key: changed},
          );

          // Assert
          expect(titleOf(tester), text);
        });
      }
    });

    group('no change', () {
      testWidgets('should show nothing when no price changed', (tester) async {
        // Arrange
        final ok = _line();
        final out = _line(itemId: 'out');

        // Act
        await pump(
          tester,
          lines: [ok, out],
          statuses: {
            ok.key: const LineOk(unitPrice: 170),
            out.key: const LineSoldOut(unitPrice: 180),
          },
        );

        // Assert
        expect(tester.getSize(find.byType(CartPriceAlert)).height, 0);
      });

      testWidgets('should show nothing when no line is priced yet', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, lines: [_line()], statuses: const {});

        // Assert
        expect(tester.getSize(find.byType(CartPriceAlert)).height, 0);
      });
    });

    testWidgets('should use the neutral tone', (tester) async {
      // Arrange + Act
      await pumpOne(tester, _line());

      // Assert
      expect(
        tester.widget<InlineAlert>(find.byType(InlineAlert)).tone,
        InlineAlertTone.neutral,
      );
    });

    testWidgets('should be a live region', (tester) async {
      // Arrange + Act
      await pumpOne(tester, _line());

      // Assert
      expect(
        tester.getSemantics(find.byType(InlineAlert)),
        isSemantics(isLiveRegion: true),
      );
    });
  });
}
