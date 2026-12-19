import '../../../menu/domain/entities/item_selection.dart';
import '../../../menu/domain/entities/menu.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/domain/utils/item_pricing.dart';
import '../entities/cart_line.dart';
import 'line_details.dart';

/// What the details sheet says about one piece of a cart line (J2).
typedef LineBreakdown = ({
  int? unitPrice,
  ({SizeKey key, int? price})? size,
  List<({String name, int count})> flavors,
  List<({String name, int? price})> addons,
  List<({String name, SizeKey? size})> parts,
  String? note,
});

/// The [LineBreakdown] of [line] in [menu], which is null until it is loaded.
///
/// The rows are the choices of [lineDetails]. `unitPrice` is the live price at
/// [now], and the size row holds the size after the offer, so size and add-ons
/// add up to it. An item with one price has no size row, so its own price is
/// in `unitPrice` only.
///
/// `unitPrice` and the price of every row are null when the item, or any of
/// its choices, is not on the menu (J3): the rest would not add up. Always
/// null for a meal, its parts have no price.
LineBreakdown lineBreakdown(CartLine line, Menu? menu, DateTime now) {
  final details = lineDetails(line, menu);
  final item = line is ItemLine ? menu?.itemById(line.itemId) : null;
  final addonIds = line is ItemLine ? line.addonIds : const <String>[];
  final isPriced =
      line is ItemLine && item != null && _hasEveryChoice(item, line);

  int? livePrice(Set<String> addonIds) => isPriced
      ? unitPrice(item, ItemSelection(size: line.size, addonIds: addonIds), now)
      : null;

  return (
    unitPrice: livePrice(addonIds.toSet()),
    size: switch (details.size) {
      final key? => (key: key, price: livePrice(const {})),
      null => null,
    },
    flavors: details.flavors,
    addons: [
      for (final addon in item?.addons ?? const <Addon>[])
        if (addonIds.contains(addon.id))
          (name: addon.name, price: isPriced ? addon.price : null),
    ],
    parts: details.picks,
    note: line.note,
  );
}

/// Whether [line] has no choice at all, though its item can take add-ons (P1).
///
/// Empty rows alone do not say so: they also come from a menu that is not
/// loaded, or that lost a choice of the line.
bool hasNoExtras(CartLine line, Menu? menu) {
  if (line is! ItemLine) return false;
  final item = menu?.itemById(line.itemId);
  return item != null &&
      item.addons.isNotEmpty &&
      lineDetails(line, menu).size == null &&
      line.addonIds.isEmpty &&
      line.flavorCounts.isEmpty;
}

/// A sold-out choice counts: the menu still has its price.
bool _hasEveryChoice(MenuItem item, ItemLine line) {
  final hasSize = item.sizes.isEmpty
      ? line.size == null
      : item.sizes.any((size) => size.key == line.size);
  final addonIds = {for (final addon in item.addons) addon.id};
  final flavorIds = {...?item.flavors?.options.map((flavor) => flavor.id)};
  return hasSize &&
      line.addonIds.every(addonIds.contains) &&
      line.flavorCounts.keys.every(flavorIds.contains);
}
