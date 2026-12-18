import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/features/home/domain/entities/home_banner.dart';
import 'package:hika_app/features/home/domain/entities/home_content.dart';
import 'package:hika_app/features/home/presentation/widgets/home_banner_card.dart';
import 'package:hika_app/features/menu/domain/utils/menu_item_display.dart';

import '../../../../helpers/fake_cache_manager.dart';

const _title = 'بيتزا تونة';
const _url = 'https://example.com/photo.png';

ShownBanner _banner({
  String title = _title,
  String? imageUrl,
  ItemBadge? badge,
  PriceTag? price = (price: 120, oldPrice: 150, startsFrom: false),
}) => ShownBanner(
  id: 'tuna',
  title: title,
  target: const ItemBannerTarget('tuna'),
  imageUrl: imageUrl,
  badge: badge,
  price: price,
);

void main() {
  const colors = HikaColors.light;
  final l10n = lookupAppLocalizations(const Locale('ar'));

  // Loaded photos stay in the image cache; each test starts empty.
  tearDown(() {
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
  });

  /// [width] is the one of a card in the row on a 375 screen.
  Future<void> pump(
    WidgetTester tester,
    ShownBanner banner, {
    VoidCallback? onTap,
    FakeCacheManager? cacheManager,
    double width = 320,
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
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width),
            child: HomeBannerCard(
              banner: banner,
              semanticName: '${banner.title} 1 من 3',
              onTap: onTap ?? () {},
              cacheManager: cacheManager,
            ),
          ),
        ),
      ),
    ),
  );

  Finder card() => find.byType(HomeBannerCard);
  Finder photo() => find.byType(HikaNetworkImage);
  final order = find.text('اطلب الآن');

  /// With no photo the photo shows the title too, and it comes first in the
  /// tree, so the title is the last match.
  Finder title([String text = _title]) => find.text(text).last;

  TextStyle styleOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!;

  group('HomeBannerCard', () {
    group('layout', () {
      testWidgets('should fill the width and be 160 high when the text is '
          'short', (tester) async {
        // Arrange + Act
        await pump(tester, _banner(price: null));

        // Assert
        expect(tester.getSize(card()), const Size(320, 160));
      });

      testWidgets('should keep the text in the right half and the photo on the '
          'left', (tester) async {
        // Arrange + Act
        await pump(tester, _banner(badge: const DiscountBadge(20)));

        // Assert
        final box = tester.getRect(card());
        expect(tester.getRect(photo()).left, box.left);
        expect(tester.getRect(photo()).width, closeTo(320 * 0.55, 0.01));
        expect(tester.getRect(photo()).height, box.height);
        for (final finder in [
          title(),
          find.text(l10n.money(120)),
          find.text(l10n.money(150)),
          order,
        ]) {
          expect(tester.getRect(finder).left, greaterThan(box.center.dx));
          expect(tester.getRect(finder).right, lessThanOrEqualTo(box.right));
        }
      });

      testWidgets('should end the fade at the middle of the card', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _banner());

        // Assert
        final fade = tester
            .widgetList<DecoratedBox>(find.byType(DecoratedBox))
            .map((box) => box.decoration)
            .whereType<BoxDecoration>()
            .map((decoration) => decoration.gradient)
            .whereType<LinearGradient>()
            .single;
        expect(fade.begin, AlignmentDirectional.centerStart);
        expect(fade.stops!.last, 0.5);
        expect(fade.colors.first, colors.surfaceMuted);
        expect(fade.colors.last.a, 0);
      });

      testWidgets('should grow and cut nothing at 130 % on a narrow screen', (
        tester,
      ) async {
        // Arrange
        const name = 'فطير حلو فور سيزون';
        final banner = _banner(
          title: name,
          badge: const DiscountBadge(20),
          price: (price: 12500, oldPrice: 15000, startsFrom: true),
        );

        // Act
        await pump(tester, banner, width: 265, textScale: 1.3);

        // Assert
        expect(tester.takeException(), isNull);
        final box = tester.getRect(card());
        expect(box.height, greaterThan(HomeBannerCard.minHeight));
        expect(tester.getRect(order).bottom, lessThan(box.bottom));
        final price = tester.getRect(find.text(l10n.money(12500)));
        expect(price.left, greaterThanOrEqualTo(box.center.dx));
      });
    });

    group('text', () {
      testWidgets('should show the title on 2 lines at most', (tester) async {
        // Arrange + Act
        await pump(tester, _banner());

        // Assert
        final text = tester.widget<Text>(title());
        expect((text.maxLines, text.overflow), (2, TextOverflow.ellipsis));
      });

      testWidgets('should show the price as the biggest text with the old one '
          'struck', (tester) async {
        // Arrange + Act
        await pump(tester, _banner());

        // Assert
        final price = styleOf(tester, l10n.money(120));
        expect(price.color, colors.positiveDeep);
        expect(
          price.fontSize,
          greaterThan(tester.widget<Text>(title()).style!.fontSize!),
        );
        expect(
          styleOf(tester, l10n.money(150)).decoration,
          TextDecoration.lineThrough,
        );
      });

      // The test font draws each letter as wide as its size: the price is
      // 7 × 24 = 168 wide and the old one 7 × 13 = 91.
      testWidgets('should put the old price after the price on the same line '
          'when there is room', (tester) async {
        // Arrange + Act
        await pump(tester, _banner(), width: 700);

        // Assert
        final price = tester.getRect(find.text(l10n.money(120)));
        final old = tester.getRect(find.text(l10n.money(150)));
        expect(old.right, lessThan(price.left));
        expect(old.bottom, closeTo(price.bottom, 0.5));
        expect(price.width, 168);
      });

      testWidgets('should shrink the price to keep the old one on its line '
          'when the room is a little short', (tester) async {
        // Arrange + Act: a little less room than the price needs.
        await pump(tester, _banner(), width: 536);

        // Assert
        final price = tester.getRect(find.text(l10n.money(120)));
        final old = tester.getRect(find.text(l10n.money(150)));
        expect(old.right, lessThan(price.left));
        expect(price.width, inExclusiveRange(168 * 0.8, 168));
      });

      testWidgets('should put the old price under the price when the price '
          'would shrink below 80 %', (tester) async {
        // Arrange + Act: room for about 65 % of the price.
        await pump(tester, _banner(), width: 466);

        // Assert
        final price = tester.getRect(find.text(l10n.money(120)));
        final old = tester.getRect(find.text(l10n.money(150)));
        expect(old.top, greaterThanOrEqualTo(price.bottom));
      });

      testWidgets('should show no old price when there is none', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          _banner(price: (price: 180, oldPrice: null, startsFrom: false)),
        );

        // Assert
        expect(find.textContaining('ج.م'), findsOneWidget);
        expect(find.text('يبدأ من'), findsNothing);
      });

      testWidgets('should show starts from when the item has sizes', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          _banner(price: (price: 120, oldPrice: null, startsFrom: true)),
        );

        // Assert
        expect(find.text('يبدأ من'), findsOneWidget);
      });

      testWidgets('should show the title and the button alone when there is '
          'no price', (tester) async {
        // Arrange + Act
        await pump(tester, _banner(price: null));

        // Assert
        expect(find.textContaining('ج.م'), findsNothing);
        expect(find.byType(HikaBadge), findsNothing);
        expect(order, findsOneWidget);
      });

      testWidgets('should show the badge when there is one', (tester) async {
        // Arrange + Act
        await pump(tester, _banner(badge: const DiscountBadge(20)));

        // Assert: on the top left corner of the photo.
        final box = tester.getRect(card());
        final badge = tester.getRect(find.byType(HikaBadge));
        expect(find.text(l10n.menuBadgeDiscount(20)), findsOneWidget);
        expect(badge.left, box.left + 12);
        expect(badge.top, box.top + 12);
      });
    });

    group('photo', () {
      testWidgets('should keep the start side of the photo when it is cut', (
        tester,
      ) async {
        // Arrange
        final cache = await loadedPhotoCache(tester, _url);

        // Act
        await pump(tester, _banner(imageUrl: _url), cacheManager: cache);

        // Assert
        final image = tester.widget<Image>(
          find.byWidgetPredicate(
            (w) => w is Image && w.semanticLabel == _title,
          ),
        );
        expect(
          (image.fit, image.alignment),
          (BoxFit.cover, AlignmentDirectional.centerStart),
        );
      });

      testWidgets('should show the placeholder when there is no photo', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _banner());

        // Assert
        final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
        expect(icon.icon, HikaIcons.oven);
      });

      testWidgets('should load the photo again when it failed and is tapped', (
        tester,
      ) async {
        // Arrange
        var taps = 0;
        final cache = FakeCacheManager.failing();
        await pump(
          tester,
          _banner(imageUrl: _url),
          cacheManager: cache,
          onTap: () => taps++,
        );
        await tester.pump();

        // Act
        await tester.tap(find.text(l10n.imageRetry));
        await tester.pump();

        // Assert
        expect((cache.requests, taps), (2, 0));
      });
    });

    group('tap', () {
      testWidgets('should call onTap when the button is tapped', (
        tester,
      ) async {
        // Arrange
        var taps = 0;
        await pump(tester, _banner(), onTap: () => taps++);

        // Act
        await tester.tap(order);

        // Assert
        expect(taps, 1);
      });

      testWidgets('should call onTap when the photo side is tapped', (
        tester,
      ) async {
        // Arrange
        var taps = 0;
        await pump(tester, _banner(), onTap: () => taps++);

        // Act
        await tester.tap(photo());

        // Assert
        expect(taps, 1);
      });

      testWidgets('should darken the button while the card is pressed', (
        tester,
      ) async {
        // Arrange
        Color fill() =>
            (tester
                        .widget<Container>(
                          find
                              .ancestor(
                                of: order,
                                matching: find.byType(Container),
                              )
                              .first,
                        )
                        .decoration!
                    as BoxDecoration)
                .color!;
        await pump(tester, _banner());
        final before = fill();

        // Act
        final press = await tester.press(title());
        await tester.pump(const Duration(milliseconds: 200));

        // Assert
        expect((before, fill()), (colors.primary, colors.primaryPressed));
        await press.up();
        await tester.pumpAndSettle();
      });
    });

    group('semantics', () {
      testWidgets('should read the name, the badge and the prices as one '
          'button', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(
          tester,
          _banner(
            badge: const DiscountBadge(20),
            price: (price: 120, oldPrice: 150, startsFrom: true),
          ),
        );

        // Assert
        final label = [
          '$_title 1 من 3',
          l10n.menuBadgeDiscount(20),
          'يبدأ من ${l10n.money(120)}',
          'بدلا من ${l10n.money(150)}',
        ].join('\n');
        expect(
          tester.getSemantics(card()),
          isSemantics(label: label, isButton: true, hasTapAction: true),
        );
        semantics.dispose();
      });
    });
  });
}
