import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/offers/domain/entities/offers.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';
import 'package:hika_app/features/offers/domain/utils/build_offers.dart';
import 'package:hika_app/features/offers/domain/utils/featured_offer.dart';

final _now = DateTime(2026, 12, 15, 12);

PromoCode _code(String code, {required int days}) => PromoCode(
  code: code,
  value: const PercentOff(20),
  endsAt: _now.add(Duration(days: days)),
);

MenuItem _item(String id, {required int days, bool soldOut = false}) =>
    MenuItem(
      id: id,
      categoryId: 'pizza',
      name: 'بيتزا',
      price: 150,
      isBestSeller: false,
      isNew: false,
      soldOut: soldOut,
      discount: ItemDiscount(
        percent: 15,
        endsAt: _now.add(Duration(days: days)),
      ),
    );

/// The code or the item id of the featured offer, built as the app does.
String? _featured({
  List<PromoCode> codes = const [],
  List<MenuItem> items = const [],
}) => switch (featuredOffer(
  buildOffers(codes: codes, items: items, now: _now, filter: OfferFilter.all),
)) {
  CodeOffer(:final code) => code.code,
  ItemOffer(:final item) => item.id,
  null => null,
};

void main() {
  group('featuredOffer', () {
    test('should be the code that ends first when there are two', () {
      expect(
        _featured(codes: [_code('LATE', days: 2), _code('SOON', days: 1)]),
        'SOON',
      );
    });

    test('should be the code that ends first when none ends soon', () {
      expect(
        _featured(codes: [_code('LATE', days: 20), _code('SOON', days: 10)]),
        'SOON',
      );
    });

    test('should be the code when an item ends before it', () {
      expect(
        _featured(
          codes: [_code('HIKA20', days: 10)],
          items: [_item('tuna', days: 1)],
        ),
        'HIKA20',
      );
    });

    test('should be the item that ends first when there is no code', () {
      expect(
        _featured(items: [_item('late', days: 10), _item('soon', days: 1)]),
        'soon',
      );
    });

    test('should skip a sold out item when it ends first', () {
      expect(
        _featured(
          items: [
            _item('out', days: 1, soldOut: true),
            _item('tuna', days: 10),
          ],
        ),
        'tuna',
      );
    });

    test('should be the item when the only code has ended', () {
      expect(
        _featured(
          codes: [_code('HIKA20', days: -1)],
          items: [_item('tuna', days: 10)],
        ),
        'tuna',
      );
    });

    test('should be null when every item on offer is sold out', () {
      expect(
        _featured(
          items: [
            _item('out', days: 1, soldOut: true),
            _item('out2', days: 10, soldOut: true),
          ],
        ),
        isNull,
      );
    });

    test('should be null when nothing is on offer', () {
      expect(_featured(), isNull);
    });
  });
}
