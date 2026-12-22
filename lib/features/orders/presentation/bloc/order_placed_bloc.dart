import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/order.dart';
import '../../domain/usecases/watch_order.dart';

part 'order_placed_event.dart';
part 'order_placed_state.dart';

/// The confirmation page: the order as the server stored it, read once
/// (Z22). The order is followed only until it is read, then the listener
/// ends.
///
/// A just placed order can first come as a [NetworkFailure] from the phone's
/// copy, before the server answered: that shows [OrderPlacedLoad.offline]
/// and keeps listening, so the order still lands by itself. Any other
/// failure ends the listener; a retry starts a new one.
class OrderPlacedBloc extends Bloc<OrderPlacedEvent, OrderPlacedState> {
  OrderPlacedBloc(this._watchOrder) : super(const OrderPlacedState()) {
    on<OrderPlacedStarted>(_onStarted);
    on<OrderPlacedRetried>(_onRetried);
    on<_OrderPlacedLoad>(_onLoad, transformer: restartable());
  }

  final WatchOrder _watchOrder;

  /// The order of the page, null before it started.
  String? _orderId;

  void _onStarted(OrderPlacedStarted event, Emitter<OrderPlacedState> emit) {
    _orderId = event.orderId;
    add(_OrderPlacedLoad(event.orderId));
  }

  // Nothing to read again once the order is here.
  void _onRetried(OrderPlacedRetried event, Emitter<OrderPlacedState> emit) {
    final orderId = _orderId;
    if (orderId == null || state.load == OrderPlacedLoad.ready) return;
    emit(const OrderPlacedState());
    add(_OrderPlacedLoad(orderId));
  }

  Future<void> _onLoad(_OrderPlacedLoad event, Emitter<OrderPlacedState> emit) {
    return emit.forEach<ApiResult<Order>>(
      _untilSettled(_watchOrder(event.orderId)),
      onData: (result) => switch (result) {
        ApiSuccess(:final data) => OrderPlacedState(
          load: OrderPlacedLoad.ready,
          order: data,
        ),
        ApiFailure(failure: NetworkFailure()) => const OrderPlacedState(
          load: OrderPlacedLoad.offline,
        ),
        ApiFailure() => const OrderPlacedState(load: OrderPlacedLoad.failed),
      },
    );
  }

  // Passes [results] on until the first one that is not a network failure,
  // then ends, which cancels the listener. Not an `async*`: cancelled while
  // it waits, it would keep the listener open until the next result.
  static Stream<ApiResult<Order>> _untilSettled(
    Stream<ApiResult<Order>> results,
  ) => results.transform(
    StreamTransformer<ApiResult<Order>, ApiResult<Order>>.fromHandlers(
      handleData: (result, sink) {
        sink.add(result);
        if (result case ApiFailure(failure: NetworkFailure())) return;
        sink.close();
      },
    ),
  );
}
