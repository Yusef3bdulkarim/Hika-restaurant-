import 'package:equatable/equatable.dart';

import 'menu_item.dart';

/// A fixed-price meal (combo) built from menu items.
///
/// [price] is the price with every slot's default option. [oldPrice], when
/// set, is higher than [price] and shows the saving.
final class Meal extends Equatable {
  const Meal({
    required this.id,
    required this.name,
    required this.price,
    required this.soldOut,
    required this.slots,
    this.imageUrl,
    this.oldPrice,
  });

  final String id;
  final String name;
  final String? imageUrl;
  final int price;
  final int? oldPrice;
  final bool soldOut;
  final List<MealSlot> slots;

  @override
  List<Object?> get props => [
    id,
    name,
    imageUrl,
    price,
    oldPrice,
    soldOut,
    slots,
  ];
}

/// One part of a meal. A [fixed] slot has exactly one option.
/// [defaultOption] is one of [options] with `priceDiff == 0`.
final class MealSlot extends Equatable {
  const MealSlot({
    required this.name,
    required this.fixed,
    required this.options,
    required this.defaultOption,
  });

  final String name;
  final bool fixed;
  final List<MealOption> options;
  final MealOption defaultOption;

  @override
  List<Object> get props => [name, fixed, options, defaultOption];
}

/// An item choice inside a slot. [size] is set when [item] has sizes.
/// [priceDiff] (≥ 0) is added to the meal price.
final class MealOption extends Equatable {
  const MealOption({required this.item, required this.priceDiff, this.size});

  final MenuItem item;
  final ItemSize? size;
  final int priceDiff;

  @override
  List<Object?> get props => [item, size, priceDiff];
}
