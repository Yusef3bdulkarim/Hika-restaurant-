import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/notifications/domain/entities/notification_permission.dart';
import 'package:hika_app/features/notifications/domain/entities/push_prompt.dart';

const _once = PushPrompt(times: 1, lastOrderId: 'order-1');
const _twice = PushPrompt(times: 2, lastOrderId: 'order-1');

void main() {
  group('PushPrompt', () {
    test('should be equal when every field is the same', () {
      // Arrange
      final other = PushPrompt(times: _once.times, lastOrderId: 'order-1');

      // Assert
      expect(other, _once);
    });

    test('should not be equal when the times differ', () {
      // Assert
      expect(_twice, isNot(_once));
    });

    test('should not be equal when the order differs', () {
      // Arrange
      const other = PushPrompt(times: 1, lastOrderId: 'order-2');

      // Assert
      expect(other, isNot(_once));
    });

    group('canOpenAgainFor', () {
      test('should be true when opened once for another order', () {
        // Act
        final result = _once.canOpenAgainFor('order-2');

        // Assert
        expect(result, isTrue);
      });

      test('should be false when opened once for the same order', () {
        // Act
        final result = _once.canOpenAgainFor('order-1');

        // Assert
        expect(result, isFalse);
      });

      test('should be false when opened twice', () {
        // Act
        final result = _twice.canOpenAgainFor('order-2');

        // Assert
        expect(result, isFalse);
      });
    });
  });

  group('canOpenPushPrompt', () {
    const cases = <(String, PushPrompt?, String, Set<NotificationPermission>)>[
      ('never opened', null, 'order-1', {NotificationPermission.notAsked}),
      (
        'opened once for another order',
        _once,
        'order-2',
        {
          NotificationPermission.notAsked,
          NotificationPermission.refused,
          NotificationPermission.blocked,
        },
      ),
      ('opened once for the same order', _once, 'order-1', {}),
      ('opened twice', _twice, 'order-2', {}),
    ];

    for (final (name, prompt, orderId, allowed) in cases) {
      for (final permission in NotificationPermission.values) {
        final expected = allowed.contains(permission);

        test('should be $expected when $name and ${permission.name}', () {
          // Act
          final result = canOpenPushPrompt(
            prompt: prompt,
            orderId: orderId,
            permission: permission,
          );

          // Assert
          expect(result, expected);
        });
      }
    }
  });
}
