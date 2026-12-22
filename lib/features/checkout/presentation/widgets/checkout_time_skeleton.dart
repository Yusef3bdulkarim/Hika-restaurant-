import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/skeleton.dart';

/// The time part while the times load (Q3): the card of the two radio rows
/// with gray bars in place of their marks and texts.
///
/// Screen readers hear one «جار تحميل الأوقات»; the bars are hidden from them.
class CheckoutTimeSkeleton extends StatelessWidget {
  const CheckoutTimeSkeleton({super.key});

  /// The card of the rows (design `M5-16-Checkout`): 4 over and under them,
  /// 16 at their sides.
  static const _cardPadding = EdgeInsets.symmetric(
    horizontal: HikaSpacing.lg,
    vertical: HikaSpacing.xs,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      label: AppLocalizations.of(context).checkoutTimesLoading,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(HikaRadii.lg),
            border: Border.all(color: c.border),
          ),
          child: Padding(
            padding: _cardPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const HikaShimmer(
                  child: _SkeletonRow(widthFactors: [0.35, 0.3]),
                ),
                // Out of the shimmer, which gives everything inside it one color.
                SizedBox(height: 1, child: ColoredBox(color: c.border)),
                const HikaShimmer(
                  child: _SkeletonRow(widthFactors: [0.25]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One row: the circle of the radio and a bar for each line of text.
class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow({required this.widthFactors});

  /// The width of each bar, as a part of the row.
  final List<double> widthFactors;

  // Design values: the row and its radio.
  static const _rowHeight = 56.0;
  static const _markSize = 22.0;
  static const _barHeight = 13.0;
  static const _barGap = 7.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _rowHeight,
    child: Row(
      spacing: HikaSpacing.md,
      children: [
        const SkeletonBox.circle(size: _markSize),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: _barGap,
            children: [
              for (final factor in widthFactors)
                FractionallySizedBox(
                  widthFactor: factor,
                  child: const SkeletonBox(height: _barHeight),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
