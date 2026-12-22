part of 'order_placed_bloc.dart';

/// Where the read of the order stands.
enum OrderPlacedLoad {
  /// The order is asked for.
  loading,

  /// The order is the server's.
  ready,

  /// No connection: the order is still awaited.
  offline,

  /// The order could not be read.
  failed,
}

final class OrderPlacedState extends Equatable {
  const OrderPlacedState({this.load = OrderPlacedLoad.loading, this.order});

  final OrderPlacedLoad load;

  /// The stored order. Set only when [load] is [OrderPlacedLoad.ready].
  final Order? order;

  @override
  List<Object?> get props => [load, order];
}
