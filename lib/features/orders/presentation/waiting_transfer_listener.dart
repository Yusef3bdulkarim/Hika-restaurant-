import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cart/presentation/bloc/cart_bloc.dart';
import '../../checkout/presentation/bloc/order_send_bloc.dart';
import '../../connectivity/presentation/bloc/connectivity_bloc.dart';
import 'bloc/waiting_transfer_bloc.dart';

/// Connects the app's [WaitingTransferBloc] to the [CartBloc], the
/// [OrderSendBloc] and the [ConnectivityBloc] (plan 08):
///
/// - the cart has another account, or none → [TransferAccountChanged]. Also
///   when the cart of that account could not be read: the order does not
///   depend on the cart, and a later account never sees the card of an
///   earlier one (X5)
/// - an order arrived that is a transfer, or may be one (found by a check
///   after a restart) → [TransferFollowed] with what is known of it (X3, X6)
/// - the hold of the followed order ended → [CartOrderReturned], only into an
///   empty cart of the same account (X27, X28), then the answer of the cart
///   → [TransferItemsHandled]. A cart that still cannot be read answers
///   failed: nothing is returned and nothing forgotten
/// - the connection went or came back → [TransferOnlineChanged] (X14)
class WaitingTransferListener extends StatelessWidget {
  const WaitingTransferListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<CartBloc, CartState>(
          listenWhen: (prev, curr) => prev.uid != curr.uid,
          listener: (context, state) => context.read<WaitingTransferBloc>().add(
            TransferAccountChanged(state.uid),
          ),
        ),
        BlocListener<OrderSendBloc, OrderSendState>(
          listenWhen: (prev, curr) =>
              curr is OrderSendArrived &&
              curr.isTransfer != false &&
              prev != curr,
          listener: (context, state) {
            final arrived = state as OrderSendArrived;
            context.read<WaitingTransferBloc>().add(
              TransferFollowed(arrived.sent.id, isTransfer: arrived.isTransfer),
            );
          },
        ),
        BlocListener<WaitingTransferBloc, WaitingTransferState>(
          listenWhen: (prev, curr) =>
              curr.end != prev.end &&
              curr.end is TransferHoldOver &&
              (curr.end! as TransferHoldOver).items == HoldOverItems.pending,
          listener: _onHoldOver,
        ),
        BlocListener<CartBloc, CartState>(
          listenWhen: (prev, curr) =>
              curr.notice is CartReturnedNotice && curr.notice != prev.notice,
          listener: (context, state) {
            final notice = state.notice! as CartReturnedNotice;
            context.read<WaitingTransferBloc>().add(
              TransferItemsHandled(notice.orderId, _itemsOf(notice.result)),
            );
          },
        ),
        BlocListener<ConnectivityBloc, ConnectivityState>(
          listenWhen: (prev, curr) => _isOnline(prev) != _isOnline(curr),
          listener: (context, state) => context.read<WaitingTransferBloc>().add(
            TransferOnlineChanged(_isOnline(state)),
          ),
        ),
      ],
      child: child,
    );
  }

  /// Unknown counts as online, as on the transfer page.
  static bool _isOnline(ConnectivityState state) =>
      state is! ConnectivityOffline;

  static HoldOverItems _itemsOf(CartReturnResult result) => switch (result) {
    CartReturnResult.returned => HoldOverItems.returned,
    CartReturnResult.cartBusy => HoldOverItems.cartBusy,
    CartReturnResult.failed => HoldOverItems.failed,
  };

  /// The items go back by themselves, once, only into the cart of the
  /// account of the order.
  void _onHoldOver(BuildContext context, WaitingTransferState state) {
    final cart = context.read<CartBloc>().state;
    if (cart.uid == null || cart.uid != state.uid) return;
    final order = (state.end! as TransferHoldOver).order;
    context.read<CartBloc>().add(
      CartOrderReturned(
        orderId: order.id,
        lines: order.lines,
        promoCode: order.promoCode,
        onlyIfEmpty: true,
      ),
    );
  }
}
