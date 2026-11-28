import 'package:flutter/material.dart';

import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';

// Shared by HikaTextField, HikaPasswordField and HikaMultilineField (design `M1-Inputs`).
// Screens use those fields, not these parts.

/// Label above the [field], then the error (announced) or the helper under it.
class HikaFieldFrame extends StatelessWidget {
  const HikaFieldFrame({
    required this.label,
    required this.enabled,
    required this.errorText,
    required this.helperText,
    required this.field,
    super.key,
  });

  final String label;
  final bool enabled;
  final String? errorText;
  final String? helperText;
  final Widget field;

  static const _errorIconSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final styles = context.textStyles;
    final errorText = this.errorText;
    final helperText = this.helperText;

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
              const SizedBox(height: HikaSpacing.inline),
              field,
            ],
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: HikaSpacing.inline),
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
                const SizedBox(width: HikaSpacing.inline),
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
          const SizedBox(height: HikaSpacing.inline),
          Text(
            helperText,
            style: styles.caption.copyWith(color: colors.textSecondary),
          ),
        ],
      ],
    );
  }
}

/// Top and bottom padding of a one-line field: (52 field − 24 line height) / 2.
/// The field is 52 at the normal font size, and it grows with larger fonts.
const hikaFieldVerticalPadding = 14.0;

/// Typed text: `body`, dimmed when disabled.
TextStyle hikaFieldTextStyle(BuildContext context, {required bool enabled}) =>
    context.textStyles.body.copyWith(
      color: enabled ? context.colors.textPrimary : context.colors.textDisabled,
    );

/// Borders, fill, placeholder and the disabled lock for every state.
/// [top] / [bottom] / [end] set the inner padding (start is 16, or the lock when disabled).
InputDecoration hikaFieldDecoration(
  BuildContext context, {
  required bool enabled,
  required bool hasError,
  required double top,
  required double bottom,
  double end = HikaSpacing.lg,
  String? placeholder,
  bool ltr = false,
  Widget? suffixIcon,
}) {
  final colors = context.colors;

  OutlineInputBorder border(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(HikaRadii.md),
        borderSide: BorderSide(color: color, width: width),
      );

  return InputDecoration(
    hintText: placeholder,
    hintStyle: context.textStyles.body.copyWith(color: colors.textSecondary),
    hintTextDirection: ltr ? TextDirection.ltr : null,
    filled: true,
    fillColor: enabled ? colors.surface : colors.surfaceMuted,
    isDense: true,
    contentPadding: EdgeInsetsDirectional.only(
      start: enabled ? HikaSpacing.lg : 0,
      end: end,
      top: top,
      bottom: bottom,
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
              size: 18,
              color: colors.textDisabled,
            ),
          ),
    prefixIconConstraints: const BoxConstraints(),
    suffixIcon: suffixIcon,
    suffixIconConstraints: const BoxConstraints(),
    enabledBorder: hasError
        ? border(colors.errorFg, width: 1.5)
        : border(colors.borderInput),
    focusedBorder: border(
      hasError ? colors.errorFg : colors.primary,
      width: 1.5,
    ),
    disabledBorder: border(colors.border),
  );
}
