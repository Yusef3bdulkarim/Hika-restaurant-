import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/utils/phone_rules.dart';
import 'package:hika_app/features/orders/presentation/sender_number_formatter.dart';

void main() {
  TextEditingValue value(String text, {int? cursor}) => TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: cursor ?? text.length),
  );

  TextEditingValue format(TextEditingValue next, {String from = ''}) =>
      const SenderNumberFormatter().formatEditUpdate(value(from), next);

  group('SenderNumberFormatter', () {
    for (final (what, input, expected) in const [
      ('a number', '01000000000', '01000000000'),
      ('spaces and dashes', '010 0000-0000', '01000000000'),
      ('Arabic-Indic digits', '٠١٠٠٠٠٠٠٠٠٠', '٠١٠٠٠٠٠٠٠٠٠'),
      ('+20 with spaces', '+20 100 000 0000', '01000000000'),
      ('+20 with no spaces', '+201000000000', '01000000000'),
      ('+20 in Arabic-Indic digits', '+٢٠ ١٠٠ ٠٠٠ ٠٠٠٠', '٠١٠٠٠٠٠٠٠٠٠'),
      ('+20 in Persian digits', '+۲۰۱۰۰۰۰۰۰۰۰۰', '۰۱۰۰۰۰۰۰۰۰۰'),
      (
        '+20 after invisible marks',
        '\u202A+20 100 000 0000\u202C',
        '01000000000',
      ),
      ('a plus inside', '010+00000000', '01000000000'),
      ('another country code', '+1 555', '+1555'),
      ('20 with no plus', '20 100 000 0000', '20100000000'),
      ('0020', '00201000000000', '00201000000'),
    ]) {
      test('should give "$expected" when given $what', () {
        // Act
        final result = format(value(input));

        // Assert
        expect(result.text, expected);
      });
    }

    test('should give a valid number when +20 is pasted', () {
      // Act
      final result = format(value('+20 100 000 0000'));

      // Assert
      expect(isValidPhone(result.text), isTrue);
      expect(normalizePhone(result.text), '01000000000');
    });

    test('should keep the plus when it is typed first', () {
      // Act
      final result = format(value('+'));

      // Assert
      expect(result.text, '+');
    });

    test('should keep +2 when the zero is not typed yet', () {
      // Act
      final result = format(value('+2'), from: '+');

      // Assert
      expect(result.text, '+2');
    });

    test('should turn +20 into 0 when the zero is typed', () {
      // Act
      final result = format(value('+20'), from: '+2');

      // Assert
      expect(result.text, '0');
      expect(result.selection, const TextSelection.collapsed(offset: 1));
    });

    test('should keep 11 digits when a longer number is pasted', () {
      // Act
      final result = format(value('010000000001'));

      // Assert
      expect(result.text, '01000000000');
    });

    test(
      'should keep the cursor after the pasted number when +20 is dropped',
      () {
        // Act
        final result = format(value('+201000000000'));

        // Assert
        expect(result.selection, const TextSelection.collapsed(offset: 11));
      },
    );
  });
}
