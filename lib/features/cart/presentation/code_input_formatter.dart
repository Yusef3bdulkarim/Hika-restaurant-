import 'package:flutter/services.dart';

/// What the promo code field takes: English letters and digits, in capitals,
/// 20 at most. Everything else is dropped, typed or pasted.
class CodeInputFormatter extends TextInputFormatter {
  const CodeInputFormatter();

  static const _maxLength = 20;

  static final _allowed = FilteringTextInputFormatter.allow(
    RegExp('[A-Za-z0-9]'),
  );

  // Enforced: iOS would let a word still being composed pass the limit.
  static final _limit = LengthLimitingTextInputFormatter(
    _maxLength,
    maxLengthEnforcement: MaxLengthEnforcement.enforced,
  );

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Both keep the cursor and the composing range of the keyboard in place,
    // and capitals have the same length.
    final allowed = _allowed.formatEditUpdate(oldValue, newValue);
    return _limit.formatEditUpdate(
      oldValue,
      allowed.copyWith(text: allowed.text.toUpperCase()),
    );
  }
}
