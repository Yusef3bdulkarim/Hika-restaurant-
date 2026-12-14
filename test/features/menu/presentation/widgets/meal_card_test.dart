import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_card.dart';

const _name = 'وجبة الفرد';
const _components = 'صاروخ فراخ وباكيت بطاطس وصوص رانش';

MenuItem _item(String id, String name) => MenuItem(
  id: id,
  categoryId: 'cat',
  name: name,
  price: 50,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

MealSlot _slot(MenuItem item) {
  final option = MealOption(item: item, priceDiff: 0);
  return MealSlot(
    name: 'slot',
    fixed: true,
    options: [option],
    defaultOption: option,
  );
}

final _slots = [
  _slot(_item('r', 'صاروخ فراخ')),
  _slot(_item('f', 'باكيت بطاطس')),
  _slot(_item('s', 'صوص رانش')),
];

Meal _meal({
  int? oldPrice = 180,
  bool soldOut = false,
  List<MealSlot>? slots,
}) => Meal(
  id: 'single',
  name: _name,
  price: 160,
  oldPrice: oldPrice,
  soldOut: soldOut,
  slots: slots ?? _slots,
);

void main() {
  const colors = HikaColors.light;
  final l10n = lookupAppLocalizations(const Locale('ar'));
  const trailingKey = Key('trailing');
  final saving = 'توفير ${l10n.money(20)}';

  Future<void> pump(
    WidgetTester tester,
    Meal meal, {
    Widget? trailing,
    VoidCallback? onTap,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Align(
        alignment: Alignment.topCenter,
        child: MealCard(meal: meal, trailing: trailing, onTap: onTap),
      ),
    ),
  );

  /// With no photo the band shows the name too, and it comes first in the
  /// tree, so the title is the last match.
  Finder title() => find.text(_name).last;

  Text textOf(WidgetTester tester, Finder finder) =>
      tester.widget<Text>(finder);

  Finder photo() => find.byType(HikaNetworkImage);

  group('MealCard', () {
    testWidgets('should be 280 wide', (tester) async {
      // Arrange + Act
      await pump(tester, _meal());

      // Assert
      expect(tester.getSize(find.byType(MealCard)).width, 280);
    });

    group('price', () {
      testWidgets(
        'should show the price in positiveDeep and the old price struck when it has an old price',
        (tester) async {
          // Arrange + Act
          await pump(tester, _meal());

          // Assert
          final price = textOf(tester, find.text(l10n.money(160)));
          expect(price.style!.color, colors.positiveDeep);
          final old = textOf(tester, find.text(l10n.money(180)));
          expect(old.style!.decoration, TextDecoration.lineThrough);
          expect(old.style!.color, colors.textSecondary);
        },
      );

      testWidgets(
        'should show the price in textPrimary and no old price when it has no old price',
        (tester) async {
          // Arrange + Act
          await pump(tester, _meal(oldPrice: null));

          // Assert
          final price = textOf(tester, find.text(l10n.money(160)));
          expect(price.style!.color, colors.textPrimary);
          expect(find.text(l10n.money(180)), findsNothing);
        },
      );
    });

    group('saving', () {
      testWidgets(
        'should show a positive saving badge when it has an old price',
        (tester) async {
          // Arrange + Act
          await pump(tester, _meal());

          // Assert
          final badge = tester.widget<HikaBadge>(find.byType(HikaBadge));
          expect((badge.label, badge.tone), (saving, HikaBadgeTone.positive));
        },
      );

      testWidgets('should put the badge 10 from the photo top end corner', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _meal());

        // Assert: RTL, so the end side is the left.
        expect(
          tester.getTopLeft(find.byType(HikaBadge)),
          tester.getTopLeft(photo()) + const Offset(10, 10),
        );
      });

      testWidgets('should show no badge when it has no old price', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _meal(oldPrice: null));

        // Assert
        expect(find.byType(HikaBadge), findsNothing);
      });
    });

    group('text', () {
      testWidgets('should show the name on one line in textPrimary', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _meal());

        // Assert
        final name = textOf(tester, title());
        expect((name.maxLines, name.overflow), (1, TextOverflow.ellipsis));
        expect(name.style!.color, colors.textPrimary);
      });

      testWidgets('should join the default components with و on one line', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _meal());

        // Assert
        final components = textOf(tester, find.text(_components));
        expect(
          (components.maxLines, components.overflow),
          (1, TextOverflow.ellipsis),
        );
        expect(components.style!.color, colors.textSecondary);
      });

      testWidgets('should show the one component alone when one slot', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _meal(slots: [_slots.first]));

        // Assert
        expect(find.text('صاروخ فراخ'), findsOneWidget);
      });

      testWidgets('should show no components line when it has no slots', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _meal(slots: const []));

        // Assert
        expect(find.textContaining('صاروخ فراخ'), findsNothing);
        expect(find.text(l10n.money(160)), findsOneWidget);
      });
    });

    group('photo', () {
      testWidgets('should fill a 280 by 132 band', (tester) async {
        // Arrange + Act
        await pump(tester, _meal());

        // Assert
        expect(tester.getSize(photo()), const Size(280, 132));
        final image = tester.widget<HikaNetworkImage>(photo());
        expect(image.inset, 10);
        expect(image.shape, isA<HikaImageRounded>());
        expect((image.shape as HikaImageRounded).radius, 0);
      });

      testWidgets('should show the no photo placeholder when url is null', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _meal());

        // Assert
        final icon = tester.widget<HikaIcon>(
          find.descendant(of: photo(), matching: find.byType(HikaIcon)),
        );
        expect(icon.icon, HikaIcons.oven);
        expect(
          find.descendant(of: photo(), matching: find.text(_name)),
          findsOneWidget,
        );
      });

      testWidgets('should not fade the photo when available', (tester) async {
        // Arrange + Act
        await pump(tester, _meal());

        // Assert
        expect(
          find.ancestor(of: photo(), matching: find.byType(Opacity)),
          findsNothing,
        );
      });
    });

    group('sold out', () {
      Future<void> pumpSoldOut(WidgetTester tester) => pump(
        tester,
        _meal(soldOut: true),
        trailing: const SizedBox.square(key: trailingKey, dimension: 40),
      );

      testWidgets('should show نفدت اليوم in place of the price', (
        tester,
      ) async {
        // Arrange + Act
        await pumpSoldOut(tester);

        // Assert
        final soldOut = textOf(tester, find.text('نفدت اليوم'));
        expect(soldOut.style!.color, colors.textSecondary);
        expect(find.text(l10n.money(160)), findsNothing);
        expect(find.text(l10n.money(180)), findsNothing);
      });

      testWidgets('should show no saving badge and no trailing', (
        tester,
      ) async {
        // Arrange + Act
        await pumpSoldOut(tester);

        // Assert
        expect(find.byType(HikaBadge), findsNothing);
        expect(find.byKey(trailingKey), findsNothing);
      });

      testWidgets('should fade the photo to half and grey the name', (
        tester,
      ) async {
        // Arrange + Act
        await pumpSoldOut(tester);

        // Assert
        final opacity = tester.widget<Opacity>(
          find.ancestor(of: photo(), matching: find.byType(Opacity)),
        );
        expect(opacity.opacity, 0.5);
        expect(textOf(tester, title()).style!.color, colors.textSecondary);
      });

      testWidgets('should still show the components', (tester) async {
        // Arrange + Act
        await pumpSoldOut(tester);

        // Assert
        expect(find.text(_components), findsOneWidget);
      });

      testWidgets(
        'should show نفدت اليوم and no trailing when a fixed component is sold out',
        (tester) async {
          // Arrange
          const soldOutItem = MenuItem(
            id: 'r',
            categoryId: 'cat',
            name: 'صاروخ فراخ',
            price: 50,
            isBestSeller: false,
            isNew: false,
            soldOut: true,
          );
          final slots = [_slot(soldOutItem), ..._slots.skip(1)];

          // Act
          await pump(
            tester,
            _meal(slots: slots),
            trailing: const SizedBox.square(key: trailingKey, dimension: 40),
          );

          // Assert
          expect(find.text('نفدت اليوم'), findsOneWidget);
          expect(find.text(l10n.money(160)), findsNothing);
          expect(find.byKey(trailingKey), findsNothing);
        },
      );
    });

    group('trailing', () {
      testWidgets('should put trailing 4 from the photo bottom end corner', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          _meal(),
          trailing: const SizedBox.square(key: trailingKey, dimension: 40),
        );

        // Assert: RTL, so the end side is the left.
        expect(
          tester.getBottomLeft(find.byKey(trailingKey)),
          tester.getBottomLeft(photo()) + const Offset(4, -4),
        );
      });

      testWidgets('should get a tap', (tester) async {
        // Arrange
        var taps = 0;
        await pump(
          tester,
          _meal(),
          trailing: GestureDetector(
            key: trailingKey,
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
            child: const SizedBox.square(dimension: 40),
          ),
        );

        // Act
        await tester.tap(find.byKey(trailingKey));

        // Assert
        expect(taps, 1);
      });
    });

    group('semantics', () {
      testWidgets(
        'should read name saving components price and old price as one label',
        (tester) async {
          // Arrange
          final semantics = tester.ensureSemantics();
          final label = [
            _name,
            saving,
            _components,
            l10n.money(160),
            'بدلا من ${l10n.money(180)}',
          ].join('\n');

          // Act
          await pump(tester, _meal());

          // Assert
          expect(
            tester.getSemantics(find.bySemanticsLabel(label)),
            isSemantics(label: label),
          );
          semantics.dispose();
        },
      );

      testWidgets(
        'should read نفدت اليوم with no saving and no old price when sold out',
        (tester) async {
          // Arrange
          final semantics = tester.ensureSemantics();
          final label = [_name, _components, 'نفدت اليوم'].join('\n');

          // Act
          await pump(tester, _meal(soldOut: true));

          // Assert
          expect(find.bySemanticsLabel(label), findsOneWidget);
          semantics.dispose();
        },
      );

      testWidgets('should keep trailing as its own node', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(
          tester,
          _meal(oldPrice: null, slots: const []),
          trailing: Semantics(
            label: 'أضف',
            button: true,
            child: const SizedBox.square(dimension: 40),
          ),
        );

        // Assert
        expect(find.bySemanticsLabel('أضف'), findsOneWidget);
        expect(
          find.bySemanticsLabel([_name, l10n.money(160)].join('\n')),
          findsOneWidget,
        );
        semantics.dispose();
      });
    });

    group('tap', () {
      final label = [_name, l10n.money(160)].join('\n');
      Meal plain() => _meal(oldPrice: null, slots: const []);

      testWidgets('should call onTap once when the card is tapped', (
        tester,
      ) async {
        // Arrange
        var taps = 0;
        await pump(tester, plain(), onTap: () => taps++);

        // Act
        await tester.tap(title());

        // Assert
        expect(taps, 1);
      });

      testWidgets('should not call onTap when trailing is tapped', (
        tester,
      ) async {
        // Arrange
        var taps = 0;
        await pump(
          tester,
          plain(),
          trailing: GestureDetector(
            key: trailingKey,
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: const SizedBox.square(dimension: 40),
          ),
          onTap: () => taps++,
        );

        // Act
        await tester.tap(find.byKey(trailingKey));

        // Assert
        expect(taps, 0);
      });

      testWidgets('should read as a button with a tap action when onTap is '
          'given', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, plain(), onTap: () {});

        // Assert
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(label: label, isButton: true, hasTapAction: true),
        );
        semantics.dispose();
      });

      testWidgets('should read as no button when onTap is null', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, plain());

        // Assert
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(label: label, isButton: false, hasTapAction: false),
        );
        semantics.dispose();
      });
    });
  });
}
