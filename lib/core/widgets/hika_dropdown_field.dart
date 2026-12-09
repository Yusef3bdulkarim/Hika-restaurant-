import 'package:flutter/material.dart';

import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_field_parts.dart';
import 'hika_icon.dart';
import 'hika_pressable.dart';

/// A field that opens a picker (design `M1-Inputs`): the field look with a
/// chevron at the end. The whole field is one button.
///
/// It only shows [value] and calls [onTap]. While [value] is null the [label]
/// sits inside the field; with a value it floats onto the border. The caller
/// opens the picker and passes the chosen value back.
/// A null [onTap] disables it.
class HikaDropdownField extends StatelessWidget {
  const HikaDropdownField({
    required this.label,
    required this.value,
    required this.onTap,
    this.errorText,
    super.key,
  });

  final String label;
  final String? value;
  final VoidCallback? onTap;
  final String? errorText;

  static const _chevronSize = 20.0;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final value = this.value;

    return HikaFieldFrame(
      errorText: errorText,
      helperText: null,
      field: HikaPressable(
        onTap: onTap,
        builder: (context, _) => InputDecorator(
          isEmpty: value == null,
          decoration: hikaFieldDecoration(
            context,
            label: label,
            enabled: enabled,
            hasError: errorText != null,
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
          // An empty line while there is no value keeps the field 52 high.
          child: Text(
            value ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: hikaFieldTextStyle(context, enabled: enabled),
          ),
        ),
      ),
    );
  }
}
