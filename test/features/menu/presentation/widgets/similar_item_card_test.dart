import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/similar_item_card.dart';

const _name = 'بيتزا خضار';

const _sizes = [
  ItemSize(key: SizeKey.small, price: 90, soldOut: false),
  ItemSize(key: SizeKey.medium, price: 120, soldOut: false),
];

MenuItem _item({List<ItemSize> sizes = const [], ItemDiscount? discount}) =>
    MenuItem(
      id: 'veg',
      categoryId: 'pizza',
      name: _name,
      price: sizes.isEmpty ? 130 : null,
      sizes: sizes,
      discount: discount,
      isBestSeller: false,
      isNew: false,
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
    VoidCallback? onTap,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: 104,
          child: SimilarItemCard(item: item, now: now, onTap: onTap ?? () {}),
        ),
      ),
    ),
  );

  /// With no photo the photo shows the name too, and it comes first in the
  /// tree, so the title is the last match.
  Finder title() => find.text(_name).last;

  Text textOf(WidgetTester tester, Finder finder) =>
      tester.widget<Text>(finder);

  group('SimilarItemCard', () {
    testWidgets('should show the name on 2 lines at most', (tester) async {
      // Act
      await pump(tester, _item());

      // Assert
      final name = textOf(tester, title());
      expect((name.maxLines, name.overflow), (2, TextOverflow.ellipsis));
      expect(name.style!.color, colors.textPrimary);
    });

    testWidgets('should show the photo as an 88 square', (tester) async {
      // Act
      await pump(tester, _item());

      // Assert
      expect(
        tester.getSize(find.byType(HikaNetworkImage)),
        const Size.square(88),
      );
    });

    group('price', () {
      testWidgets('should show the fixed price in textPrimary', (tester) async {
        // Act
        await pump(tester, _item());

        // Assert
        final price = textOf(tester, find.text(l10n.money(130)));
        expect(price.style!.color, colors.textPrimary);
      });

      testWidgets('should show starts from the lowest size when it has sizes', (
        tester,
      ) async {
        // Act
        await pump(tester, _item(sizes: _sizes));

        // Assert
        expect(find.text(l10n.menuStartsFrom(l10n.money(90))), findsOneWidget);
      });

      testWidgets('should show the discounted price in green when discounted', (
        tester,
      ) async {
        // Act
        await pump(tester, _item(discount: discount));

        // Assert: 130 at 20 % off = 104.
        final price = textOf(tester, find.text(l10n.money(104)));
        expect(price.style!.color, colors.positiveDeep);
        expect(find.text(l10n.money(130)), findsNothing);
      });
    });

    testWidgets('should read name and price as one label', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      final label = [_name, l10n.money(104)].join('\n');

      // Act
      await pump(tester, _item(discount: discount));

      // Assert
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(label: label, isButton: true),
      );
      semantics.dispose();
    });

    testWidgets('should call onTap when the card is tapped', (tester) async {
      // Arrange
      var taps = 0;
      await pump(tester, _item(), onTap: () => taps++);

      // Act
      await tester.tap(find.byType(SimilarItemCard));
      await tester.pumpAndSettle();

      // Assert
      expect(taps, 1);
    });
  });
}
