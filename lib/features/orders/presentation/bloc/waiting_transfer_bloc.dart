import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/kept_transfer.dart';
import '../../domain/entities/order.dart';
import '../../domain/usecases/forget_kept_transfer.dart';
import '../../domain/usecases/load_kept_transfer.dart';
import '../../domain/usecases/save_kept_transfer.dart';
import '../../domain/usecases/watch_order.dart';

part 'waiting_transfer_event.dart';
part 'waiting_transfer_state.dart';

/// Follows the one order of the account that waits for its transfer (X3),
/// and tells how it ended. It lives as long as the app and knows no other
/// bloc: the app tells it the account and the orders to follow.
///
/// The order decides, never the phone's clock (X1). The phone keeps the
/// followed order per account (X4): an account with nothing kept costs no
/// read (P3). Once the order does not wait any more its listener stops and
/// the kept data goes; after a hold over, only once its items were handled.
class WaitingTransferBloc
    extends Bloc<WaitingTransferEvent, WaitingTransferState> {
  WaitingTransferBloc(
    this._loadKeptTransfer,
    this._saveKeptTransfer,
    this._forgetKeptTransfer,
    this._watchOrder, {
    this._recheckAfter = const Duration(seconds: 5),
  }) : super(const WaitingTransferState()) {
    on<TransferAccountChanged>(_onAccountChanged);
    on<TransferFollowed>(_onFollowed);
    on<TransferAnswered>(_onAnswered);
    on<TransferPageShown>(_onPageShown);
    on<TransferItemsHandled>(_onItemsHandled);
    on<_TransferOrderReceived>(_onOrderReceived);
    on<_TransferAnswerChecked>(_onAnswerChecked);
  }

  final LoadKeptTransfer _loadKeptTransfer;
  final SaveKeptTransfer _saveKeptTransfer;
  final ForgetKeptTransfer _forgetKeptTransfer;
  final WatchOrder _watchOrder;

  /// How long the order may stay unchanged after a call of the page
  /// succeeded before the listener is started again.
  final Duration _recheckAfter;

  /// Grows with each account change and each newly followed order: a read or
  /// a save that ends after it is ignored.
  int _follow = 0;

  /// Grows with each listener started or stopped: an answer of an older
  /// listener is ignored.
  int _listener = 0;

  StreamSubscription<ApiResult<Order>>? _subscription;
  Timer? _answerTimer;

  /// The read of the kept transfer of the account, while it runs.
  Future<ApiResult<KeptTransfer?>>? _keptRead;

  /// Everything in memory goes, the kept data of the old account stays (X5).
  /// The page stays as it is: it tells itself when it leaves.
  Future<void> _onAccountChanged(
    TransferAccountChanged event,
    Emitter<WaitingTransferState> emit,
  ) async {
    final uid = event.uid;
    if (uid == state.uid) return;
    final follow = ++_follow;
    _stopListening();
    _keptRead = null;
    emit(WaitingTransferState(uid: uid, isPageShown: state.isPageShown));
    if (uid == null) return;
    final read = _keptRead = _loadKeptTransfer(uid);
    final loaded = await read;
    if (identical(_keptRead, read)) _keptRead = null;
    if (_isLate(emit, follow)) return;
    switch (loaded) {
      // Already kept: it is followed as it is, not saved again.
      case ApiSuccess(data: final kept?):
        emit(
          WaitingTransferState(
            uid: uid,
            orderId: kept.orderId,
            isPageShown: state.isPageShown,
          ),
        );
        _listen(kept.orderId);
      case ApiSuccess(data: null):
        return;
      // The phone could not be read: nothing is followed until an order is
      // told to the bloc, as with nothing kept.
      case ApiFailure():
        return;
    }
  }

  /// Kept on the phone first, then watched. A failed save still follows the
  /// order: only a restart would lose it. The same order again keeps its
  /// listener, unless its read failed: then it is read again. While the kept
  /// transfer is read it waits for it: the kept order is never saved over.
  Future<void> _onFollowed(
    TransferFollowed event,
    Emitter<WaitingTransferState> emit,
  ) async {
    final uid = state.uid;
    final orderId = event.orderId;
    if (uid == null) return;
    final keptRead = _keptRead;
    if (keptRead != null) {
      await keptRead;
      if (emit.isDone || uid != state.uid) return;
    }
    if (orderId == state.orderId) {
      if (state.load != TransferLoad.failed) return;
      emit(state.copyWith(load: TransferLoad.loading));
      _listen(orderId);
      return;
    }
    final follow = ++_follow;
    _stopListening();
    emit(
      WaitingTransferState(
        uid: uid,
        orderId: orderId,
        isPageShown: state.isPageShown,
      ),
    );
    await _saveKeptTransfer((
      uid: uid,
      kept: KeptTransfer(
        orderId: orderId,
        picture: null,
        file: null,
        sender: '',
      ),
    ));
    if (_isLate(emit, follow)) return;
    _listen(orderId);
  }

  /// The listener may have gone stale: with no change of the order within
  /// [_recheckAfter], one new listener is started. A later answer starts the
  /// wait again.
  void _onAnswered(TransferAnswered event, Emitter<WaitingTransferState> emit) {
    if (_subscription == null || state.end != null) return;
    _answerTimer?.cancel();
    final listener = _listener;
    final order = state.order;
    _answerTimer = Timer(
      _recheckAfter,
      () => add(_TransferAnswerChecked(listener, order)),
    );
  }

  void _onAnswerChecked(
    _TransferAnswerChecked event,
    Emitter<WaitingTransferState> emit,
  ) {
    final orderId = state.orderId;
    if (orderId == null ||
        event.listener != _listener ||
        state.end != null ||
        state.order != event.order) {
      return;
    }
    _listen(orderId);
  }

  void _onPageShown(
    TransferPageShown event,
    Emitter<WaitingTransferState> emit,
  ) {
    emit(state.copyWith(isPageShown: event.isShown));
  }

  /// Items that are back, or a busy cart, end the order: the kept data goes.
  /// Items that failed stay to be handled again.
  Future<void> _onItemsHandled(
    TransferItemsHandled event,
    Emitter<WaitingTransferState> emit,
  ) async {
    final uid = state.uid;
    final end = state.end;
    if (uid == null ||
        end is! TransferHoldOver ||
        end.order.id != event.orderId) {
      return;
    }
    switch ((end.items, event.result)) {
      case (HoldOverItems.returned || HoldOverItems.cartBusy, _) ||
          (_, HoldOverItems.pending):
        return;
      case (_, HoldOverItems.failed):
        emit(state.copyWith(end: TransferHoldOver(end.order, event.result)));
      case (_, HoldOverItems.returned || HoldOverItems.cartBusy):
        emit(state.copyWith(end: TransferHoldOver(end.order, event.result)));
        await _forget(uid);
    }
  }

  /// A just placed order can first come as a [NetworkFailure] from the
  /// phone's copy, before the server answered: offline, and the listener
  /// goes on. Once the order is here, a [NetworkFailure] changes nothing.
  Future<void> _onOrderReceived(
    _TransferOrderReceived event,
    Emitter<WaitingTransferState> emit,
  ) async {
    if (event.listener != _listener) return;
    switch (event.result) {
      case ApiSuccess(data: final order)
          when order.status == OrderStatus.awaitingReceipt:
        emit(state.copyWith(order: order, load: TransferLoad.ready));
      case ApiSuccess(data: final order):
        await _end(order, emit);
      case ApiFailure(failure: NetworkFailure()):
        if (state.order == null) {
          emit(state.copyWith(load: TransferLoad.offline));
        }
      // Not on the server: nothing to wait for, the kept data goes.
      case ApiFailure(failure: NotFoundFailure()):
        _stopListening();
        emit(
          WaitingTransferState(
            uid: state.uid,
            orderId: state.orderId,
            load: TransferLoad.failed,
            isPageShown: state.isPageShown,
          ),
        );
        await _forget(state.uid);
      case ApiFailure():
        _stopListening();
        emit(state.copyWith(load: TransferLoad.failed));
    }
  }

  /// [order] does not wait any more: cancelled by the hold, cancelled by
  /// the customer, or anything else (sent, or cash now).
  Future<void> _end(Order order, Emitter<WaitingTransferState> emit) async {
    final end = switch (order) {
      Order(status: OrderStatus.cancelled, cancelledBy: CancelledBy.hold) =>
        TransferHoldOver(order, HoldOverItems.pending),
      Order(status: OrderStatus.cancelled) => TransferDropped(order.id),
      Order() => TransferSettled(order.id),
    };
    _stopListening();
    emit(state.copyWith(order: order, load: TransferLoad.ready, end: end));
    if (end is! TransferHoldOver) await _forget(state.uid);
  }

  /// A failed forget shows nothing: the order stays on the phone, and the
  /// next start follows it, sees it ended and forgets it again.
  Future<void> _forget(String? uid) async {
    if (uid != null) await _forgetKeptTransfer(uid);
  }

  void _listen(String orderId) {
    _stopListening();
    final listener = _listener;
    _subscription = _watchOrder(orderId)
        .listen((result) => add(_TransferOrderReceived(listener, result)));
  }

  void _stopListening() {
    _listener++;
    _answerTimer?.cancel();
    _answerTimer = null;
    unawaited(_subscription?.cancel());
    _subscription = null;
  }

  /// The account or the followed order changed while waiting, or the bloc
  /// closed.
  bool _isLate(Emitter<WaitingTransferState> emit, int follow) =>
      emit.isDone || follow != _follow;

  @override
  Future<void> close() {
    _stopListening();
    return super.close();
  }
}
