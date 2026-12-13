part of 'meal_details_bloc.dart';

final class MealDetailsState extends Equatable {
  const MealDetailsState({
    this.status = ViewStatus.initial,
    this.meal,
    this.selection,
    this.swaps = const [],
    this.others = const [],
    this.failure,
  });

  final ViewStatus status;

  /// The live meal. Set only when [status] has content.
  final Meal? meal;

  /// What the user picked. Set together with [meal].
  final MealSelection? selection;

  /// The auto swaps to tell the user about (M4), in slot order. A pick in a
  /// slot removes its swap. Empty when [meal] is out.
  final List<MealSwap> swaps;

  /// Meals to offer instead (A12). Empty unless [meal] is out.
  final List<Meal> others;

  /// Why the meal could not be shown. Set only with no meal on screen.
  final Failure? failure;

  MealDetailsState copyWith({
    MealSelection? selection,
    List<MealSwap>? swaps,
  }) => MealDetailsState(
    status: status,
    meal: meal,
    selection: selection ?? this.selection,
    swaps: swaps ?? this.swaps,
    others: others,
    failure: failure,
  );

  @override
  List<Object?> get props => [status, meal, selection, swaps, others, failure];
}
