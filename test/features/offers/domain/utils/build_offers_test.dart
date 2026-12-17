import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/offers/domain/entities/offers.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';
import 'package:hika_app/features/offers/domain/utils/build_offers.dart';

final _now = DateTime(2026, 12, 15, 12);

/// Noon, [days] calendar days after [_now].
DateTime _inDays(int days) => DateTime(2026, 12, 15 + days, 12);

PromoCode _code(String code, DateTime endsAt) =>
    PromoCode(code: code, value: const PercentOff(20), endsAt: endsAt);

MenuItem _item(
  String id, {
  DateTime? endsAt,
  bool soldOut = false,
  List<ItemSize> sizes = const [],
}) => MenuItem(
  id: id,
  categoryId: 'pizza',
  name: 'بيتزا',
  price: sizes.isEmpty ? 150 : null,
  sizes: sizes,
  isBestSeller: false,
  isNew: false,
  soldOut: soldOut,
  discount: endsAt == null ? null : ItemDiscount(percent: 15, endsAt: endsAt),
);

Offers _build({
  List<PromoCode> codes = const [],
  List<MenuItem> items = const [],
  OfferFilter filter = OfferFilter.all,
}) => buildOffers(codes: codes, items: items, now: _now, filter: filter);

/// The code or the item id of each offer.
List<String> _ids(List<Offer> offers) => [
  for (final offer in offers)
    switch (offer) {
      CodeOffer(:final code) => code.code,
      ItemOffer(:final item) => item.id,
    },
];

void main() {
  group('buildOffers', () {
    group('running offers', () {
      test('should leave a code out when it ends exactly now', () {
        expect(_build(codes: [_code('HIKA20', _now)]).isEmpty, isTrue);
      });

      test('should keep a code when it ends right after now', () {
        final end = _now.add(const Duration(microseconds: 1));

        expect(_ids(_build(codes: [_code('HIKA20', end)]).endingSoon), [
          'HIKA20',
        ]);
      });

      test('should leave an item out when its discount ends exactly now', () {
        expect(_build(items: [_item('tuna', endsAt: _now)]).isEmpty, isTrue);
      });

      test('should leave an item out when it has no discount', () {
        expect(_build(items: [_item('tuna')]).isEmpty, isTrue);
      });

      test('should be empty when there is nothing to build from', () {
        expect(_build(), const Offers(endingSoon: [], all: []));
      });
    });

    group('offer', () {
      test('should hold the code, its last day and the days left', () {
        final code = _code('HIKA20', DateTime(2026, 12, 21));

        expect(_build(codes: [code]).all, [
          CodeOffer(
            code: code,
            lastDay: DateTime.utc(2026, 12, 20),
            daysLeft: 5,
          ),
        ]);
      });

      test('should hold the item, its last day and the days left', () {
        final item = _item('tuna', endsAt: DateTime(2026, 12, 21));

        expect(_build(items: [item]).all, [
          ItemOffer(
            item: item,
            lastDay: DateTime.utc(2026, 12, 20),
            daysLeft: 5,
          ),
        ]);
      });
    });

    group('groups', () {
      test('should be ending soon only when the offer ends today', () {
        final offers = _build(
          codes: [_code('HIKA20', DateTime(2026, 12, 15, 22))],
        );

        expect(_ids(offers.endingSoon), ['HIKA20']);
        expect(offers.all, isEmpty);
      });

      test('should be ending soon when 3 days are left', () {
        final offers = _build(items: [_item('tuna', endsAt: _inDays(3))]);

        expect(_ids(offers.endingSoon), ['tuna']);
      });

      test('should be ending soon when the end is 00:00 of the 4th day', () {
        final offers = _build(codes: [_code('HIKA20', DateTime(2026, 12, 19))]);

        expect(_ids(offers.endingSoon), ['HIKA20']);
      });

      test('should be in all only when 4 days are left', () {
        final offers = _build(items: [_item('tuna', endsAt: _inDays(4))]);

        expect(offers.endingSoon, isEmpty);
        expect(_ids(offers.all), ['tuna']);
      });
    });

    group('order', () {
      test('should put the earliest end first in ending soon', () {
        final offers = _build(
          codes: [_code('HIKA20', _inDays(2))],
          items: [
            _item('tuna', endsAt: _inDays(3)),
            _item('cheese', endsAt: _inDays(1)),
          ],
        );

        expect(_ids(offers.endingSoon), ['cheese', 'HIKA20', 'tuna']);
      });

      test('should put the earliest end first in all', () {
        final offers = _build(
          codes: [_code('HIKA20', _inDays(8))],
          items: [
            _item('tuna', endsAt: _inDays(9)),
            _item('cheese', endsAt: _inDays(7)),
          ],
        );

        expect(_ids(offers.all), ['cheese', 'HIKA20', 'tuna']);
      });

      test('should put codes first when the end is the same', () {
        final offers = _build(
          codes: [_code('HIKA20', _inDays(5))],
          items: [_item('tuna', endsAt: _inDays(5))],
        );

        expect(_ids(offers.all), ['HIKA20', 'tuna']);
      });

      test('should keep the menu order when many items end together', () {
        // More than 32: `List.sort` stops being stable there.
        final ids = [for (var i = 0; i < 50; i++) 'item-$i'];

        final offers = _build(
          items: [for (final id in ids) _item(id, endsAt: _inDays(5))],
        );

        expect(_ids(offers.all), ids);
      });
    });

    group('sold out', () {
      test('should go last in all when it ends before the others', () {
        final offers = _build(
          codes: [_code('HIKA20', _inDays(9))],
          items: [
            _item('shrimp', endsAt: _inDays(5), soldOut: true),
            _item('tuna', endsAt: _inDays(8)),
          ],
        );

        expect(_ids(offers.all), ['tuna', 'HIKA20', 'shrimp']);
      });

      test('should go to all when it ends today', () {
        final offers = _build(
          items: [
            _item('shrimp', endsAt: DateTime(2026, 12, 15, 22), soldOut: true),
          ],
        );

        expect(offers.endingSoon, isEmpty);
        expect(_ids(offers.all), ['shrimp']);
      });

      test('should go last when every size is sold out', () {
        const out = ItemSize(key: SizeKey.small, price: 100, soldOut: true);

        final offers = _build(
          items: [
            _item('shrimp', endsAt: _inDays(5), sizes: const [out]),
            _item('tuna', endsAt: _inDays(8)),
          ],
        );

        expect(_ids(offers.all), ['tuna', 'shrimp']);
      });

      test('should put the earliest end first inside the tail', () {
        final offers = _build(
          items: [
            _item('shrimp', endsAt: _inDays(8), soldOut: true),
            _item('tuna', endsAt: _inDays(1), soldOut: true),
          ],
        );

        expect(_ids(offers.all), ['tuna', 'shrimp']);
      });

      test('should be left out when the discount ended', () {
        final offers = _build(
          items: [_item('shrimp', endsAt: _now, soldOut: true)],
        );

        expect(offers.isEmpty, isTrue);
      });
    });

    group('filter', () {
      final codes = [
        _code('HIKA20', _inDays(1)),
        _code('FETEER15', _inDays(9)),
      ];
      final items = [
        _item('cheese', endsAt: _inDays(2)),
        _item('tuna', endsAt: _inDays(8)),
      ];

      test('should have codes and items when the filter is all', () {
        final offers = _build(codes: codes, items: items);

        expect(_ids(offers.endingSoon), ['HIKA20', 'cheese']);
        expect(_ids(offers.all), ['tuna', 'FETEER15']);
      });

      test('should have only codes when the filter is codes', () {
        final offers = _build(
          codes: codes,
          items: items,
          filter: OfferFilter.codes,
        );

        expect(_ids(offers.endingSoon), ['HIKA20']);
        expect(_ids(offers.all), ['FETEER15']);
      });

      test('should have only items when the filter is items', () {
        final offers = _build(
          codes: codes,
          items: items,
          filter: OfferFilter.items,
        );

        expect(_ids(offers.endingSoon), ['cheese']);
        expect(_ids(offers.all), ['tuna']);
      });
    });
  });
}
