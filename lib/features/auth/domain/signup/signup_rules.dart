// Client copy of the server signup checks (functions/src/auth/validators.ts).
// The server stays the source of truth: these only give early feedback.
// Lengths are UTF-16 units (String.length), same as the server.

// Names match the server `FieldKey`: they are the payload and error keys.
enum SignupField { firstName, lastName, email, phone, password }

enum SignupFieldError { tooShort, invalid, exists }

enum PasswordStrength { none, weak, medium, strong }

const _nameMin = 2;
const _nameMax = 50;
const _emailMax = 254;
const _passwordMin = 8;
const _passwordMax = 128;

final _phonePattern = RegExp(r'^01[0-9]{9}$');
final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
// Control and format characters (bidi overrides, zero-width): invisible in the app.
final _hiddenCharPattern = RegExp(r'[\p{Cc}\p{Cf}]', unicode: true);
final _whitespacePattern = RegExp(r'\s');
final _digitPattern = RegExp(r'\p{Nd}', unicode: true);

const _arabicIndicZero = 0x0660;
const _persianZero = 0x06F0;
const _asciiZero = 0x0030;

/// Returns the errors per field; an empty map means the input is valid.
/// Never returns [SignupFieldError.exists]: only the server knows that.
Map<SignupField, SignupFieldError> validateSignup({
  required String firstName,
  required String lastName,
  required String email,
  required String phone,
  required String password,
}) {
  final errors = <SignupField, SignupFieldError>{};
  final firstNameError = _validateName(firstName);
  if (firstNameError != null) errors[SignupField.firstName] = firstNameError;
  final lastNameError = _validateName(lastName);
  if (lastNameError != null) errors[SignupField.lastName] = lastNameError;
  if (!_isValidEmail(email)) {
    errors[SignupField.email] = SignupFieldError.invalid;
  }
  if (!_phonePattern.hasMatch(normalizePhone(phone))) {
    errors[SignupField.phone] = SignupFieldError.invalid;
  }
  final passwordError = _validatePassword(password);
  if (passwordError != null) errors[SignupField.password] = passwordError;
  return errors;
}

/// Arabic-Indic and Persian digits → ASCII, all whitespace removed.
String normalizePhone(String phone) =>
    _toAsciiDigits(phone).replaceAll(_whitespacePattern, '');

/// Trimmed and lowercased, same as the server.
String normalizeEmail(String email) => email.trim().toLowerCase();

PasswordStrength passwordStrength(String password) {
  if (password.isEmpty) return PasswordStrength.none;
  if (password.length < _passwordMin) return PasswordStrength.weak;
  if (!_digitPattern.hasMatch(password)) return PasswordStrength.medium;
  return PasswordStrength.strong;
}

// One name part (first or last).
SignupFieldError? _validateName(String value) {
  final name = value.trim();
  if (name.length < _nameMin) return SignupFieldError.tooShort;
  if (name.length > _nameMax || _hiddenCharPattern.hasMatch(name)) {
    return SignupFieldError.invalid;
  }
  return null;
}

bool _isValidEmail(String value) {
  final email = normalizeEmail(value);
  return email.length <= _emailMax && _emailPattern.hasMatch(email);
}

// Not trimmed: spaces are part of the password.
SignupFieldError? _validatePassword(String password) {
  if (password.length < _passwordMin) return SignupFieldError.tooShort;
  if (password.length > _passwordMax) return SignupFieldError.invalid;
  return null;
}

String _toAsciiDigits(String value) {
  final codes = value.codeUnits.map((code) {
    if (code >= _arabicIndicZero && code <= _arabicIndicZero + 9) {
      return code - _arabicIndicZero + _asciiZero;
    }
    if (code >= _persianZero && code <= _persianZero + 9) {
      return code - _persianZero + _asciiZero;
    }
    return code;
  });
  return String.fromCharCodes(codes);
}
