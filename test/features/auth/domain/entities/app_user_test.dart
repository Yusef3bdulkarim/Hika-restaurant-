import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';

void main() {
  group('AppUser', () {
    test('should not be equal when only the name differs', () {
      // Arrange
      const user = AppUser(uid: 'uid-1', hasProfile: true, name: 'أحمد');

      // Assert
      expect(user, isNot(const AppUser(uid: 'uid-1', hasProfile: true)));
    });

    test('should leave the name out when it is printed', () {
      // Arrange
      const user = AppUser(uid: 'uid-1', hasProfile: true, name: 'أحمد');

      // Act
      final text = user.toString();

      // Assert
      expect(text, 'AppUser(uid-1, hasProfile: true)');
    });
  });
}
