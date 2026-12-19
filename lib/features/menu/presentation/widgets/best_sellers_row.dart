import 'package:flutter/material.dart';

import '../../../../core/widgets/card_row.dart';
import '../../domain/entities/menu_item.dart';
import 'best_seller_card.dart';
import 'item_add_button.dart';

/// The best seller cards (design `M4-11`), side by side. The caller draws the
/// title and hides the row when there are no [items].
class BestSellersRow extends StatelessWidget {
  const BestSellersRow({
    required this.items,
    required this.now,
    required this.onOpen,
    super.key,
  });

  final List<MenuItem> items;

  /// Prices and discounts are worked out for this moment.
  final DateTime now;

  /// Opens the page of an item: its card was tapped, or its `+` when there is
  /// something to choose first.
  final ValueChanged<MenuItem> onOpen;

  @override
  Widget build(BuildContext context) {
    return CardRow(
      children: [
        for (final item in items)
          BestSellerCard(
            key: ValueKey(item.id),
            item: item,
            now: now,
            trailing: ItemAddButton(
              item: item,
              now: now,
              onOpen: () => onOpen(item),
            ),
            onTap: () => onOpen(item),
          ),
      ],
    );
  }
}
