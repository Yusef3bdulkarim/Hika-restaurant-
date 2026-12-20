import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_field_parts.dart';

/// A multiline field with a live `count/max` counter inside its border
/// (design `M1-Inputs`). At least 2 lines (≥ 80 high), it grows up to 5 lines, then scrolls.
/// Input stops at [maxLength] characters. [hintText] is an example of what to
/// type: it shows only while the label floats over an empty field.
///
/// The caller owns [controller] and [focusNode] and disposes them.
class HikaMultilineField extends StatelessWidget {
  const HikaMultilineField({
    required this.label,
    required this.controller,
    required this.maxLength,
    this.helperText,
    this.errorText,
    this.onChanged,
    this.focusNode,
    this.hintText,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final int maxLength;
  final String? helperText;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  /// Lets the caller move the focus into the field, e.g. when it opens.
  final FocusNode? focusNode;
  final String? hintText;

  static const _minLines = 2;
  static const _maxLines = 5;
  static const _top = 14.0;
  // The counter's row (16) sits on the design's 8 bottom padding.
  static const _counterBottom = HikaSpacing.sm;
  static const _counterHeight = 16.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);

    return HikaFieldFrame(
      errorText: errorText,
      helperText: helperText,
      field: Stack(
        children: [
          TextField(
            controller: controller,
            focusNode: focusNode,
            minLines: _minLines,
            // Default centers the text and pushes it into the counter's row.
            textAlignVertical: TextAlignVertical.top,
            maxLines: _maxLines,
            keyboardType: TextInputType.multiline,
            inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
            onChanged: onChanged,
            style: hikaFieldTextStyle(context, enabled: true),
            cursorColor: colors.primary,
            cursorWidth: 1.5,
            decoration: hikaFieldDecoration(
              context,
              label: label,
              enabled: true,
              hasError: errorText != null,
              top: _top,
              // Leaves room for the counter inside the border.
              bottom: _counterBottom + _counterHeight,
              hintText: hintText,
              // The resting label sits on the first line, not in the middle.
            ).copyWith(alignLabelWithHint: true),
          ),
          PositionedDirectional(
            start: HikaSpacing.lg,
            bottom: _counterBottom,
            child: IgnorePointer(
              // Taps on the counter reach the field under it.
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) => Text(
                  l10n.fieldCounter(
                    '${controller.text.characters.length}',
                    '$maxLength',
                  ),
                  textDirection: TextDirection.ltr,
                  style: context.textStyles.micro.copyWith(
                    fontWeight: FontWeight.w400,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
