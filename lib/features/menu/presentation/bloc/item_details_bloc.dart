import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/view_status.dart';
import '../../../../core/result/api_result.dart';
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
/// user picked for it.
class ItemDetailsBloc extends Bloc<ItemDetailsEvent, ItemDetailsState> {
  ItemDetailsBloc(this._watchMenu, this._startMenuSync)
    : super(const ItemDetailsState()) {
    on<ItemDetailsStarted>(_onStarted, transformer: restartable());
    on<ItemDetailsRetried>(_onRetried, transformer: droppable());
    on<ItemSizeChosen>(
      (event, emit) => _change(emit, (item, s) => s.withSize(item, event.size)),
    );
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
  }

  final WatchMenu _watchMenu;
  final StartMenuSync _startMenuSync;

  Future<void> _onStarted(
    ItemDetailsStarted event,
    Emitter<ItemDetailsState> emit,
  ) => emit.forEach<ApiResult<Menu>>(
    _watchMenu(),
    onData: (result) => switch (result) {
      ApiSuccess(:final data) => _fromMenu(data, event.itemId),
      ApiFailure(:final failure) => _fromFailure(failure),
    },
  );

  // Shows the skeleton until the next result, so a retry that fails again
  // is still seen as a new attempt.
  void _onRetried(ItemDetailsRetried event, Emitter<ItemDetailsState> emit) {
    emit(ItemDetailsState(status: ViewStatus.loading, notice: state.notice));
    _startMenuSync();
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
    emit(
      state.copyWith(
        notice: ItemFlavorMaxNotice(seq: (state.notice?.seq ?? 0) + 1),
      ),
    );
  }

  // Selection events before the item is shown are ignored.
  void _change(
    Emitter<ItemDetailsState> emit,
    ItemSelection Function(MenuItem item, ItemSelection selection) change,
  ) {
    final (item, selection) = (state.item, state.selection);
    if (item == null || selection == null) return;
    emit(state.copyWith(selection: change(item, selection)));
  }

  // The first time the item is seen it gets the preselection; after that a
  // menu change keeps the user's choices that are still valid (A2).
  ItemDetailsState _fromMenu(Menu menu, String itemId) {
    final item = menu.itemById(itemId);
    if (item == null) {
      return ItemDetailsState(status: ViewStatus.empty, notice: state.notice);
    }
    final selection = state.selection;
    return ItemDetailsState(
      status: ViewStatus.success,
      item: item,
      selection: selection == null
          ? initialSelection(item)
          : reconcile(item, selection),
      similar: item.isSoldOut ? similarItems(menu, item) : const [],
      notice: state.notice,
    );
  }

  // Offline policy: a failure after the item was shown keeps it.
  ItemDetailsState _fromFailure(Failure failure) {
    if (state.status.hasContent) return state;
    return ItemDetailsState(
      status: failure is NetworkFailure
          ? ViewStatus.offlineEmpty
          : ViewStatus.error,
      failure: failure,
      notice: state.notice,
    );
  }
}
