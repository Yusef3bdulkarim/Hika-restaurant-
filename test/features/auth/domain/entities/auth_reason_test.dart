import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/auth/domain/entities/auth_reason.dart';

void main() {
  group('AuthReason.fromQuery', () {
    for (final reason in AuthReason.values) {
      test('should return ${reason.name} when the query is ${reason.name}', () {
        // Act
        final result = AuthReason.fromQuery(reason.name);

        // Assert
        expect(result, reason);
      });
    }

    test('should return general when the query is missing', () {
      // Act
      final result = AuthReason.fromQuery(null);

      // Assert
      expect(result, AuthReason.general);
    });

    test('should return general when the query is unknown', () {
      // Act
      final result = AuthReason.fromQuery('cart');

      // Assert
      expect(result, AuthReason.general);
    });

    test('should return general when the query case differs', () {
      // Act
      final result = AuthReason.fromQuery('Orders');

      // Assert
      expect(result, AuthReason.general);
    });
  });
}
