import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/theme_context.dart';
import 'hika_field_parts.dart';

/// The app's one-line text field (design `M1-Inputs`).
///
/// The [label] sits inside the empty field and floats onto the border when the
/// field is focused or filled. [hintText] is an example of what to type: it shows
/// only while the label floats over an empty field.
/// [errorText] turns the border red and shows the message under the field
/// (announced by screen readers), with [errorDetail] as a second line of the
/// same message. Otherwise [helperText] is shown there.
/// [ltr] is for email, phone and numbers inside the RTL layout.
/// [readOnly] keeps the normal look but takes no typing and opens no keyboard.
///
/// The caller owns [controller] and [focusNode] and disposes them.
class HikaTextField extends StatelessWidget {
  const HikaTextField({
    required this.label,
    required this.controller,
    this.helperText,
    this.errorText,
    this.enabled = true,
    this.ltr = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onChanged,
    this.hintText,
    this.errorDetail,
    this.focusNode,
    this.onSubmitted,
    this.readOnly = false,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final String? helperText;
  final String? errorText;
  final bool enabled;
  final bool ltr;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final String? hintText;
  final String? errorDetail;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSubmitted;
  final bool readOnly;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    return HikaFieldFrame(
      errorText: errorText,
      errorDetail: errorDetail,
      helperText: helperText,
      field: TextField(
        controller: controller,
        focusNode: focusNode,
        enabled: enabled,
        readOnly: readOnly,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        textCapitalization: textCapitalization,
        inputFormatters: inputFormatters,
        autofillHints: autofillHints,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textDirection: ltr ? TextDirection.ltr : null,
        style: hikaFieldTextStyle(context, enabled: enabled),
        cursorColor: context.colors.primary,
        cursorWidth: 1.5,
        decoration: hikaFieldDecoration(
          context,
          label: label,
          enabled: enabled,
          hasError: errorText != null,
          top: hikaFieldVerticalPadding,
          bottom: hikaFieldVerticalPadding,
          hintText: hintText,
          hintAlign: ltr ? TextAlign.left : TextAlign.start,
        ),
      ),
    );
  }
}
