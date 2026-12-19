part of 'item_details_bloc.dart';

final class ItemDetailsState extends Equatable {
  const ItemDetailsState({
    this.status = ViewStatus.initial,
    this.item,
    this.selection,
    this.sizeSwap,
    this.similar = const [],
    this.failure,
    this.isFavorite = false,
    this.notice,
  });

  final ViewStatus status;

  /// The live item. Set only when [status] has content.
  final MenuItem? item;

  /// What the user picked. Set together with [item].
  final ItemSelection? selection;

  /// The size picked in place of the edited line's, to tell the user about
  /// (P1). Choosing a size clears it.
  final SizeSwap? sizeSwap;

  /// Items to offer instead (I4). Empty unless [item] is sold out.
  final List<MenuItem> similar;

  /// Why the item could not be shown. Set only with no item on screen.
  final Failure? failure;

  /// Whether the item is a favorite of the signed-in user. False with no
  /// account.
  final bool isFavorite;

  /// The last one-time message for the page; a new one has a higher `seq`.
  final ItemDetailsNotice? notice;

  ItemDetailsState copyWith({
    ItemSelection? selection,
    bool clearSizeSwap = false,
    bool? isFavorite,
    ItemDetailsNotice? notice,
  }) => ItemDetailsState(
    status: status,
    item: item,
    selection: selection ?? this.selection,
    sizeSwap: clearSizeSwap ? null : sizeSwap,
    similar: similar,
    failure: failure,
    isFavorite: isFavorite ?? this.isFavorite,
    notice: notice ?? this.notice,
  );

  @override
  List<Object?> get props => [
    status,
    item,
    selection,
    sizeSwap,
    similar,
    failure,
    isFavorite,
    notice,
  ];
}

/// A one-time message for the page (snackbar). [seq] grows with each new
/// notice, so the same message twice is still seen as new.
sealed class ItemDetailsNotice extends Equatable {
  const ItemDetailsNotice({required this.seq});

  final int seq;

  @override
  List<Object?> get props => [seq];
}

/// A flavor `+` was tapped with every flavor already picked.
final class ItemFlavorMaxNotice extends ItemDetailsNotice {
  const ItemFlavorMaxNotice({required super.seq});
}

/// The favorite could not be read or changed.
final class ItemFavoriteFailedNotice extends ItemDetailsNotice {
  const ItemFavoriteFailedNotice({required super.seq});
}
