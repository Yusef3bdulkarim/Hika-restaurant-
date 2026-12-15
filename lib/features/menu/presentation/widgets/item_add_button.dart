import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_icon_button.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/utils/menu_item_display.dart';
import 'quick_add_button.dart';

/// The `+` on an item in a list (Menu, Search). An item with sizes or
/// flavors to pick opens its page through [onOpen] (P2); a simple item gets
/// the [QuickAddButton] (A5).
class ItemAddButton extends StatelessWidget {
  const ItemAddButton({
    required this.item,
    required this.now,
    required this.onOpen,
    super.key,
  });

  final MenuItem item;

  /// Decides the price of the quick add line.
  final DateTime now;

  /// Opens the item page.
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    if (!item.opensDetails) return QuickAddButton(item: item, now: now);
    final l10n = AppLocalizations.of(context);
    return HikaIconButton.tint(
      icon: HikaIcons.plus,
      semanticLabel: item.sizes.length > 1
          ? l10n.menuChooseSize(item.name)
          : l10n.menuChooseFlavors(item.name),
      onPressed: onOpen,
    );
  }
}
