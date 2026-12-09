import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/auth/domain/profile/phone_rules.dart';

void main() {
  group('isValidPhone', () {
    test('should return true when the phone is 01 and 9 digits', () {
      expect(isValidPhone('01012345678'), isTrue);
    });

    test('should return true when the phone is in Arabic-Indic digits', () {
      expect(isValidPhone('٠١٠١٢٣٤٥٦٧٨'), isTrue);
    });

    test('should return true when the phone is in Persian digits', () {
      expect(isValidPhone('۰۱۰۱۲۳۴۵۶۷۸'), isTrue);
    });

    test('should return true when the phone has spaces inside and around', () {
      expect(isValidPhone(' 010 1234 5678 '), isTrue);
    });

    test('should return false when the phone does not start with 01', () {
      expect(isValidPhone('02012345678'), isFalse);
    });

    test('should return false when the phone has 10 digits', () {
      expect(isValidPhone('0101234567'), isFalse);
    });

    test('should return false when the phone has 12 digits', () {
      expect(isValidPhone('010123456789'), isFalse);
    });

    test('should return false when the phone has the country code', () {
      expect(isValidPhone('+201012345678'), isFalse);
    });

    test('should return false when the phone has dashes', () {
      expect(isValidPhone('010-1234-5678'), isFalse);
    });

    test('should return false when the phone has letters', () {
      expect(isValidPhone('0101234567a'), isFalse);
    });

    test('should return false when the phone is empty', () {
      expect(isValidPhone(''), isFalse);
    });
  });

  group('normalizePhone', () {
    test(
      'should turn Arabic-Indic digits into ASCII when the phone has them',
      () {
        expect(normalizePhone('٠١٢٣٤٥٦٧٨٩'), '0123456789');
      },
    );

    test('should turn Persian digits into ASCII when the phone has them', () {
      expect(normalizePhone('۰۱۲۳۴۵۶۷۸۹'), '0123456789');
    });

    test('should remove all spaces when the phone has them', () {
      expect(normalizePhone(' 010\t1234 5678 '), '01012345678');
    });

    test('should keep other characters when they are not digits or spaces', () {
      expect(normalizePhone('+20-10'), '+20-10');
    });
  });
}
