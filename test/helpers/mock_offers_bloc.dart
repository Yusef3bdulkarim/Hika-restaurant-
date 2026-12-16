import 'package:bloc_test/bloc_test.dart';
import 'package:hika_app/features/offers/presentation/bloc/offers_bloc.dart';

class MockOffersBloc extends MockBloc<OffersEvent, OffersState>
    implements OffersBloc {}

/// A mock [OffersBloc] that starts in [initial] (no answer yet by default),
/// then emits [changes].
MockOffersBloc mockOffersBloc({
  OffersState initial = const OffersState(),
  Stream<OffersState> changes = const Stream.empty(),
}) {
  final bloc = MockOffersBloc();
  whenListen(bloc, changes, initialState: initial);
  return bloc;
}
