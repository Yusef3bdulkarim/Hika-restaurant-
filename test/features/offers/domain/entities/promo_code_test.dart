import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';

PromoCode _code({
  String code = 'HIKA20',
  PromoValue value = const PercentOff(20, maxDiscount: 50),
  int? minOrder = 200,
  DateTime? endsAt,
}) => PromoCode(
  code: code,
  value: value,
  minOrder: minOrder,
  endsAt: endsAt ?? DateTime(2026, 12, 20),
);

void main() {
  group('PromoCode', () {
    test('should be equal when every field is the same', () {
      expect(_code(), _code());
    });

    test('should differ when the code differs', () {
      expect(_code(code: 'FETEER15'), isNot(_code()));
    });

    test('should differ when the value differs', () {
      expect(_code(value: const PercentOff(30)), isNot(_code()));
    });

    test('should differ when there is no min order', () {
      expect(_code(minOrder: null), isNot(_code()));
    });

    test('should differ when the end differs', () {
      expect(_code(endsAt: DateTime(2026, 12, 21)), isNot(_code()));
    });
  });

  group('PercentOff', () {
    test('should be equal when the percent and the cap are the same', () {
      // Not const: two const values would be the same object.
      final percent = [20, 20];

      expect(
        PercentOff(percent.first, maxDiscount: 50),
        PercentOff(percent.last, maxDiscount: 50),
      );
    });

    test('should differ when the percent differs', () {
      expect(const PercentOff(20), isNot(const PercentOff(30)));
    });

    test('should differ when there is no cap', () {
      expect(
        const PercentOff(20),
        isNot(const PercentOff(20, maxDiscount: 50)),
      );
    });
  });

  group('AmountOff', () {
    test('should be equal when the amount is the same', () {
      // Not const: two const values would be the same object.
      final amount = [15, 15];

      expect(AmountOff(amount.first), AmountOff(amount.last));
    });

    test('should differ when the amount differs', () {
      expect(const AmountOff(15), isNot(const AmountOff(20)));
    });

    test('should differ from a percent when the number is the same', () {
      expect(const AmountOff(15), isNot(const PercentOff(15)));
    });
  });
}
