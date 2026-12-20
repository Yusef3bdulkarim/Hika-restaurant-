import 'package:bloc_test/bloc_test.dart';
import 'package:hika_app/features/address/presentation/bloc/addresses_bloc.dart';

class MockAddressesBloc extends MockBloc<AddressesEvent, AddressesState>
    implements AddressesBloc {}

/// A mock [AddressesBloc] that starts in [initial] (no account by default),
/// then emits [changes].
MockAddressesBloc mockAddressesBloc({
  AddressesState initial = const AddressesState(),
  Stream<AddressesState> changes = const Stream.empty(),
}) {
  final bloc = MockAddressesBloc();
  whenListen(bloc, changes, initialState: initial);
  return bloc;
}
