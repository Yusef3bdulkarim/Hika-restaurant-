import 'package:bloc_test/bloc_test.dart';
import 'package:hika_app/features/orders/presentation/bloc/waiting_transfer_bloc.dart';

class MockWaitingTransferBloc
    extends MockBloc<WaitingTransferEvent, WaitingTransferState>
    implements WaitingTransferBloc {}

/// A mock [WaitingTransferBloc] that starts in [initial] (no account, no
/// order by default), then emits [changes].
MockWaitingTransferBloc mockWaitingTransferBloc({
  WaitingTransferState initial = const WaitingTransferState(),
  Stream<WaitingTransferState> changes = const Stream.empty(),
}) {
  final bloc = MockWaitingTransferBloc();
  whenListen(bloc, changes, initialState: initial);
  return bloc;
}
