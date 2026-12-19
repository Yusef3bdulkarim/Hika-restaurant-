import '../../../cart/domain/entities/cart_line.dart';
import '../entities/item_selection.dart';
import '../entities/menu_item.dart';
import 'menu_item_display.dart';

/// Price of one piece: the fixed or chosen size price after an active
/// discount, plus every chosen add-on at full price (I1).
///
/// Throws [StateError] when the item is sized and the selection has no size
/// of the item, or when an add-on id is not on the item.
int unitPrice(MenuItem item, ItemSelection selection, DateTime now) {
  final active = item.discountAt(now);
  final base = _basePrice(item, selection);
  return (active == null ? base : discountedPrice(base, active.percent)) +
      _addonsPrice(item, selection);
}

/// [unitPrice] as if the item had no discount.
int fullUnitPrice(MenuItem item, ItemSelection selection) =>
    _basePrice(item, selection) + _addonsPrice(item, selection);

/// [unitPrice] times the selection's qty.
int totalPrice(MenuItem item, ItemSelection selection, DateTime now) =>
    unitPrice(item, selection, now) * selection.qty;

/// How many flavors are still to pick, 0 when the item has no flavors.
int missingFlavors(MenuItem item, ItemSelection selection) {
  final count = item.flavors?.count ?? 0;
  final missing = count - selection.flavorTotal;
  return missing > 0 ? missing : 0;
}

/// Whether the selection can go to the cart: the item is not sold out, a
/// sized item has an available size chosen, every add-on and flavor is on
/// the item, and the flavors add up to the item's count exactly.
bool canAdd(MenuItem item, ItemSelection selection) {
  if (item.isSoldOut) return false;
  final sizeOk = item.sizes.isEmpty
      ? selection.size == null
      : item.sizes.any((s) => s.key == selection.size && !s.soldOut);
  final addonIds = {for (final a in item.addons) a.id};
  final flavorIds = {...?item.flavors?.options.map((f) => f.id)};
  return sizeOk &&
      selection.addonIds.every(addonIds.contains) &&
      selection.flavorCounts.keys.every(flavorIds.contains) &&
      selection.flavorTotal == (item.flavors?.count ?? 0);
}

/// The cart line for [selection], priced at [now].
///
/// Throws [StateError] when [canAdd] is false.
ItemLine toLine(MenuItem item, ItemSelection selection, DateTime now) {
  if (!canAdd(item, selection)) {
    throw StateError('selection cannot be added for item ${item.id}');
  }
  return ItemLine(
    itemId: item.id,
    name: item.name,
    qty: selection.qty,
    unitPrice: unitPrice(item, selection, now),
    size: selection.size,
    addonIds: selection.addonIds.toList(),
    flavorCounts: selection.flavorCounts,
    note: selection.note,
  );
}

int _basePrice(MenuItem item, ItemSelection selection) {
  if (item.sizes.isEmpty) return item.price!;
  for (final s in item.sizes) {
    if (s.key == selection.size) return s.price;
  }
  throw StateError('size ${selection.size} is not on item ${item.id}');
}

int _addonsPrice(MenuItem item, ItemSelection selection) =>
    selection.addonIds.fold(0, (sum, id) => sum + _addon(item, id).price);

Addon _addon(MenuItem item, String id) {
  for (final a in item.addons) {
    if (a.id == id) return a;
  }
  throw StateError('add-on $id is not on item ${item.id}');
}
