import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/offers/domain/entities/offers.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';

final _day = DateTime.utc(2026, 12, 20);

CodeOffer _codeOffer({
  String code = 'HIKA20',
  DateTime? lastDay,
  int daysLeft = 5,
}) => CodeOffer(
  code: PromoCode(
    code: code,
    value: const PercentOff(20),
    endsAt: DateTime(2026, 12, 20, 12),
  ),
  lastDay: lastDay ?? _day,
  daysLeft: daysLeft,
);

ItemOffer _itemOffer({
  String id = 'tuna',
  DateTime? lastDay,
  int daysLeft = 5,
}) => ItemOffer(
  item: MenuItem(
    id: id,
    categoryId: 'pizza',
    name: 'بيتزا تونة',
    price: 150,
    isBestSeller: false,
    isNew: false,
    soldOut: false,
  ),
  lastDay: lastDay ?? _day,
  daysLeft: daysLeft,
);

void main() {
  group('CodeOffer', () {
    test('should be equal when every field is the same', () {
      expect(_codeOffer(), _codeOffer());
    });

    test('should differ when the code differs', () {
      expect(_codeOffer(code: 'FETEER15'), isNot(_codeOffer()));
    });

    test('should differ when the last day differs', () {
      expect(
        _codeOffer(lastDay: DateTime.utc(2026, 12, 21)),
        isNot(_codeOffer()),
      );
    });

    test('should differ when the days left differ', () {
      expect(_codeOffer(daysLeft: 4), isNot(_codeOffer()));
    });
  });

  group('ItemOffer', () {
    test('should be equal when every field is the same', () {
      expect(_itemOffer(), _itemOffer());
    });

    test('should differ when the item differs', () {
      expect(_itemOffer(id: 'shrimp'), isNot(_itemOffer()));
    });

    test('should differ when the last day differs', () {
      expect(
        _itemOffer(lastDay: DateTime.utc(2026, 12, 21)),
        isNot(_itemOffer()),
      );
    });

    test('should differ when the days left differ', () {
      expect(_itemOffer(daysLeft: 4), isNot(_itemOffer()));
    });
  });

  group('Offers', () {
    test('should be equal when both groups are the same', () {
      expect(
        Offers(endingSoon: [_codeOffer()], all: [_itemOffer()]),
        Offers(endingSoon: [_codeOffer()], all: [_itemOffer()]),
      );
    });

    test('should differ when an offer is in the other group', () {
      expect(
        Offers(endingSoon: [_codeOffer()], all: const []),
        isNot(Offers(endingSoon: const [], all: [_codeOffer()])),
      );
    });

    group('isEmpty', () {
      test('should be true when both groups are empty', () {
        expect(const Offers(endingSoon: [], all: []).isEmpty, isTrue);
      });

      test('should be false when only ending soon has offers', () {
        expect(
          Offers(endingSoon: [_codeOffer()], all: const []).isEmpty,
          isFalse,
        );
      });

      test('should be false when only all has offers', () {
        expect(
          Offers(endingSoon: const [], all: [_itemOffer()]).isEmpty,
          isFalse,
        );
      });
    });
  });
}
