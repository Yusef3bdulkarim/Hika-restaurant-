import 'package:equatable/equatable.dart';

import '../../../cart/domain/entities/cart_line.dart';
import 'menu_item.dart';

/// The longest kitchen note, in characters (Unicode code points).
const maxNoteLength = 140;

/// What the user picked on the item page. Every change gives a new value.
final class ItemSelection extends Equatable {
  /// [note] is cut to [maxNoteLength] and [qty] is kept within 1 to
  /// [maxLineQty]. The add-ons and flavors cannot be changed from outside.
  factory ItemSelection({
    SizeKey? size,
    Set<String> addonIds = const {},
    Map<String, int> flavorCounts = const {},
    String note = '',
    int qty = 1,
  }) => ItemSelection._(
    size: size,
    addonIds: Set.unmodifiable(addonIds),
    flavorCounts: Map.unmodifiable(flavorCounts),
    note: _cut(note),
    qty: qty.clamp(1, maxLineQty),
  );

  const ItemSelection._({
    required this.size,
    required this.addonIds,
    required this.flavorCounts,
    required this.note,
    required this.qty,
  });

  /// Null for a fixed-price item, or when no size can be picked.
  final SizeKey? size;
  final Set<String> addonIds;

  /// Flavor id → how many of that flavor, each at least 1.
  final Map<String, int> flavorCounts;
  final String note;
  final int qty;

  /// How many flavors are picked in total.
  int get flavorTotal => flavorCounts.values.fold(0, (sum, n) => sum + n);

  /// Picks [key] when [item] has it and it is not sold out, else the same
  /// selection.
  ItemSelection withSize(MenuItem item, SizeKey key) {
    final available = item.sizes.any((s) => s.key == key && !s.soldOut);
    return available ? _copy(size: key) : this;
  }

  /// Adds the add-on when it is off, removes it when it is on.
  ItemSelection toggleAddon(String id) => _copy(
    addonIds: addonIds.contains(id)
        ? ({...addonIds}..remove(id))
        : {...addonIds, id},
  );

  /// Adds one of flavor [id]. At the item's flavor count nothing changes.
  ItemSelection addFlavor(MenuItem item, String id) {
    final max = item.flavors?.count ?? 0;
    if (flavorTotal >= max) return this;
    return _copy(
      flavorCounts: {...flavorCounts, id: (flavorCounts[id] ?? 0) + 1},
    );
  }

  /// Removes one of flavor [id]; at 0 the flavor is dropped. A flavor that is
  /// not picked gives the same selection.
  ItemSelection removeFlavor(String id) {
    final count = flavorCounts[id];
    if (count == null) return this;
    final next = {...flavorCounts};
    if (count == 1) {
      next.remove(id);
    } else {
      next[id] = count - 1;
    }
    return _copy(flavorCounts: next);
  }

  /// A copy with [note], cut to [maxNoteLength].
  ItemSelection withNote(String note) => _copy(note: note);

  /// A copy with [qty], kept within 1 to [maxLineQty].
  ItemSelection withQty(int qty) => _copy(qty: qty);

  ItemSelection _copy({
    SizeKey? size,
    Set<String>? addonIds,
    Map<String, int>? flavorCounts,
    String? note,
    int? qty,
  }) => ItemSelection(
    size: size ?? this.size,
    addonIds: addonIds ?? this.addonIds,
    flavorCounts: flavorCounts ?? this.flavorCounts,
    note: note ?? this.note,
    qty: qty ?? this.qty,
  );

  /// Cuts by code points, so an emoji is never split in half.
  static String _cut(String note) {
    final runes = note.runes;
    return runes.length <= maxNoteLength
        ? note
        : String.fromCharCodes(runes.take(maxNoteLength));
  }

  @override
  List<Object?> get props => [size, addonIds, flavorCounts, note, qty];
}

/// A size that could not be kept, and the one [picked] in its place.
typedef SizeSwap = ({SizeKey out, SizeKey picked});

/// The selection the item page opens with: medium when the item has it and
/// it is not sold out, else the first available size from small to large.
/// A fixed-price item, or one with every size sold out, has no size. Qty 1,
/// nothing else picked.
ItemSelection initialSelection(MenuItem item) {
  final available = {
    for (final s in item.sizes)
      if (!s.soldOut) s.key,
  };
  final size = available.contains(SizeKey.medium)
      ? SizeKey.medium
      : SizeKey.values.where(available.contains).firstOrNull;
  return ItemSelection(size: size);
}
