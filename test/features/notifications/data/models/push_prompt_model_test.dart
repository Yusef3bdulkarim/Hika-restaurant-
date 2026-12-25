import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/notifications/data/models/push_prompt_model.dart';
import 'package:hika_app/features/notifications/domain/entities/push_prompt.dart';

void main() {
  const prompt = PushPrompt(times: 2, lastOrderId: 'order-1');

  group('pushPromptToJson', () {
    test('should hold the times and the order id when written', () {
      // Act
      final json = pushPromptToJson(prompt);

      // Assert
      expect(json, {'times': 2, 'orderId': 'order-1'});
    });
  });

  group('pushPromptFromJson', () {
    test('should give the same count back when round tripped', () {
      // Arrange
      final stored = jsonDecode(jsonEncode(pushPromptToJson(prompt)));

      // Act
      final result = pushPromptFromJson(stored);

      // Assert
      expect(result, prompt);
    });

    for (final (what, json) in [
      ('the times are 0', <String, dynamic>{'times': 0, 'orderId': 'order-1'}),
      (
        'the times are negative',
        <String, dynamic>{'times': -1, 'orderId': 'order-1'},
      ),
      (
        'the times are not whole',
        <String, dynamic>{'times': 1.5, 'orderId': 'order-1'},
      ),
      ('the order id is empty', <String, dynamic>{'times': 1, 'orderId': ''}),
      ('the order id is blank', <String, dynamic>{'times': 1, 'orderId': '  '}),
    ]) {
      test('should throw FormatException when $what', () {
        // Act + Assert
        expect(() => pushPromptFromJson(json), throwsFormatException);
      });
    }

    for (final (what, json) in <(String, Object)>[
      ('the value is not a map', 'order-1'),
      ('the times are missing', <String, dynamic>{'orderId': 'order-1'}),
      (
        'the times are a text',
        <String, dynamic>{'times': '1', 'orderId': 'order-1'},
      ),
      ('the order id is missing', <String, dynamic>{'times': 1}),
      (
        'the order id is not a string',
        <String, dynamic>{'times': 1, 'orderId': 7},
      ),
    ]) {
      test('should throw TypeError when $what', () {
        // Act + Assert
        expect(() => pushPromptFromJson(json), throwsA(isA<TypeError>()));
      });
    }
  });
}
