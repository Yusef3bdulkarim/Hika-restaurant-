import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';

void main() {
  const completeJson = <String, dynamic>{
    'minSupportedVersion': '1.0.0',
    'latestVersion': '1.2.0',
    'isUnderMaintenance': false,
    'maintenanceMessage': 'نرجع قريب',
    'maintenanceReturnTime': '2026-12-01T10:00:00Z',
  };

  group('AppConfig.fromJson', () {
    test('should parse all fields when fromJson has complete data', () {
      final config = AppConfig.fromJson(completeJson);

      expect(config.minSupportedVersion, '1.0.0');
      expect(config.latestVersion, '1.2.0');
      expect(config.isUnderMaintenance, false);
      expect(config.maintenanceMessage, 'نرجع قريب');
      expect(config.maintenanceReturnTime, '2026-12-01T10:00:00Z');
    });

    test('should default optional fields to null when fromJson omits them',
        () {
      final json = Map<String, dynamic>.of(completeJson)
        ..remove('maintenanceMessage')
        ..remove('maintenanceReturnTime');

      final config = AppConfig.fromJson(json);

      expect(config.maintenanceMessage, isNull);
      expect(config.maintenanceReturnTime, isNull);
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
