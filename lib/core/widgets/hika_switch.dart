import 'package:flutter/material.dart';

import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';

/// On / off switch (design `M1-Selections`, `HO-C-Controls`), a themed
/// Material [Switch] (decision 1 in `05-selections.md`).
///
/// On = `primary` track, or `positive` with [HikaSwitch.positive] (balance
/// only: money). Off = `surfaceMuted` track with a 1.5 `borderStrong` outline.
/// A null [onChanged] disables it. Material 3 keeps the off thumb at 16
/// (design 20); accepted in decision 1.
class HikaSwitch extends StatelessWidget {
  const HikaSwitch({required this.value, required this.onChanged, super.key})
    : _positive = false;

  /// Green when on: only for using the wallet balance.
  const HikaSwitch.positive({
    required this.value,
    required this.onChanged,
    super.key,
  }) : _positive = true;

  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool _positive;

  static const _outlineWidth = 1.5;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final onColor = _positive ? c.positive : c.primary;

    return Switch(
      value: value,
      onChanged: onChanged,
      thumbColor: WidgetStateProperty.resolveWith((states) {
        final disabled = states.contains(WidgetState.disabled);
        if (states.contains(WidgetState.selected)) {
          // Disabled + on is not in the design: a grey thumb on the muted
          // track (a white one would vanish), still at the "on" end.
          return disabled ? c.textDisabled : c.onPrimary;
        }
        if (disabled) return c.borderStrong;
        return c.textSecondary;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        // Disabled + on uses the muted track too (see the thumb above).
        if (states.contains(WidgetState.disabled)) return c.surfaceMuted;
        if (states.contains(WidgetState.selected)) return onColor;
        return c.surfaceMuted;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return c.border;
        if (states.contains(WidgetState.selected)) return Colors.transparent;
        return c.borderStrong;
      }),
      trackOutlineWidth: const WidgetStatePropertyAll(_outlineWidth),
    );
  }
}

/// A settings-style row: title, optional [subtitle] and [detail] lines, switch
/// on the end.
///
/// The whole row toggles. The texts and the switch are read as one toggle
/// node. With [positive] on, only the last line turns `positiveDeep`
/// («سيخصم 17 ج.م من الإجمالي»). A null [onChanged] disables the row.
class HikaSwitchRow extends StatelessWidget {
  const HikaSwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.detail,
    this.positive = false,
    super.key,
  });

  final String title;

  /// Already formatted by the caller (balance texts come from E7).
  final String? subtitle;

  /// Second line under [subtitle], already formatted too
  /// («سيخصم 60 ج.م ويتبقى 40 ج.م»).
  final String? detail;
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Uses [HikaSwitch.positive]: only for the wallet balance.
  final bool positive;

  static const _minHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final onChanged = this.onChanged;
    final subtitle = this.subtitle;
    final detail = this.detail;

    return MergeSemantics(
      child: GestureDetector(
        // The switch below brings the tap action and toggled state.
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Row(
            spacing: HikaSpacing.md,
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: t.bodyStrong.copyWith(
                        color: onChanged == null
                            ? c.textDisabled
                            : c.textPrimary,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: t.caption.copyWith(
                          color: positive && value && detail == null
                              ? c.positiveDeep
                              : c.textSecondary,
                        ),
                      ),
                    if (detail != null)
                      Text(
                        detail,
                        style: t.caption.copyWith(
                          color: positive && value && onChanged != null
                              ? c.positiveDeep
                              : c.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              if (positive)
                HikaSwitch.positive(value: value, onChanged: onChanged)
              else
                HikaSwitch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}
