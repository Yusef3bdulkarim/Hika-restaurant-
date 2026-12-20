import 'package:flutter/material.dart';

import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';
import 'hika_pressable.dart';

/// A pick-many pill (design `HO-C-Controls`): rating reasons, filters.
///
/// The caller owns the selection: [selected] draws it, [onTap] reports the tap.
/// Selected adds a check mark, so the state is never shown by color only.
/// The design has no disabled look, so [onTap] is required.
/// [exclusive] makes it one option of a pick-one group (address names): same
/// look, read as a radio.
class HikaToggleChip extends StatelessWidget {
  const HikaToggleChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.exclusive = false,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool exclusive;

  static const _paddingX = 14.0;
  static const _checkSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final foreground = selected ? c.primaryDeep : c.textPrimary;

    return HikaPressable(
      onTap: onTap,
      checked: selected,
      inMutuallyExclusiveGroup: exclusive,
      builder: (context, _) => Container(
        constraints: const BoxConstraints(
          minHeight: HikaSpacing.minTouchTarget,
        ),
        padding: const EdgeInsets.symmetric(horizontal: _paddingX),
        decoration: BoxDecoration(
          color: selected ? c.primaryTint : c.surface,
          borderRadius: BorderRadius.circular(HikaRadii.full),
          border: selected
              ? Border.all(color: c.primary, width: 1.5)
              : Border.all(color: c.borderStrong),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: HikaSpacing.inline,
          children: [
            if (selected)
              HikaIcon(HikaIcons.check, size: _checkSize, color: foreground),
            Flexible(
              child: Text(
                label,
                // 14 / 600 is used only here, so no token yet.
                style: context.textStyles.label.copyWith(
                  color: foreground,
                  fontWeight: selected ? FontWeight.w600 : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
