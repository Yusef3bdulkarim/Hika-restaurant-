import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_size_picker.dart';

const _name = 'بيتزا مارجريتا';

const _small = ItemSize(key: SizeKey.small, price: 90, soldOut: false);
const _medium = ItemSize(key: SizeKey.medium, price: 120, soldOut: false);
const _large = ItemSize(key: SizeKey.large, price: 150, soldOut: false);

MenuItem _item({
  List<ItemSize> sizes = const [_small, _medium, _large],
  ItemDiscount? discount,
}) => MenuItem(
  id: 'margherita',
  categoryId: 'pizza',
  name: _name,
  sizes: sizes,
  discount: discount,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final now = DateTime(2026, 12, 13, 12);

  /// Pumps the picker and returns the sizes it reported.
  Future<List<SizeKey>> pump(
    WidgetTester tester,
    MenuItem item, {
    SizeKey? selected,
    double textScale = 1,
  }) async {
    final chosen = <SizeKey>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: ItemSizePicker(
              item: item,
              selected: selected,
              now: now,
              onChosen: chosen.add,
            ),
          ),
        ),
      ),
    );
    return chosen;
  }

  /// The card of a size, by its semantics: name, then price or sold out.
  Finder card(String name, String detail) =>
      find.bySemanticsLabel('$name\n$detail');

  Finder checkMarks() =>
      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == HikaIcons.check);

  group('ItemSizePicker', () {
    testWidgets('should show the title with the required badge', (
      tester,
    ) async {
      // Act
      await pump(tester, _item());

      // Assert
      expect(find.text(l10n.itemSizeTitle), findsOneWidget);
      final badge = tester.widget<HikaBadge>(find.byType(HikaBadge));
      expect(badge.label, l10n.itemRequired);
      expect(badge.tone, HikaBadgeTone.neutral);
    });

    testWidgets('should show one card per size with its price', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, _item());

      // Assert
      expect(card(l10n.itemSizeSmall, l10n.money(90)), findsOneWidget);
      expect(card(l10n.itemSizeMedium, l10n.money(120)), findsOneWidget);
      expect(card(l10n.itemSizeLarge, l10n.money(150)), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('should not show a size the item does not have', (
      tester,
    ) async {
      // Act
      await pump(tester, _item(sizes: const [_small, _large]));

      // Assert
      expect(find.text(l10n.itemSizeSmall), findsOneWidget);
      expect(find.text(l10n.itemSizeLarge), findsOneWidget);
      expect(find.text(l10n.itemSizeMedium), findsNothing);
    });

    testWidgets('should read the cards as a group named after the item', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, _item());

      // Assert
      expect(find.bySemanticsLabel(l10n.itemSizeGroupLabel(_name)), findsOne);
      semantics.dispose();
    });

    group('chosen', () {
      testWidgets('should read the selected size as checked', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, _item(), selected: SizeKey.medium);

        // Assert
        expect(
          tester.getSemantics(card(l10n.itemSizeMedium, l10n.money(120))),
          isSemantics(
            hasCheckedState: true,
            isChecked: true,
            isInMutuallyExclusiveGroup: true,
            hasTapAction: true,
          ),
        );
        semantics.dispose();
      });

      testWidgets('should read the other sizes as not checked', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, _item(), selected: SizeKey.medium);

        // Assert
        for (final (name, price) in [
          (l10n.itemSizeSmall, 90),
          (l10n.itemSizeLarge, 150),
        ]) {
          expect(
            tester.getSemantics(card(name, l10n.money(price))),
            isSemantics(
              hasCheckedState: true,
              isChecked: false,
              isInMutuallyExclusiveGroup: true,
              hasTapAction: true,
            ),
          );
        }
        semantics.dispose();
      });

      testWidgets('should show one check mark on the selected size', (
        tester,
      ) async {
        // Act
        await pump(tester, _item(), selected: SizeKey.large);

        // Assert
        expect(checkMarks(), findsOneWidget);
      });

      testWidgets('should show no check mark when no size is selected', (
        tester,
      ) async {
        // Act
        await pump(tester, _item());

        // Assert
        expect(checkMarks(), findsNothing);
      });
    });

    group('sold out', () {
      const soldOutLarge = ItemSize(
        key: SizeKey.large,
        price: 150,
        soldOut: true,
      );

      testWidgets('should show sold out today in place of the price', (
        tester,
      ) async {
        // Act
        await pump(tester, _item(sizes: const [_small, _medium, soldOutLarge]));

        // Assert
        expect(find.text(l10n.menuSoldOutToday), findsOneWidget);
        expect(find.text(l10n.money(150)), findsNothing);
      });

      testWidgets('should read the sold out size as not tappable', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, _item(sizes: const [_small, _medium, soldOutLarge]));

        // Assert
        expect(
          tester.getSemantics(card(l10n.itemSizeLarge, l10n.menuSoldOutToday)),
          isSemantics(
            hasCheckedState: true,
            isChecked: false,
            isInMutuallyExclusiveGroup: true,
            hasTapAction: false,
          ),
        );
        semantics.dispose();
      });

      testWidgets('should report nothing when the sold out size is tapped', (
        tester,
      ) async {
        // Arrange
        final chosen = await pump(
          tester,
          _item(sizes: const [_small, _medium, soldOutLarge]),
        );

        // Act
        await tester.tap(find.text(l10n.itemSizeLarge));
        await tester.pump();

        // Assert
        expect(chosen, isEmpty);
      });
    });

    testWidgets('should report the size when an available card is tapped', (
      tester,
    ) async {
      // Arrange
      final chosen = await pump(tester, _item(), selected: SizeKey.medium);

      // Act
      await tester.tap(find.text(l10n.itemSizeSmall));
      await tester.pump();

      // Assert
      expect(chosen, [SizeKey.small]);
    });

    testWidgets('should show each price after the discount when discounted', (
      tester,
    ) async {
      // Arrange
      final discount = ItemDiscount(
        percent: 25,
        endsAt: now.add(const Duration(hours: 1)),
      );

      // Act
      await pump(tester, _item(discount: discount));

      // Assert: 90 → 67 (rounded down), 120 → 90, 150 → 112.
      expect(find.text(l10n.money(67)), findsOneWidget);
      expect(find.text(l10n.money(90)), findsOneWidget);
      expect(find.text(l10n.money(112)), findsOneWidget);
      expect(find.text(l10n.money(120)), findsNothing);
      expect(find.text(l10n.money(150)), findsNothing);
    });

    testWidgets('should show the full prices when the discount has ended', (
      tester,
    ) async {
      // Arrange
      final ended = ItemDiscount(
        percent: 25,
        endsAt: now.subtract(const Duration(minutes: 1)),
      );

      // Act
      await pump(tester, _item(discount: ended));

      // Assert
      expect(find.text(l10n.money(90)), findsOneWidget);
      expect(find.text(l10n.money(120)), findsOneWidget);
      expect(find.text(l10n.money(150)), findsOneWidget);
    });

    testWidgets('should not overflow at font 1.3 on a narrow screen', (
      tester,
    ) async {
      // Arrange
      tester.view.physicalSize = const Size(312, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // Act: 360 wide less the sheet padding, with a chosen and a sold out
      // card.
      await pump(
        tester,
        _item(
          sizes: const [
            _small,
            _medium,
            ItemSize(key: SizeKey.large, price: 150, soldOut: true),
          ],
        ),
        selected: SizeKey.medium,
        textScale: 1.3,
      );

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
