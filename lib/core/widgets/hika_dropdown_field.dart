import 'package:flutter/material.dart';

import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_field_parts.dart';
import 'hika_icon.dart';
import 'hika_pressable.dart';

/// A field that opens a picker (design `M1-Inputs`): the field look with a
/// chevron at the end. The whole field is one button.
///
/// It only shows [value] (or [placeholder] while [value] is null) and calls
/// [onTap]. The caller opens the picker and passes the chosen value back.
/// A null [onTap] disables it.
class HikaDropdownField extends StatelessWidget {
  const HikaDropdownField({
    required this.label,
    required this.value,
    required this.onTap,
    this.placeholder,
    this.errorText,
    super.key,
  });

  final String label;
  final String? value;
  final VoidCallback? onTap;
  final String? placeholder;
  final String? errorText;

  static const _chevronSize = 20.0;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final value = this.value;

    return HikaFieldFrame(
      label: label,
      enabled: enabled,
      errorText: errorText,
      helperText: null,
      field: HikaPressable(
        onTap: onTap,
        builder: (context, _) => InputDecorator(
          isEmpty: value == null,
          decoration: hikaFieldDecoration(
            context,
            enabled: enabled,
            hasError: errorText != null,
            placeholder: placeholder,
            top: hikaFieldVerticalPadding,
            bottom: hikaFieldVerticalPadding,
            end: HikaSpacing.sm,
            suffixIcon: Padding(
              padding: const EdgeInsetsDirectional.only(end: HikaSpacing.lg),
              child: HikaIcon(
                HikaIcons.chevronDown,
                size: _chevronSize,
                color: enabled
                    ? context.colors.textSecondary
                    : context.colors.textDisabled,
              ),
            ),
          ).copyWith(enabled: enabled),
          child: value == null
              ? null
              : Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: hikaFieldTextStyle(context, enabled: enabled),
                ),
        ),
      ),
    );
  }
}
