import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cart/presentation/bloc/cart_bloc.dart';
import '../../connectivity/presentation/bloc/connectivity_bloc.dart';
import 'bloc/order_send_bloc.dart';

/// Connects the app's [OrderSendBloc] to the [CartBloc] and the
/// [ConnectivityBloc]:
///
/// - the cart loaded for an account, or for none → [OrderSendAccountChanged].
///   A cart that could not be read sends nothing: the next app start asks
/// - an order arrived and its food is still in the cart (Z8) → [CartOrdered],
///   then [OrderSendSettled] once the cart says it is emptied. A cart that
///   could not be saved as empty says nothing, so the id stays (Z10)
/// - an order arrived and the cart is another one → [OrderSendSettled] at
///   once: the cart is not touched (Z9)
/// - an order arrived while the cart could not be read → nothing: nothing is
///   emptied or forgotten
/// - the connection went or came back → [OrderSendOnlineChanged]
class SentOrderListener extends StatelessWidget {
  const SentOrderListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<CartBloc, CartState>(
          listenWhen: (prev, curr) =>
              prev.uid != curr.uid || prev.loadFailed != curr.loadFailed,
          listener: _onCartAccountChanged,
        ),
        BlocListener<OrderSendBloc, OrderSendState>(
          listenWhen: (prev, curr) => curr is OrderSendArrived && prev != curr,
          listener: (context, state) =>
              _onArrived(context, state as OrderSendArrived),
        ),
        BlocListener<CartBloc, CartState>(
          listenWhen: (prev, curr) =>
              curr.notice is CartOrderedNotice && curr.notice != prev.notice,
          listener: (context, state) {
            final notice = state.notice! as CartOrderedNotice;
            context.read<OrderSendBloc>().add(OrderSendSettled(notice.orderId));
          },
        ),
        BlocListener<ConnectivityBloc, ConnectivityState>(
          listenWhen: (prev, curr) => _isOnline(prev) != _isOnline(curr),
          listener: (context, state) => context.read<OrderSendBloc>().add(
            OrderSendOnlineChanged(_isOnline(state)),
          ),
        ),
      ],
      child: child,
    );
  }

  /// Unknown counts as online, as on the checkout page.
  static bool _isOnline(ConnectivityState state) =>
      state is! ConnectivityOffline;

  void _onCartAccountChanged(BuildContext context, CartState state) {
    if (state.loadFailed) return;
    context.read<OrderSendBloc>().add(OrderSendAccountChanged(state.uid));
  }

  void _onArrived(BuildContext context, OrderSendArrived arrived) {
    final CartState(:uid, :loadFailed, :cart) = context.read<CartBloc>().state;
    if (uid == null || loadFailed) return;
    final id = arrived.sent.id;
    if (arrived.sent.isStillIn(cart)) {
      context.read<CartBloc>().add(CartOrdered(id));
    } else {
      context.read<OrderSendBloc>().add(OrderSendSettled(id));
    }
  }
}
