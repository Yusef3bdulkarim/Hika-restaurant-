import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/data/models/delivery_area_model.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';

// The same cases as `functions/test/unit/core/delivery-area.test.ts`: the app
// and the server must accept and refuse the same docs.
void main() {
  Map<String, dynamic> areaJson() => {
    'name': 'وسط البلد',
    'group': 'city',
    'fee': 25,
    'minutes': 30,
    'minOrder': 100,
    'open': true,
    'center': {'lat': 30.5, 'lng': 31.2},
    'limitKm': 2,
  };

  Map<String, dynamic> byPhoneJson() => {
    ...areaJson(),
    'group': 'village',
    'fee': null,
    'minutes': null,
  };

  DeliveryArea parse(Map<String, dynamic> json) =>
      deliveryAreaFromJson('downtown', json);

  group('deliveryAreaFromJson', () {
    test('should read every field when the fee is fixed', () {
      final result = parse(areaJson());

      expect(
        result,
        const DeliveryArea(
          id: 'downtown',
          name: 'وسط البلد',
          group: AreaGroup.city,
          fee: FixedFee(amount: 25, minutes: 30),
          minOrder: 100,
          isOpen: true,
          center: GeoLocation(lat: 30.5, lng: 31.2),
          limitKm: 2,
        ),
      );
    });

    test('should read a closed area when open is false', () {
      final result = parse(areaJson()..['open'] = false);

      expect(result.isOpen, isFalse);
    });

    for (final (name, group) in [
      ('city', AreaGroup.city),
      ('village', AreaGroup.village),
    ]) {
      test('should read the group when it is $name', () {
        final result = parse(areaJson()..['group'] = name);

        expect(result.group, group);
      });
    }

    test('should accept the fee and the minutes when they are 1', () {
      final result = parse({...areaJson(), 'fee': 1, 'minutes': 1});

      expect(result.fee, const FixedFee(amount: 1, minutes: 1));
    });

    test('should accept the minimum order when it is 0', () {
      final result = parse(areaJson()..['minOrder'] = 0);

      expect(result.minOrder, 0);
    });

    test('should read whole amounts when they come as doubles', () {
      final result = parse({...areaJson(), 'fee': 25.0, 'minutes': 30.0});

      expect(result.fee, const FixedFee(amount: 25, minutes: 30));
    });

    test('should read a by phone fee when the fee is null', () {
      final result = parse(byPhoneJson());

      expect(result.fee, const FeeByPhone(minutes: null));
    });

    test('should read a by phone fee when the minutes key is missing', () {
      final result = parse(byPhoneJson()..remove('minutes'));

      expect(result.fee, const FeeByPhone(minutes: null));
    });

    test('should keep the minutes when a by phone area has them', () {
      final result = parse(byPhoneJson()..['minutes'] = 45);

      expect(result.fee, const FeeByPhone(minutes: 45));
    });

    test('should read the center when its degrees are whole numbers', () {
      final result = parse(areaJson()..['center'] = {'lat': 27, 'lng': 29});

      expect(result.center, const GeoLocation(lat: 27, lng: 29));
    });

    test('should use a limit of 1 km when limitKm is missing', () {
      final result = parse(areaJson()..remove('limitKm'));

      expect(result.limitKm, 1);
    });

    for (final (value, limitKm) in [(null, 1), (0.5, 0.5), (2, 2)]) {
      test('should use a limit of $limitKm km when limitKm is $value', () {
        final result = parse(areaJson()..['limitKm'] = value);

        expect(result.limitKm, limitKm);
      });
    }

    final badValues = <(String, Map<String, dynamic>)>[
      for (final fee in [0, -5, 12.5, double.nan])
        ('the fee is $fee', areaJson()..['fee'] = fee),
      for (final minutes in [0, -30, 2.5])
        ('the minutes are $minutes', areaJson()..['minutes'] = minutes),
      for (final minutes in [0, 2.5])
        (
          'it is by phone and the minutes are $minutes',
          byPhoneJson()..['minutes'] = minutes,
        ),
      for (final minOrder in [-1, 99.5, double.infinity])
        ('the minimum order is $minOrder', areaJson()..['minOrder'] = minOrder),
      for (final name in ['', '  ', '\u00A0', '\uFEFF'])
        ('the name is blank ${name.runes}', areaJson()..['name'] = name),
      for (final group in ['town', 'City'])
        ('the group is $group', areaJson()..['group'] = group),
      for (final limitKm in [0, -1, double.nan, double.infinity])
        ('limitKm is $limitKm', areaJson()..['limitKm'] = limitKm),
      (
        'the center is out of range',
        areaJson()..['center'] = {'lat': 90.1, 'lng': 31.2},
      ),
    ];
    for (final (reason, json) in badValues) {
      test('should throw FormatException when $reason', () {
        expect(() => parse(json), throwsFormatException);
      });
    }

    final wrongType = <(String, Map<String, dynamic>)>[
      for (final key in [
        'name',
        'group',
        'fee',
        'minutes',
        'minOrder',
        'open',
        'center',
      ])
        ('$key is missing', areaJson()..remove(key)),
      (
        'the fee key is missing and the rest is by phone',
        byPhoneJson()..remove('fee'),
      ),
      ('the fee is a string', areaJson()..['fee'] = '25'),
      (
        'the fee is fixed and the minutes are null',
        areaJson()..['minutes'] = null,
      ),
      ('the minutes are a string', areaJson()..['minutes'] = '30'),
      (
        'it is by phone and the minutes are a string',
        byPhoneJson()..['minutes'] = '45',
      ),
      ('the minimum order is null', areaJson()..['minOrder'] = null),
      ('the minimum order is a string', areaJson()..['minOrder'] = '100'),
      ('the name is null', areaJson()..['name'] = null),
      ('the name is a number', areaJson()..['name'] = 5),
      ('the group is null', areaJson()..['group'] = null),
      for (final open in [null, 'true', 1])
        ('open is $open', areaJson()..['open'] = open),
      ('the center is null', areaJson()..['center'] = null),
      ('the center is a list', areaJson()..['center'] = [30.5, 31.2]),
      ('the center has no lat', areaJson()..['center'] = {'lng': 31.2}),
      ('limitKm is a string', areaJson()..['limitKm'] = '2'),
    ];
    for (final (reason, json) in wrongType) {
      test('should throw TypeError when $reason', () {
        expect(() => parse(json), throwsA(isA<TypeError>()));
      });
    }
  });
}
