import 'package:flutter/material.dart';

import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';
import 'hika_pressable.dart';

/// A pick-many add-on row (design `M1-Selections`): checkbox, title, price.
///
/// The whole row is the tap target. The caller owns the value: [value] draws
/// it, [onChanged] gets the opposite value on tap.
/// A null [onChanged] means unavailable: disabled colors, and
/// [unavailableReason] («نفد اليوم») is shown under the title.
/// Title, reason and price are read as one checkbox node.
class HikaCheckRow extends StatelessWidget {
  const HikaCheckRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.trailing,
    this.unavailableReason,
    super.key,
  });

  final String title;

  /// Price, already formatted (`l10n.money`).
  final String? trailing;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? unavailableReason;

  static const _minHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final available = onChanged != null;
    final style = _CheckRowStyle.of(
      context,
      available: available,
      checked: value,
    );
    final trailing = this.trailing;
    final reason = available ? null : unavailableReason;
    // Unavailable draws an empty box, so screen readers hear the same.
    final checked = value && available;

    return HikaPressable(
      onTap: available ? () => onChanged(!value) : null,
      checked: checked,
      builder: (context, pressed) => Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.md),
        decoration: BoxDecoration(
          color: pressed ? context.colors.surfaceMuted : null,
          borderRadius: BorderRadius.circular(HikaRadii.md),
        ),
        child: Row(
          spacing: HikaSpacing.md,
          children: [
            _CheckBox(style: style, checked: checked),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: style.text),
                  if (reason != null)
                    Text(
                      reason,
                      style: context.textStyles.caption.copyWith(
                        color: context.colors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null) Text(trailing, style: style.trailing),
          ],
        ),
      ),
    );
  }
}

/// The 24 box: filled with a check, outlined, or muted when unavailable.
class _CheckBox extends StatelessWidget {
  const _CheckBox({required this.style, required this.checked});

  final _CheckRowStyle style;
  final bool checked;

  static const _size = 24.0;
  static const _checkSize = 16.0;

  // 6 is used only here, so no radius token yet.
  static const _radius = 6.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _size,
      height: _size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: style.boxFill,
        borderRadius: BorderRadius.circular(_radius),
        border: style.boxBorder,
      ),
      child: checked
          ? HikaIcon(
              HikaIcons.check,
              size: _checkSize,
              color: context.colors.onPrimary,
            )
          : null,
    );
  }
}

/// Colors and text for one state (rules table in `05-selections.md`).
class _CheckRowStyle {
  const _CheckRowStyle({
    required this.boxFill,
    required this.text,
    required this.trailing,
    this.boxBorder,
  });

  factory _CheckRowStyle.of(
    BuildContext context, {
    required bool available,
    required bool checked,
  }) {
    final c = context.colors;
    final t = context.textStyles;
    return switch ((available: available, checked: checked)) {
      // Unavailable wins over checked, same as the choice chip.
      (available: false, checked: _) => _CheckRowStyle(
        boxFill: c.surfaceMuted,
        boxBorder: Border.all(color: c.border, width: 1.5),
        text: t.body.copyWith(color: c.textDisabled),
        trailing: t.body.copyWith(color: c.textDisabled),
      ),
      (available: true, checked: true) => _CheckRowStyle(
        boxFill: c.primary,
        text: t.bodyStrong.copyWith(color: c.textPrimary),
        trailing: t.bodyStrong.copyWith(color: c.textPrimary),
      ),
      (available: true, checked: false) => _CheckRowStyle(
        boxFill: c.surface,
        boxBorder: Border.all(color: c.borderInput, width: 1.5),
        text: t.body.copyWith(color: c.textPrimary),
        trailing: t.body.copyWith(color: c.textSecondary),
      ),
    };
  }

  final Color boxFill;
  final Border? boxBorder;
  final TextStyle text;
  final TextStyle trailing;
}
