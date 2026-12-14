import 'package:bloc_test/bloc_test.dart';
import 'package:hika_app/features/menu/presentation/bloc/meal_details_bloc.dart';

class MockMealDetailsBloc extends MockBloc<MealDetailsEvent, MealDetailsState>
    implements MealDetailsBloc {}

/// A mock [MealDetailsBloc] that starts in [initial] (loading by default),
/// then emits [changes].
MockMealDetailsBloc mockMealDetailsBloc({
  MealDetailsState initial = const MealDetailsState(),
  Stream<MealDetailsState> changes = const Stream.empty(),
}) {
  final bloc = MockMealDetailsBloc();
  whenListen(bloc, changes, initialState: initial);
  return bloc;
}
