import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/home/domain/entities/home_banner.dart';
import 'package:hika_app/features/home/domain/entities/home_content.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/utils/menu_item_display.dart';
import 'package:hika_app/features/offers/domain/entities/offers.dart';

const _item = MenuItem(
  id: 'tuna',
  categoryId: 'pizza',
  name: 'تونة',
  price: 100,
  isBestSeller: true,
  isNew: false,
  soldOut: false,
);

const _meal = Meal(
  id: 'combo',
  name: 'كومبو',
  price: 265,
  soldOut: false,
  slots: [],
);

ShownBanner _banner({
  String id = 'b',
  String title = 'بيتزا تونة',
  BannerTarget target = const ItemBannerTarget('tuna'),
  String? imageUrl = 'tuna.jpg',
  ItemBadge? badge = const NewBadge(),
  PriceTag? price = const (price: 100, oldPrice: null, startsFrom: false),
}) => ShownBanner(
  id: id,
  title: title,
  target: target,
  imageUrl: imageUrl,
  badge: badge,
  price: price,
);

HomeContent _content({
  List<ShownBanner>? banners,
  List<HomeTile>? tiles,
  List<MenuItem>? bestSellers,
  List<Meal>? meals,
  List<MenuItem>? newItems,
  List<Offer>? offers,
}) => HomeContent(
  banners: banners ?? [_banner()],
  tiles: tiles ?? [const AllMenuTile()],
  bestSellers: bestSellers ?? [_item],
  meals: meals ?? [_meal],
  newItems: newItems ?? [_item],
  offers:
      offers ??
      [
        ItemOffer(
          item: _item,
          lastDay: DateTime.utc(2026, 12, 20),
          daysLeft: 3,
        ),
      ],
);

void main() {
  group('HomeContent', () {
    test('should be equal when every block is the same', () {
      expect(_content(), _content());
    });

    final others = {
      'banners': _content(banners: const []),
      'tiles': _content(tiles: const []),
      'best sellers': _content(bestSellers: const []),
      'meals': _content(meals: const []),
      'new items': _content(newItems: const []),
      'offers': _content(offers: const []),
    };
    for (final MapEntry(key: name, value: other) in others.entries) {
      test('should differ when the $name differ', () {
        expect(other, isNot(_content()));
      });
    }
  });

  group('ShownBanner', () {
    test('should be equal when every field is the same', () {
      expect(_banner(), _banner());
    });

    final others = {
      'id': _banner(id: 'other'),
      'title': _banner(title: 'كومبو السهرة'),
      'target': _banner(target: const OffersBannerTarget()),
      'photo': _banner(imageUrl: null),
      'badge': _banner(badge: null),
      'price': _banner(price: null),
    };
    for (final MapEntry(key: name, value: other) in others.entries) {
      test('should differ when the $name differs', () {
        expect(other, isNot(_banner()));
      });
    }
  });

  group('MealsTile', () {
    MealsTile tile({String? imageUrl = 'a.jpg', bool soldOut = false}) =>
        MealsTile(imageUrl: imageUrl, soldOut: soldOut);

    test('should be equal when every field is the same', () {
      expect(tile(), tile());
    });

    test('should differ when the photo differs', () {
      expect(tile(imageUrl: null), isNot(tile()));
    });

    test('should differ when only one is sold out', () {
      expect(tile(soldOut: true), isNot(tile()));
    });
  });

  group('CategoryTile', () {
    CategoryTile tile({
      String categoryId = 'pizza',
      String name = 'بيتزا',
      String? imageUrl = 'a.jpg',
      bool soldOut = false,
    }) => CategoryTile(
      categoryId: categoryId,
      name: name,
      imageUrl: imageUrl,
      soldOut: soldOut,
    );

    test('should be equal when every field is the same', () {
      expect(tile(), tile());
    });

    final others = {
      'category id': tile(categoryId: 'crepe'),
      'name': tile(name: 'كريب'),
      'photo': tile(imageUrl: null),
      'sold out mark': tile(soldOut: true),
    };
    for (final MapEntry(key: name, value: other) in others.entries) {
      test('should differ when the $name differs', () {
        expect(other, isNot(tile()));
      });
    }
  });
}
