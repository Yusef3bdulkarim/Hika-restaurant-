// Client copy of the server phone check (functions/src/auth/validators.ts).
// The server stays the source of truth: this only gives early feedback.

final _phonePattern = RegExp(r'^01[0-9]{9}$');
final _whitespacePattern = RegExp(r'\s');

const _arabicIndicZero = 0x0660;
const _persianZero = 0x06F0;
const _asciiZero = 0x0030;

/// Arabic-Indic and Persian digits → ASCII, all whitespace removed.
String normalizePhone(String phone) =>
    _toAsciiDigits(phone).replaceAll(_whitespacePattern, '');

/// Egyptian mobile number: `01` + 9 digits, checked after [normalizePhone].
bool isValidPhone(String raw) => _phonePattern.hasMatch(normalizePhone(raw));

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
