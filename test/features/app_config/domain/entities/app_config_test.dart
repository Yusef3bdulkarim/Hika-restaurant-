import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/domain/entities/opening_hours.dart';

void main() {
  final completeJson = <String, dynamic>{
    'minSupportedVersion': '1.0.0',
    'latestVersion': '1.2.0',
    'isUnderMaintenance': false,
    'maintenanceMessage': 'نرجع قريب',
    'maintenanceReturnTime': DateTime(2026, 12, 1, 10),
    'androidStoreUrl':
        'https://play.google.com/store/apps/details?id=com.hika.app',
    'iosStoreUrl': 'https://apps.apple.com/app/id123456789',
    'restaurantPhone': '+201000000000',
    'termsUrl': 'https://hika.app/terms',
    'privacyUrl': 'https://hika.app/privacy',
  };

  group('AppConfig.fromJson', () {
    test('should parse all fields when fromJson has complete data', () {
      final config = AppConfig.fromJson(completeJson);

      expect(config.minSupportedVersion, '1.0.0');
      expect(config.latestVersion, '1.2.0');
      expect(config.isUnderMaintenance, false);
      expect(config.maintenanceMessage, 'نرجع قريب');
      expect(config.maintenanceReturnTime, DateTime(2026, 12, 1, 10));
      expect(
        config.androidStoreUrl,
        'https://play.google.com/store/apps/details?id=com.hika.app',
      );
      expect(config.iosStoreUrl, 'https://apps.apple.com/app/id123456789');
      expect(config.restaurantPhone, '+201000000000');
      expect(config.termsUrl, 'https://hika.app/terms');
      expect(config.privacyUrl, 'https://hika.app/privacy');
    });

    test('should default optional fields to null when fromJson omits them', () {
      final json = Map<String, dynamic>.of(completeJson)
        ..remove('maintenanceMessage')
        ..remove('maintenanceReturnTime')
        ..remove('androidStoreUrl')
        ..remove('iosStoreUrl')
        ..remove('restaurantPhone')
        ..remove('termsUrl')
        ..remove('privacyUrl');

      final config = AppConfig.fromJson(json);

      expect(config.maintenanceMessage, isNull);
      expect(config.maintenanceReturnTime, isNull);
      expect(config.androidStoreUrl, isNull);
      expect(config.iosStoreUrl, isNull);
      expect(config.restaurantPhone, isNull);
      expect(config.termsUrl, isNull);
      expect(config.privacyUrl, isNull);
    });

    test(
      'should throw when fromJson has an optional link or phone of wrong type',
      () {
        for (final field in [
          'androidStoreUrl',
          'iosStoreUrl',
          'restaurantPhone',
          'termsUrl',
          'privacyUrl',
        ]) {
          final json = Map<String, dynamic>.of(completeJson)..[field] = 201000;

          expect(
            () => AppConfig.fromJson(json),
            throwsA(isA<TypeError>()),
            reason: 'non-string $field should throw',
          );
        }
      },
    );

    test(
      'should throw when fromJson has a return time that is not a DateTime',
      () {
        final json = Map<String, dynamic>.of(completeJson)
          ..['maintenanceReturnTime'] = '2026-12-01T10:00:00Z';

        expect(() => AppConfig.fromJson(json), throwsA(isA<TypeError>()));
      },
    );

    test('should not be equal when only the return time differs', () {
      final json = Map<String, dynamic>.of(completeJson)
        ..['maintenanceReturnTime'] = DateTime(2026, 12, 1, 11);

      expect(AppConfig.fromJson(json), isNot(AppConfig.fromJson(completeJson)));
    });

    test('should not be equal when only a link or phone field differs', () {
      final config = AppConfig.fromJson(completeJson);

      for (final field in [
        'androidStoreUrl',
        'iosStoreUrl',
        'restaurantPhone',
        'termsUrl',
        'privacyUrl',
      ]) {
        final json = Map<String, dynamic>.of(completeJson)..remove(field);

        expect(
          AppConfig.fromJson(json),
          isNot(config),
          reason: '$field must be in props',
        );
      }
    });

    for (final field in ['minSupportedVersion', 'latestVersion']) {
      test('should throw FormatException when $field is malformed', () {
        for (final version in ['', '1.2.0-beta', '1.0.0+3', '1..0', ' 1.0']) {
          final json = Map<String, dynamic>.of(completeJson)..[field] = version;

          expect(
            () => AppConfig.fromJson(json),
            throwsA(isA<FormatException>()),
            reason: '"$version" should be rejected',
          );
        }
      });

      test(
        'should throw FormatException when a $field part has more than 9 digits',
        () {
          for (final version in ['1234567890', '1.9999999999999999999']) {
            final json = Map<String, dynamic>.of(completeJson)
              ..[field] = version;

            expect(
              () => AppConfig.fromJson(json),
              throwsA(isA<FormatException>()),
              reason: '"$version" should be rejected',
            );
          }
        },
      );
    }

    test('should map a blank phone to null when fromJson has one', () {
      for (final phone in ['', '   ']) {
        final json = Map<String, dynamic>.of(completeJson)
          ..['restaurantPhone'] = phone;

        expect(
          AppConfig.fromJson(json).restaurantPhone,
          isNull,
          reason: '"$phone" should be null',
        );
      }
    });

    test(
      'should map a blank terms or privacy url to null when fromJson has one',
      () {
        for (final url in ['', '   ']) {
          final json = Map<String, dynamic>.of(completeJson)
            ..['termsUrl'] = url
            ..['privacyUrl'] = url;

          final config = AppConfig.fromJson(json);

          expect(config.termsUrl, isNull, reason: '"$url" should be null');
          expect(config.privacyUrl, isNull, reason: '"$url" should be null');
        }
      },
    );

    test('should accept versions with one to many numeric parts', () {
      for (final version in [
        '1',
        '1.0',
        '1.0.0',
        '10.20.30.4',
        '123456789.0',
      ]) {
        final json = Map<String, dynamic>.of(completeJson)
          ..['minSupportedVersion'] = version
          ..['latestVersion'] = version;

        expect(AppConfig.fromJson(json).latestVersion, version);
      }
    });

    group('openingHours and closedNow', () {
      Map<String, dynamic> withHours(Object? opens, Object? closes) =>
          Map<String, dynamic>.of(completeJson)
            ..['openingHours'] = <String, dynamic>{
              'opens': opens,
              'closes': closes,
            };

      test('should parse HH:mm into minutes of the day when present', () {
        final config = AppConfig.fromJson(
          withHours('11:00', '03:00')..['closedNow'] = true,
        );

        expect(
          config.openingHours,
          const OpeningHours(opens: 660, closes: 180),
        );
        expect(config.closedNow, isTrue);
      });

      test('should accept the edges of the day when times are valid', () {
        final config = AppConfig.fromJson(withHours('00:00', '23:59'));

        expect(config.openingHours, const OpeningHours(opens: 0, closes: 1439));
      });

      test('should give null hours and not closed when both are missing', () {
        final config = AppConfig.fromJson(completeJson);

        expect(config.openingHours, isNull);
        expect(config.closedNow, isFalse);
      });

      test('should throw FormatException when a time is not strict HH:mm', () {
        for (final time in [
          '',
          '9:00',
          '09:0',
          '0900',
          '09:00:00',
          ' 09:00',
          '09.00',
          '٠٩:٠٠',
        ]) {
          expect(
            () => AppConfig.fromJson(withHours(time, '03:00')),
            throwsA(isA<FormatException>()),
            reason: 'opens "$time" should be rejected',
          );
          expect(
            () => AppConfig.fromJson(withHours('11:00', time)),
            throwsA(isA<FormatException>()),
            reason: 'closes "$time" should be rejected',
          );
        }
      });

      test(
        'should throw FormatException when hour or minute is out of range',
        () {
          for (final time in ['24:00', '25:00', '12:60', '99:99']) {
            expect(
              () => AppConfig.fromJson(withHours(time, '03:00')),
              throwsA(isA<FormatException>()),
              reason: 'opens "$time" should be rejected',
            );
            expect(
              () => AppConfig.fromJson(withHours('11:00', time)),
              throwsA(isA<FormatException>()),
              reason: 'closes "$time" should be rejected',
            );
          }
        },
      );

      test('should throw FormatException when opens equals closes', () {
        expect(
          () => AppConfig.fromJson(withHours('11:00', '11:00')),
          throwsA(isA<FormatException>()),
        );
      });

      test('should throw when a time is missing or not a string', () {
        for (final (opens, closes) in [
          (null, '03:00'),
          ('11:00', null),
          (1100, '03:00'),
          ('11:00', 300),
        ]) {
          expect(
            () => AppConfig.fromJson(withHours(opens, closes)),
            throwsA(isA<TypeError>()),
            reason: 'opens $opens closes $closes should throw',
          );
        }
      });

      test('should throw when openingHours is not a map', () {
        final json = Map<String, dynamic>.of(completeJson)
          ..['openingHours'] = '11:00-03:00';

        expect(() => AppConfig.fromJson(json), throwsA(isA<TypeError>()));
      });

      test('should throw when closedNow is not a bool', () {
        final json = Map<String, dynamic>.of(completeJson)
          ..['closedNow'] = 'true';

        expect(() => AppConfig.fromJson(json), throwsA(isA<TypeError>()));
      });

      test('should not be equal when only openingHours differs', () {
        expect(
          AppConfig.fromJson(withHours('11:00', '03:00')),
          isNot(AppConfig.fromJson(withHours('12:00', '03:00'))),
        );
      });

      test('should not be equal when only closedNow differs', () {
        final json = Map<String, dynamic>.of(completeJson)
          ..['closedNow'] = true;

        expect(
          AppConfig.fromJson(json),
          isNot(AppConfig.fromJson(completeJson)),
        );
      });
    });

    group('openingHours.lastOrder', () {
      Map<String, dynamic> withLastOrder(
        Object? lastOrder, {
        String opens = '11:00',
        String closes = '03:00',
      }) => Map<String, dynamic>.of(completeJson)
        ..['openingHours'] = <String, dynamic>{
          'opens': opens,
          'closes': closes,
          'lastOrder': lastOrder,
        };

      test('should be null when it is missing', () {
        final json = Map<String, dynamic>.of(completeJson)
          ..['openingHours'] = {'opens': '11:00', 'closes': '03:00'};

        expect(AppConfig.fromJson(json).openingHours!.lastOrder, isNull);
      });

      test('should parse it into minutes of the day when it is after '
          'midnight', () {
        expect(
          AppConfig.fromJson(withLastOrder('02:30')).openingHours,
          const OpeningHours(opens: 660, closes: 180, lastOrder: 150),
        );
      });

      test('should accept it when it is one minute inside the hours', () {
        for (final (opens, closes, lastOrder) in [
          ('11:00', '03:00', '11:01'),
          ('11:00', '03:00', '23:59'),
          ('11:00', '03:00', '00:00'),
          ('11:00', '03:00', '02:59'),
          ('09:00', '17:00', '09:01'),
          ('09:00', '17:00', '16:59'),
          ('00:00', '23:59', '23:58'),
        ]) {
          expect(
            AppConfig.fromJson(
              withLastOrder(lastOrder, opens: opens, closes: closes),
            ).openingHours!.lastOrder,
            isNotNull,
            reason: '$lastOrder is inside $opens-$closes',
          );
        }
      });

      test('should throw FormatException when it is not strictly between opens '
          'and closes', () {
        for (final (opens, closes, lastOrder) in [
          ('11:00', '03:00', '11:00'),
          ('11:00', '03:00', '03:00'),
          ('11:00', '03:00', '03:01'),
          ('11:00', '03:00', '10:59'),
          ('09:00', '17:00', '09:00'),
          ('09:00', '17:00', '17:00'),
          ('09:00', '17:00', '17:01'),
          ('09:00', '17:00', '08:59'),
        ]) {
          expect(
            () => AppConfig.fromJson(
              withLastOrder(lastOrder, opens: opens, closes: closes),
            ),
            throwsA(isA<FormatException>()),
            reason: '$lastOrder is outside $opens-$closes',
          );
        }
      });

      test('should throw FormatException when it is not a valid HH:mm', () {
        for (final time in ['', '2:30', '02:60', '24:00']) {
          expect(
            () => AppConfig.fromJson(withLastOrder(time)),
            throwsA(isA<FormatException>()),
            reason: '"$time" should be rejected',
          );
        }
      });

      test('should throw when it is not a string', () {
        expect(
          () => AppConfig.fromJson(withLastOrder(230)),
          throwsA(isA<TypeError>()),
        );
      });
    });

    group('kitchenBusy', () {
      Map<String, dynamic> withBusy(Object? kitchenBusy) =>
          Map<String, dynamic>.of(completeJson)..['kitchenBusy'] = kitchenBusy;

      test('should be off when it is missing', () {
        expect(AppConfig.fromJson(completeJson).kitchenBusy, isFalse);
      });

      test('should be on when it is true', () {
        expect(AppConfig.fromJson(withBusy(true)).kitchenBusy, isTrue);
      });

      test('should throw when it is not a bool', () {
        expect(
          () => AppConfig.fromJson(withBusy('true')),
          throwsA(isA<TypeError>()),
        );
      });

      test('should not be equal when only kitchenBusy differs', () {
        expect(
          AppConfig.fromJson(withBusy(true)),
          isNot(AppConfig.fromJson(completeJson)),
        );
      });
    });

    group('freeDeliveryMinOrder', () {
      Map<String, dynamic> withFreeDelivery(Object? freeDelivery) =>
          Map<String, dynamic>.of(completeJson)
            ..['freeDelivery'] = freeDelivery;

      test('should be null when freeDelivery is missing', () {
        expect(AppConfig.fromJson(completeJson).freeDeliveryMinOrder, isNull);
      });

      test('should be null when freeDelivery is off', () {
        final config = AppConfig.fromJson(
          withFreeDelivery({'enabled': false, 'minOrder': 300}),
        );

        expect(config.freeDeliveryMinOrder, isNull);
      });

      test('should be the min order when freeDelivery is on', () {
        final config = AppConfig.fromJson(
          withFreeDelivery({'enabled': true, 'minOrder': 300}),
        );

        expect(config.freeDeliveryMinOrder, 300);
      });

      test('should accept the map type Firestore gives for nested maps', () {
        final config = AppConfig.fromJson(
          withFreeDelivery(<Object?, Object?>{'enabled': true, 'minOrder': 1}),
        );

        expect(config.freeDeliveryMinOrder, 1);
      });

      test('should be null when freeDelivery is off and minOrder is missing or '
          'bad', () {
        for (final freeDelivery in [
          {'enabled': false},
          {'enabled': false, 'minOrder': 0},
          {'enabled': false, 'minOrder': '300'},
        ]) {
          expect(
            AppConfig.fromJson(withFreeDelivery(freeDelivery))
                .freeDeliveryMinOrder,
            isNull,
            reason: '$freeDelivery should mean off',
          );
        }
      });

      test('should throw FormatException when freeDelivery is on and minOrder '
          'is not a whole number from 1', () {
        for (final minOrder in [0, -300, 299.5]) {
          expect(
            () => AppConfig.fromJson(
              withFreeDelivery({'enabled': true, 'minOrder': minOrder}),
            ),
            throwsA(isA<FormatException>()),
            reason: 'minOrder $minOrder should be rejected',
          );
        }
      });

      test('should throw when freeDelivery is on and minOrder is missing or '
          'not a number', () {
        for (final freeDelivery in [
          {'enabled': true},
          {'enabled': true, 'minOrder': '300'},
        ]) {
          expect(
            () => AppConfig.fromJson(withFreeDelivery(freeDelivery)),
            throwsA(isA<TypeError>()),
            reason: '$freeDelivery should throw',
          );
        }
      });

      test('should throw when enabled is missing or not a bool', () {
        for (final freeDelivery in [
          {'minOrder': 300},
          {'enabled': 'true', 'minOrder': 300},
        ]) {
          expect(
            () => AppConfig.fromJson(withFreeDelivery(freeDelivery)),
            throwsA(isA<TypeError>()),
            reason: '$freeDelivery should throw',
          );
        }
      });

      test('should throw when freeDelivery is not a map', () {
        expect(
          () => AppConfig.fromJson(withFreeDelivery(300)),
          throwsA(isA<TypeError>()),
        );
      });

      test('should not be equal when only the min order differs', () {
        expect(
          AppConfig.fromJson(
            withFreeDelivery({'enabled': true, 'minOrder': 300}),
          ),
          isNot(
            AppConfig.fromJson(
              withFreeDelivery({'enabled': true, 'minOrder': 200}),
            ),
          ),
        );
      });
    });

    group('pickupMinutes', () {
      Map<String, dynamic> withPickup(Object? pickupMinutes) =>
          Map<String, dynamic>.of(completeJson)
            ..['pickupMinutes'] = pickupMinutes;

      test('should be null when it is missing', () {
        expect(AppConfig.fromJson(completeJson).pickupMinutes, isNull);
      });

      test('should be the minutes when it is a whole number from 1', () {
        for (final minutes in [1, 20]) {
          expect(
            AppConfig.fromJson(withPickup(minutes)).pickupMinutes,
            minutes,
          );
        }
      });

      test('should throw FormatException when it is under 1 or not whole', () {
        for (final minutes in [0, -20, 19.5]) {
          expect(
            () => AppConfig.fromJson(withPickup(minutes)),
            throwsA(isA<FormatException>()),
            reason: '$minutes should be rejected',
          );
        }
      });

      test('should throw when it is not a number', () {
        expect(
          () => AppConfig.fromJson(withPickup('20')),
          throwsA(isA<TypeError>()),
        );
      });

      test('should not be equal when only pickupMinutes differs', () {
        expect(
          AppConfig.fromJson(withPickup(20)),
          isNot(AppConfig.fromJson(withPickup(30))),
        );
      });
    });

    test('should throw when fromJson missing required field', () {
      for (final field in [
        'minSupportedVersion',
        'latestVersion',
        'isUnderMaintenance',
      ]) {
        final json = Map<String, dynamic>.of(completeJson)..remove(field);

        expect(
          () => AppConfig.fromJson(json),
          throwsA(isA<TypeError>()),
          reason: 'missing $field should throw',
        );
      }
    });
  });
}
