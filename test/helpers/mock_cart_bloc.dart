import 'package:bloc_test/bloc_test.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';

class MockCartBloc extends MockBloc<CartEvent, CartState> implements CartBloc {}

/// A mock [CartBloc] that starts in [initial] (empty, no account by default),
/// then emits [changes].
MockCartBloc mockCartBloc({
  CartState initial = const CartState(),
  Stream<CartState> changes = const Stream.empty(),
}) {
  final bloc = MockCartBloc();
  whenListen(bloc, changes, initialState: initial);
  return bloc;
}
