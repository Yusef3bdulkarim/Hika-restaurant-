import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/presentation/view_status.dart';

void main() {
  group('ViewStatus', () {
    group('hasContent', () {
      const withContent = {
        ViewStatus.success,
        ViewStatus.refreshing,
        ViewStatus.offlineCached,
      };

      for (final status in withContent) {
        test('should be true when ${status.name}', () {
          // Arrange + Act + Assert
          expect(status.hasContent, isTrue);
        });
      }

      for (final status in ViewStatus.values.where(
        (s) => !withContent.contains(s),
      )) {
        test('should be false when ${status.name}', () {
          // Arrange + Act + Assert
          expect(status.hasContent, isFalse);
        });
      }
    });
  });
}
