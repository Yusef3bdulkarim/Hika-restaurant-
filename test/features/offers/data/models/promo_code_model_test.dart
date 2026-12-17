import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/offers/data/models/promo_code_model.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';

void main() {
  final endsAt = DateTime(2026, 12, 31);

  Map<String, dynamic> percentJson() => {
    'public': true,
    'active': true,
    'type': 'percent',
    'value': 20,
    'endsAt': endsAt,
  };

  Map<String, dynamic> amountJson() => {
    ...percentJson(),
    'type': 'amount',
    'value': 50,
  };

  group('promoCodeFromJson', () {
    test('should parse every field when a percent doc is full', () {
      final json = {...percentJson(), 'maxDiscount': 50, 'minOrder': 200};

      final result = promoCodeFromJson('HIKA20', json);

      expect(
        result,
        PromoCode(
          code: 'HIKA20',
          value: const PercentOff(20, maxDiscount: 50),
          minOrder: 200,
          endsAt: endsAt,
        ),
      );
    });

    test('should parse an amount off when the type is amount', () {
      final result = promoCodeFromJson('HIKA50', amountJson());

      expect(
        result,
        PromoCode(code: 'HIKA50', value: const AmountOff(50), endsAt: endsAt),
      );
    });

    test('should leave the limits null when they are absent', () {
      final result = promoCodeFromJson('HIKA20', percentJson());

      expect(
        result,
        PromoCode(code: 'HIKA20', value: const PercentOff(20), endsAt: endsAt),
      );
    });

    for (final percent in [1, 99]) {
      test('should accept the percent when it is $percent', () {
        final json = percentJson()..['value'] = percent;

        final result = promoCodeFromJson('HIKA', json);

        expect(result.value, PercentOff(percent));
      });
    }

    test('should accept amounts of 1 when they are the lowest allowed', () {
      final json = {...amountJson(), 'value': 1, 'minOrder': 1};

      final result = promoCodeFromJson('HIKA', json);

      expect((result.value, result.minOrder), (const AmountOff(1), 1));
    });

    final outOfRange = <(String, Map<String, dynamic>)>[
      ('the type is unknown', percentJson()..['type'] = 'gift'),
      ('the percent is 0', percentJson()..['value'] = 0),
      ('the percent is 100', percentJson()..['value'] = 100),
      ('the percent is negative', percentJson()..['value'] = -5),
      ('the percent is a fraction', percentJson()..['value'] = 12.5),
      ('the amount is 0', amountJson()..['value'] = 0),
      ('the amount is negative', amountJson()..['value'] = -50),
      ('the amount is a fraction', amountJson()..['value'] = 50.5),
      ('maxDiscount is 0', percentJson()..['maxDiscount'] = 0),
      ('maxDiscount is negative', percentJson()..['maxDiscount'] = -1),
      ('maxDiscount is a fraction', percentJson()..['maxDiscount'] = 50.5),
      ('minOrder is 0', percentJson()..['minOrder'] = 0),
      ('minOrder is negative', percentJson()..['minOrder'] = -1),
      ('minOrder is a fraction', percentJson()..['minOrder'] = 200.5),
    ];
    for (final (reason, json) in outOfRange) {
      test('should throw FormatException when $reason', () {
        expect(() => promoCodeFromJson('HIKA', json), throwsFormatException);
      });
    }

    final wrongType = <(String, Map<String, dynamic>)>[
      ('type is missing', percentJson()..remove('type')),
      ('value is missing', percentJson()..remove('value')),
      ('value is a string', percentJson()..['value'] = '20'),
      ('minOrder is a string', percentJson()..['minOrder'] = '200'),
      ('endsAt is missing', percentJson()..remove('endsAt')),
      ('endsAt is a string', percentJson()..['endsAt'] = '2026-12-31'),
    ];
    for (final (reason, json) in wrongType) {
      test('should throw TypeError when $reason', () {
        expect(
          () => promoCodeFromJson('HIKA', json),
          throwsA(isA<TypeError>()),
        );
      });
    }
  });
}
