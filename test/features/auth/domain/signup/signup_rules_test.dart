import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/auth/domain/signup/signup_rules.dart';

const _validFirstName = 'احمد';
const _validLastName = 'علي';
const _validEmail = 'ahmed@hika.com';
const _validPhone = '01012345678';
const _validPassword = 'pass1234';

Map<SignupField, SignupFieldError> _validate({
  String firstName = _validFirstName,
  String lastName = _validLastName,
  String email = _validEmail,
  String phone = _validPhone,
  String password = _validPassword,
}) => validateSignup(
  firstName: firstName,
  lastName: lastName,
  email: email,
  phone: phone,
  password: password,
);

/// Puts [value] in the given name part, the other part stays valid.
Map<SignupField, SignupFieldError> _validateNamePart(
  SignupField part,
  String value,
) => part == SignupField.firstName
    ? _validate(firstName: value)
    : _validate(lastName: value);

void main() {
  group('validateSignup', () {
    test('should return no errors when every field is valid', () {
      final errors = _validate();

      expect(errors, isEmpty);
    });

    test(
      'should return an error for every field when all fields are empty',
      () {
        final errors = _validate(
          firstName: '',
          lastName: '',
          email: '',
          phone: '',
          password: '',
        );

        expect(errors, {
          SignupField.firstName: SignupFieldError.tooShort,
          SignupField.lastName: SignupFieldError.tooShort,
          SignupField.email: SignupFieldError.invalid,
          SignupField.phone: SignupFieldError.invalid,
          SignupField.password: SignupFieldError.tooShort,
        });
      },
    );

    for (final part in [SignupField.firstName, SignupField.lastName]) {
      group(part.name, () {
        test('should accept the part when it has exactly 2 letters', () {
          final errors = _validateNamePart(part, 'اب');

          expect(errors, isEmpty);
        });

        test('should return tooShort when the part has 1 letter', () {
          final errors = _validateNamePart(part, 'ا');

          expect(errors, {part: SignupFieldError.tooShort});
        });

        test('should return tooShort when the part is 1 letter after trimming spaces', () {
          final errors = _validateNamePart(part, '  ا  ');

          expect(errors, {part: SignupFieldError.tooShort});
        });

        test('should accept the part when it has exactly 50 letters', () {
          final errors = _validateNamePart(part, 'ا' * 50);

          expect(errors, isEmpty);
        });

        test(
          'should accept the part when spaces around it bring it over 50',
          () {
            final errors = _validateNamePart(part, '  ${'ا' * 50}  ');

            expect(errors, isEmpty);
          },
        );

        test('should return invalid when the part has 51 letters', () {
          final errors = _validateNamePart(part, 'ا' * 51);

          expect(errors, {part: SignupFieldError.invalid});
        });

        test('should return invalid when the part has a zero width space', () {
          final errors = _validateNamePart(
            part,
            'احمد${String.fromCharCode(0x200B)}علي',
          );

          expect(errors, {part: SignupFieldError.invalid});
        });

        test('should return invalid when the part has a bidi override', () {
          final errors = _validateNamePart(
            part,
            'احمد${String.fromCharCode(0x202E)}علي',
          );

          expect(errors, {part: SignupFieldError.invalid});
        });

        test('should return invalid when the part has a control character', () {
          final errors = _validateNamePart(part, 'احمد\u0000علي');

          expect(errors, {part: SignupFieldError.invalid});
        });
      });
    }

    group('email', () {
      test(
        'should accept the email when it has spaces around it and capitals',
        () {
          final errors = _validate(email: '  Ahmed@Hika.COM ');

          expect(errors, isEmpty);
        },
      );

      test('should return invalid when the email has no @', () {
        final errors = _validate(email: 'ahmed.hika.com');

        expect(errors, {SignupField.email: SignupFieldError.invalid});
      });

      test('should return invalid when the domain has no dot', () {
        final errors = _validate(email: 'ahmed@hika');

        expect(errors, {SignupField.email: SignupFieldError.invalid});
      });

      test('should return invalid when the email has a space inside', () {
        final errors = _validate(email: 'ahmed ali@hika.com');

        expect(errors, {SignupField.email: SignupFieldError.invalid});
      });

      test('should return invalid when the email has two @', () {
        final errors = _validate(email: 'ahmed@ali@hika.com');

        expect(errors, {SignupField.email: SignupFieldError.invalid});
      });

      test('should accept the email when it is exactly 254 characters', () {
        final email = '${'a' * 245}@hika.com';

        final errors = _validate(email: email);

        expect(email.length, 254);
        expect(errors, isEmpty);
      });

      test('should return invalid when the email is 255 characters', () {
        final email = '${'a' * 246}@hika.com';

        final errors = _validate(email: email);

        expect(email.length, 255);
        expect(errors, {SignupField.email: SignupFieldError.invalid});
      });
    });

    group('phone', () {
      test(
        'should accept the phone when it is written in Arabic-Indic digits',
        () {
          final errors = _validate(phone: '٠١٠١٢٣٤٥٦٧٨');

          expect(errors, isEmpty);
        },
      );

      test('should accept the phone when it is written in Persian digits', () {
        final errors = _validate(phone: '۰۱۰۱۲۳۴۵۶۷۸');

        expect(errors, isEmpty);
      });

      test(
        'should accept the phone when it has spaces inside and around it',
        () {
          final errors = _validate(phone: ' 010 1234 5678 ');

          expect(errors, isEmpty);
        },
      );

      test('should return invalid when the phone has 10 digits', () {
        final errors = _validate(phone: '0101234567');

        expect(errors, {SignupField.phone: SignupFieldError.invalid});
      });

      test('should return invalid when the phone has 12 digits', () {
        final errors = _validate(phone: '010123456789');

        expect(errors, {SignupField.phone: SignupFieldError.invalid});
      });

      test('should return invalid when the phone does not start with 01', () {
        final errors = _validate(phone: '02012345678');

        expect(errors, {SignupField.phone: SignupFieldError.invalid});
      });

      test('should return invalid when the phone has the country code', () {
        final errors = _validate(phone: '+201012345678');

        expect(errors, {SignupField.phone: SignupFieldError.invalid});
      });

      test('should return invalid when the phone has dashes', () {
        final errors = _validate(phone: '010-1234-5678');

        expect(errors, {SignupField.phone: SignupFieldError.invalid});
      });
    });

    group('password', () {
      test('should accept the password when it has exactly 8 characters', () {
        final errors = _validate(password: 'a' * 8);

        expect(errors, isEmpty);
      });

      test('should return tooShort when the password has 7 characters', () {
        final errors = _validate(password: 'a' * 7);

        expect(errors, {SignupField.password: SignupFieldError.tooShort});
      });

      test('should count spaces when the password is short without them', () {
        final errors = _validate(password: '  pass  ');

        expect(errors, isEmpty);
      });

      test('should accept the password when it has exactly 128 characters', () {
        final errors = _validate(password: 'a' * 128);

        expect(errors, isEmpty);
      });

      test('should return invalid when the password has 129 characters', () {
        final errors = _validate(password: 'a' * 129);

        expect(errors, {SignupField.password: SignupFieldError.invalid});
      });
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

  group('normalizeEmail', () {
    test(
      'should trim and lowercase when the email has spaces and capitals',
      () {
        expect(normalizeEmail('  Ali@Hika.COM\t'), 'ali@hika.com');
      },
    );
  });

  group('passwordStrength', () {
    test('should return none when the password is empty', () {
      expect(passwordStrength(''), PasswordStrength.none);
    });

    test('should return weak when the password is shorter than 8', () {
      expect(passwordStrength('abc1234'), PasswordStrength.weak);
    });

    test(
      'should return medium when the password is 8 or more without a digit',
      () {
        expect(passwordStrength('abcdefgh'), PasswordStrength.medium);
      },
    );

    test(
      'should return strong when the password is 8 or more with a digit',
      () {
        expect(passwordStrength('abcdefg1'), PasswordStrength.strong);
      },
    );

    test('should return strong when the digit is Arabic-Indic', () {
      expect(passwordStrength('abcdefg١'), PasswordStrength.strong);
    });
  });
}
