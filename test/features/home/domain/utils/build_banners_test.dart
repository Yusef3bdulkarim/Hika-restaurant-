import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/home/domain/entities/home_banner.dart';
import 'package:hika_app/features/home/domain/entities/home_content.dart';
import 'package:hika_app/features/home/domain/utils/build_banners.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/utils/menu_item_display.dart';

final _now = DateTime(2026, 12, 17, 12);

const _itemPhoto = 'https://hika.app/item.jpg';
const _mealPhoto = 'https://hika.app/meal.jpg';
const _categoryPhoto = 'https://hika.app/category.jpg';
const _ownPhoto = 'https://hika.app/banner.jpg';

HomeBanner _banner(
  BannerTarget target, {
  String id = 'banner',
  String? imageUrl,
}) =>
    HomeBanner(id: id, title: 'بيتزا تونة', target: target, imageUrl: imageUrl);

MenuItem _item({
  String id = 'tuna',
  int? price = 100,
  List<ItemSize> sizes = const [],
  ItemDiscount? discount,
  bool isNew = false,
  bool isBestSeller = false,
  bool soldOut = false,
  String? imageUrl = _itemPhoto,
}) => MenuItem(
  id: id,
  categoryId: 'pizza',
  name: 'تونة',
  imageUrl: imageUrl,
  price: price,
  sizes: sizes,
  discount: discount,
  isBestSeller: isBestSeller,
  isNew: isNew,
  soldOut: soldOut,
);

ItemDiscount _discount(DateTime endsAt) =>
    ItemDiscount(percent: 20, endsAt: endsAt);

Meal _meal({
  int? oldPrice,
  bool soldOut = false,
  List<MealSlot> slots = const [],
  String? imageUrl = _mealPhoto,
}) => Meal(
  id: 'combo',
  name: 'كومبو',
  imageUrl: imageUrl,
  price: 265,
  oldPrice: oldPrice,
  soldOut: soldOut,
  slots: slots,
);

Menu _menu({
  List<MenuItem> items = const [],
  List<Meal> meals = const [],
  String? categoryPhoto = _categoryPhoto,
}) => Menu(
  categories: [
    MenuCategory(
      id: 'pizza',
      name: 'بيتزا',
      imageUrl: categoryPhoto,
      items: items,
    ),
  ],
  meals: meals,
);

List<ShownBanner> _build(
  List<HomeBanner> banners, {
  Menu? menu,
  bool hasOffers = false,
}) => buildBanners(
  banners: banners,
  menu: menu ?? _menu(),
  hasOffers: hasOffers,
  now: _now,
);

const _toItem = ItemBannerTarget('tuna');
const _toMeal = MealBannerTarget('combo');
const _toCategory = CategoryBannerTarget('pizza');
const _toOffers = OffersBannerTarget();

void main() {
  group('buildBanners', () {
    group('item', () {
      test('should show the id, title, target, photo and price when the item is available', () {
        final result = _build([
          _banner(_toItem, id: 'b1'),
        ], menu: _menu(items: [_item()]));

        expect(result, const [
          ShownBanner(
            id: 'b1',
            title: 'بيتزا تونة',
            target: _toItem,
            imageUrl: _itemPhoto,
            price: (price: 100, oldPrice: null, startsFrom: false),
          ),
        ]);
      });

      test('should hide the banner when the item is missing', () {
        final result = _build([
          _banner(_toItem),
        ], menu: _menu(items: [_item(id: 'other')]));

        expect(result, isEmpty);
      });

      test('should hide the banner when the item is sold out', () {
        final result = _build([
          _banner(_toItem),
        ], menu: _menu(items: [_item(soldOut: true)]));

        expect(result, isEmpty);
      });

      test('should hide the banner when every size is sold out', () {
        final item = _item(
          price: null,
          sizes: const [
            ItemSize(key: SizeKey.small, price: 100, soldOut: true),
            ItemSize(key: SizeKey.large, price: 150, soldOut: true),
          ],
        );

        expect(_build([_banner(_toItem)], menu: _menu(items: [item])), isEmpty);
      });

      test(
        'should show the lowest available size price when the item has sizes',
        () {
          final item = _item(
            price: null,
            sizes: const [
              ItemSize(key: SizeKey.small, price: 100, soldOut: true),
              ItemSize(key: SizeKey.medium, price: 150, soldOut: false),
              ItemSize(key: SizeKey.large, price: 200, soldOut: false),
            ],
          );

          final result = _build([_banner(_toItem)], menu: _menu(items: [item]));

          expect(result.single.price, (
            price: 150,
            oldPrice: null,
            startsFrom: true,
          ));
        },
      );

      test('should show the discounted price with the old one when a discount runs', () {
        final item = _item(
          discount: _discount(_now.add(const Duration(seconds: 1))),
        );

        final result = _build([_banner(_toItem)], menu: _menu(items: [item]));

        expect(result.single.price, (
          price: 80,
          oldPrice: 100,
          startsFrom: false,
        ));
      });

      test('should show the discount badge when a discount runs', () {
        final item = _item(
          discount: _discount(_now.add(const Duration(seconds: 1))),
        );

        final result = _build([_banner(_toItem)], menu: _menu(items: [item]));

        expect(result.single.badge, const DiscountBadge(20));
      });

      test(
        'should show the full price and no badge when the discount ended',
        () {
          final result = _build([
            _banner(_toItem),
          ], menu: _menu(items: [_item(discount: _discount(_now))]));

          expect(
            (result.single.price, result.single.badge),
            ((price: 100, oldPrice: null, startsFrom: false), null),
          );
        },
      );

      test('should show the new badge when the item is new', () {
        final result = _build([
          _banner(_toItem),
        ], menu: _menu(items: [_item(isNew: true, isBestSeller: true)]));

        expect(result.single.badge, const NewBadge());
      });

      test('should show no badge when the item is only a best seller', () {
        final result = _build([
          _banner(_toItem),
        ], menu: _menu(items: [_item(isBestSeller: true)]));

        expect(result.single.badge, isNull);
      });
    });

    group('meal', () {
      test('should show the meal photo, price and old price with no badge when the meal is available', () {
        final result = _build([
          _banner(_toMeal),
        ], menu: _menu(meals: [_meal(oldPrice: 295)]));

        expect(result, const [
          ShownBanner(
            id: 'banner',
            title: 'بيتزا تونة',
            target: _toMeal,
            imageUrl: _mealPhoto,
            price: (price: 265, oldPrice: 295, startsFrom: false),
          ),
        ]);
      });

      test('should hide the banner when the meal is missing', () {
        expect(_build([_banner(_toMeal)]), isEmpty);
      });

      test('should hide the banner when the meal is sold out', () {
        final result = _build([
          _banner(_toMeal),
        ], menu: _menu(meals: [_meal(soldOut: true)]));

        expect(result, isEmpty);
      });

      test('should hide the banner when a part of the meal is sold out', () {
        final option = MealOption(item: _item(soldOut: true), priceDiff: 0);
        final slot = MealSlot(
          name: 'البيتزا',
          fixed: true,
          options: [option],
          defaultOption: option,
        );

        final result = _build(
          [_banner(_toMeal)],
          menu: _menu(
            meals: [
              _meal(slots: [slot]),
            ],
          ),
        );

        expect(result, isEmpty);
      });
    });

    group('category', () {
      test('should show the category photo with no price or badge when one item is available', () {
        final menu = _menu(
          items: [
            _item(soldOut: true),
            _item(id: 'cheese', isNew: true),
          ],
        );

        expect(_build([_banner(_toCategory)], menu: menu), const [
          ShownBanner(
            id: 'banner',
            title: 'بيتزا تونة',
            target: _toCategory,
            imageUrl: _categoryPhoto,
          ),
        ]);
      });

      test('should hide the banner when the category is missing', () {
        final result = _build([
          _banner(const CategoryBannerTarget('crepe')),
        ], menu: _menu(items: [_item()]));

        expect(result, isEmpty);
      });

      test('should hide the banner when the category has no items', () {
        expect(_build([_banner(_toCategory)]), isEmpty);
      });

      test(
        'should hide the banner when every item of the category is sold out',
        () {
          final menu = _menu(
            items: [
              _item(soldOut: true),
              _item(id: 'cheese', soldOut: true),
            ],
          );

          expect(_build([_banner(_toCategory)], menu: menu), isEmpty);
        },
      );
    });

    group('offers', () {
      test('should show the banner with no photo, price or badge when there are offers', () {
        expect(_build([_banner(_toOffers)], hasOffers: true), const [
          ShownBanner(id: 'banner', title: 'بيتزا تونة', target: _toOffers),
        ]);
      });

      test('should hide the banner when there are no offers', () {
        expect(_build([_banner(_toOffers)]), isEmpty);
      });
    });

    group('photo', () {
      final menu = _menu(items: [_item()], meals: [_meal()]);
      for (final target in const [_toItem, _toMeal, _toCategory, _toOffers]) {
        test(
          'should use the photo of the banner when it has one and opens $target',
          () {
            final result = _build(
              [_banner(target, imageUrl: _ownPhoto)],
              menu: menu,
              hasOffers: true,
            );

            expect(result.single.imageUrl, _ownPhoto);
          },
        );
      }

      test('should use the photo of the target when the one of the banner is blank', () {
        final result = _build([_banner(_toItem, imageUrl: ' ')], menu: menu);

        expect(result.single.imageUrl, _itemPhoto);
      });

      final bare = _menu(
        items: [_item(imageUrl: null)],
        meals: [_meal(imageUrl: null)],
        categoryPhoto: null,
      );
      for (final target in const [_toItem, _toMeal, _toCategory]) {
        test(
          'should have no photo when neither the banner nor $target has one',
          () {
            final result = _build([_banner(target)], menu: bare);

            expect(result.single.imageUrl, isNull);
          },
        );
      }
    });

    group('list', () {
      test('should keep the given order', () {
        final result = _build(
          [
            _banner(_toOffers, id: 'b'),
            _banner(_toItem, id: 'c'),
            _banner(_toCategory, id: 'a'),
          ],
          menu: _menu(items: [_item()]),
          hasOffers: true,
        );

        expect(result.map((b) => b.id), ['b', 'c', 'a']);
      });

      test('should show the first 5 that are left when some are hidden', () {
        final result = _build([
          _banner(_toMeal, id: 'hidden-1'),
          for (var i = 1; i <= 3; i++) _banner(_toItem, id: 'shown-$i'),
          _banner(_toOffers, id: 'hidden-2'),
          for (var i = 4; i <= 6; i++) _banner(_toItem, id: 'shown-$i'),
        ], menu: _menu(items: [_item()]));

        expect(result.map((b) => b.id), [
          for (var i = 1; i <= 5; i++) 'shown-$i',
        ]);
      });

      test('should be empty when there are no banners', () {
        expect(_build(const []), isEmpty);
      });
    });
  });
}
