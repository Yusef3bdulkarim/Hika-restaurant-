import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/view_status.dart';
import '../../../../core/result/api_result.dart';
import '../../../cart/domain/entities/cart_line.dart';
import '../../domain/entities/meal.dart';
import '../../domain/entities/meal_selection.dart';
import '../../domain/entities/menu.dart';
import '../../domain/usecases/start_menu_sync.dart';
import '../../domain/usecases/watch_menu.dart';
import '../../domain/utils/meal_details_rules.dart';
import '../../domain/utils/meal_display.dart';

part 'meal_details_event.dart';
part 'meal_details_state.dart';

/// The meal page state: follows one meal in the live menu and holds what the
/// user picked for it.
class MealDetailsBloc extends Bloc<MealDetailsEvent, MealDetailsState> {
  MealDetailsBloc(this._watchMenu, this._startMenuSync)
    : super(const MealDetailsState()) {
    on<MealDetailsStarted>(_onStarted, transformer: restartable());
    on<MealDetailsRetried>(_onRetried, transformer: droppable());
    on<MealPickChosen>(_onPickChosen);
    on<MealSlotOpened>(
      (event, emit) => emit(state.copyWith(clearOpenSlot: true)),
    );
    on<MealNoteChanged>(
      (event, emit) => _change(emit, (s) => s.withNote(event.note)),
    );
    on<MealQtyChanged>(
      (event, emit) => _change(emit, (s) => s.withQty(event.qty)),
    );
  }

  final WatchMenu _watchMenu;
  final StartMenuSync _startMenuSync;

  // The slot to open is read once, with the first content: a removed meal
  // that comes back does not open it again.
  bool _openSlotRead = false;

  Future<void> _onStarted(
    MealDetailsStarted event,
    Emitter<MealDetailsState> emit,
  ) => emit.forEach<ApiResult<Menu>>(
    _watchMenu(),
    onData: (result) => switch (result) {
      ApiSuccess(:final data) => _fromMenu(data, event),
      ApiFailure(:final failure) => _fromFailure(failure),
    },
  );

  // Shows the skeleton until the next result, so a retry that fails again
  // is still seen as a new attempt.
  void _onRetried(MealDetailsRetried event, Emitter<MealDetailsState> emit) {
    emit(const MealDetailsState(status: ViewStatus.loading));
    _startMenuSync();
  }

  // Once the slot holds the chosen option the user has seen it, so its swap
  // notice goes (M4), also when the option was already the pick. An out meal
  // is read only.
  void _onPickChosen(MealPickChosen event, Emitter<MealDetailsState> emit) {
    final (meal, selection) = (state.meal, state.selection);
    if (meal == null || selection == null || meal.isOut) return;
    final index = event.slotIndex;
    final next = selection.withPick(meal, index, event.option);
    final taken =
        index >= 0 &&
        index < next.picks.length &&
        next.picks[index] == event.option;
    if (!taken) return;
    emit(
      state.copyWith(
        selection: next,
        swaps: List.unmodifiable([
          for (final swap in state.swaps)
            if (swap.slotIndex != index) swap,
        ]),
      ),
    );
  }

  // Selection events before the meal is shown are ignored.
  void _change(
    Emitter<MealDetailsState> emit,
    MealSelection Function(MealSelection selection) change,
  ) {
    final selection = state.selection;
    if (state.meal == null || selection == null) return;
    emit(state.copyWith(selection: change(selection)));
  }

  // The first time the meal is seen it gets the edited line's picks (E5), or
  // the defaults (or auto swaps); after that a menu change keeps the user's
  // picks that are still valid (A6). A new swap in a slot replaces the one it
  // had.
  MealDetailsState _fromMenu(Menu menu, MealDetailsStarted started) {
    final meal = menu.mealById(started.mealId);
    if (meal == null) return const MealDetailsState(status: ViewStatus.empty);
    final next = switch ((state.selection, started.line)) {
      (final current?, _) => reconcileMeal(meal, current),
      (null, final line?) => mealSelectionFromLine(menu, meal, line),
      (null, null) => initialMealSelection(meal),
    };
    final openSlot = _openSlotRead
        ? state.openSlot
        : _slotToOpen(meal, started, next.swaps);
    _openSlotRead = true;
    final isOut = meal.isOut;
    return MealDetailsState(
      status: ViewStatus.success,
      meal: meal,
      selection: next.selection,
      swaps: isOut ? const [] : _mergeSwaps(state.swaps, next.swaps, meal),
      openSlot: openSlot != null && _canOpen(meal, openSlot) ? openSlot : null,
      others: isOut ? otherMeals(menu, meal) : const [],
    );
  }

  // The slot of the line's part that is out (E4). When two slots hold the item
  // the swapped one wins. With no swap the phone's menu does not know yet that
  // the part is out, so the first slot that holds it opens.
  int? _slotToOpen(
    Meal meal,
    MealDetailsStarted started,
    List<MealSwap> swaps,
  ) {
    final (line, outItemId) = (started.line, started.outItemId);
    if (line == null || outItemId == null) return null;
    final swapped = {for (final swap in swaps) swap.slotIndex};
    final holders = [
      for (final (index, pick) in line.picks.indexed)
        if (pick.itemId == outItemId && _canOpen(meal, index)) index,
    ];
    return holders.where(swapped.contains).firstOrNull ?? holders.firstOrNull;
  }

  bool _canOpen(Meal meal, int index) =>
      !meal.isOut && index < meal.slots.length && !meal.slots[index].fixed;

  // The swaps still shown plus the new ones, in slot order. A new swap in a
  // slot replaces the old one, and a slot the meal no longer has loses its.
  List<MealSwap> _mergeSwaps(
    List<MealSwap> shown,
    List<MealSwap> fresh,
    Meal meal,
  ) {
    final changed = {for (final swap in fresh) swap.slotIndex};
    final merged = [
      for (final swap in shown)
        if (swap.slotIndex < meal.slots.length &&
            !changed.contains(swap.slotIndex))
          swap,
      ...fresh,
    ]..sort((a, b) => a.slotIndex.compareTo(b.slotIndex));
    return List.unmodifiable(merged);
  }

  // Offline policy: a failure after the meal was shown, or after it was
  // seen removed, keeps that view.
  MealDetailsState _fromFailure(Failure failure) {
    if (state.status.hasContent || state.status == ViewStatus.empty) {
      return state;
    }
    return MealDetailsState(
      status: failure is NetworkFailure
          ? ViewStatus.offlineEmpty
          : ViewStatus.error,
      failure: failure,
    );
  }
}
