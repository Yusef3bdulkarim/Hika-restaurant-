import 'package:flutter/material.dart';

import '../theme/hika_colors.dart';
import '../theme/hika_radii.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import '../utils/formatters.dart';

/// Badge colors (design `M1-Feedback`). On a card, show one badge only, by
/// priority: positive (saving) → brand (best seller) → info (new).
/// Blue means waiting everywhere else: [info] for «جديد» is the one exception.
/// [neutral] is a quiet label: a required choice still open, sold out on a
/// details page.
/// [inverse] is a state («نفد اليوم»), not a promotion. [error] marks a
/// required choice still missing («مطلوب», design `M4-12`).
enum HikaBadgeTone {
  positive,
  brand,
  info,
  neutral,
  inverse,
  error;

  ({Color background, Color foreground}) _colors(HikaColors c) =>
      switch (this) {
        positive => (background: c.positiveTint, foreground: c.positiveDeep),
        brand => (background: c.primaryTint, foreground: c.primaryDeep),
        info => (background: c.infoBg, foreground: c.infoFg),
        neutral => (background: c.surfaceMuted, foreground: c.textPrimary),
        inverse => (background: c.textPrimary, foreground: c.onPrimary),
        error => (background: c.errorBg, foreground: c.errorFg),
      };
}

/// A short label on a card: min 24 high, radius `sm`, `micro` text.
class HikaBadge extends StatelessWidget {
  const HikaBadge({required this.label, required this.tone, super.key});

  final String label;
  final HikaBadgeTone tone;

  static const minHeight = 24.0;

  @override
  Widget build(BuildContext context) {
    final colors = tone._colors(context.colors);
    return _Pill(
      // minHeight, not height: the text grows with the font scale.
      constraints: const BoxConstraints(minHeight: minHeight),
      padding: HikaSpacing.sm,
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(HikaRadii.sm),
      ),
      child: Text(
        label,
        style: context.textStyles.micro.copyWith(color: colors.foreground),
      ),
    );
  }
}

/// A number in a `primary` pill, e.g. the count in a page tab
/// (design `HO-C-Controls`). At least 20 × 20, so one digit is a circle.
/// Above [maxCount] it shows «99+», left to right.
/// [ringColor] draws a 2 ring inside the pill, so it stands out on an icon
/// (bottom nav cart, `M1-Navigation`).
class HikaCountBadge extends StatelessWidget {
  const HikaCountBadge({required this.count, this.ringColor, super.key});

  final int count;
  final Color? ringColor;

  static const minSize = 20.0;
  static const maxCount = 99;
  static const _ringWidth = 2.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ringColor = this.ringColor;
    return _Pill(
      constraints: const BoxConstraints(minWidth: minSize, minHeight: minSize),
      padding: HikaSpacing.inline,
      decoration: ShapeDecoration(
        color: c.primary,
        shape: ringColor == null
            ? const StadiumBorder()
            : StadiumBorder(
                side: BorderSide(color: ringColor, width: _ringWidth),
              ),
      ),
      child: Text(
        count > maxCount ? '$maxCount+' : formatNumber(count),
        textDirection: TextDirection.ltr,
        style: context.textStyles.micro.copyWith(color: c.onPrimary),
      ),
    );
  }
}

/// Hugs its text (a `Container` with `alignment` would fill the width it gets)
/// and centers it inside the minimum size.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.constraints,
    required this.padding,
    required this.decoration,
    required this.child,
  });

  final BoxConstraints constraints;
  final double padding;
  final Decoration decoration;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: constraints,
      child: DecoratedBox(
        decoration: decoration,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: padding),
          child: Align(widthFactor: 1, heightFactor: 1, child: child),
        ),
      ),
    );
  }
}
