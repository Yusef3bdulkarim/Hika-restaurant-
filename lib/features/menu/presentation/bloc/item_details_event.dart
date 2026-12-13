part of 'item_details_bloc.dart';

sealed class ItemDetailsEvent extends Equatable {
  const ItemDetailsEvent();

  @override
  List<Object?> get props => [];
}

/// Starts following item [itemId] in the live menu.
final class ItemDetailsStarted extends ItemDetailsEvent {
  const ItemDetailsStarted(this.itemId);

  final String itemId;

  @override
  List<Object?> get props => [itemId];
}

/// Starts the menu listener again after it ended with an error.
final class ItemDetailsRetried extends ItemDetailsEvent {
  const ItemDetailsRetried();
}

final class ItemSizeChosen extends ItemDetailsEvent {
  const ItemSizeChosen(this.size);

  final SizeKey size;

  @override
  List<Object?> get props => [size];
}

/// Turns add-on [addonId] on when it is off, off when it is on.
final class ItemAddonToggled extends ItemDetailsEvent {
  const ItemAddonToggled(this.addonId);

  final String addonId;

  @override
  List<Object?> get props => [addonId];
}

/// Adds one of flavor [flavorId].
final class ItemFlavorAdded extends ItemDetailsEvent {
  const ItemFlavorAdded(this.flavorId);

  final String flavorId;

  @override
  List<Object?> get props => [flavorId];
}

/// Removes one of flavor [flavorId].
final class ItemFlavorRemoved extends ItemDetailsEvent {
  const ItemFlavorRemoved(this.flavorId);

  final String flavorId;

  @override
  List<Object?> get props => [flavorId];
}

final class ItemNoteChanged extends ItemDetailsEvent {
  const ItemNoteChanged(this.note);

  final String note;

  @override
  List<Object?> get props => [note];
}

final class ItemQtyChanged extends ItemDetailsEvent {
  const ItemQtyChanged(this.qty);

  final int qty;

  @override
  List<Object?> get props => [qty];
}
