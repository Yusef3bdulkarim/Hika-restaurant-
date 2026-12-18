import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

/// The most pieces one cart line can hold.
const maxLineQty = 20;

/// One line in the cart: a configured item or meal, with how many and the
/// unit price it had when added.
///
/// Two lines with the same [key] are the same product with the same choices,
/// so the cart merges them. A merge is the new line `.withQty(sum)` put in
/// the old line's position. Price and quantity are not part of the key.
sealed class CartLine extends Equatable {
  CartLine._({
    required this.name,
    required String? note,
    required this.qty,
    required this.unitPrice,
  }) : note = _normalizeNote(note) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be empty');
    }
    if (qty < 1 || qty > maxLineQty) {
      throw ArgumentError.value(qty, 'qty', 'must be 1-$maxLineQty');
    }
    if (unitPrice < 0) {
      throw ArgumentError.value(unitPrice, 'unitPrice', 'must not be negative');
    }
  }

  final String name;

  /// Trimmed, null when empty.
  final String? note;
  final int qty;

  /// Price of one piece with every choice and an active discount included.
  final int unitPrice;

  /// Identity of the product and its choices, the same for equal choices.
  String get key;

  /// A copy with [qty]. Throws [ArgumentError] when it is outside 1-20.
  CartLine withQty(int qty);

  /// A copy with [unitPrice]. Throws [ArgumentError] when it is negative.
  CartLine withUnitPrice(int unitPrice);

  static String? _normalizeNote(String? note) {
    final trimmed = note?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}

/// A single menu item with its size, add-ons and flavors.
final class ItemLine extends CartLine {
  ItemLine({
    required this.itemId,
    required super.name,
    required super.qty,
    required super.unitPrice,
    this.size,
    List<String> addonIds = const [],
    Map<String, int> flavorCounts = const {},
    super.note,
  }) : addonIds = _sortedAddons(addonIds),
       flavorCounts = _checkedFlavors(flavorCounts),
       super._();

  final String itemId;
  final SizeKey? size;

  /// Sorted, no repeats.
  final List<String> addonIds;

  /// Flavor id → how many of that flavor, each at least 1.
  final Map<String, int> flavorCounts;

  @override
  String get key {
    final flavors = flavorCounts.keys.toList()..sort();
    return jsonEncode([
      'item',
      itemId,
      size?.name,
      addonIds,
      [
        for (final id in flavors) [id, flavorCounts[id]],
      ],
      note,
    ]);
  }

  @override
  ItemLine withQty(int qty) => ItemLine(
    itemId: itemId,
    name: name,
    qty: qty,
    unitPrice: unitPrice,
    size: size,
    addonIds: addonIds,
    flavorCounts: flavorCounts,
    note: note,
  );

  @override
  ItemLine withUnitPrice(int unitPrice) => ItemLine(
    itemId: itemId,
    name: name,
    qty: qty,
    unitPrice: unitPrice,
    size: size,
    addonIds: addonIds,
    flavorCounts: flavorCounts,
    note: note,
  );

  @override
  List<Object?> get props => [
    itemId,
    name,
    size,
    addonIds,
    flavorCounts,
    note,
    qty,
    unitPrice,
  ];

  static List<String> _sortedAddons(List<String> ids) {
    if (ids.toSet().length != ids.length) {
      throw ArgumentError.value(ids, 'addonIds', 'must not repeat an id');
    }
    return List.unmodifiable([...ids]..sort());
  }

  static Map<String, int> _checkedFlavors(Map<String, int> counts) {
    for (final MapEntry(:key, :value) in counts.entries) {
      if (value < 1) {
        throw ArgumentError.value(
          value,
          'flavorCounts[$key]',
          'must be 1 or more',
        );
      }
    }
    return Map.unmodifiable(counts);
  }
}

/// A meal with one pick per slot, in slot order.
final class MealLine extends CartLine {
  MealLine({
    required this.mealId,
    required super.name,
    required List<MealPick> picks,
    required super.qty,
    required super.unitPrice,
    super.note,
  }) : picks = List.unmodifiable(picks),
       super._();

  final String mealId;

  /// One per slot, fixed slots included, in slot order.
  final List<MealPick> picks;

  @override
  String get key => jsonEncode([
    'meal',
    mealId,
    [
      for (final pick in picks) [pick.itemId, pick.size?.name],
    ],
    note,
  ]);

  @override
  MealLine withQty(int qty) => MealLine(
    mealId: mealId,
    name: name,
    picks: picks,
    qty: qty,
    unitPrice: unitPrice,
    note: note,
  );

  @override
  MealLine withUnitPrice(int unitPrice) => MealLine(
    mealId: mealId,
    name: name,
    picks: picks,
    qty: qty,
    unitPrice: unitPrice,
    note: note,
  );

  @override
  List<Object?> get props => [mealId, name, picks, note, qty, unitPrice];
}

/// The item chosen for one meal slot.
final class MealPick extends Equatable {
  const MealPick({required this.itemId, this.size});

  final String itemId;
  final SizeKey? size;

  @override
  List<Object?> get props => [itemId, size];
}
