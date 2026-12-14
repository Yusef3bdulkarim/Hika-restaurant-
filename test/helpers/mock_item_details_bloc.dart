import 'package:bloc_test/bloc_test.dart';
import 'package:hika_app/features/menu/presentation/bloc/item_details_bloc.dart';

class MockItemDetailsBloc extends MockBloc<ItemDetailsEvent, ItemDetailsState>
    implements ItemDetailsBloc {}

/// A mock [ItemDetailsBloc] that starts in [initial] (loading by default),
/// then emits [changes].
MockItemDetailsBloc mockItemDetailsBloc({
  ItemDetailsState initial = const ItemDetailsState(),
  Stream<ItemDetailsState> changes = const Stream.empty(),
}) {
  final bloc = MockItemDetailsBloc();
  whenListen(bloc, changes, initialState: initial);
  return bloc;
}
