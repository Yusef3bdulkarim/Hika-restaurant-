import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/presentation/bloc/auth_bloc.dart';
import 'bloc/cart_bloc.dart';

/// Makes the [CartBloc] follow the account in the [AuthBloc]: signed in → its
/// cart · guest or phone step not done → no cart · unknown → wait.
class CartAccountListener extends StatelessWidget {
  const CartAccountListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: _onAuthChanged,
      child: child,
    );
  }

  void _onAuthChanged(BuildContext context, AuthState state) {
    final cart = context.read<CartBloc>();
    switch (state) {
      case AuthSignedIn(:final user):
        cart.add(CartUserChanged(user.uid));
      case AuthGuest() || AuthNeedsPhone():
        cart.add(const CartUserChanged(null));
      case AuthUnknown():
        break;
    }
  }
}
