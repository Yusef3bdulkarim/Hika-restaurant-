import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/view_status.dart';
import '../../../../core/result/api_result.dart';
import '../../../cart/domain/entities/cart_line.dart';
import '../../../favorites/domain/usecases/set_favorite.dart';
import '../../../favorites/domain/usecases/watch_is_favorite.dart';
import '../../domain/entities/item_selection.dart';
import '../../domain/entities/menu.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/usecases/start_menu_sync.dart';
import '../../domain/usecases/watch_menu.dart';
import '../../domain/utils/item_details_rules.dart';
import '../../domain/utils/menu_item_display.dart';

part 'item_details_event.dart';
part 'item_details_state.dart';

/// The item page state: follows one item in the live menu and holds what the
/// user picked for it, and whether it is a favorite of the signed-in user.
class ItemDetailsBloc extends Bloc<ItemDetailsEvent, ItemDetailsState> {
  ItemDetailsBloc(
    this._watchMenu,
    this._startMenuSync,
    this._watchIsFavorite,
    this._setFavorite,
  ) : super(const ItemDetailsState()) {
    on<ItemDetailsStarted>(_onStarted, transformer: restartable());
    on<ItemDetailsRetried>(_onRetried, transformer: droppable());
    on<ItemSizeChosen>(_onSizeChosen);
    on<ItemAddonToggled>(
      (event, emit) => _change(emit, (_, s) => s.toggleAddon(event.addonId)),
    );
    on<ItemFlavorAdded>(_onFlavorAdded);
    on<ItemFlavorRemoved>(
      (event, emit) => _change(emit, (_, s) => s.removeFlavor(event.flavorId)),
    );
    on<ItemNoteChanged>(
      (event, emit) => _change(emit, (_, s) => s.withNote(event.note)),
    );
    on<ItemQtyChanged>(
      (event, emit) => _change(emit, (_, s) => s.withQty(event.qty)),
    );
    on<ItemAccountChanged>(_onAccountChanged, transformer: restartable());
    // Not droppable: offline a write only ends when the server answers, and
    // the next tap must still be taken (see [_pendingFavorite]).
    on<ItemFavoriteToggled>(_onFavoriteToggled);
  }

  final WatchMenu _watchMenu;
  final StartMenuSync _startMenuSync;
  final WatchIsFavorite _watchIsFavorite;
  final SetFavorite _setFavorite;

  String? _itemId;
  String? _uid;

  // The heart is toggled only after the watch gave a value, so the write
  // follows what is stored, not the false shown before it loads.
  bool _favoriteKnown = false;

  // The value of the last write until the watch shows it. Firestore shows a
  // local write at once, even offline, so the next tap does not wait for the
  // server. A tap before that is dropped: a second create on a doc that
  // already exists is denied by the rules.
  bool? _pendingFavorite;

  Future<void> _onStarted(
    ItemDetailsStarted event,
    Emitter<ItemDetailsState> emit,
  ) {
    _itemId = event.itemId;
    return emit.forEach<ApiResult<Menu>>(
      _watchMenu(),
      onData: (result) => switch (result) {
        ApiSuccess(:final data) => _fromMenu(data, event),
        ApiFailure(:final failure) => _fromFailure(failure),
      },
    );
  }

  // With no account (guest or phone step not done) the item is not a
  // favorite and nothing is watched. A new account ends the old watch.
  Future<void> _onAccountChanged(
    ItemAccountChanged event,
    Emitter<ItemDetailsState> emit,
  ) async {
    _uid = event.uid;
    _favoriteKnown = false;
    _pendingFavorite = null;
    final (uid, itemId) = (event.uid, _itemId);
    if (uid == null || itemId == null) {
      emit(state.copyWith(isFavorite: false));
      return;
    }
    await emit.forEach<ApiResult<bool>>(
      _watchIsFavorite(uid: uid, itemId: itemId),
      onData: (result) {
        _favoriteKnown = true;
        switch (result) {
          case ApiSuccess(:final data):
            if (data == _pendingFavorite) _pendingFavorite = null;
            return state.copyWith(isFavorite: data);
          case ApiFailure():
            _pendingFavorite = null;
            return state.copyWith(
              isFavorite: false,
              notice: ItemFavoriteFailedNotice(seq: _nextSeq),
            );
        }
      },
    );
  }

  // The heart follows the watch: Firestore shows the local write at once.
  Future<void> _onFavoriteToggled(
    ItemFavoriteToggled event,
    Emitter<ItemDetailsState> emit,
  ) async {
    final (uid, itemId) = (_uid, _itemId);
    if (uid == null || itemId == null) return;
    if (!_favoriteKnown || _pendingFavorite != null) return;
    final on = !state.isFavorite;
    _pendingFavorite = on;
    final result = await _setFavorite((uid: uid, itemId: itemId, on: on));
    if (_pendingFavorite == on) _pendingFavorite = null;
    if (result is ApiFailure) {
      emit(state.copyWith(notice: ItemFavoriteFailedNotice(seq: _nextSeq)));
    }
  }

  // Shows the skeleton until the next result, so a retry that fails again
  // is still seen as a new attempt.
  void _onRetried(ItemDetailsRetried event, Emitter<ItemDetailsState> emit) {
    emit(
      ItemDetailsState(
        status: ViewStatus.loading,
        isFavorite: state.isFavorite,
        notice: state.notice,
      ),
    );
    _startMenuSync();
  }

  // Once the item has the chosen size the user has seen the swap, so its
  // notice goes (P1), also when that size was already the pick.
  void _onSizeChosen(ItemSizeChosen event, Emitter<ItemDetailsState> emit) {
    final (item, selection) = (state.item, state.selection);
    if (item == null || selection == null) return;
    final next = selection.withSize(item, event.size);
    emit(
      state.copyWith(selection: next, clearSizeSwap: next.size == event.size),
    );
  }

  // At the flavor count the selection stays and the page is told why.
  void _onFlavorAdded(ItemFlavorAdded event, Emitter<ItemDetailsState> emit) {
    final (item, selection) = (state.item, state.selection);
    if (item == null || selection == null) return;
    final next = selection.addFlavor(item, event.flavorId);
    if (next != selection) {
      emit(state.copyWith(selection: next));
      return;
    }
    emit(state.copyWith(notice: ItemFlavorMaxNotice(seq: _nextSeq)));
  }

  int get _nextSeq => (state.notice?.seq ?? 0) + 1;

  // Selection events before the item is shown are ignored.
  void _change(
    Emitter<ItemDetailsState> emit,
    ItemSelection Function(MenuItem item, ItemSelection selection) change,
  ) {
    final (item, selection) = (state.item, state.selection);
    if (item == null || selection == null) return;
    emit(state.copyWith(selection: change(item, selection)));
  }

  // The first time the item is seen it gets the edited line's choices (E5), or
  // the preselection; after that a menu change keeps the user's choices that
  // are still valid (A2).
  ItemDetailsState _fromMenu(Menu menu, ItemDetailsStarted started) {
    final item = menu.itemById(started.itemId);
    if (item == null) {
      return ItemDetailsState(
        status: ViewStatus.empty,
        isFavorite: state.isFavorite,
        notice: state.notice,
      );
    }
    final (:selection, :swap) = switch ((state.selection, started.line)) {
      (final current?, _) => (
        selection: reconcile(item, current),
        swap: state.sizeSwap,
      ),
      (null, final line?) => selectionFromLine(item, line),
      (null, null) => (selection: initialSelection(item), swap: null),
    };
    return ItemDetailsState(
      status: ViewStatus.success,
      item: item,
      selection: selection,
      sizeSwap: swap,
      similar: item.isSoldOut ? similarItems(menu, item) : const [],
      isFavorite: state.isFavorite,
      notice: state.notice,
    );
  }

  // Offline policy: a failure after the item was shown, or after it was
  // seen removed, keeps that view.
  ItemDetailsState _fromFailure(Failure failure) {
    if (state.status.hasContent || state.status == ViewStatus.empty) {
      return state;
    }
    return ItemDetailsState(
      status: failure is NetworkFailure
          ? ViewStatus.offlineEmpty
          : ViewStatus.error,
      failure: failure,
      isFavorite: state.isFavorite,
      notice: state.notice,
    );
  }
}
