import 'package:flutter/material.dart';

import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';

/// The app's one-line text field (design `M1-Inputs`).
///
/// The [label] is always shown above the field, and [placeholder] is a real example.
/// [errorText] turns the border red and shows the message under the field
/// (announced by screen readers). Otherwise [helperText] is shown there.
/// [ltr] is for email, phone and numbers inside the RTL layout.
///
/// The caller owns [controller] and disposes it.
class HikaTextField extends StatelessWidget {
  const HikaTextField({
    required this.label,
    required this.controller,
    this.placeholder,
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
  final String? placeholder;
  final String? helperText;
  final String? errorText;
  final bool enabled;
  final bool ltr;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;

  // Design values with no spacing token: label ↔ field ↔ message, icon ↔ text.
  static const _gap = 6.0;
  // (52 field − 24 line height) / 2.
  static const _verticalPadding = 14.0;
  static const _lockSize = 18.0;
  static const _errorIconSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final styles = context.textStyles;
    final errorText = this.errorText;
    final helperText = this.helperText;
    final hasError = errorText != null;

    OutlineInputBorder border(Color color, {double width = 1}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(HikaRadii.md),
          borderSide: BorderSide(color: color, width: width),
        );

    final field = TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      onChanged: onChanged,
      textDirection: ltr ? TextDirection.ltr : null,
      style: styles.body.copyWith(
        color: enabled ? colors.textPrimary : colors.textDisabled,
      ),
      cursorColor: colors.primary,
      cursorWidth: 1.5,
      decoration: InputDecoration(
        hintText: placeholder,
        hintStyle: styles.body.copyWith(color: colors.textSecondary),
        hintTextDirection: ltr ? TextDirection.ltr : null,
        filled: true,
        fillColor: enabled ? colors.surface : colors.surfaceMuted,
        isDense: true,
        contentPadding: EdgeInsetsDirectional.only(
          start: enabled ? HikaSpacing.lg : 0,
          end: HikaSpacing.lg,
          // 52 high at the normal font size, and it grows with larger fonts.
          top: _verticalPadding,
          bottom: _verticalPadding,
        ),
        prefixIcon: enabled
            ? null
            : Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: HikaSpacing.lg,
                  end: HikaSpacing.sm,
                ),
                child: HikaIcon(
                  HikaIcons.lock,
                  size: _lockSize,
                  color: colors.textDisabled,
                ),
              ),
        prefixIconConstraints: const BoxConstraints(),
        enabledBorder: hasError
            ? border(colors.errorFg, width: 1.5)
            : border(colors.borderInput),
        focusedBorder: border(
          hasError ? colors.errorFg : colors.primary,
          width: 1.5,
        ),
        disabledBorder: border(colors.border),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // One node for the screen reader: "label, text field".
        MergeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                label,
                style: styles.label.copyWith(
                  color: enabled ? colors.textPrimary : colors.textSecondary,
                ),
              ),
              const SizedBox(height: _gap),
              field,
            ],
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: _gap),
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  // Centers the 16 icon on the first 20-high caption line.
                  padding: const EdgeInsets.only(top: 2),
                  child: HikaIcon(
                    HikaIcons.error,
                    size: _errorIconSize,
                    color: colors.errorFg,
                  ),
                ),
                const SizedBox(width: _gap),
                Expanded(
                  child: Text(
                    errorText,
                    style: styles.caption.copyWith(color: colors.errorFg),
                  ),
                ),
              ],
            ),
          ),
        ] else if (helperText != null) ...[
          const SizedBox(height: _gap),
          Text(
            helperText,
            style: styles.caption.copyWith(color: colors.textSecondary),
          ),
        ],
      ],
    );
  }
}
