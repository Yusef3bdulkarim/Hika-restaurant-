import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';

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
