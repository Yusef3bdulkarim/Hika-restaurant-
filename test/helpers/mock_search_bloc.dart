import 'package:bloc_test/bloc_test.dart';
import 'package:hika_app/features/menu/presentation/bloc/search_bloc.dart';

class MockSearchBloc extends MockBloc<SearchEvent, SearchState>
    implements SearchBloc {}

/// A mock [SearchBloc] that starts in [initial] (no menu, no recent searches
/// by default), then emits [changes].
MockSearchBloc mockSearchBloc({
  SearchState initial = const SearchState(),
  Stream<SearchState> changes = const Stream.empty(),
}) {
  final bloc = MockSearchBloc();
  whenListen(bloc, changes, initialState: initial);
  return bloc;
}
