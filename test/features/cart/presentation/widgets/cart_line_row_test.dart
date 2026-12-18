import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/core/widgets/qty_stepper.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_line_row.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

const _name = 'بيتزا ميكس لحوم';

ItemLine _line({
  String name = _name,
  int qty = 1,
  int unitPrice = 170,
  SizeKey? size = SizeKey.medium,
  List<String> addonIds = const ['potato'],
}) => ItemLine(
  itemId: 'mix',
  name: name,
  qty: qty,
  unitPrice: unitPrice,
  size: size,
  addonIds: addonIds,
);

Menu _menu({String addonName = 'بطاطس بالجبن', String? imageUrl}) => Menu(
  categories: [
    MenuCategory(
      id: 'pizza',
      name: 'بيتزا',
      items: [
        MenuItem(
          id: 'mix',
          categoryId: 'pizza',
          name: _name,
          imageUrl: imageUrl,
          sizes: const [
            ItemSize(key: SizeKey.medium, price: 150, soldOut: false),
            ItemSize(key: SizeKey.large, price: 200, soldOut: false),
          ],
          addons: [Addon(id: 'potato', name: addonName, price: 20)],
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
  const colors = HikaColors.light;
  final l10n = lookupAppLocalizations(const Locale('ar'));
  const changed = LinePriceChanged(unitPrice: 180, oldUnitPrice: 170);

  Future<void> pump(
    WidgetTester tester,
    CartLine line, {
    Menu? menu,
    LineStatus? status,
    ValueChanged<int>? onQtyChanged,
    VoidCallback? onRemove,
    VoidCallback? onMaxTap,
    Widget? alert,
    double width = 400,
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
            width: width,
            child: CartLineRow(
              line: line,
              menu: menu,
              status: status,
              onQtyChanged: onQtyChanged ?? (_) {},
              onRemove: onRemove ?? () {},
              onMaxTap: onMaxTap ?? () {},
              alert: alert,
            ),
          ),
        ),
      ),
    ),
  );

  TextStyle styleOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!;

  Finder icon(HikaIcons value) =>
      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == value);

  group('CartLineRow', () {
    group('photo', () {
      testWidgets('should give the 64 thumb the photo of the menu', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          _line(),
          menu: _menu(imageUrl: 'https://img/mix.webp'),
        );

        // Assert
        final photo = find.byType(HikaNetworkImage);
        expect(tester.getSize(photo), const Size.square(64));
        expect(
          tester.widget<HikaNetworkImage>(photo).url,
          'https://img/mix.webp',
        );
      });

      testWidgets('should show the placeholder when the menu is not loaded', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _line());

        // Assert
        expect(icon(HikaIcons.oven), findsOneWidget);
      });
    });

    group('choices', () {
      testWidgets('should show the choices under the name when there are any', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _line(), menu: _menu());

        // Assert
        final style = styleOf(tester, 'متوسط وبطاطس بالجبن');
        expect((style.fontSize, style.color), (13, colors.textSecondary));
      });

      testWidgets('should show no choices line when there are none', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          _line(size: null, addonIds: const []),
          menu: _menu(imageUrl: 'https://img/mix.webp'),
        );

        // Assert
        final texts = tester.widgetList<Text>(
          find.descendant(
            of: find.byType(CartLineRow),
            matching: find.byType(Text),
          ),
        );
        expect(texts.map((text) => text.data), [_name, l10n.money(170), '1']);
      });
    });

    group('price', () {
      testWidgets('should show the unit price times the quantity when not '
          'priced yet', (tester) async {
        // Arrange + Act
        await pump(tester, _line(qty: 2, unitPrice: 30));

        // Assert
        expect(styleOf(tester, l10n.money(60)).color, colors.textPrimary);
      });

      testWidgets('should show the live price with the old one struck when the '
          'price changed', (tester) async {
        // Arrange + Act
        await pump(tester, _line(), status: changed);

        // Assert
        expect(styleOf(tester, l10n.money(180)).color, colors.textPrimary);
        final old = styleOf(tester, l10n.money(170));
        expect(
          (old.decoration, old.color),
          (TextDecoration.lineThrough, colors.textSecondary),
        );
      });

      testWidgets('should multiply both prices by the quantity when the price '
          'changed', (tester) async {
        // Arrange + Act
        await pump(tester, _line(qty: 3), status: changed);

        // Assert
        expect(find.text(l10n.money(540)), findsOneWidget);
        expect(find.text(l10n.money(510)), findsOneWidget);
      });

      testWidgets('should show one price in textPrimary when the line is ok', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _line(), status: const LineOk(unitPrice: 170));

        // Assert
        expect(styleOf(tester, l10n.money(170)).color, colors.textPrimary);
        expect(find.textContaining('ج.م'), findsOneWidget);
      });

      // The live price differs, to pin that the line keeps its own.
      const notBilled = <(String, LineStatus)>[
        ('sold out', LineSoldOut(unitPrice: 999)),
        (
          'a meal with a part out',
          LineMealPartOut(unitPrice: 999, outItemId: 'rocket'),
        ),
        ('removed', LineRemoved()),
      ];
      for (final (name, status) in notBilled) {
        testWidgets('should show its own price in textDisabled when $name', (
          tester,
        ) async {
          // Arrange + Act
          await pump(tester, _line(qty: 2), status: status);

          // Assert
          expect(styleOf(tester, l10n.money(340)).color, colors.textDisabled);
        });
      }
    });

    group('stepper', () {
      testWidgets('should call onRemove when the trash is tapped at 1', (
        tester,
      ) async {
        // Arrange
        var removes = 0;
        await pump(tester, _line(), onRemove: () => removes++);

        // Act
        await tester.tap(icon(HikaIcons.trash));

        // Assert
        expect(removes, 1);
      });

      for (final (name, target, next) in [
        ('plus', HikaIcons.plus, 4),
        ('minus', HikaIcons.minus, 2),
      ]) {
        testWidgets('should send $next when $name is tapped at 3', (
          tester,
        ) async {
          // Arrange
          final sent = <int>[];
          await pump(tester, _line(qty: 3), onQtyChanged: sent.add);

          // Act
          await tester.tap(icon(target));

          // Assert
          expect(sent, [next]);
        });
      }

      testWidgets('should draw plus off when the quantity is 20', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _line(qty: maxLineQty));

        // Assert
        expect(
          tester.widget<HikaIcon>(icon(HikaIcons.plus)).color,
          colors.textDisabled,
        );
      });

      testWidgets('should call only onMaxTap when plus is tapped at 20', (
        tester,
      ) async {
        // Arrange
        var maxTaps = 0;
        final sent = <int>[];
        await pump(
          tester,
          _line(qty: maxLineQty),
          onQtyChanged: sent.add,
          onMaxTap: () => maxTaps++,
        );

        // Act
        await tester.tap(icon(HikaIcons.plus));

        // Assert
        expect(maxTaps, 1);
        expect(sent, isEmpty);
      });
    });

    group('semantics', () {
      testWidgets('should read the line as one label when priced', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _line(), menu: _menu());

        // Assert
        expect(
          find.bySemanticsLabel(
            [_name, 'متوسط وبطاطس بالجبن', l10n.money(170)].join('\n'),
          ),
          findsOneWidget,
        );
      });

      testWidgets('should speak the old price with بدلا من when the price '
          'changed', (tester) async {
        // Arrange + Act
        await pump(tester, _line(), status: changed);

        // Assert
        expect(
          find.bySemanticsLabel(
            RegExp('${l10n.money(180)}\nبدلا من ${l10n.money(170)}\$'),
          ),
          findsOneWidget,
        );
      });

      testWidgets('should name the line in the stepper group', (tester) async {
        // Arrange + Act
        await pump(tester, _line());

        // Assert
        expect(
          find.bySemanticsLabel(RegExp('^كمية $_name في السلة')),
          findsOneWidget,
        );
      });
    });

    group('layout', () {
      const alertKey = Key('alert');

      /// Where the stepper's pill ends: 4 inside its touch area.
      double pillBottom(WidgetTester tester) =>
          tester.getBottomLeft(find.byType(QtyStepper)).dy - 4;

      testWidgets('should keep 14 under the pill and the border at the bottom '
          'when there is no alert', (tester) async {
        // Arrange + Act
        await pump(tester, _line());

        // Assert
        final row = find.byType(CartLineRow);
        expect(tester.getBottomLeft(row).dy - pillBottom(tester), 14);
        final box = tester.widget<DecoratedBox>(
          find.descendant(of: row, matching: find.byType(DecoratedBox)).first,
        );
        expect(
          (box.decoration as BoxDecoration).border,
          Border(bottom: BorderSide(color: colors.border)),
        );
      });

      testWidgets('should put the alert 10 under the pill and 14 over the '
          'bottom border when given', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _line(),
          alert: const SizedBox(key: alertKey, height: 40),
        );

        // Assert
        final alert = tester.getRect(find.byKey(alertKey));
        expect(alert.top - pillBottom(tester), 10);
        expect(
          tester.getBottomLeft(find.byType(CartLineRow)).dy - alert.bottom,
          14,
        );
      });

      testWidgets('should not overflow at 130% font on a 360 wide screen', (
        tester,
      ) async {
        // Arrange + Act: 360 less the card margins and border.
        await pump(
          tester,
          _line(
            name: 'بيتزا ميكس لحوم بالسجق والبسطرمة والموتزاريلا',
            qty: maxLineQty,
            unitPrice: 1250,
          ),
          menu: _menu(addonName: 'بطاطس بالجبن الشيدر والصوص الحار'),
          status: const LinePriceChanged(unitPrice: 1350, oldUnitPrice: 1250),
          width: 326,
          textScale: 1.3,
        );

        // Assert
        expect(tester.takeException(), isNull);
      });
    });
  });
}
