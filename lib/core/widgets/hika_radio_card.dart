import 'package:flutter/material.dart';

import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';
import 'hika_pressable.dart';

/// A pick-one card (design `M1-Selections`): payment method.
///
/// The caller owns the selection: [selected] draws it, [onTap] reports the tap.
/// Selected = 1.5 primary border + a dot in the radio, so never color only.
/// The design has no disabled card, so [onTap] is required.
/// Title and subtitle are read as one radio node.
class HikaRadioCard extends StatelessWidget {
  const HikaRadioCard({
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.icon,
    super.key,
  });

  final String title;
  final String? subtitle;

  /// Drawn in a 40 circle between the radio and the title.
  final HikaIcons? icon;
  final bool selected;
  final VoidCallback onTap;

  // 14 is off the spacing scale (design value), so it stays local.
  static const _padding = EdgeInsets.symmetric(
    horizontal: HikaSpacing.lg,
    vertical: 14,
  );
  static const _iconCircle = 40.0;
  static const _iconSize = 22.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final subtitle = this.subtitle;
    final icon = this.icon;

    return HikaPressable(
      onTap: onTap,
      checked: selected,
      inMutuallyExclusiveGroup: true,
      builder: (context, _) => Container(
        padding: _padding,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(HikaRadii.md),
          border: selected
              ? Border.all(color: c.primary, width: 1.5)
              : Border.all(color: c.borderStrong),
        ),
        child: Row(
          spacing: HikaSpacing.md,
          children: [
            _RadioMark(selected: selected),
            if (icon != null)
              Container(
                width: _iconCircle,
                height: _iconCircle,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.surfaceMuted,
                  shape: BoxShape.circle,
                ),
                child: HikaIcon(icon, size: _iconSize, color: c.textPrimary),
              ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: t.bodySemibold.copyWith(color: c.textPrimary),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: t.caption.copyWith(color: c.textSecondary),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The 22 radio: 2 px ring, plus a 10 dot when selected.
class _RadioMark extends StatelessWidget {
  const _RadioMark({required this.selected});

  final bool selected;

  static const _size = 22.0;
  static const _ring = 2.0;
  static const _dot = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = selected ? c.primary : c.borderInput;

    return Container(
      width: _size,
      height: _size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: _ring),
      ),
      child: selected
          ? Container(
              width: _dot,
              height: _dot,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            )
          : null,
    );
  }
}
