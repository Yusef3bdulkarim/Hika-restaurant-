import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/api_result.dart';
import '../../../cart/domain/entities/cart.dart';
import '../../../cart/domain/entities/cart_preview.dart';
import '../../../orders/domain/entities/order_payment.dart';
import '../../domain/entities/checkout_draft.dart';
import '../../domain/entities/checkout_options.dart';
import '../../domain/entities/order_request.dart';
import '../../domain/entities/place_order_result.dart';
import '../../domain/entities/sent_order.dart';
import '../../domain/usecases/check_sent_order.dart';
import '../../domain/usecases/forget_sent_order.dart';
import '../../domain/usecases/order_id_for.dart';
import '../../domain/usecases/place_order.dart';
import '../../domain/utils/build_order_request.dart';

part 'order_send_event.dart';
part 'order_send_state.dart';

/// The order of the account whose arrival nobody knows yet (Z4).
enum _Doubt {
  none,

  /// Kept on the phone by an earlier run: asked about without a word (Z11).
  kept,

  /// Sent in this run: the page tells what the app finds (P3).
  sent,
}

/// Sends the order of the checkout, once (Z1), and tells its answer. It lives
/// as long as the app (Z5): the answer is kept when the page closes. It knows
/// no other bloc: the app tells it the account and the connection.
///
/// The id of an order is kept in memory until the order arrived and its cart
/// was handled ([OrderSendSettled]): a tap after a change, a refusal or a
/// failure sends the same id again, so the server never makes it twice (U1).
///
/// «لم يصل الطلب» is said only when the call has ended and the server says
/// the order is not there (Z3, U4): an answer that is late or lost is asked
/// about with [CheckSentOrder].
class OrderSendBloc extends Bloc<OrderSendEvent, OrderSendState> {
  OrderSendBloc(
    this._orderIdFor,
    this._placeOrder,
    this._forgetSentOrder,
    this._checkSentOrder, {
    this._checkAfter = const Duration(seconds: 10),
  }) : super(const OrderSendIdle()) {
    on<OrderSendAccountChanged>(_onAccountChanged);
    on<OrderSendOnlineChanged>(_onOnlineChanged);
    on<OrderSendRequested>(_onRequested, transformer: droppable());
    on<OrderSendLeft>(_onLeft);
    on<OrderSendDismissed>(_onDismissed);
    on<OrderSendOpened>(_onOpened);
    on<OrderSendSettled>(_onSettled);
    on<OrderSendArrivalTold>(_onArrivalTold);
  }

  final OrderIdFor _orderIdFor;
  final PlaceOrder _placeOrder;
  final ForgetSentOrder _forgetSentOrder;
  final CheckSentOrder _checkSentOrder;

  /// How long the call may go with no answer before the app asks whether the
  /// order arrived (P1).
  final Duration _checkAfter;

  /// The account of the orders, null when there is none.
  String? _uid;

  /// Grows with each account change: an answer for an older account is
  /// ignored.
  int _account = 0;

  bool _online = true;

  /// The id of the order of this account that has no end yet.
  String? _orderId;

  /// Whether the last order sent in this run, under [_orderId], is paid by a
  /// transfer. Null when none was sent: an order kept by an earlier run is
  /// not known (08).
  bool? _isTransfer;

  /// The page that sent the last order is still open.
  bool _isWatched = false;

  /// Grows with each answer that can come twice the same.
  int _seq = 0;

  /// The account whose arrived order could not be forgotten: its next tap
  /// forgets it first, or the new order would go out with the old id.
  String? _unforgottenUid;

  _Doubt _doubt = _Doubt.none;

  /// The check that runs outside a tap (account loaded, connection back): a
  /// tap that comes meanwhile waits for it and tells its answer.
  Future<ApiResult<SentOrderCheck>>? _backgroundCheck;

  /// The account whose tap is running: a check outside it leaves its answer
  /// to the tap.
  int? _tapAccount;

  /// The connection came back while a tap or a check was running: when it
  /// ends with the order still in doubt, the app asks once more (P3).
  bool _isBackMeanwhile = false;

  /// The last order whose arrival the shell said.
  String? _toldId;

  /// One check if an id is kept: there → arrived, not watched · not there →
  /// nothing, the cart stays (Z11) · no answer → asked again when the
  /// connection is back or at the next tap.
  Future<void> _onAccountChanged(
    OrderSendAccountChanged event,
    Emitter<OrderSendState> emit,
  ) async {
    if (event.uid == _uid) return;
    _switchAccount(event.uid);
    if (state != const OrderSendIdle()) emit(const OrderSendIdle());
    final uid = event.uid;
    if (uid == null) return;
    final account = _account;
    final found = await _checkInBackground(uid);
    if (_isLate(emit, account) || _tapAccount == account) return;
    _tellKept(found, emit);
    await _checkIfBackMeanwhile(emit, account);
  }

  void _switchAccount(String? uid) {
    _uid = uid;
    _account++;
    _orderId = null;
    _isTransfer = null;
    _doubt = _Doubt.none;
    _backgroundCheck = null;
    _isBackMeanwhile = false;
  }

  /// The connection is back → the order in doubt is asked about by itself
  /// (P3). While a tap or a check runs, it is asked about once that run ends
  /// with the order still in doubt.
  Future<void> _onOnlineChanged(
    OrderSendOnlineChanged event,
    Emitter<OrderSendState> emit,
  ) async {
    final isBack = event.online && !_online;
    _online = event.online;
    if (!isBack || _uid == null) return;
    if (_backgroundCheck != null || _tapAccount == _account) {
      _isBackMeanwhile = true;
      return;
    }
    await _checkInDoubt(emit);
  }

  /// Asks about the order in doubt, outside a tap.
  Future<void> _checkInDoubt(Emitter<OrderSendState> emit) async {
    final uid = _uid;
    final doubt = _doubt;
    if (uid == null || doubt == _Doubt.none) return;
    final account = _account;
    if (doubt == _Doubt.sent) emit(const OrderSendChecking());
    final found = await _checkInBackground(uid);
    if (_isLate(emit, account) || _tapAccount == account) return;
    doubt == _Doubt.sent ? _tellSent(found, emit) : _tellKept(found, emit);
    await _checkIfBackMeanwhile(emit, account);
  }

  /// The connection came back while a run that just ended was going on: an
  /// order it left in doubt is asked about once more. Only a new return of
  /// the connection asks again after that, so a check that keeps failing
  /// never loops.
  Future<void> _checkIfBackMeanwhile(
    Emitter<OrderSendState> emit,
    int account,
  ) async {
    if (!_isBackMeanwhile || _isLate(emit, account)) return;
    _isBackMeanwhile = false;
    if (_online) await _checkInDoubt(emit);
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
      // The order sent before is still in doubt: its alert stays (P3).
      if (_doubt == _Doubt.sent) emit(const OrderSendUnknown());
      return;
    }
    final account = _account;
    _isWatched = true;
    _tapAccount = account;
    try {
      if (await _isClearToSend(uid, emit, account)) {
        await _send(event, emit, account);
      }
    } finally {
      if (_tapAccount == account) _tapAccount = null;
    }
    await _checkIfBackMeanwhile(emit, account);
  }

  /// As long as an older order has no sure answer, a tap asks about it first
  /// and sends only if it is not there (Z4). It is there → arrived, watched:
  /// the page decides by the cart (Z9). No answer → unknown, nothing sent.
  Future<bool> _isClearToSend(
    String uid,
    Emitter<OrderSendState> emit,
    int account,
  ) async {
    final pending = _backgroundCheck;
    if (_doubt == _Doubt.none && pending == null) return true;
    emit(
      _doubt == _Doubt.none ? const OrderSending() : const OrderSendChecking(),
    );
    // Only an order sent in this run is known.
    final isTransfer = _doubt == _Doubt.sent ? _isTransfer : null;
    final found = await (pending ?? _checkSentOrder(uid));
    if (_isLate(emit, account)) return false;
    switch (found) {
      case ApiSuccess(data: final SentOrderArrived arrived):
        _doubt = _Doubt.none;
        emit(
          _arrivedFrom(arrived, isWatched: _isWatched, isTransfer: isTransfer),
        );
        return false;
      case ApiSuccess(data: SentOrderNotThere() || NothingSent()):
        _doubt = _Doubt.none;
        return true;
      case ApiFailure():
        _doubt = _Doubt.sent;
        emit(const OrderSendUnknown());
        return false;
    }
  }

  Future<void> _send(
    OrderSendRequested event,
    Emitter<OrderSendState> emit,
    int account,
  ) async {
    final uid = event.uid;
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
    final isTransfer = _isTransfer = request.payment != PaymentMethod.cash;
    final call = _placeOrder((uid: uid, request: request, cart: event.cart));
    final result = await _answerOf(call, uid, emit, account);
    if (result == null || _isLate(emit, account)) return;
    switch (result) {
      case ApiSuccess(data: OrderPlaced(:final number)):
        emit(
          OrderSendArrived(
            sent: SentOrder(id: id, cart: event.cart),
            number: number,
            isWatched: _isWatched,
            isTransfer: isTransfer,
          ),
        );
      case ApiSuccess(data: final OrderChanged answer):
        emit(OrderSendChanged(request: request, answer: answer, seq: ++_seq));
      case ApiSuccess(data: OrderRefused(:final refusal)):
        emit(OrderSendRefused(refusal: refusal, seq: ++_seq));
      // The call ended with no answer: only the server can say (U3, U4).
      case ApiSuccess(data: OrderUnsure()):
        emit(const OrderSendChecking());
        final found = await _checkSentOrder(uid);
        if (_isLate(emit, account)) return;
        _tellSent(found, emit);
      // The shared mapper: surely not made (05 § Error maps).
      case ApiFailure():
        emit(_rejected(OrderRejection.failed));
    }
  }

  /// The answer of [call], or null when the order was found first. With no
  /// answer after [_checkAfter] the app asks once (P1): there → arrived and
  /// the late answer is ignored · not there yet, or no answer → the call
  /// decides, as the order may still be being made (U5).
  Future<ApiResult<PlaceOrderResult>?> _answerOf(
    Future<ApiResult<PlaceOrderResult>> call,
    String uid,
    Emitter<OrderSendState> emit,
    int account,
  ) async {
    final isSlow = Completer<ApiResult<PlaceOrderResult>?>();
    final timer = Timer(_checkAfter, () => isSlow.complete(null));
    final answer = await Future.any([call, isSlow.future]);
    timer.cancel();
    if (answer != null || _isLate(emit, account)) return answer;
    emit(const OrderSendChecking());
    final first = await Future.any<_Race>([
      call.then((answer) => (answer: answer, found: null)),
      _checkSentOrder(uid).then((found) => (answer: null, found: found)),
    ]);
    switch (first) {
      case (answer: final answer?, found: _):
        return answer;
      case (answer: _, found: ApiSuccess(data: final SentOrderArrived arrived)):
        if (_isLate(emit, account)) return null;
        emit(
          _arrivedFrom(arrived, isWatched: _isWatched, isTransfer: _isTransfer),
        );
        return null;
      case (answer: _, found: _):
        return call;
    }
  }

  /// A check after the call of this run ended with no answer (Z3).
  void _tellSent(
    ApiResult<SentOrderCheck> found,
    Emitter<OrderSendState> emit,
  ) {
    switch (found) {
      case ApiSuccess(data: final SentOrderArrived arrived):
        _doubt = _Doubt.none;
        emit(
          _arrivedFrom(arrived, isWatched: _isWatched, isTransfer: _isTransfer),
        );
      case ApiSuccess(data: SentOrderNotThere()):
        _doubt = _Doubt.none;
        emit(OrderSendMissing(isWatched: _isWatched));
      // Nothing kept on the phone (U1, its write failed): nobody can tell, as
      // with no connection. A tap sends the same id again.
      case ApiSuccess(data: NothingSent()) || ApiFailure():
        _doubt = _Doubt.sent;
        emit(const OrderSendUnknown());
    }
  }

  /// A check about an order kept by an earlier run (Z8, Z11).
  void _tellKept(
    ApiResult<SentOrderCheck> found,
    Emitter<OrderSendState> emit,
  ) {
    switch (found) {
      case ApiSuccess(data: final SentOrderArrived arrived):
        _doubt = _Doubt.none;
        emit(_arrivedFrom(arrived, isWatched: false, isTransfer: null));
      case ApiSuccess(data: SentOrderNotThere() || NothingSent()):
        _doubt = _Doubt.none;
      case ApiFailure():
        _doubt = _Doubt.kept;
    }
  }

  /// A check outside a tap. Its caller waits first, then lets it go before
  /// it tells the answer: a tap either waits for it too, or comes after.
  Future<ApiResult<SentOrderCheck>> _checkInBackground(String uid) async {
    final check = _backgroundCheck = _checkSentOrder(uid);
    final found = await check;
    if (identical(_backgroundCheck, check)) _backgroundCheck = null;
    return found;
  }

  OrderSendArrived _arrivedFrom(
    SentOrderArrived arrived, {
    required bool isWatched,
    required bool? isTransfer,
  }) => OrderSendArrived(
    sent: SentOrder(id: arrived.id, cart: arrived.cart),
    number: null,
    isWatched: isWatched,
    isTransfer: isTransfer,
  );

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

  /// A check or a call that is still running goes on: its answer comes with
  /// `isWatched: false` (P2).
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

  /// An order that arrived for a page that is gone, and whose cart was not
  /// handled: its cart could not be saved as empty or read (Z10). Its id
  /// stays on the phone, and the next tap asks about it first (Z4): there →
  /// arrived, and the page decides by the cart (Z9). The id is not kept in
  /// memory: a new cart is never sent with it.
  void _onOpened(OrderSendOpened event, Emitter<OrderSendState> emit) {
    if (state is! OrderSendArrived || _isWatched) return;
    _orderId = null;
    _isTransfer = null;
    _doubt = _Doubt.kept;
    emit(const OrderSendIdle());
  }

  /// Only the order that arrived for this account is forgotten: an account
  /// change already made the state idle. A failed forget shows nothing: the
  /// next tap of the account forgets it first. An order no page watched,
  /// that the shell did not say yet, stays [OrderSendIdle.untold].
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
    _isTransfer = null;
    _unforgottenUid = uid;
    final isUntold = !current.isWatched && _toldId != current.sent.id;
    emit(OrderSendIdle(untold: isUntold ? current : null));
    await _forget(uid);
  }

  void _onArrivalTold(
    OrderSendArrivalTold event,
    Emitter<OrderSendState> emit,
  ) {
    _toldId = event.id;
    if (state case OrderSendIdle(:final untold?)
        when untold.sent.id == event.id) {
      emit(const OrderSendIdle());
    }
  }
}

/// Whichever of the call and the check answered first.
typedef _Race = ({
  ApiResult<PlaceOrderResult>? answer,
  ApiResult<SentOrderCheck>? found,
});
