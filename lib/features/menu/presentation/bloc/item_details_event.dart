part of 'item_details_bloc.dart';

sealed class ItemDetailsEvent extends Equatable {
  const ItemDetailsEvent();

  @override
  List<Object?> get props => [];
}

/// Starts following item [itemId] in the live menu, filled from [line] when
/// a cart line is being edited.
final class ItemDetailsStarted extends ItemDetailsEvent {
  const ItemDetailsStarted(this.itemId, {this.line});

  final String itemId;
  final ItemLine? line;

  @override
  List<Object?> get props => [itemId, line];
}

/// Shows the skeleton and starts the menu listener again after a failure.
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

/// The account that owns the favorites changed: [uid] of the signed-in user,
/// null for a guest or a user who has not finished the phone step. Added
/// after [ItemDetailsStarted].
final class ItemAccountChanged extends ItemDetailsEvent {
  const ItemAccountChanged(this.uid);

  final String? uid;

  @override
  List<Object?> get props => [uid];
}

/// Adds the item to the favorites when it is not one, removes it when it is.
/// Does nothing with no account.
final class ItemFavoriteToggled extends ItemDetailsEvent {
  const ItemFavoriteToggled();
}
