import '../../../menu/domain/entities/menu.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/domain/utils/menu_item_display.dart';
import '../entities/cart.dart';
import '../entities/cart_line.dart';

/// The most extras the cart offers at once.
const maxCrossSell = 4;

/// Whether [item] may be offered as an extra in the cart: flagged, available,
/// and with no size or flavor to pick, since its `+` adds directly. Add-ons
/// do not matter.
bool isCrossSell(MenuItem item) =>
    item.showInCart &&
    !item.isSoldOut &&
    item.sizes.isEmpty &&
    item.flavors == null;

/// The ids of the first [maxCrossSell] extras of [menu] that have no line of
/// their own in [cart], in menu order. An item that is only a part of a meal
/// in the cart is still offered.
List<String> pickCrossSell(Menu menu, Cart cart) {
  final inCart = {
    for (final line in cart.lines.whereType<ItemLine>()) line.itemId,
  };
  return [
    for (final category in menu.categories)
      for (final item in category.items)
        if (isCrossSell(item) && !inCart.contains(item.id)) item.id,
  ].take(maxCrossSell).toList();
}
