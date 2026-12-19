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
import 'package:hika_app/features/cart/domain/utils/line_edit.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_line_alert.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_line_row.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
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

final _now = DateTime(2026, 12, 19, 12);

/// 150 + 20 is 170, the price of [_line]; with 20 percent off 120 + 20 is 140.
Menu _menu({
  String addonName = 'بطاطس بالجبن',
  String? imageUrl,
  int price = 150,
  int? percent,
}) => Menu(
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
          sizes: [
            ItemSize(key: SizeKey.medium, price: price, soldOut: false),
            const ItemSize(key: SizeKey.large, price: 200, soldOut: false),
          ],
          addons: [Addon(id: 'potato', name: addonName, price: 20)],
          discount: percent == null
              ? null
              : ItemDiscount(
                  percent: percent,
                  endsAt: _now.add(const Duration(days: 1)),
                ),
          isBestSeller: false,
          isNew: false,
          soldOut: false,
        ),
      ],
    ),
  ],
  meals: const [],
);

final _meal = MealLine(
  mealId: 'solo',
  name: 'وجبة الفرد',
  picks: const [MealPick(itemId: 'mix')],
  qty: 2,
  unitPrice: 190,
);

/// [_meal] costs 190 in place of 240, at its live price.
const _mealMenu = Menu(
  categories: [],
  meals: [
    Meal(
      id: 'solo',
      name: 'وجبة الفرد',
      price: 190,
      oldPrice: 240,
      soldOut: false,
      slots: [],
    ),
  ],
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
    VoidCallback? onDetails,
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
              now: _now,
              onQtyChanged: onQtyChanged ?? (_) {},
              onRemove: onRemove ?? () {},
              onMaxTap: onMaxTap ?? () {},
              onDetails: onDetails,
              alert: alert,
            ),
          ),
        ),
      ),
    ),
  );

  TextStyle styleOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!;

  /// The texts of the row that are struck.
  List<String?> struck(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(find.byType(Text)))
      if (text.style?.decoration == TextDecoration.lineThrough) text.data,
  ];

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

      testWidgets('should show the live price in textPrimary when the price '
          'changed', (tester) async {
        // Arrange + Act
        await pump(tester, _line(), status: changed);

        // Assert
        expect(styleOf(tester, l10n.money(180)).color, colors.textPrimary);
      });

      testWidgets('should put «كان» right under the live price when the price '
          'changed', (tester) async {
        // Arrange + Act
        await pump(tester, _line(), status: changed);

        // Assert
        final was = find.text('كان ${l10n.money(170)}');
        final style = tester.widget<Text>(was).style!;
        expect((style.fontSize, style.color), (12, colors.textSecondary));
        expect(
          tester.getTopRight(was),
          tester.getBottomRight(find.text(l10n.money(180))),
        );
      });

      testWidgets('should strike nothing when the price changed', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _line(), status: changed);

        // Assert
        expect(struck(tester), isEmpty);
      });

      testWidgets('should multiply both prices by the quantity when the price '
          'changed', (tester) async {
        // Arrange + Act
        await pump(tester, _line(qty: 3), status: changed);

        // Assert
        expect(find.text(l10n.money(540)), findsOneWidget);
        expect(find.text('كان ${l10n.money(510)}'), findsOneWidget);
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

      for (final (name, status) in <(String, LineStatus?)>[
        ('is ok', const LineOk(unitPrice: 140)),
        ('is not priced yet', null),
      ]) {
        testWidgets('should strike the price before the offer times the '
            'quantity when the line $name', (tester) async {
          // Arrange + Act
          await pump(
            tester,
            _line(qty: 3, unitPrice: 140),
            menu: _menu(percent: 20),
            status: status,
          );

          // Assert
          expect(styleOf(tester, l10n.money(420)).color, colors.positiveDeep);
          final old = styleOf(tester, l10n.money(510));
          expect(
            (old.decoration, old.color),
            (TextDecoration.lineThrough, colors.textSecondary),
          );
        });
      }

      testWidgets('should show «كان» and strike nothing when the price of an '
          'item on offer changed', (tester) async {
        // Arrange + Act: 190 is the price the line had.
        await pump(
          tester,
          _line(unitPrice: 140),
          menu: _menu(percent: 20),
          status: const LinePriceChanged(unitPrice: 140, oldUnitPrice: 190),
        );

        // Assert
        expect(styleOf(tester, l10n.money(140)).color, colors.textPrimary);
        expect(find.text('كان ${l10n.money(190)}'), findsOneWidget);
        expect(find.textContaining(l10n.money(170)), findsNothing);
        expect(struck(tester), isEmpty);
      });

      testWidgets('should show one price in textPrimary when a meal costs less '
          'than its items', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _meal,
          menu: _mealMenu,
          status: const LineOk(unitPrice: 190),
        );

        // Assert
        expect(styleOf(tester, l10n.money(380)).color, colors.textPrimary);
        expect(find.textContaining('ج.م'), findsOneWidget);
      });

      testWidgets('should show «كان» and strike nothing when the price of a '
          'meal changed', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _meal,
          menu: _mealMenu,
          status: const LinePriceChanged(unitPrice: 190, oldUnitPrice: 180),
        );

        // Assert
        expect(find.text('كان ${l10n.money(360)}'), findsOneWidget);
        expect(struck(tester), isEmpty);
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

        testWidgets('should show one price in textDisabled when an item on '
            'offer is $name', (tester) async {
          // Arrange + Act
          await pump(
            tester,
            _line(unitPrice: 140),
            menu: _menu(percent: 20),
            status: status,
          );

          // Assert
          expect(styleOf(tester, l10n.money(140)).color, colors.textDisabled);
          expect(find.textContaining('ج.م'), findsOneWidget);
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

    group('details', () {
      const details = 'عرض التفاصيل';
      const choices = 'متوسط وبطاطس بالجبن';
      final targets = <(String, Finder)>[
        ('the photo', find.byType(HikaNetworkImage)),
        ('the name', find.text(_name)),
        ('the choices', find.text(choices)),
      ];

      for (final (name, target) in [
        ...targets,
        (details, find.text(details)),
      ]) {
        testWidgets('should call onDetails once when $name is tapped', (
          tester,
        ) async {
          // Arrange
          var opened = 0;
          await pump(
            tester,
            _line(),
            menu: _menu(imageUrl: 'https://img/mix.webp'),
            onDetails: () => opened++,
          );

          // Act
          await tester.tap(target);

          // Assert
          expect(opened, 1);
        });
      }

      for (final (name, qty, target) in [
        ('plus', 3, icon(HikaIcons.plus)),
        ('minus', 3, icon(HikaIcons.minus)),
        ('the trash', 1, icon(HikaIcons.trash)),
        ('plus at 20', maxLineQty, icon(HikaIcons.plus)),
        ('the quantity', 3, find.text('3')),
      ]) {
        testWidgets('should not call onDetails when $name is tapped', (
          tester,
        ) async {
          // Arrange
          var opened = 0;
          await pump(tester, _line(qty: qty), onDetails: () => opened++);

          // Act
          await tester.tap(target, warnIfMissed: false);

          // Assert
          expect(opened, 0);
        });
      }

      for (final (name, text) in [
        ('its text', 'نفد الحجم المتوسط اليوم ولن يحسب الصنف في الطلب'),
        ('its fix', 'تغيير الحجم'),
        ('its remove', 'إزالة'),
      ]) {
        testWidgets(
          'should not call onDetails when $name in the alert is tapped',
          (tester) async {
            // Arrange
            var opened = 0;
            final line = _line();
            const status = LineSoldOut(unitPrice: 170);
            await pump(
              tester,
              line,
              status: status,
              onDetails: () => opened++,
              alert: CartLineAlert(
                line: line,
                status: status,
                menu: null,
                onRemove: () {},
                fix: const ChangeSize(SizeKey.medium),
                onFix: () {},
              ),
            );

            // Act
            await tester.tap(find.text(text), warnIfMissed: false);

            // Assert
            expect(opened, 0);
          },
        );
      }

      testWidgets('should show no details link when onDetails is null', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _line(), menu: _menu());

        // Assert
        expect(find.text(details), findsNothing);
      });

      for (final (name, target) in targets) {
        testWidgets('should have no tap on $name when onDetails is null', (
          tester,
        ) async {
          // Arrange + Act
          await pump(
            tester,
            _line(),
            menu: _menu(imageUrl: 'https://img/mix.webp'),
          );

          // Assert
          expect(
            find.ancestor(of: target, matching: find.byType(GestureDetector)),
            findsNothing,
          );
        });
      }

      testWidgets(
        'should show the link in primaryDeep when onDetails is given',
        (tester) async {
          // Arrange + Act
          await pump(tester, _line(), menu: _menu(), onDetails: () {});

          // Assert
          final style = styleOf(tester, details);
          expect((style.fontSize, style.color), (14, colors.primaryDeep));
        },
      );

      testWidgets('should have a 16 chevron after the link when onDetails is '
          'given', (tester) async {
        // Arrange + Act
        await pump(tester, _line(), menu: _menu(), onDetails: () {});

        // Assert
        final chevron = icon(HikaIcons.chevronDown);
        expect(tester.getSize(chevron), const Size.square(16));
        expect(
          tester.getTopLeft(find.text(details)).dx -
              tester.getTopRight(chevron).dx,
          4,
        );
      });

      testWidgets(
        'should put the link 6 under the choices when there are any',
        (tester) async {
          // Arrange + Act
          await pump(tester, _line(), menu: _menu(), onDetails: () {});

          // Assert
          expect(
            tester.getTopLeft(find.text(details)).dy -
                tester.getBottomLeft(find.text(choices)).dy,
            6,
          );
        },
      );

      testWidgets(
        'should put the link 6 under the name when there are no choices',
        (tester) async {
          // Arrange + Act
          await pump(
            tester,
            _line(size: null, addonIds: const []),
            menu: _menu(),
            onDetails: () {},
          );

          // Assert
          expect(
            tester.getTopLeft(find.text(details)).dy -
                tester.getBottomLeft(find.text(_name)).dy,
            6,
          );
        },
      );

      testWidgets('should have a tap area over 48 high when there are no '
          'choices', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _line(size: null, addonIds: const []),
          menu: _menu(),
          onDetails: () {},
        );

        // Assert
        final target = find.ancestor(
          of: find.text(details),
          matching: find.byType(GestureDetector),
        );
        expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
      });

      testWidgets('should have one details action with the name for screen '
          'readers when onDetails is given', (tester) async {
        // Arrange + Act
        await pump(tester, _line(), menu: _menu(), onDetails: () {});

        // Assert: the other two buttons are the ones of the stepper.
        final buttons = tester.semantics
            .simulatedAccessibilityTraversal()
            .where((node) => node.getSemanticsData().flagsCollection.isButton);
        expect(buttons, hasLength(3));
        expect(
          buttons.first,
          isSemantics(
            label: 'عرض تفاصيل $_name',
            isButton: true,
            hasTapAction: true,
          ),
        );
      });

      testWidgets('should still read the line as one label when onDetails is '
          'given', (tester) async {
        // Arrange + Act
        await pump(tester, _line(), menu: _menu(), onDetails: () {});

        // Assert
        expect(
          find.bySemanticsLabel([_name, choices, l10n.money(170)].join('\n')),
          findsOneWidget,
        );
      });

      testWidgets('should not overflow at 130% font on a 360 wide screen when '
          'onDetails is given', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _line(qty: maxLineQty, unitPrice: 1250),
          menu: _menu(addonName: 'بطاطس بالجبن الشيدر والصوص الحار'),
          onDetails: () {},
          width: 326,
          textScale: 1.3,
        );

        // Assert
        expect(tester.takeException(), isNull);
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

      testWidgets('should speak the old price with كان when the price '
          'changed', (tester) async {
        // Arrange + Act
        await pump(tester, _line(), status: changed);

        // Assert
        expect(
          find.bySemanticsLabel(
            RegExp('${l10n.money(180)}\nكان ${l10n.money(170)}\$'),
          ),
          findsOneWidget,
        );
      });

      testWidgets('should speak the price before the offer with بدلا من when '
          'the item is on offer', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _line(qty: 2, unitPrice: 140),
          menu: _menu(percent: 20),
        );

        // Assert
        expect(
          find.bySemanticsLabel(
            RegExp('${l10n.money(280)}\nبدلا من ${l10n.money(340)}\$'),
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

      testWidgets('should not overflow at 130% font on a 360 wide screen when '
          'the item is on offer', (tester) async {
        // Arrange + Act: 1250 with 20 percent off, and the add-on.
        await pump(
          tester,
          _line(qty: maxLineQty, unitPrice: 1020),
          menu: _menu(price: 1250, percent: 20),
          status: const LineOk(unitPrice: 1020),
          width: 326,
          textScale: 1.3,
        );

        // Assert
        expect(find.text(l10n.money(25400)), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  });
}
