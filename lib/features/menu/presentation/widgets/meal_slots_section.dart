import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../domain/entities/meal.dart';
import 'meal_pick_labels.dart';

/// «مكونات الوجبة» with one row per slot on a warm surface (design `M4-13`,
/// A8): the pick's thumb, the slot name and the pick, then «تغيير». A fixed
/// slot has no «تغيير» and reads «ثابتة في الوجبة». A null [onChange] makes
/// every row read only (meal out).
class MealSlotsSection extends StatelessWidget {
  const MealSlotsSection({
    required this.slots,
    required this.picks,
    required this.onChange,
    super.key,
  });

  final List<MealSlot> slots;

  /// The option picked in each slot, in slot order: one per slot.
  final List<MealOption> picks;

  /// Gets the index of the slot whose «تغيير» was tapped.
  final ValueChanged<int>? onChange;

  /// Off the spacing scale, from the design.
  static const _titleMinHeight = 28.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final onChange = this.onChange;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: HikaSpacing.md,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _titleMinHeight),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Semantics(
              header: true,
              child: Text(
                AppLocalizations.of(context).mealSlotsTitle,
                style: t.h3.copyWith(color: c.textPrimary),
              ),
            ),
          ),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(HikaRadii.lg),
          child: ColoredBox(
            color: c.surfaceMuted,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, slot) in slots.indexed)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      // A 1 px line above every row but the first.
                      border: i == 0
                          ? null
                          : Border(top: BorderSide(color: c.border)),
                    ),
                    child: _SlotRow(
                      slot: slot,
                      pick: picks[i],
                      onChange: slot.fixed || onChange == null
                          ? null
                          : () => onChange(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One slot: thumb, slot name (with «ثابتة في الوجبة» when fixed), the
/// pick, and «تغيير» when [onChange] is set.
class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.slot,
    required this.pick,
    required this.onChange,
  });

  final MealSlot slot;
  final MealOption pick;
  final VoidCallback? onChange;

  /// Off the spacing scale, from the design.
  static const _minHeight = 72.0;
  static const _thumbSize = 52.0;
  static const _thumbInset = 4.0;
  static const _paddingStart = 14.0;
  static const _paddingEnd = 6.0;
  static const _paddingV = 10.0;
  static const _dotSize = 3.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final onChange = this.onChange;
    final pickText = mealPickText(l10n, pick);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minHeight),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          _paddingStart,
          _paddingV,
          _paddingEnd,
          _paddingV,
        ),
        child: Row(
          spacing: HikaSpacing.md,
          children: [
            SizedBox.square(
              dimension: _thumbSize,
              child: ExcludeSemantics(
                child: HikaNetworkImage(
                  url: pick.item.imageUrl,
                  name: pickText,
                  shape: const HikaImageCircle(),
                  inset: _thumbInset,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: HikaSpacing.inline,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        slot.name,
                        style: t.caption.copyWith(color: c.textSecondary),
                      ),
                      if (slot.fixed) ...[
                        Container(
                          width: _dotSize,
                          height: _dotSize,
                          decoration: BoxDecoration(
                            color: c.borderStrong,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Text(
                          l10n.mealSlotFixed,
                          style: t.caption.copyWith(color: c.textSecondary),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    pickText,
                    style: t.bodySemibold.copyWith(color: c.textPrimary),
                  ),
                ],
              ),
            ),
            if (onChange != null) _ChangeButton(slot: slot, onTap: onChange),
          ],
        ),
      ),
    );
  }
}

/// «تغيير» in the link style, read as «تغيير الصاروخ» by screen readers.
class _ChangeButton extends StatelessWidget {
  const _ChangeButton({required this.slot, required this.onTap});

  final MealSlot slot;
  final VoidCallback onTap;

  /// Off the spacing scale, from the design.
  static const _paddingH = 10.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return HikaPressable(
      onTap: onTap,
      semanticLabel: l10n.mealSlotChangeLabel(slot.name),
      builder: (context, _) => ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: HikaSpacing.minTouchTarget,
          minHeight: HikaSpacing.minTouchTarget,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _paddingH),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              l10n.mealSlotChange,
              style: context.textStyles.labelStrong.copyWith(
                color: context.colors.primaryDeep,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
