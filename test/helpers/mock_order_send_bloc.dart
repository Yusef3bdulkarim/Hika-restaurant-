import 'package:bloc_test/bloc_test.dart';
import 'package:hika_app/features/checkout/presentation/bloc/order_send_bloc.dart';

class MockOrderSendBloc extends MockBloc<OrderSendEvent, OrderSendState>
    implements OrderSendBloc {}

/// A mock [OrderSendBloc] that starts in [initial] (idle by default), then
/// emits [changes].
MockOrderSendBloc mockOrderSendBloc({
  OrderSendState initial = const OrderSendIdle(),
  Stream<OrderSendState> changes = const Stream.empty(),
}) {
  final bloc = MockOrderSendBloc();
  whenListen(bloc, changes, initialState: initial);
  return bloc;
}
