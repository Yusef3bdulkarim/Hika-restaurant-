import 'package:bloc_test/bloc_test.dart';
import 'package:hika_app/features/home/presentation/bloc/home_bloc.dart';

class MockHomeBloc extends MockBloc<HomeEvent, HomeState> implements HomeBloc {}

/// A mock [HomeBloc] that starts in [initial] (no answer yet by default),
/// then emits [changes].
MockHomeBloc mockHomeBloc({
  HomeState initial = const HomeState(),
  Stream<HomeState> changes = const Stream.empty(),
}) {
  final bloc = MockHomeBloc();
  whenListen(bloc, changes, initialState: initial);
  return bloc;
}
