import 'package:flutter/material.dart';

import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';

// Shared by HikaTextField, HikaPasswordField and HikaMultilineField (design `M1-Inputs`).
// Screens use those fields, not these parts.

/// The [field] (its label sits inside it), then the error (announced) or the
/// helper under it. [errorDetail] is a second line under the error, read with it.
/// Without an error it is not shown.
class HikaFieldFrame extends StatelessWidget {
  const HikaFieldFrame({
    required this.errorText,
    required this.helperText,
    required this.field,
    this.errorDetail,
    super.key,
  });

  final String? errorText;
  final String? helperText;
  final Widget field;
  final String? errorDetail;

  static const _errorIconSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final styles = context.textStyles;
    final errorText = this.errorText;
    final helperText = this.helperText;
    final errorDetail = this.errorDetail;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        field,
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        errorText,
                        style: styles.caption.copyWith(color: colors.errorFg),
                      ),
                      if (errorDetail != null)
                        Text(
                          errorDetail,
                          style: styles.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                    ],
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

/// Borders, fill, the floating [label] and the disabled lock for every state.
/// The label rests inside the empty field and floats onto the border when the
/// field is focused or filled. [hintText] shows only while the label floats over
/// an empty field, on the [hintAlign] side.
/// [top] / [bottom] / [end] set the inner padding (start is 16, or the lock when disabled).
InputDecoration hikaFieldDecoration(
  BuildContext context, {
  required String label,
  required bool enabled,
  required bool hasError,
  required double top,
  required double bottom,
  double end = HikaSpacing.lg,
  Widget? suffixIcon,
  String? hintText,
  TextAlign hintAlign = TextAlign.start,
}) {
  final colors = context.colors;
  final body = context.textStyles.body;

  // HikaFieldFrame draws the error, not the decoration, so WidgetState.error
  // is never set: [hasError] decides the error color.
  final labelStyle = WidgetStateTextStyle.resolveWith(
    (states) => body.copyWith(
      color: switch ((
        enabled,
        hasError,
        states.contains(WidgetState.focused),
      )) {
        (false, _, _) => colors.textSecondary,
        (true, true, _) => colors.errorFg,
        (true, false, true) => colors.primary,
        (true, false, false) => colors.textSecondary,
      },
    ),
  );

  OutlineInputBorder border(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(HikaRadii.md),
        borderSide: BorderSide(color: color, width: width),
      );

  return InputDecoration(
    labelText: label,
    labelStyle: labelStyle,
    floatingLabelStyle: labelStyle,
    // A widget, not `hintText`: the hint keeps the layout's reading order
    // (Arabic first) even when it sits on the side of an LTR text.
    hint: hintText == null
        ? null
        : Text(
            hintText,
            textAlign: hintAlign,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: body.copyWith(color: colors.textDisabled),
          ),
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
