import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_link_button.dart';
import '../../../../core/widgets/hika_text_field.dart';
import '../../../address/domain/utils/address_rules.dart';

/// Why the number of [SenderField.number] is refused (plan 08 X20).
enum SenderError {
  /// «اكتب الرقم المحول منه»: nothing was typed.
  missing,

  /// «اكتب رقم موبايل صحيح»: not an Egyptian mobile number.
  invalid,
}

/// The last field of the transfer page (designs `M5-18-Empty`,
/// `-SenderMissing`, `-InstaPay`): who sent the money.
///
/// [SenderField.number] for Vodafone Cash: «الرقم المحول منه», with
/// «استخدام رقمي» next to its title when the account phone is known (X21).
/// [SenderField.name] for InstaPay: «اسم المحول أو عنوانه» with «اختياري»,
/// stopped at 60 characters as the server counts them.
///
/// The title is drawn over the field and the label floats in it too, as
/// every field of the app does (plan address/04 M1). The page owns the
/// [controller] and the [focusNode] and disposes them. It also owns the
/// [SenderError]: it clears it on [onChanged], so the error goes while typing.
/// The page gives the side margins.
class SenderField extends StatelessWidget {
  const SenderField.number({
    required this.controller,
    required this.accountPhone,
    required this.error,
    required this.onChanged,
    this.focusNode,
    super.key,
  }) : _isNumber = true;

  const SenderField.name({
    required this.controller,
    required this.onChanged,
    this.focusNode,
    super.key,
  }) : _isNumber = false,
       accountPhone = null,
       error = null;

  final TextEditingController controller;

  /// The phone of the account, from the phone's copy. Null when it is not
  /// known: no «استخدام رقمي».
  final String? accountPhone;

  final SenderError? error;

  /// Every change of the text, typed or put in by «استخدام رقمي».
  final ValueChanged<String> onChanged;

  final FocusNode? focusNode;

  final bool _isNumber;

  /// Digits only, Arabic ones too, and `01` + 9 of them (`phone_rules.dart`).
  static final _numberFormatters = [
    FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩۰-۹]')),
    LengthLimitingTextInputFormatter(11),
  ];

  void _useMine(String phone) {
    controller.value = TextEditingValue(
      text: phone,
      selection: TextSelection.collapsed(offset: phone.length),
    );
    onChanged(phone);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accountPhone = this.accountPhone;
    final title = _isNumber ? l10n.senderNumber : l10n.senderName;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: _isNumber ? 0 : HikaSpacing.inline,
      children: [
        if (_isNumber)
          // At least 48 high for the button, which is part of the space
          // between the title and the field in the design.
          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: HikaSpacing.minTouchTarget,
            ),
            child: Row(
              spacing: HikaSpacing.sm,
              children: [
                Expanded(child: _Title(title)),
                if (accountPhone != null)
                  // No side space: the label lines up with the field's edge.
                  HikaLinkButton(
                    label: l10n.senderUseMine,
                    padding: 0,
                    onPressed: () => _useMine(accountPhone),
                  ),
              ],
            ),
          )
        else
          _Title(title, optional: l10n.senderOptional),
        if (_isNumber)
          HikaTextField(
            label: title,
            controller: controller,
            focusNode: focusNode,
            ltr: true,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            inputFormatters: _numberFormatters,
            errorText: switch (error) {
              SenderError.missing => l10n.senderMissing,
              SenderError.invalid => l10n.checkoutPhoneInvalid,
              null => null,
            },
            onChanged: onChanged,
          )
        else
          HikaTextField(
            label: title,
            controller: controller,
            focusNode: focusNode,
            textInputAction: TextInputAction.done,
            inputFormatters: const [_NameLimitFormatter()],
            onChanged: onChanged,
          ),
      ],
    );
  }
}

/// The title over the field, with the small [optional] after it.
class _Title extends StatelessWidget {
  const _Title(this.text, {this.optional});

  final String text;
  final String? optional;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final optional = this.optional;
    return Text.rich(
      TextSpan(
        text: text,
        style: t.labelStrong.copyWith(color: c.textPrimary),
        children: [
          if (optional != null) ...[
            const TextSpan(text: ' '),
            TextSpan(
              text: optional,
              style: t.micro.copyWith(color: c.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

/// Stops the name at 60 UTF-16 units after cleaning, as the server's
/// `checkSender` counts it ([cleanAddressText]). The limit of Flutter counts
/// visible characters, so a name with emoji would pass it and be refused.
///
/// Only the new text is cut, so typing or pasting inside a full name never
/// pushes its last letters out, and a character is never cut in half.
class _NameLimitFormatter extends TextInputFormatter {
  const _NameLimitFormatter();

  static const _maxLength = 60;

  static bool _fits(String text) => cleanAddressText(text).length <= _maxLength;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (_fits(newValue.text)) return newValue;
    final old = oldValue.text;
    final selection = oldValue.selection;
    final start = selection.isValid ? selection.start : old.length;
    final end = selection.isValid ? selection.end : old.length;
    final before = old.substring(0, start);
    final after = old.substring(end);
    final text = newValue.text;
    final isInsertion =
        _fits(before + after) &&
        text.length >= before.length + after.length &&
        text.startsWith(before) &&
        text.endsWith(after);
    if (!isInsertion) return _cut(newValue);
    final inserted = text.substring(before.length, text.length - after.length);
    var kept = '';
    for (final character in inserted.characters) {
      if (!_fits(before + kept + character + after)) break;
      kept += character;
    }
    return TextEditingValue(
      text: before + kept + after,
      selection: TextSelection.collapsed(offset: before.length + kept.length),
    );
  }

  /// [value] cut at its end, for an edit that is not one insertion.
  TextEditingValue _cut(TextEditingValue value) {
    var text = '';
    for (final character in value.text.characters) {
      if (!_fits(text + character)) break;
      text += character;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: math.min(value.selection.end, text.length),
      ),
    );
  }
}
