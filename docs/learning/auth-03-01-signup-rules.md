# auth-03-01 — Signup rules (domain)

## Problem
- The signup form needs early feedback per field (and a strength meter) without a server round trip
- The rules must match the server (`functions/src/auth/validators.ts`) so the client never accepts what the server rejects

## Assumptions
- `normalizePhone` instead of the plan's `normalizeDigits`: the phone needs digits → ASCII **and** spaces removed; one function keeps both steps together for task 02 (`CreateAccount`)
- Strength counts any Unicode digit (`\p{Nd}`) so `١` counts like `1` (Arabic keyboard users)
- Empty fields still get errors (name / password `tooShort`, email / phone `invalid`) even though the button is disabled (R3): the domain does not trust the UI
- No NFC on the client (R1): a name with decomposed letters may count longer here than on the server — rare edge, server decides

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Top-level pure functions | a `SignupValidator` class | no state, no dependency → nothing to inject or mock | can not be swapped in tests (not needed) |
| Return `Map<SignupField, SignupFieldError>` | `List<SignupField>` like the server · a result class | the page needs the *kind* of error per field (short vs invalid) | a map can not say "order" (not needed) |
| `tooShort` vs `invalid` | one `invalid` for all | design shows a different message for "too short" | one more enum value |
| Too long name / hidden char → `invalid` | a `tooLong` value | R9: one new line «الاسم غير صالح» covers both | user is not told *why* exactly |
| Email checked on trimmed + lowercased value | check raw | server does the same, so `  Ahmed@Hika.COM ` passes both | — |
| Password not trimmed | trim | server keeps spaces; trimming would change the password | — |
| `exists` in the enum but never returned here | separate enum for server errors | the page shows all field errors from one map (task 06) | an enum value this file never produces |

## Thinking steps
1. Read the server validators → list each rule + its limits
2. Map each rule to a client error kind (short / invalid)
3. Normalize first (trim, lowercase, digits) the same way the server sees the value
4. Write boundary tests on both sides of each limit (2/1, 50/51, 254/255, 8/7, 128/129)
5. Strength = 3 rules in priority order (empty → short → digit)

## Files
- `lib/features/auth/domain/signup/signup_rules.dart` — enums + `validateSignup`, `normalizePhone`, `passwordStrength`
- `test/features/auth/domain/signup/signup_rules_test.dart` — 40 tests, one per rule and edge

## Principles & patterns
- **Pure functions** — same input same output, no I/O → trivial to test — overkill only if rules needed config from the server
- **Boundary value testing** — each limit tested at the edge and one past it — overkill for rules with no limits
- **Mirror the source of truth** — client copies server rules for UX only; server still validates — overkill if the server returned errors fast enough and the UX did not need inline hints
- **Unicode property escapes** (`\p{Cc}\p{Cf}`, `\p{Nd}` with `unicode: true`) — catches hidden / bidi chars and non-ASCII digits without listing code points

## Tests
- `should return an error for every field when all fields are empty` — the domain covers the empty state itself
- Name 2/1, 50/51, trimmed sizes — trim happens before the length check
- Zero-width space, bidi override, control char — hidden chars that look fine on screen (spoofing)
- Email 254/255, no @, two @, space, no dot — same regex as the server
- Phone Arabic-Indic, Persian, spaces → valid; 10 / 12 digits, `02`, `+20`, dashes → invalid
- Password 8/7, 128/129, spaces counted — not trimmed
- Strength: the 4 levels + Arabic-Indic digit → strong
- Hidden chars built with `String.fromCharCode` — invisible literals in source trigger the `text_direction_code_point_in_literal` lint and are unreadable in review
- Not tested: NFC normalization (not done on the client, by decision)

## Quiz
1. Why does the client check rules the server already checks, and what breaks if they drift apart?
2. Why is the name trimmed before the length check but the password is not?
3. What is a bidi override (`U+202E`) and why reject it in a name?
4. Why test 50 **and** 51, and not 30?
5. `exists` is in the enum but this file never returns it — who produces it, and why keep it in the same enum?

## Diff
````diff
diff --git a/lib/features/auth/domain/signup/signup_rules.dart b/lib/features/auth/domain/signup/signup_rules.dart
new file mode 100644
index 0000000..5bfb925
--- /dev/null
+++ b/lib/features/auth/domain/signup/signup_rules.dart
@@ -0,0 +1,93 @@
+// Client copy of the server signup checks (functions/src/auth/validators.ts).
+// The server stays the source of truth: these only give early feedback.
+// Lengths are UTF-16 units (String.length), same as the server.
+
+enum SignupField { name, email, phone, password }
+
+enum SignupFieldError { tooShort, invalid, exists }
+
+enum PasswordStrength { none, weak, medium, strong }
+
+const _nameMin = 2;
+const _nameMax = 50;
+const _emailMax = 254;
+const _passwordMin = 8;
+const _passwordMax = 128;
+
+final _phonePattern = RegExp(r'^01[0-9]{9}$');
+final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
+// Control and format characters (bidi overrides, zero-width): invisible in the app.
+final _hiddenCharPattern = RegExp(r'[\p{Cc}\p{Cf}]', unicode: true);
+final _whitespacePattern = RegExp(r'\s');
+final _digitPattern = RegExp(r'\p{Nd}', unicode: true);
+
+const _arabicIndicZero = 0x0660;
+const _persianZero = 0x06F0;
+const _asciiZero = 0x0030;
+
+/// Returns the errors per field; an empty map means the input is valid.
+/// Never returns [SignupFieldError.exists]: only the server knows that.
+Map<SignupField, SignupFieldError> validateSignup({
+  required String name,
+  required String email,
+  required String phone,
+  required String password,
+}) {
+  final errors = <SignupField, SignupFieldError>{};
+  final nameError = _validateName(name);
+  if (nameError != null) errors[SignupField.name] = nameError;
+  if (!_isValidEmail(email)) {
+    errors[SignupField.email] = SignupFieldError.invalid;
+  }
+  if (!_phonePattern.hasMatch(normalizePhone(phone))) {
+    errors[SignupField.phone] = SignupFieldError.invalid;
+  }
+  final passwordError = _validatePassword(password);
+  if (passwordError != null) errors[SignupField.password] = passwordError;
+  return errors;
+}
+
+/// Arabic-Indic and Persian digits → ASCII, all whitespace removed.
+String normalizePhone(String phone) =>
+    _toAsciiDigits(phone).replaceAll(_whitespacePattern, '');
+
+PasswordStrength passwordStrength(String password) {
+  if (password.isEmpty) return PasswordStrength.none;
+  if (password.length < _passwordMin) return PasswordStrength.weak;
+  if (!_digitPattern.hasMatch(password)) return PasswordStrength.medium;
+  return PasswordStrength.strong;
+}
+
+SignupFieldError? _validateName(String value) {
+  final name = value.trim();
+  if (name.length < _nameMin) return SignupFieldError.tooShort;
+  if (name.length > _nameMax || _hiddenCharPattern.hasMatch(name)) {
+    return SignupFieldError.invalid;
+  }
+  return null;
+}
+
+bool _isValidEmail(String value) {
+  final email = value.trim().toLowerCase();
+  return email.length <= _emailMax && _emailPattern.hasMatch(email);
+}
+
+// Not trimmed: spaces are part of the password.
+SignupFieldError? _validatePassword(String password) {
+  if (password.length < _passwordMin) return SignupFieldError.tooShort;
+  if (password.length > _passwordMax) return SignupFieldError.invalid;
+  return null;
+}
+
+String _toAsciiDigits(String value) {
+  final codes = value.codeUnits.map((code) {
+    if (code >= _arabicIndicZero && code <= _arabicIndicZero + 9) {
+      return code - _arabicIndicZero + _asciiZero;
+    }
+    if (code >= _persianZero && code <= _persianZero + 9) {
+      return code - _persianZero + _asciiZero;
+    }
+    return code;
+  });
+  return String.fromCharCodes(codes);
+}
diff --git a/test/features/auth/domain/signup/signup_rules_test.dart b/test/features/auth/domain/signup/signup_rules_test.dart
new file mode 100644
index 0000000..d4787ea
--- /dev/null
+++ b/test/features/auth/domain/signup/signup_rules_test.dart
@@ -0,0 +1,285 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/features/auth/domain/signup/signup_rules.dart';
+
+const _validName = 'احمد علي';
+const _validEmail = 'ahmed@hika.com';
+const _validPhone = '01012345678';
+const _validPassword = 'pass1234';
+
+Map<SignupField, SignupFieldError> _validate({
+  String name = _validName,
+  String email = _validEmail,
+  String phone = _validPhone,
+  String password = _validPassword,
+}) =>
+    validateSignup(name: name, email: email, phone: phone, password: password);
+
+void main() {
+  group('validateSignup', () {
+    test('should return no errors when every field is valid', () {
+      final errors = _validate();
+
+      expect(errors, isEmpty);
+    });
+
+    test(
+      'should return an error for every field when all fields are empty',
+      () {
+        final errors = _validate(name: '', email: '', phone: '', password: '');
+
+        expect(errors, {
+          SignupField.name: SignupFieldError.tooShort,
+          SignupField.email: SignupFieldError.invalid,
+          SignupField.phone: SignupFieldError.invalid,
+          SignupField.password: SignupFieldError.tooShort,
+        });
+      },
+    );
+
+    group('name', () {
+      test('should accept the name when it has exactly 2 letters', () {
+        final errors = _validate(name: 'اب');
+
+        expect(errors, isEmpty);
+      });
+
+      test('should return tooShort when the name has 1 letter', () {
+        final errors = _validate(name: 'ا');
+
+        expect(errors, {SignupField.name: SignupFieldError.tooShort});
+      });
+
+      test('should return tooShort when the name is only 2 letters after trimming spaces', () {
+        final errors = _validate(name: '  ا  ');
+
+        expect(errors, {SignupField.name: SignupFieldError.tooShort});
+      });
+
+      test('should accept the name when it has exactly 50 letters', () {
+        final errors = _validate(name: 'ا' * 50);
+
+        expect(errors, isEmpty);
+      });
+
+      test('should accept the name when spaces around it bring it over 50', () {
+        final errors = _validate(name: '  ${'ا' * 50}  ');
+
+        expect(errors, isEmpty);
+      });
+
+      test('should return invalid when the name has 51 letters', () {
+        final errors = _validate(name: 'ا' * 51);
+
+        expect(errors, {SignupField.name: SignupFieldError.invalid});
+      });
+
+      test('should return invalid when the name has a zero width space', () {
+        final errors = _validate(name: 'احمد${String.fromCharCode(0x200B)}علي');
+
+        expect(errors, {SignupField.name: SignupFieldError.invalid});
+      });
+
+      test('should return invalid when the name has a bidi override', () {
+        final errors = _validate(name: 'احمد${String.fromCharCode(0x202E)}علي');
+
+        expect(errors, {SignupField.name: SignupFieldError.invalid});
+      });
+
+      test('should return invalid when the name has a control character', () {
+        final errors = _validate(name: 'احمد\u0000علي');
+
+        expect(errors, {SignupField.name: SignupFieldError.invalid});
+      });
+    });
+
+    group('email', () {
+      test(
+        'should accept the email when it has spaces around it and capitals',
+        () {
+          final errors = _validate(email: '  Ahmed@Hika.COM ');
+
+          expect(errors, isEmpty);
+        },
+      );
+
+      test('should return invalid when the email has no @', () {
+        final errors = _validate(email: 'ahmed.hika.com');
+
+        expect(errors, {SignupField.email: SignupFieldError.invalid});
+      });
+
+      test('should return invalid when the domain has no dot', () {
+        final errors = _validate(email: 'ahmed@hika');
+
+        expect(errors, {SignupField.email: SignupFieldError.invalid});
+      });
+
+      test('should return invalid when the email has a space inside', () {
+        final errors = _validate(email: 'ahmed ali@hika.com');
+
+        expect(errors, {SignupField.email: SignupFieldError.invalid});
+      });
+
+      test('should return invalid when the email has two @', () {
+        final errors = _validate(email: 'ahmed@ali@hika.com');
+
+        expect(errors, {SignupField.email: SignupFieldError.invalid});
+      });
+
+      test('should accept the email when it is exactly 254 characters', () {
+        final email = '${'a' * 245}@hika.com';
+
+        final errors = _validate(email: email);
+
+        expect(email.length, 254);
+        expect(errors, isEmpty);
+      });
+
+      test('should return invalid when the email is 255 characters', () {
+        final email = '${'a' * 246}@hika.com';
+
+        final errors = _validate(email: email);
+
+        expect(email.length, 255);
+        expect(errors, {SignupField.email: SignupFieldError.invalid});
+      });
+    });
+
+    group('phone', () {
+      test(
+        'should accept the phone when it is written in Arabic-Indic digits',
+        () {
+          final errors = _validate(phone: '٠١٠١٢٣٤٥٦٧٨');
+
+          expect(errors, isEmpty);
+        },
+      );
+
+      test('should accept the phone when it is written in Persian digits', () {
+        final errors = _validate(phone: '۰۱۰۱۲۳۴۵۶۷۸');
+
+        expect(errors, isEmpty);
+      });
+
+      test(
+        'should accept the phone when it has spaces inside and around it',
+        () {
+          final errors = _validate(phone: ' 010 1234 5678 ');
+
+          expect(errors, isEmpty);
+        },
+      );
+
+      test('should return invalid when the phone has 10 digits', () {
+        final errors = _validate(phone: '0101234567');
+
+        expect(errors, {SignupField.phone: SignupFieldError.invalid});
+      });
+
+      test('should return invalid when the phone has 12 digits', () {
+        final errors = _validate(phone: '010123456789');
+
+        expect(errors, {SignupField.phone: SignupFieldError.invalid});
+      });
+
+      test('should return invalid when the phone does not start with 01', () {
+        final errors = _validate(phone: '02012345678');
+
+        expect(errors, {SignupField.phone: SignupFieldError.invalid});
+      });
+
+      test('should return invalid when the phone has the country code', () {
+        final errors = _validate(phone: '+201012345678');
+
+        expect(errors, {SignupField.phone: SignupFieldError.invalid});
+      });
+
+      test('should return invalid when the phone has dashes', () {
+        final errors = _validate(phone: '010-1234-5678');
+
+        expect(errors, {SignupField.phone: SignupFieldError.invalid});
+      });
+    });
+
+    group('password', () {
+      test('should accept the password when it has exactly 8 characters', () {
+        final errors = _validate(password: 'a' * 8);
+
+        expect(errors, isEmpty);
+      });
+
+      test('should return tooShort when the password has 7 characters', () {
+        final errors = _validate(password: 'a' * 7);
+
+        expect(errors, {SignupField.password: SignupFieldError.tooShort});
+      });
+
+      test('should count spaces when the password is short without them', () {
+        final errors = _validate(password: '  pass  ');
+
+        expect(errors, isEmpty);
+      });
+
+      test('should accept the password when it has exactly 128 characters', () {
+        final errors = _validate(password: 'a' * 128);
+
+        expect(errors, isEmpty);
+      });
+
+      test('should return invalid when the password has 129 characters', () {
+        final errors = _validate(password: 'a' * 129);
+
+        expect(errors, {SignupField.password: SignupFieldError.invalid});
+      });
+    });
+  });
+
+  group('normalizePhone', () {
+    test(
+      'should turn Arabic-Indic digits into ASCII when the phone has them',
+      () {
+        expect(normalizePhone('٠١٢٣٤٥٦٧٨٩'), '0123456789');
+      },
+    );
+
+    test('should turn Persian digits into ASCII when the phone has them', () {
+      expect(normalizePhone('۰۱۲۳۴۵۶۷۸۹'), '0123456789');
+    });
+
+    test('should remove all spaces when the phone has them', () {
+      expect(normalizePhone(' 010\t1234 5678 '), '01012345678');
+    });
+
+    test('should keep other characters when they are not digits or spaces', () {
+      expect(normalizePhone('+20-10'), '+20-10');
+    });
+  });
+
+  group('passwordStrength', () {
+    test('should return none when the password is empty', () {
+      expect(passwordStrength(''), PasswordStrength.none);
+    });
+
+    test('should return weak when the password is shorter than 8', () {
+      expect(passwordStrength('abc1234'), PasswordStrength.weak);
+    });
+
+    test(
+      'should return medium when the password is 8 or more without a digit',
+      () {
+        expect(passwordStrength('abcdefgh'), PasswordStrength.medium);
+      },
+    );
+
+    test(
+      'should return strong when the password is 8 or more with a digit',
+      () {
+        expect(passwordStrength('abcdefg1'), PasswordStrength.strong);
+      },
+    );
+
+    test('should return strong when the digit is Arabic-Indic', () {
+      expect(passwordStrength('abcdefg١'), PasswordStrength.strong);
+    });
+  });
+}
````
