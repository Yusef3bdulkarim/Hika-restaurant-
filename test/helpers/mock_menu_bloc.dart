import 'package:bloc_test/bloc_test.dart';
import 'package:hika_app/features/menu/presentation/bloc/menu_bloc.dart';

class MockMenuBloc extends MockBloc<MenuEvent, MenuState> implements MenuBloc {}

/// A mock [MenuBloc] that starts in [initial] (no menu yet by default), then
/// emits [changes].
MockMenuBloc mockMenuBloc({
  MenuState initial = const MenuState(),
  Stream<MenuState> changes = const Stream.empty(),
}) {
  final bloc = MockMenuBloc();
  whenListen(bloc, changes, initialState: initial);
  return bloc;
}
