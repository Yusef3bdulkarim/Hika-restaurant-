import '../../../cart/domain/entities/cart_line.dart';
import '../entities/item_selection.dart';
import '../entities/menu.dart';
import '../entities/menu_item.dart';
import 'menu_item_display.dart';

/// The most similar items the sold-out view shows (I4).
const maxSimilarItems = 3;

/// Keeps [selection] valid for [item] after a live menu change (A2).
///
/// A size that is gone or sold out is picked again as in [initialSelection].
/// Add-ons and flavors no longer on the item are dropped, and flavor counts
/// above the item's count are cut, keeping the item's flavor order. The note
/// and qty stay. Nothing to change gives the same [selection] back.
ItemSelection reconcile(MenuItem item, ItemSelection selection) {
  final next = ItemSelection(
    size: _size(item, selection.size),
    addonIds: {
      for (final a in item.addons)
        if (selection.addonIds.contains(a.id)) a.id,
    },
    flavorCounts: _flavorCounts(item.flavors, selection.flavorCounts),
    note: selection.note,
    qty: selection.qty,
  );
  return next == selection ? selection : next;
}

/// The selection the item page opens with to edit [line], kept valid for
/// [item] by [reconcile] (E5, E7).
///
/// The swap is set when another size was picked for the line's (P1). It is
/// null when no size can be picked.
({ItemSelection selection, SizeSwap? swap}) selectionFromLine(
  MenuItem item,
  ItemLine line,
) {
  final selection = reconcile(
    item,
    ItemSelection(
      size: line.size,
      addonIds: line.addonIds.toSet(),
      flavorCounts: line.flavorCounts,
      note: line.note ?? '',
      qty: line.qty,
    ),
  );
  final swap = switch ((line.size, selection.size)) {
    (final out?, final picked?) when out != picked => (
      out: out,
      picked: picked,
    ),
    _ => null,
  };
  return (selection: selection, swap: swap);
}

/// Up to [maxSimilarItems] available items of [item]'s category, in category
/// order, without [item] itself (I4). Empty when there are none.
List<MenuItem> similarItems(Menu menu, MenuItem item) {
  for (final category in menu.categories) {
    if (category.id != item.categoryId) continue;
    return category.items
        .where((i) => i.id != item.id && !i.isSoldOut)
        .take(maxSimilarItems)
        .toList();
  }
  return const [];
}

SizeKey? _size(MenuItem item, SizeKey? chosen) {
  final available = item.sizes.any((s) => s.key == chosen && !s.soldOut);
  return available ? chosen : initialSelection(item).size;
}

Map<String, int> _flavorCounts(FlavorGroup? flavors, Map<String, int> counts) {
  if (flavors == null) return const {};
  final kept = <String, int>{};
  var left = flavors.count;
  for (final option in flavors.options) {
    final count = counts[option.id];
    if (count == null || left == 0) continue;
    final take = count < left ? count : left;
    kept[option.id] = take;
    left -= take;
  }
  return kept;
}
