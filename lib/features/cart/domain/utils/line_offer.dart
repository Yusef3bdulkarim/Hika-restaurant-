import '../../../menu/domain/entities/item_selection.dart';
import '../../../menu/domain/entities/menu.dart';
import '../../../menu/domain/utils/item_pricing.dart';
import '../entities/cart_line.dart';

/// The unit price of [line] before the offer its item has at [now], null when
/// there is nothing to show.
///
/// Null too when the line is not at the live price of [menu], or the menu
/// cannot sell it: the difference must be what the server counts as saved.
/// The server counts nothing for a meal.
int? priceBeforeOffer(CartLine line, Menu? menu, DateTime now) {
  if (line is! ItemLine) return null;
  final item = menu?.itemById(line.itemId);
  if (item == null) return null;

  final selection = ItemSelection(
    size: line.size,
    addonIds: line.addonIds.toSet(),
    flavorCounts: line.flavorCounts,
  );
  if (!canAdd(item, selection)) return null;
  if (unitPrice(item, selection, now) != line.unitPrice) return null;

  final full = fullUnitPrice(item, selection);
  return full == line.unitPrice ? null : full;
}
