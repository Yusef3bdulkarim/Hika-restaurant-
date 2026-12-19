import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/home/domain/entities/home_banner.dart';
import 'package:hika_app/features/home/domain/entities/home_content.dart';
import 'package:hika_app/features/home/domain/utils/build_home.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/entities/menu_tile.dart';
import 'package:hika_app/features/offers/domain/entities/offers.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';

final _now = DateTime(2026, 12, 17, 12);

/// Noon, [days] calendar days after [_now].
DateTime _inDays(int days) => DateTime(2026, 12, 17 + days, 12);

PromoCode _code(String code, DateTime endsAt) =>
    PromoCode(code: code, value: const PercentOff(20), endsAt: endsAt);

MenuItem _item(
  String id, {
  DateTime? discountEnd,
  bool isBestSeller = false,
  bool isNew = false,
  bool soldOut = false,
  String categoryId = 'pizza',
}) => MenuItem(
  id: id,
  categoryId: categoryId,
  name: 'بيتزا',
  price: 100,
  discount: discountEnd == null
      ? null
      : ItemDiscount(percent: 20, endsAt: discountEnd),
  isBestSeller: isBestSeller,
  isNew: isNew,
  soldOut: soldOut,
);

Meal _meal(
  String id, {
  bool soldOut = false,
  List<MealSlot> slots = const [],
}) => Meal(id: id, name: 'وجبة', price: 200, soldOut: soldOut, slots: slots);

const _offersBanner = HomeBanner(
  id: 'offers',
  title: 'عروض هيكا',
  target: OffersBannerTarget(),
);

HomeContent _build({
  List<MenuItem> items = const [],
  List<MenuItem> crepes = const [],
  List<Meal> meals = const [],
  List<HomeBanner> banners = const [],
  List<PromoCode> codes = const [],
}) => buildHome(
  menu: Menu(
    categories: [
      MenuCategory(id: 'pizza', name: 'بيتزا', items: items),
      MenuCategory(id: 'crepe', name: 'كريب', items: crepes),
    ],
    meals: meals,
  ),
  banners: banners,
  codes: codes,
  now: _now,
);

/// The code or the item id of each offer.
List<String> _ids(List<Offer> offers) => [
  for (final offer in offers)
    switch (offer) {
      CodeOffer(:final code) => code.code,
      ItemOffer(:final item) => item.id,
    },
];

void main() {
  group('buildHome', () {
    test(
      'should have only the whole menu tile when there is nothing to show',
      () {
        expect(
          _build(),
          const HomeContent(
            banners: [],
            tiles: [AllMenuTile()],
            bestSellers: [],
            meals: [],
            newItems: [],
            offers: [],
          ),
        );
      },
    );

    test('should build the tiles from the menu', () {
      final result = _build(items: [_item('a')], meals: [_meal('m')]);

      expect(result.tiles, const [
        MealsTile(soldOut: false),
        CategoryTile(categoryId: 'pizza', name: 'بيتزا', soldOut: false),
        AllMenuTile(),
      ]);
    });

    test('should show the available best sellers only', () {
      final result = _build(
        items: [
          _item('a'),
          _item('b', isBestSeller: true, soldOut: true),
          _item('c', isBestSeller: true),
        ],
      );

      expect(result.bestSellers.map((i) => i.id), ['c']);
    });

    test('should show the available meals only, in menu order', () {
      final option = MealOption(item: _item('x', soldOut: true), priceDiff: 0);
      final slot = MealSlot(
        name: 'البيتزا',
        fixed: true,
        options: [option],
        defaultOption: option,
      );

      final result = _build(
        meals: [
          _meal('b'),
          _meal('out', soldOut: true),
          _meal('part-out', slots: [slot]),
          _meal('a'),
        ],
      );

      expect(result.meals.map((m) => m.id), ['b', 'a']);
    });

    group('new items', () {
      test('should be empty when no item is new', () {
        final result = _build(items: [_item('a'), _item('b')]);

        expect(result.newItems, isEmpty);
      });

      test('should leave out a new item that is sold out', () {
        final result = _build(
          items: [
            _item('out', isNew: true, soldOut: true),
            _item('a', isNew: true),
          ],
        );

        expect(result.newItems.map((i) => i.id), ['a']);
      });

      test('should keep the menu order across the categories', () {
        final result = _build(
          items: [_item('b', isNew: true), _item('x'), _item('a', isNew: true)],
          crepes: [_item('c', isNew: true, categoryId: 'crepe')],
        );

        expect(result.newItems.map((i) => i.id), ['b', 'a', 'c']);
      });

      test('should keep a new item that is also discounted', () {
        final result = _build(
          items: [_item('a', isNew: true, discountEnd: _inDays(5))],
        );

        expect(result.newItems.map((i) => i.id), ['a']);
      });
    });

    group('offers', () {
      test('should sort codes and items by the soonest end', () {
        final result = _build(
          codes: [_code('LATE', _inDays(20)), _code('SOON', _inDays(2))],
          items: [
            _item('mid', discountEnd: _inDays(10)),
            _item('first', discountEnd: _inDays(1)),
          ],
        );

        expect(_ids(result.offers), ['first', 'SOON', 'mid', 'LATE']);
      });

      test('should show 5 with the codes first when two end together', () {
        final result = _build(
          codes: [_code('C1', _inDays(10)), _code('C2', _inDays(10))],
          items: [
            for (var i = 1; i <= 4; i++) _item('i$i', discountEnd: _inDays(10)),
          ],
        );

        expect(_ids(result.offers), ['C1', 'C2', 'i1', 'i2', 'i3']);
      });

      test('should give the place of a sold out item to the next offer', () {
        final result = _build(
          items: [
            _item('out', discountEnd: _inDays(1), soldOut: true),
            for (var i = 1; i <= 5; i++) _item('i$i', discountEnd: _inDays(10)),
          ],
        );

        expect(_ids(result.offers), ['i1', 'i2', 'i3', 'i4', 'i5']);
      });

      test('should leave out a code and a discount that ended', () {
        final result = _build(
          codes: [_code('OLD', _now)],
          items: [_item('a', discountEnd: _now)],
        );

        expect(result.offers, isEmpty);
      });
    });

    group('offers banner', () {
      test('should show when a code is running', () {
        final result = _build(
          banners: [_offersBanner],
          codes: [_code('HIKA20', _inDays(5))],
        );

        expect(result.banners.single.id, 'offers');
      });

      test('should be hidden when the only offer is a sold out item', () {
        final result = _build(
          banners: [_offersBanner],
          items: [_item('a', discountEnd: _inDays(5), soldOut: true)],
        );

        expect(result.banners, isEmpty);
      });
    });

    test('should price a banner at the given time', () {
      final result = _build(
        banners: const [
          HomeBanner(id: 'b', title: 'بيتزا', target: ItemBannerTarget('a')),
        ],
        items: [
          _item('a', discountEnd: _now.add(const Duration(microseconds: 1))),
        ],
      );

      expect(result.banners.single.price?.price, 80);
    });
  });
}
