import 'package:flutter/services.dart';

/// What the sender number field takes (plan 08 X20): digits, Arabic ones
/// too, 11 at most, as `phone_rules.dart` checks them. Spaces, dashes and
/// invisible marks are dropped, typed or pasted.
///
/// The Egyptian code with its plus is dropped down to the `0` of the number,
/// so `+20 100 000 0000` becomes `01000000000` and fits. Only `+20`: a number
/// that starts with `20` or `0020` is taken as it is, as `normalizePhone`
/// does.
class SenderNumberFormatter extends TextInputFormatter {
  const SenderNumberFormatter();

  static const _maxLength = 11;

  static final _allowed = FilteringTextInputFormatter.allow(
    RegExp('[+0-9٠-٩۰-۹]'),
  );

  /// A plus stays only as the first character, where it may start `+20`.
  static final _leadingPlus = FilteringTextInputFormatter.allow(
    RegExp(r'^\+|[0-9٠-٩۰-۹]'),
  );

  /// `+2` before a zero, in ASCII, Arabic-Indic or Persian digits: the zero
  /// stays as it was typed.
  static final _countryCode = FilteringTextInputFormatter.deny(
    RegExp(r'^\+[2\u0662\u06F2](?=[0\u0660\u06F0])'),
  );

  static final _limit = LengthLimitingTextInputFormatter(_maxLength);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Each one keeps the cursor and the composing range of the keyboard in
    // place. The code goes before the limit, which would cut its digits.
    var value = newValue;
    for (final formatter in [_allowed, _leadingPlus, _countryCode, _limit]) {
      value = formatter.formatEditUpdate(oldValue, value);
    }
    return value;
  }
}
