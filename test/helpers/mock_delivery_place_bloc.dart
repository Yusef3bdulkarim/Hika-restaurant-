import 'package:bloc_test/bloc_test.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';

class MockDeliveryPlaceBloc
    extends MockBloc<DeliveryPlaceEvent, DeliveryPlaceState>
    implements DeliveryPlaceBloc {}

/// A mock [DeliveryPlaceBloc] that starts in [initial] (no account by default),
/// then emits [changes].
MockDeliveryPlaceBloc mockDeliveryPlaceBloc({
  DeliveryPlaceState initial = const DeliveryPlaceState(),
  Stream<DeliveryPlaceState> changes = const Stream.empty(),
}) {
  final bloc = MockDeliveryPlaceBloc();
  whenListen(bloc, changes, initialState: initial);
  return bloc;
}
