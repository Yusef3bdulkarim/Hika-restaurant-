import 'package:flutter/material.dart';

import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'dashed_border_painter.dart';
import 'hika_pressable.dart';

/// A pick-one tile (design `M1-Selections`): pizza size, time slot.
///
/// The caller owns the selection: [selected] draws it, [onTap] reports the tap.
/// A null [onTap] means unavailable: dashed border, disabled label, and the
/// [caption] says why («غير متاح», «مكتمل»).
/// Label and caption are read as one radio node.
/// [HikaChoiceChip.slot]: a time slot of the time sheet (design `M5-17`),
/// 52 high with the small text, so three fit in a row and a time stays on
/// one line.
class HikaChoiceChip extends StatelessWidget {
  const HikaChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.caption,
    super.key,
  }) : _slot = false;

  const HikaChoiceChip.slot({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  }) : caption = null,
       _slot = true;

  final String label;

  /// Second line: price, or the reason when unavailable.
  final String? caption;
  final bool selected;
  final VoidCallback? onTap;
  final bool _slot;

  static const _heightWithCaption = 64.0;
  static const _slotHeight = 52.0;

  @override
  Widget build(BuildContext context) {
    final available = onTap != null;
    final style = _ChoiceChipStyle.of(
      context,
      available: available,
      selected: selected,
      slot: _slot,
    );
    final caption = this.caption;

    final content = Container(
      constraints: BoxConstraints(
        minHeight: switch ((slot: _slot, caption: caption)) {
          (slot: true, caption: _) => _slotHeight,
          (slot: false, caption: null) => HikaSpacing.minTouchTarget,
          (slot: false, caption: String()) => _heightWithCaption,
        },
      ),
      padding: const EdgeInsets.all(HikaSpacing.xs),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(HikaRadii.md),
        border: style.border,
      ),
      // No Container alignment: it would stretch the chip to the parent's max height.
      // The min-size Column is pushed to the min height and centers the text itself.
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, textAlign: TextAlign.center, style: style.label),
          if (caption != null)
            Text(caption, textAlign: TextAlign.center, style: style.caption),
        ],
      ),
    );

    return HikaPressable(
      onTap: onTap,
      // Unavailable draws as not selected, so screen readers hear the same.
      checked: selected && available,
      inMutuallyExclusiveGroup: true,
      builder: (context, _) => available
          ? content
          : CustomPaint(
              foregroundPainter: DashedBorderPainter(
                color: context.colors.border,
                radius: HikaRadii.md,
                strokeWidth: 1,
              ),
              child: content,
            ),
    );
  }
}

/// Colors and text for one state (rules table in `05-selections.md`).
/// A slot uses the small text (`micro`) with the same weights.
class _ChoiceChipStyle {
  const _ChoiceChipStyle({
    required this.background,
    required this.label,
    required this.caption,
    this.border,
  });

  factory _ChoiceChipStyle.of(
    BuildContext context, {
    required bool available,
    required bool selected,
    required bool slot,
  }) {
    final c = context.colors;
    final t = context.textStyles;
    final strong = slot ? t.micro : t.bodyStrong;
    final semibold = slot
        ? t.micro.copyWith(fontWeight: FontWeight.w600)
        : t.bodySemibold;
    return switch ((available: available, selected: selected)) {
      // Unavailable wins over selected: the border is painted dashed instead.
      (available: false, selected: _) => _ChoiceChipStyle(
        background: c.background,
        label: strong.copyWith(color: c.textDisabled),
        caption: t.caption.copyWith(color: c.textSecondary),
      ),
      (available: true, selected: true) => _ChoiceChipStyle(
        background: c.primaryTint,
        border: Border.all(color: c.primary, width: 1.5),
        label: semibold.copyWith(color: c.primaryDeep),
        caption: t.caption.copyWith(
          color: c.primaryDeep,
          fontWeight: FontWeight.w500,
        ),
      ),
      (available: true, selected: false) => _ChoiceChipStyle(
        background: c.surface,
        border: Border.all(color: c.borderStrong),
        label: strong.copyWith(color: c.textPrimary),
        caption: t.caption.copyWith(color: c.textSecondary),
      ),
    };
  }

  final Color background;
  final Border? border;
  final TextStyle label;
  final TextStyle caption;
}
