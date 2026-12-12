import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/best_seller_card.dart';

const _name = 'بيتزا مارجريتا';

MenuItem _item({
  int? price = 130,
  List<ItemSize> sizes = const [],
  ItemDiscount? discount,
}) => MenuItem(
  id: 'margherita',
  categoryId: 'pizza',
  name: _name,
  price: sizes.isEmpty ? price : null,
  sizes: sizes,
  discount: discount,
  isBestSeller: true,
  isNew: false,
  soldOut: false,
);

void main() {
  const colors = HikaColors.light;
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final now = DateTime(2026, 12, 12, 12);
  final discount = ItemDiscount(
    percent: 20,
    endsAt: now.add(const Duration(hours: 1)),
  );
  const trailingKey = Key('trailing');

  Future<void> pump(
    WidgetTester tester,
    MenuItem item, {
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
        child: BestSellerCard(
          item: item,
          now: now,
          trailing: trailing,
          onTap: onTap,
        ),
      ),
    ),
  );

  /// With no photo the photo shows the name too, and it comes first in the
  /// tree, so the title is the last match.
  Finder title() => find.text(_name).last;

  Text textOf(WidgetTester tester, Finder finder) =>
      tester.widget<Text>(finder);

  Finder photo() => find.byType(HikaNetworkImage);

  group('BestSellerCard', () {
    group('price', () {
      testWidgets('should show the fixed price in textPrimary', (tester) async {
        // Arrange + Act
        await pump(tester, _item());

        // Assert
        final price = textOf(tester, find.text(l10n.money(130)));
        expect(price.style!.color, colors.textPrimary);
        expect(find.textContaining('يبدأ من'), findsNothing);
      });

      testWidgets('should show starts from the lowest size when it has sizes', (
        tester,
      ) async {
        // Arrange
        final item = _item(
          sizes: const [
            ItemSize(key: SizeKey.small, price: 100, soldOut: false),
            ItemSize(key: SizeKey.medium, price: 140, soldOut: false),
          ],
        );

        // Act
        await pump(tester, item);

        // Assert
        expect(find.text('يبدأ من ${l10n.money(100)}'), findsOneWidget);
      });

      testWidgets(
        'should show the discounted price alone in textPrimary when discounted',
        (tester) async {
          // Arrange + Act
          await pump(tester, _item(discount: discount));

          // Assert
          final price = textOf(tester, find.text(l10n.money(104)));
          expect(price.style!.color, colors.textPrimary);
          expect(find.text(l10n.money(130)), findsNothing);
        },
      );

      testWidgets('should show the full price when the discount has ended', (
        tester,
      ) async {
        // Arrange
        final ended = ItemDiscount(percent: 20, endsAt: now);

        // Act
        await pump(tester, _item(discount: ended));

        // Assert
        expect(find.text(l10n.money(130)), findsOneWidget);
        expect(find.text(l10n.money(104)), findsNothing);
      });
    });

    group('text', () {
      testWidgets('should show the name on 2 lines at most', (tester) async {
        // Arrange + Act
        await pump(tester, _item());

        // Assert
        final name = textOf(tester, title());
        expect((name.maxLines, name.overflow), (2, TextOverflow.ellipsis));
        expect(name.style!.color, colors.textPrimary);
      });
    });

    group('photo', () {
      testWidgets('should be a 132 square in a 132 wide card', (tester) async {
        // Arrange + Act
        await pump(tester, _item());

        // Assert
        expect(tester.getSize(photo()), const Size.square(132));
        expect(tester.getSize(find.byType(BestSellerCard)).width, 132);
        expect(tester.widget<HikaNetworkImage>(photo()).inset, 8);
      });

      testWidgets('should show the no photo placeholder when url is null', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _item());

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
    });

    group('trailing', () {
      testWidgets('should put trailing on the photo bottom end corner', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          _item(),
          trailing: const SizedBox.square(key: trailingKey, dimension: 40),
        );

        // Assert: RTL, so the end side is the left.
        expect(
          tester.getBottomLeft(find.byKey(trailingKey)),
          tester.getBottomLeft(photo()),
        );
      });

      testWidgets('should show no trailing when none is given', (tester) async {
        // Arrange + Act
        await pump(tester, _item());

        // Assert
        expect(find.byKey(trailingKey), findsNothing);
      });
    });

    group('semantics', () {
      testWidgets('should read name and price as one label', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();
        final label = [_name, l10n.money(104)].join('\n');

        // Act
        await pump(tester, _item(discount: discount));

        // Assert
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(label: label),
        );
        semantics.dispose();
      });

      testWidgets('should read starts from when it has sizes', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();
        final item = _item(
          sizes: const [
            ItemSize(key: SizeKey.small, price: 100, soldOut: false),
            ItemSize(key: SizeKey.medium, price: 140, soldOut: false),
          ],
        );
        final label = [_name, 'يبدأ من ${l10n.money(100)}'].join('\n');

        // Act
        await pump(tester, item);

        // Assert
        expect(find.bySemanticsLabel(label), findsOneWidget);
        semantics.dispose();
      });

      testWidgets('should keep trailing as its own node', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(
          tester,
          _item(),
          trailing: Semantics(
            label: 'أضف',
            button: true,
            child: const SizedBox.square(dimension: 40),
          ),
        );

        // Assert
        expect(find.bySemanticsLabel('أضف'), findsOneWidget);
        expect(
          find.bySemanticsLabel([_name, l10n.money(130)].join('\n')),
          findsOneWidget,
        );
        semantics.dispose();
      });
    });

    group('tap', () {
      final label = [_name, l10n.money(130)].join('\n');

      testWidgets('should call onTap once when the card is tapped', (
        tester,
      ) async {
        // Arrange
        var taps = 0;
        await pump(tester, _item(), onTap: () => taps++);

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
          _item(),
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
        await pump(tester, _item(), onTap: () {});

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
        await pump(tester, _item());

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
