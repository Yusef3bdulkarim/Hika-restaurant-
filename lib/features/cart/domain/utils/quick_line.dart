import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/domain/utils/menu_item_display.dart';
import '../entities/cart_line.dart';

/// The plain line the Menu `+` adds for [item] (A5): one piece at the price
/// shown at [now], no add-ons, no flavors, no note.
///
/// [size] is the item's only size when it has exactly one, else null. Meant
/// for an item that does not open the details page (`!item.opensDetails`).
ItemLine quickLine(MenuItem item, DateTime now) => ItemLine(
  itemId: item.id,
  name: item.name,
  qty: 1,
  unitPrice: item.priceAt(now).price,
  size: item.sizes.length == 1 ? item.sizes.single.key : null,
);
