import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_field_parts.dart';
import 'hika_icon.dart';
import 'hika_pressable.dart';

/// A password field (design `M1-Inputs`): hidden by default, with an eye button
/// (48 touch) on the end side that shows or hides it. The text is always LTR.
///
/// The caller owns [controller] and disposes it.
class HikaPasswordField extends StatefulWidget {
  const HikaPasswordField({
    required this.label,
    required this.controller,
    this.helperText,
    this.errorText,
    this.textInputAction,
    this.autofillHints,
    this.onChanged,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final String? helperText;
  final String? errorText;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;

  @override
  State<HikaPasswordField> createState() => _HikaPasswordFieldState();
}

class _HikaPasswordFieldState extends State<HikaPasswordField> {
  bool _obscured = true;

  static const _eyeSize = 22.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    final toggle = Padding(
      // The design's 2 px between the eye's touch area and the border.
      padding: const EdgeInsetsDirectional.only(end: 2),
      child: HikaPressable(
        onTap: () => setState(() => _obscured = !_obscured),
        semanticLabel: _obscured ? l10n.passwordShow : l10n.passwordHide,
        builder: (context, _) => SizedBox.square(
          dimension: HikaSpacing.minTouchTarget,
          child: Center(
            child: HikaIcon(
              _obscured ? HikaIcons.eye : HikaIcons.eyeOff,
              size: _eyeSize,
              color: _obscured ? colors.textSecondary : colors.textPrimary,
            ),
          ),
        ),
      ),
    );

    return HikaFieldFrame(
      label: widget.label,
      enabled: true,
      errorText: widget.errorText,
      helperText: widget.helperText,
      field: TextField(
        controller: widget.controller,
        obscureText: _obscured,
        keyboardType: TextInputType.visiblePassword,
        autocorrect: false,
        enableSuggestions: false,
        textInputAction: widget.textInputAction,
        autofillHints: widget.autofillHints,
        onChanged: widget.onChanged,
        textDirection: TextDirection.ltr,
        style: hikaFieldTextStyle(context, enabled: true),
        cursorColor: colors.primary,
        cursorWidth: 1.5,
        decoration: hikaFieldDecoration(
          context,
          enabled: true,
          hasError: widget.errorText != null,
          ltr: true,
          top: hikaFieldVerticalPadding,
          bottom: hikaFieldVerticalPadding,
          end: 0,
          suffixIcon: toggle,
        ),
      ),
    );
  }
}
