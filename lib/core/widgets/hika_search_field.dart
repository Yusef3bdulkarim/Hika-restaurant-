import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_field_parts.dart';
import 'hika_icon.dart';
import 'hika_pressable.dart';

/// The search bar (design `M1-Inputs`): 48 high, pill-shaped, muted fill,
/// a search icon at the start and a clear button at the end while there is text.
///
/// [semanticLabel] names the field for screen readers (there is no visible label).
/// A non-null [disabledReason] disables the field and shows the reason in place
/// of the [placeholder] and of any typed text (e.g. «البحث غير متاح دون إنترنت»).
/// The typed text stays in [controller] and comes back when the field is enabled.
/// [onSubmitted] runs on the keyboard's search key. [autofocus] opens the
/// keyboard when the field first shows (the Search page).
///
/// The caller owns [controller] and disposes it. The clear button empties it and
/// calls [onChanged] with `''`.
class HikaSearchField extends StatelessWidget {
  const HikaSearchField({
    required this.semanticLabel,
    required this.controller,
    this.placeholder,
    this.disabledReason,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    super.key,
  });

  final String semanticLabel;
  final TextEditingController controller;
  final String? placeholder;
  final String? disabledReason;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  static const _searchIconSize = 22.0;
  static const _clearIconSize = 20.0;

  /// (48 field − 24 line height) / 2.
  static const _verticalPadding = 12.0;

  void _clear() {
    controller.clear();
    onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = disabledReason == null;

    OutlineInputBorder border(BorderSide side) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(HikaRadii.full),
      borderSide: side,
    );

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final hasText = value.text.isNotEmpty;
        return Semantics(
          label: semanticLabel,
          child: TextField(
            // Disabled: an empty inner controller, so the reason (a hint) shows
            // even when the user had typed. Our controller keeps the text.
            controller: enabled ? controller : null,
            enabled: enabled,
            autofocus: autofocus,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            textInputAction: TextInputAction.search,
            style: hikaFieldTextStyle(context, enabled: enabled),
            cursorColor: colors.primary,
            cursorWidth: 1.5,
            decoration: InputDecoration(
              hintText: disabledReason ?? placeholder,
              hintStyle: context.textStyles.body.copyWith(
                color: enabled ? colors.textSecondary : colors.textDisabled,
              ),
              filled: true,
              fillColor: colors.surfaceMuted,
              isDense: true,
              contentPadding: EdgeInsetsDirectional.only(
                end: hasText && enabled ? 0 : HikaSpacing.lg,
                top: _verticalPadding,
                bottom: _verticalPadding,
              ),
              prefixIcon: Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: HikaSpacing.lg,
                  end: HikaSpacing.sm,
                ),
                child: HikaIcon(
                  HikaIcons.search,
                  size: _searchIconSize,
                  color: switch ((enabled: enabled, hasText: hasText)) {
                    (enabled: false, hasText: _) => colors.textDisabled,
                    (enabled: true, hasText: true) => colors.textPrimary,
                    (enabled: true, hasText: false) => colors.textSecondary,
                  },
                ),
              ),
              prefixIconConstraints: const BoxConstraints(),
              suffixIcon: hasText && enabled
                  // 48 touch area flush with the end: the icon center stays
                  // where the design's 40 button + 4 padding puts it.
                  ? HikaPressable(
                      onTap: _clear,
                      semanticLabel: AppLocalizations.of(context).searchClear,
                      builder: (context, _) => SizedBox.square(
                        dimension: HikaSpacing.minTouchTarget,
                        child: Center(
                          child: HikaIcon(
                            HikaIcons.clear,
                            size: _clearIconSize,
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  : null,
              suffixIconConstraints: const BoxConstraints(),
              enabledBorder: border(BorderSide.none),
              disabledBorder: border(BorderSide.none),
              focusedBorder: border(
                BorderSide(color: colors.primary, width: 1.5),
              ),
            ),
          ),
        );
      },
    );
  }
}
