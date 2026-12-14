part of 'meal_details_bloc.dart';

sealed class MealDetailsEvent extends Equatable {
  const MealDetailsEvent();

  @override
  List<Object?> get props => [];
}

/// Starts following meal [mealId] in the live menu.
final class MealDetailsStarted extends MealDetailsEvent {
  const MealDetailsStarted(this.mealId);

  final String mealId;

  @override
  List<Object?> get props => [mealId];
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
