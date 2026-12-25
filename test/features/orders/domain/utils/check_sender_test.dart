import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/domain/utils/check_sender.dart';

void main() {
  group('checkSender', () {
    group('Vodafone Cash', () {
      SenderCheck check(String raw) =>
          checkSender(PaymentMethod.vodafoneCash, raw);

      test('should be missing when the field is empty', () {
        // Act
        final result = check('');

        // Assert
        expect(result, const SenderMissing());
      });

      test('should be missing when the field is blank', () {
        // Act
        final result = check('   ');

        // Assert
        expect(result, const SenderMissing());
      });

      test('should be invalid when the number has 10 digits', () {
        // Act
        final result = check('0101234567');

        // Assert
        expect(result, const SenderInvalid());
      });

      test('should be invalid when the number does not start with 01', () {
        // Act
        final result = check('02012345678');

        // Assert
        expect(result, const SenderInvalid());
      });

      test('should give the clean number when it has Arabic digits and '
          'spaces', () {
        // Act
        final result = check(' ٠١٠ ١٢٣٤ ٥٦٧٨ ');

        // Assert
        expect(result, const SenderOk('01012345678'));
      });

      test('should give the number when it is good', () {
        // Act
        final result = check('01012345678');

        // Assert
        expect(result, const SenderOk('01012345678'));
      });
    });

    group('InstaPay', () {
      SenderCheck check(String raw) => checkSender(PaymentMethod.instapay, raw);

      test('should be ok with no value when the field is blank', () {
        // Act
        final result = check('  \n ');

        // Assert
        expect(result, const SenderOk(null));
      });

      test('should be ok when the name has 60 characters', () {
        // Arrange
        final name = 'a' * 60;

        // Act
        final result = check(name);

        // Assert
        expect(result, SenderOk(name));
      });

      test('should be too long when the name has 61 characters', () {
        // Act
        final result = check('a' * 61);

        // Assert
        expect(result, const SenderTooLong());
      });

      test('should count UTF-16 units when the name has an emoji', () {
        // Arrange: one emoji is two units, so 59 letters and it make 61
        final name = '${'a' * 59}😀';

        // Act
        final result = check(name);

        // Assert
        expect(result, const SenderTooLong());
      });

      test('should count after cleaning when the name has extra spaces', () {
        // Arrange
        final raw = '  ${'a' * 30}   ${'b' * 29}  ';

        // Act
        final result = check(raw);

        // Assert
        expect(result, SenderOk('${'a' * 30} ${'b' * 29}'));
      });

      test('should drop hidden characters when the name has them', () {
        // Act
        final result = check('احمد\u200F علي');

        // Assert
        expect(result, const SenderOk('احمد علي'));
      });
    });

    test('should throw when the method is cash', () {
      // Assert
      expect(
        () => checkSender(PaymentMethod.cash, ''),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('should hide the sender in toString', () {
      // Act
      final text = const SenderOk('01012345678').toString();

      // Assert
      expect(text, isNot(contains('01012345678')));
    });
  });
}
