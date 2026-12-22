import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/api_result.dart';
import '../../../cart/domain/entities/cart.dart';
import '../../../cart/domain/entities/cart_preview.dart';
import '../../domain/entities/checkout_draft.dart';
import '../../domain/entities/checkout_options.dart';
import '../../domain/entities/order_request.dart';
import '../../domain/entities/place_order_result.dart';
import '../../domain/entities/sent_order.dart';
import '../../domain/usecases/forget_sent_order.dart';
import '../../domain/usecases/order_id_for.dart';
import '../../domain/usecases/place_order.dart';
import '../../domain/utils/build_order_request.dart';

part 'order_send_event.dart';
part 'order_send_state.dart';

/// Sends the order of the checkout, once (Z1), and tells its answer. It lives
/// as long as the app (Z5): the answer is kept when the page closes. It knows
/// no other bloc: the app tells it the account and the connection.
///
/// The id of an order is kept in memory until the order arrived and its cart
/// was handled ([OrderSendSettled]): a tap after a change, a refusal or a
/// failure sends the same id again, so the server never makes it twice (U1).
class OrderSendBloc extends Bloc<OrderSendEvent, OrderSendState> {
  OrderSendBloc(this._orderIdFor, this._placeOrder, this._forgetSentOrder)
    : super(const OrderSendIdle()) {
    on<OrderSendAccountChanged>(_onAccountChanged);
    on<OrderSendOnlineChanged>(_onOnlineChanged);
    on<OrderSendRequested>(_onRequested, transformer: droppable());
    on<OrderSendLeft>(_onLeft);
    on<OrderSendDismissed>(_onDismissed);
    on<OrderSendSettled>(_onSettled);
  }

  final OrderIdFor _orderIdFor;
  final PlaceOrder _placeOrder;
  final ForgetSentOrder _forgetSentOrder;

  /// The account of the orders, null when there is none.
  String? _uid;

  /// Grows with each account change: an answer for an older account is
  /// ignored.
  int _account = 0;

  bool _online = true;

  /// The id of the order of this account that has no end yet.
  String? _orderId;

  /// The page that sent the last order is still open.
  bool _isWatched = false;

  /// Grows with each answer that can come twice the same.
  int _seq = 0;

  /// The account whose arrived order could not be forgotten: its next tap
  /// forgets it first, or the new order would go out with the old id.
  String? _unforgottenUid;

  void _onAccountChanged(
    OrderSendAccountChanged event,
    Emitter<OrderSendState> emit,
  ) {
    if (event.uid == _uid) return;
    _switchAccount(event.uid);
    if (state is! OrderSendIdle) emit(const OrderSendIdle());
  }

  void _switchAccount(String? uid) {
    _uid = uid;
    _account++;
    _orderId = null;
  }

  void _onOnlineChanged(
    OrderSendOnlineChanged event,
    Emitter<OrderSendState> emit,
  ) {
    _online = event.online;
  }

  /// Known offline → nothing is written or sent (Z2). Dropped while an order
  /// is on its way (Z1). An answer that comes after the account changed is
  /// ignored: the state is already idle and the id stays on the phone.
  Future<void> _onRequested(
    OrderSendRequested event,
    Emitter<OrderSendState> emit,
  ) async {
    final uid = event.uid;
    if (uid != _uid) _switchAccount(uid);
    if (!_online) {
      emit(_rejected(OrderRejection.offline));
      return;
    }
    final account = _account;
    _isWatched = true;
    emit(const OrderSending());
    final isForgotten = await _forgetUnforgotten(uid);
    if (_isLate(emit, account)) return;
    if (!isForgotten) {
      emit(_rejected(OrderRejection.failed));
      return;
    }
    final id = _orderId ?? await _newOrderId(uid);
    if (_isLate(emit, account)) return;
    if (id == null) {
      emit(_rejected(OrderRejection.failed));
      return;
    }
    _orderId = id;
    final OrderRequest request;
    try {
      request = buildOrderRequest(
        id: id,
        cart: event.cart,
        preview: event.preview,
        draft: event.draft,
        options: event.options,
      );
    } on ArgumentError catch (error, stackTrace) {
      // The page sends only a draft that can be confirmed: a bug. It is
      // reported, and the page is not left locked.
      addError(error, stackTrace);
      emit(_rejected(OrderRejection.failed));
      return;
    }
    final result = await _placeOrder((
      uid: uid,
      request: request,
      cart: event.cart,
    ));
    if (_isLate(emit, account)) return;
    emit(switch (result) {
      ApiSuccess(data: OrderPlaced(:final number)) => OrderSendArrived(
        sent: SentOrder(id: id, cart: event.cart),
        number: number,
        isWatched: _isWatched,
      ),
      ApiSuccess(data: final OrderChanged answer) => OrderSendChanged(
        request: request,
        answer: answer,
        seq: ++_seq,
      ),
      ApiSuccess(data: OrderRefused(:final refusal)) => OrderSendRefused(
        refusal: refusal,
        seq: ++_seq,
      ),
      // Nobody knows yet: the next tap sends the same id again.
      ApiSuccess(data: OrderUnsure()) => const OrderSendUnknown(),
      // The shared mapper: surely not made (05 § Error maps).
      ApiFailure() => _rejected(OrderRejection.failed),
    });
  }

  /// The account changed while waiting, or the bloc closed.
  bool _isLate(Emitter<OrderSendState> emit, int account) =>
      emit.isDone || account != _account;

  /// Null when there is none: the order cannot be sent.
  Future<String?> _newOrderId(String uid) async =>
      switch (await _orderIdFor(uid)) {
        ApiSuccess(:final data) => data,
        ApiFailure() => null,
      };

  /// Whether the arrived order of [uid] is forgotten, asking once more when
  /// it could not be forgotten before.
  Future<bool> _forgetUnforgotten(String uid) async {
    if (_unforgottenUid != uid) return true;
    return _forget(uid);
  }

  Future<bool> _forget(String uid) async {
    final result = await _forgetSentOrder(uid);
    switch (result) {
      case ApiSuccess():
        if (_unforgottenUid == uid) _unforgottenUid = null;
        return true;
      case ApiFailure():
        _unforgottenUid = uid;
        return false;
    }
  }

  OrderSendRejected _rejected(OrderRejection reason) =>
      OrderSendRejected(reason: reason, seq: ++_seq);

  void _onLeft(OrderSendLeft event, Emitter<OrderSendState> emit) {
    _isWatched = false;
  }

  /// The answers about the page as it was go (Z3). An order on its way or
  /// one that arrived stays.
  void _onDismissed(OrderSendDismissed event, Emitter<OrderSendState> emit) {
    switch (state) {
      case OrderSendRejected() ||
          OrderSendChanged() ||
          OrderSendRefused() ||
          OrderSendMissing():
        emit(const OrderSendIdle());
      case OrderSendIdle() ||
          OrderSending() ||
          OrderSendChecking() ||
          OrderSendUnknown() ||
          OrderSendArrived():
        return;
    }
  }

  /// Only the order that arrived for this account is forgotten: an account
  /// change already made the state idle. A failed forget shows nothing: the
  /// next tap of the account forgets it first.
  Future<void> _onSettled(
    OrderSendSettled event,
    Emitter<OrderSendState> emit,
  ) async {
    final uid = _uid;
    final current = state;
    if (uid == null ||
        current is! OrderSendArrived ||
        current.sent.id != event.id) {
      return;
    }
    _orderId = null;
    _unforgottenUid = uid;
    emit(const OrderSendIdle());
    await _forget(uid);
  }
}
