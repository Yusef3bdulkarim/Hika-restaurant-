import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/widgets/skeleton.dart';
import 'cart_bill_card.dart';

/// The bill while the server prices the cart (design `M5-15-Cart` loading):
/// four rows, the total and the points line.
class CartBillSkeleton extends StatelessWidget {
  const CartBillSkeleton({super.key});

  static const rowCount = 4;

  /// From the design.
  static const _lineHeight = 14.0;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: AppLocalizations.of(context).cartLoadingLabel,
    child: ExcludeSemantics(
      child: CartBillFrame(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HikaShimmer(
              child: Column(
                children: [
                  for (var i = 0; i < rowCount; i++)
                    const SizedBox(
                      height: CartBillFrame.rowHeight,
                      child: _Bars(
                        startPercent: 30,
                        startHeight: _lineHeight,
                        endPercent: 18,
                        endHeight: _lineHeight,
                      ),
                    ),
                ],
              ),
            ),
            // Out of the shimmer, which gives everything inside it one color.
            const CartBillDivider(),
            const HikaShimmer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: HikaSpacing.lg,
                children: [
                  _Bars(
                    startPercent: 28,
                    startHeight: 18,
                    endPercent: 24,
                    endHeight: 22,
                  ),
                  FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: 0.80,
                    child: SkeletonBox(height: _lineHeight),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A label bar and a value bar, each a percent of the row's width.
class _Bars extends StatelessWidget {
  const _Bars({
    required this.startPercent,
    required this.startHeight,
    required this.endPercent,
    required this.endHeight,
  });

  final int startPercent;
  final double startHeight;
  final int endPercent;
  final double endHeight;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        flex: startPercent,
        child: SkeletonBox(height: startHeight),
      ),
      Spacer(flex: 100 - startPercent - endPercent),
      Expanded(
        flex: endPercent,
        child: SkeletonBox(height: endHeight),
      ),
    ],
  );
}
