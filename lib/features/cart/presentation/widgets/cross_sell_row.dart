import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/widgets/card_row.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../menu/domain/entities/menu_item.dart';
import 'cross_sell_card.dart';

/// «أضف إلى طلبك» in the cart (design `M5-15-Cart`): the title and the cards
/// of [items] side by side. Nothing at all when there are no [items].
class CrossSellRow extends StatelessWidget {
  const CrossSellRow({
    required this.items,
    required this.now,
    required this.onOpen,
    super.key,
  });

  final List<MenuItem> items;

  /// Prices and discounts are worked out for this moment.
  final DateTime now;

  /// Opens the page of an item: its card was tapped.
  final ValueChanged<MenuItem> onOpen;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(AppLocalizations.of(context).cartCrossSell),
        CardRow(
          children: [
            for (final item in items)
              CrossSellCard(
                key: ValueKey(item.id),
                item: item,
                now: now,
                onTap: () => onOpen(item),
              ),
          ],
        ),
      ],
    );
  }
}
