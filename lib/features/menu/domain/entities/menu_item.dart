import 'package:equatable/equatable.dart';

/// One dish on the menu.
///
/// Has exactly one of [price] (fixed) or [sizes] (1-3, unique keys): the
/// data layer checks it. A fixed-price item has empty [sizes].
final class MenuItem extends Equatable {
  const MenuItem({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.isBestSeller,
    required this.isNew,
    required this.soldOut,
    this.description,
    this.imageUrl,
    this.price,
    this.sizes = const [],
    this.addons = const [],
    this.flavors,
    this.discount,
    this.showInCart = false,
  });

  final String id;
  final String categoryId;
  final String name;
  final String? description;
  final String? imageUrl;
  final int? price;
  final List<ItemSize> sizes;
  final List<Addon> addons;
  final FlavorGroup? flavors;
  final ItemDiscount? discount;
  final bool isBestSeller;
  final bool isNew;
  final bool soldOut;

  /// Offered as an extra in the cart.
  final bool showInCart;

  @override
  List<Object?> get props => [
    id,
    categoryId,
    name,
    description,
    imageUrl,
    price,
    sizes,
    addons,
    flavors,
    discount,
    isBestSeller,
    isNew,
    soldOut,
    showInCart,
  ];
}

enum SizeKey { small, medium, large }

final class ItemSize extends Equatable {
  const ItemSize({
    required this.key,
    required this.price,
    required this.soldOut,
  });

  final SizeKey key;
  final int price;
  final bool soldOut;

  @override
  List<Object> get props => [key, price, soldOut];
}

final class Addon extends Equatable {
  const Addon({required this.id, required this.name, required this.price});

  final String id;
  final String name;
  final int price;

  @override
  List<Object> get props => [id, name, price];
}

/// Pick exactly [count] flavors from [options]; one flavor may repeat.
final class FlavorGroup extends Equatable {
  const FlavorGroup({required this.count, required this.options});

  final int count;
  final List<FlavorOption> options;

  @override
  List<Object> get props => [count, options];
}

final class FlavorOption extends Equatable {
  const FlavorOption({required this.id, required this.name});

  final String id;
  final String name;

  @override
  List<Object> get props => [id, name];
}

/// A percent off (1-99), active while `now` is before [endsAt].
final class ItemDiscount extends Equatable {
  const ItemDiscount({required this.percent, required this.endsAt});

  final int percent;
  final DateTime endsAt;

  @override
  List<Object> get props => [percent, endsAt];
}
