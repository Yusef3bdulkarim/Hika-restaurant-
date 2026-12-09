import 'package:flutter/material.dart';

import '../theme/theme_context.dart';
import 'hika_field_parts.dart';

/// The app's one-line text field (design `M1-Inputs`).
///
/// The [label] sits inside the empty field and floats onto the border when the
/// field is focused or filled. There is no placeholder.
/// [errorText] turns the border red and shows the message under the field
/// (announced by screen readers). Otherwise [helperText] is shown there.
/// [ltr] is for email, phone and numbers inside the RTL layout.
///
/// The caller owns [controller] and disposes it.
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

  @override
  Widget build(BuildContext context) {
    return HikaFieldFrame(
      errorText: errorText,
      helperText: helperText,
      field: TextField(
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        autofillHints: autofillHints,
        onChanged: onChanged,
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
        ),
      ),
    );
  }
}
