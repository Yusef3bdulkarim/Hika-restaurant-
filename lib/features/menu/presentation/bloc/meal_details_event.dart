part of 'meal_details_bloc.dart';

sealed class MealDetailsEvent extends Equatable {
  const MealDetailsEvent();

  @override
  List<Object?> get props => [];
}

/// Starts following meal [mealId] in the live menu, filled from [line] when
/// a cart line is being edited. [outItemId] is the part of [line] to change,
/// when the page opens for it (E4).
final class MealDetailsStarted extends MealDetailsEvent {
  const MealDetailsStarted(this.mealId, {this.line, this.outItemId});

  final String mealId;
  final MealLine? line;
  final String? outItemId;

  @override
  List<Object?> get props => [mealId, line, outItemId];
}

/// Shows the skeleton and starts the menu listener again after a failure.
final class MealDetailsRetried extends MealDetailsEvent {
  const MealDetailsRetried();
}

/// Picks [option] in slot [slotIndex] (from the swap sheet).
final class MealPickChosen extends MealDetailsEvent {
  const MealPickChosen(this.slotIndex, this.option);

  final int slotIndex;
  final MealOption option;

  @override
  List<Object?> get props => [slotIndex, option];
}

/// The page has taken the slot to open, so it is not opened again.
final class MealSlotOpened extends MealDetailsEvent {
  const MealSlotOpened();
}

final class MealNoteChanged extends MealDetailsEvent {
  const MealNoteChanged(this.note);

  final String note;

  @override
  List<Object?> get props => [note];
}

final class MealQtyChanged extends MealDetailsEvent {
  const MealQtyChanged(this.qty);

  final int qty;

  @override
  List<Object?> get props => [qty];
}
