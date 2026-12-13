import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_info_block.dart';

const _name = 'بيتزا مارجريتا';
const _description = 'صوص طماطم وجبنة موتزاريلا';

const _sizes = [
  ItemSize(key: SizeKey.small, price: 90, soldOut: false),
  ItemSize(key: SizeKey.medium, price: 120, soldOut: false),
  ItemSize(key: SizeKey.large, price: 150, soldOut: false),
];

MenuItem _item({
  String? description = _description,
  List<ItemSize> sizes = const [],
  ItemDiscount? discount,
  bool isBestSeller = false,
  bool isNew = false,
}) => MenuItem(
  id: 'margherita',
  categoryId: 'pizza',
  name: _name,
  description: description,
  price: sizes.isEmpty ? 130 : null,
  sizes: sizes,
  discount: discount,
  isBestSeller: isBestSeller,
  isNew: isNew,
  soldOut: false,
);

void main() {
  const colors = HikaColors.light;
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final now = DateTime(2026, 12, 13, 12);
  final discount = ItemDiscount(
    percent: 20,
    endsAt: now.add(const Duration(hours: 1)),
  );

  Future<void> pump(
    WidgetTester tester,
    MenuItem item, {
    double textScale = 1,
    bool soldOut = false,
  }) => tester.pumpWidget(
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
          child: ItemInfoBlock(item: item, now: now, soldOut: soldOut),
        ),
      ),
    ),
  );

  Text textOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text));

  group('ItemInfoBlock', () {
    group('name and description', () {
      testWidgets('should show the name as a header', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, _item());

        // Assert
        expect(
          tester.getSemantics(find.text(_name)),
          isSemantics(label: _name, isHeader: true),
        );
        semantics.dispose();
      });

      testWidgets('should show the description when the item has one', (
        tester,
      ) async {
        // Act
        await pump(tester, _item());

        // Assert
        expect(find.text(_description), findsOneWidget);
      });

      testWidgets('should show no description when the item has none', (
        tester,
      ) async {
        // Act
        await pump(tester, _item(description: null));

        // Assert
        expect(find.text(_description), findsNothing);
        expect(find.text(_name), findsOneWidget);
      });
    });

    group('price', () {
      testWidgets('should show the fixed price in the primary text color', (
        tester,
      ) async {
        // Act
        await pump(tester, _item());

        // Assert
        final price = textOf(tester, l10n.money(130));
        expect(price.style!.color, colors.textPrimary);
        expect(find.textContaining(l10n.menuStartsFrom('')), findsNothing);
      });

      testWidgets(
        'should show starts from the lowest size when several sizes',
        (tester) async {
          // Act
          await pump(tester, _item(sizes: _sizes));

          // Assert
          expect(
            find.text(l10n.menuStartsFrom(l10n.money(90))),
            findsOneWidget,
          );
        },
      );

      testWidgets('should show the plain price when the item has one size', (
        tester,
      ) async {
        // Act
        await pump(tester, _item(sizes: [_sizes[1]]));

        // Assert
        expect(find.text(l10n.money(120)), findsOneWidget);
        expect(find.text(l10n.menuStartsFrom(l10n.money(120))), findsNothing);
      });

      testWidgets('should show the discounted price in green when discounted', (
        tester,
      ) async {
        // Act
        await pump(tester, _item(discount: discount));

        // Assert: 130 at 20 % off = 104.
        final price = textOf(tester, l10n.money(104));
        expect(price.style!.color, colors.positiveDeep);
      });

      testWidgets('should strike the old price through when discounted', (
        tester,
      ) async {
        // Act
        await pump(tester, _item(discount: discount));

        // Assert
        final old = textOf(tester, l10n.money(130));
        expect(old.style!.decoration, TextDecoration.lineThrough);
        expect(old.style!.color, colors.textSecondary);
      });

      testWidgets('should read the old price with its label when discounted', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, _item(discount: discount));

        // Assert
        expect(
          find.bySemanticsLabel(l10n.menuOldPriceLabel(l10n.money(130))),
          findsOneWidget,
        );
        semantics.dispose();
      });

      testWidgets('should show no old price when the discount has ended', (
        tester,
      ) async {
        // Arrange
        final ended = ItemDiscount(
          percent: 20,
          endsAt: now.subtract(const Duration(minutes: 1)),
        );

        // Act
        await pump(tester, _item(discount: ended));

        // Assert
        expect(find.text(l10n.money(130)), findsOneWidget);
        expect(find.text(l10n.money(104)), findsNothing);
      });
    });

    group('badge', () {
      testWidgets('should show the discount badge when discounted', (
        tester,
      ) async {
        // Act
        await pump(tester, _item(discount: discount, isNew: true));

        // Assert
        final badge = tester.widget<HikaBadge>(find.byType(HikaBadge));
        expect(badge.label, l10n.menuBadgeDiscount(20));
        expect(badge.tone, HikaBadgeTone.positive);
      });

      testWidgets('should show the new badge when new', (tester) async {
        // Act
        await pump(tester, _item(isNew: true, isBestSeller: true));

        // Assert
        final badge = tester.widget<HikaBadge>(find.byType(HikaBadge));
        expect(badge.label, l10n.menuBadgeNew);
        expect(badge.tone, HikaBadgeTone.neutral);
      });

      testWidgets('should show the best seller badge when best seller', (
        tester,
      ) async {
        // Act
        await pump(tester, _item(isBestSeller: true));

        // Assert
        final badge = tester.widget<HikaBadge>(find.byType(HikaBadge));
        expect(badge.label, l10n.menuBadgeBestSeller);
        expect(badge.tone, HikaBadgeTone.brand);
      });

      testWidgets('should show no badge when nothing applies', (tester) async {
        // Act
        await pump(tester, _item());

        // Assert
        expect(find.byType(HikaBadge), findsNothing);
      });
    });

    group('sold out', () {
      testWidgets(
        'should show the sold out badge in place of its own when sold out',
        (tester) async {
          // Act
          await pump(tester, _item(discount: discount), soldOut: true);

          // Assert
          final badge = tester.widget<HikaBadge>(find.byType(HikaBadge));
          expect(badge.label, l10n.menuSoldOutToday);
          expect(badge.tone, HikaBadgeTone.neutral);
        },
      );

      testWidgets('should show the price in textSecondary when sold out', (
        tester,
      ) async {
        // Act
        await pump(tester, _item(), soldOut: true);

        // Assert
        final price = textOf(tester, l10n.money(130));
        expect(price.style!.color, colors.textSecondary);
      });

      testWidgets(
        'should keep the old price and mute the new one when sold out while discounted',
        (tester) async {
          // Act
          await pump(tester, _item(discount: discount), soldOut: true);

          // Assert
          expect(
            textOf(tester, l10n.money(104)).style!.color,
            colors.textSecondary,
          );
          expect(
            textOf(tester, l10n.money(130)).style!.decoration,
            TextDecoration.lineThrough,
          );
        },
      );
    });

    testWidgets('should not overflow at font 1.3 on a narrow screen', (
      tester,
    ) async {
      // Arrange
      tester.view.physicalSize = const Size(312, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // Act: 360 wide less the sheet padding, with every line filled.
      await pump(
        tester,
        _item(sizes: _sizes, discount: discount),
        textScale: 1.3,
      );

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
