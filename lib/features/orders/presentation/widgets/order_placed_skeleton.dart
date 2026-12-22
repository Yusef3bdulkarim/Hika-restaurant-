import 'package:flutter/material.dart';

import '../../../../core/widgets/skeleton.dart';
import 'order_placed_card.dart';

/// The card of the confirmation page while the order is read (Z22): the
/// rows of a delivery as soon as possible as gray bars, a label bar at the
/// start and a value bar at the end. Screen readers hear one «جار التحميل».
class OrderPlacedSkeleton extends StatelessWidget {
  const OrderPlacedSkeleton({super.key});

  /// Time, address, items, total, payment.
  static const rowCount = 5;

  // As the rows of the card: 10 + 24 + 10 high, the bars as high as the
  // text.
  static const _rowHeight = 44.0;
  static const _barHeight = 14.0;

  @override
  Widget build(BuildContext context) => OrderPlacedFrame(
    child: HikaShimmer(
      child: Column(
        children: [
          for (var i = 0; i < rowCount; i++)
            const SizedBox(
              height: _rowHeight,
              child: Row(
                children: [
                  Expanded(flex: 30, child: SkeletonBox(height: _barHeight)),
                  Spacer(flex: 48),
                  Expanded(flex: 22, child: SkeletonBox(height: _barHeight)),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
