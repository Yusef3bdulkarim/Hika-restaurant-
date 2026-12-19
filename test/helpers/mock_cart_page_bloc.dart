import 'package:bloc_test/bloc_test.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_page_bloc.dart';

class MockCartPageBloc extends MockBloc<CartPageEvent, CartPageState>
    implements CartPageBloc {}

/// A mock [CartPageBloc] that starts in [initial] (nothing priced by default),
/// then emits [changes].
MockCartPageBloc mockCartPageBloc({
  CartPageState initial = const CartPageState(),
  Stream<CartPageState> changes = const Stream.empty(),
}) {
  final bloc = MockCartPageBloc();
  whenListen(bloc, changes, initialState: initial);
  return bloc;
}
