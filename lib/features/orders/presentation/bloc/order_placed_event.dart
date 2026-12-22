part of 'order_placed_bloc.dart';

sealed class OrderPlacedEvent extends Equatable {
  const OrderPlacedEvent();

  @override
  List<Object?> get props => [];
}

/// Reads the order [orderId] for the page.
final class OrderPlacedStarted extends OrderPlacedEvent {
  const OrderPlacedStarted(this.orderId);

  final String orderId;

  @override
  List<Object?> get props => [orderId];
}

/// Reads the order again after it could not be read. Does nothing before
/// [OrderPlacedStarted] or once the order is here.
final class OrderPlacedRetried extends OrderPlacedEvent {
  const OrderPlacedRetried();
}

/// The order [orderId] is followed until it is read. Private: the public
/// handlers add it, and a newer one ends the older listener.
final class _OrderPlacedLoad extends OrderPlacedEvent {
  const _OrderPlacedLoad(this.orderId);

  final String orderId;

  @override
  List<Object?> get props => [orderId];
}
