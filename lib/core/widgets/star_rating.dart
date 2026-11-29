import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';
import 'hika_pressable.dart';

/// Order rating (design `M1-Selections`, `HO-C-Controls`): 5 stars.
///
/// Stars 1..[value] are filled in `star`, the rest are a `borderStrong`
/// outline. Star 1 sits on the start (fills from the right in RTL).
/// Each star is a radio «n من 5، …»; only star [value] reads as checked.
/// The caller owns [value] (0 = not rated yet). Tapping star n always reports
/// n, so a rating can change but not be cleared. A null [onChanged] makes it
/// read-only.
class StarRating extends StatelessWidget {
  const StarRating({required this.value, required this.onChanged, super.key})
    : assert(value >= 0 && value <= maxStars, 'value is 0 to 5');

  final int value;
  final ValueChanged<int>? onChanged;

  static const maxStars = 5;
  static const _starSize = 40.0;
  static const _gap = HikaSpacing.xs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final onChanged = this.onChanged;
    final labels = [
      l10n.ratingStar1,
      l10n.ratingStar2,
      l10n.ratingStar3,
      l10n.ratingStar4,
      l10n.ratingStar5,
    ];

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: _gap,
      children: [
        for (var n = 1; n <= maxStars; n++)
          HikaPressable(
            onTap: onChanged == null ? null : () => onChanged(n),
            semanticLabel: labels[n - 1],
            checked: n == value,
            inMutuallyExclusiveGroup: true,
            builder: (context, _) => SizedBox.square(
              dimension: HikaSpacing.minTouchTarget,
              child: Center(
                child: HikaIcon(
                  HikaIcons.star,
                  filled: n <= value,
                  size: _starSize,
                  color: n <= value ? c.star : c.borderStrong,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
