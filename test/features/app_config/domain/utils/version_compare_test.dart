import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/app_config/domain/utils/version_compare.dart';

void main() {
  group('compareVersions', () {
    test('should return 0 when versions are equal', () {
      expect(compareVersions('1.2.3', '1.2.3'), 0);
    });

    test('should return negative when a < b', () {
      expect(compareVersions('1.0.0', '2.0.0'), isNegative);
    });

    test('should return positive when a > b', () {
      expect(compareVersions('2.0.0', '1.0.0'), isPositive);
    });

    test('should compare minor when major is equal', () {
      expect(compareVersions('1.1.0', '1.2.0'), isNegative);
      expect(compareVersions('1.3.0', '1.2.0'), isPositive);
    });

    test('should compare patch when major and minor are equal', () {
      expect(compareVersions('1.2.3', '1.2.4'), isNegative);
      expect(compareVersions('1.2.5', '1.2.4'), isPositive);
    });

    test('should handle fewer than 3 segments by padding with zero', () {
      expect(compareVersions('2', '2.0.0'), 0);
      expect(compareVersions('1.2', '1.2.0'), 0);
      expect(compareVersions('2', '1.9.9'), isPositive);
      expect(compareVersions('1', '2'), isNegative);
    });

    test('should handle more than 3 segments', () {
      expect(compareVersions('1.0.0.1', '1.0.0.0'), isPositive);
      expect(compareVersions('1.0.0', '1.0.0.1'), isNegative);
    });
  });
}
