import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/core/widgets/qty_stepper.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/utils/quick_line.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/home/presentation/widgets/home_item_card.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/utils/menu_item_display.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_add_button.dart';

import '../../../../helpers/fake_cache_manager.dart';
import '../../../../helpers/mock_cart_bloc.dart';

const _name = 'فطير ميكس جبن';
const _url = 'https://example.com/photo.png';

MenuItem _item({
  String name = _name,
  int? price = 200,
  String? imageUrl,
  List<ItemSize> sizes = const [],
  ItemDiscount? discount,
  bool isNew = false,
}) => MenuItem(
  id: 'feteer',
  categoryId: 'feteer',
  name: name,
  price: sizes.isEmpty ? price : null,
  imageUrl: imageUrl,
  sizes: sizes,
  discount: discount,
  isBestSeller: true,
  isNew: isNew,
  soldOut: false,
);

const _sizes = [
  ItemSize(key: SizeKey.small, price: 200, soldOut: false),
  ItemSize(key: SizeKey.medium, price: 240, soldOut: false),
];

void main() {
  const colors = HikaColors.light;
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final now = DateTime(2026, 12, 12, 12);
  final discount = ItemDiscount(
    percent: 15,
    endsAt: now.add(const Duration(hours: 1)),
  );
  const trailingKey = Key('trailing');

  // Loaded photos stay in the image cache; each test starts empty.
  tearDown(() {
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
  });

  Future<void> pump(
    WidgetTester tester,
    MenuItem item, {
    ItemBadge rowBadge = const BestSellerBadge(),
    Widget? trailing,
    VoidCallback? onTap,
    FakeCacheManager? cacheManager,
    CartState cart = const CartState(),
    double textScale = 1,
  }) => tester.pumpWidget(
    BlocProvider<CartBloc>.value(
      value: mockCartBloc(initial: cart),
      child: MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Align(
            alignment: Alignment.topCenter,
            child: HomeItemCard(
              item: item,
              now: now,
              rowBadge: rowBadge,
              trailing: trailing,
              onTap: onTap,
              cacheManager: cacheManager,
            ),
          ),
        ),
      ),
    ),
  );

  /// With no photo the photo shows the name too, and it comes first in the
  /// tree, so the title is the last match.
  Finder title() => find.text(_name).last;

  Finder photo() => find.byType(HikaNetworkImage);

  TextStyle styleOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!;

  group('HomeItemCard', () {
    group('price', () {
      testWidgets('should show the fixed price alone in textPrimary when not '
          'discounted', (tester) async {
        // Arrange + Act
        await pump(tester, _item());

        // Assert
        expect(styleOf(tester, l10n.money(200)).color, colors.textPrimary);
        expect(find.textContaining('ج.م'), findsOneWidget);
      });

      testWidgets('should show starts from the lowest size when it has sizes', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _item(sizes: _sizes));

        // Assert
        expect(find.text('يبدأ من ${l10n.money(200)}'), findsOneWidget);
      });

      testWidgets('should show the new price in green and the old one struck '
          'when discounted', (tester) async {
        // Arrange + Act
        await pump(tester, _item(discount: discount));

        // Assert
        expect(styleOf(tester, l10n.money(170)).color, colors.positiveDeep);
        expect(
          styleOf(tester, l10n.money(200)).decoration,
          TextDecoration.lineThrough,
        );
      });
    });

    group('badge', () {
      testWidgets('should show the discount at the top start of the photo', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _item(discount: discount));

        // Assert: RTL, so the start side is the right.
        final badge = find.byType(HikaBadge);
        expect(
          tester.widget<HikaBadge>(badge).label,
          l10n.menuBadgeDiscount(15),
        );
        expect(
          tester.getTopRight(badge),
          tester.getTopRight(photo()) + const Offset(-8, 8),
        );
      });

      testWidgets('should show new when the item is new', (tester) async {
        // Arrange + Act
        await pump(tester, _item(isNew: true));

        // Assert
        expect(find.text(l10n.menuBadgeNew), findsOneWidget);
      });

      testWidgets('should show no badge when the item is only a best seller', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _item());

        // Assert
        expect(find.byType(HikaBadge), findsNothing);
      });

      testWidgets('should leave new out when the row is the new items', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _item(isNew: true), rowBadge: const NewBadge());

        // Assert
        expect(find.byType(HikaBadge), findsNothing);
      });

      testWidgets('should show the discount of a new item when the row is the '
          'new items', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _item(isNew: true, discount: discount),
          rowBadge: const NewBadge(),
        );

        // Assert
        expect(find.text(l10n.menuBadgeDiscount(15)), findsOneWidget);
      });
    });

    group('photo', () {
      testWidgets('should fill a 156 square with radius 16 when loaded', (
        tester,
      ) async {
        // Arrange
        final cache = await loadedPhotoCache(tester, _url);

        // Act
        await pump(tester, _item(imageUrl: _url), cacheManager: cache);

        // Assert
        expect(tester.getSize(photo()), const Size.square(156));
        expect(tester.getSize(find.byType(HomeItemCard)).width, 156);
        final image = find.byWidgetPredicate(
          (w) => w is Image && w.semanticLabel == _name,
        );
        expect(tester.widget<Image>(image).fit, BoxFit.cover);
        expect(
          tester.widget<HikaNetworkImage>(photo()).shape,
          isA<HikaImageRounded>().having((s) => s.radius, 'radius', 16),
        );
      });

      testWidgets('should show the placeholder when the item has no photo', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _item());

        // Assert
        final icon = tester.widget<HikaIcon>(
          find.descendant(of: photo(), matching: find.byType(HikaIcon)),
        );
        expect(icon.icon, HikaIcons.oven);
      });

      testWidgets('should show the retry when the photo fails', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          _item(imageUrl: _url),
          cacheManager: FakeCacheManager.failing(),
        );
        await tester.pump();

        // Assert
        expect(find.text(l10n.imageRetry), findsOneWidget);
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

      testWidgets('should not overflow at 130 % with the stepper open', (
        tester,
      ) async {
        // Arrange
        const name = 'صاروخ فراخ مشوية بالجبنة والخضار والصوص الحار';
        final item = _item(name: name, price: 12000, discount: discount);

        // Act
        await pump(
          tester,
          item,
          trailing: ItemAddButton(item: item, now: now, onOpen: () {}),
          cart: CartState(
            cart: Cart(lines: [quickLine(item, now).withQty(20)]),
          ),
          textScale: 1.3,
        );

        // Assert
        expect(tester.takeException(), isNull);
        final stepper = tester.getRect(find.byType(QtyStepper));
        final box = tester.getRect(photo());
        expect(stepper.left, greaterThanOrEqualTo(box.left));
        expect(stepper.right, lessThanOrEqualTo(box.right));
      });
    });

    group('semantics', () {
      testWidgets('should read name, badge, price and old price as one label', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, _item(sizes: _sizes, discount: discount));

        // Assert
        final label = [
          _name,
          l10n.menuBadgeDiscount(15),
          'يبدأ من ${l10n.money(170)}',
          'بدلا من ${l10n.money(200)}',
        ].join('\n');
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
          find.bySemanticsLabel([_name, l10n.money(200)].join('\n')),
          findsOneWidget,
        );
        semantics.dispose();
      });

      testWidgets('should read as a button when onTap is given', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, _item(), onTap: () {});

        // Assert
        final label = [_name, l10n.money(200)].join('\n');
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(label: label, isButton: true, hasTapAction: true),
        );
        semantics.dispose();
      });
    });

    group('tap', () {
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
    });
  });
}
