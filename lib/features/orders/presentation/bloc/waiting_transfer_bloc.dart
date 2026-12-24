import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/kept_transfer.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_payment.dart';
import '../../domain/entities/receipt.dart';
import '../../domain/usecases/forget_kept_transfer.dart';
import '../../domain/usecases/load_kept_transfer.dart';
import '../../domain/usecases/pick_receipt.dart';
import '../../domain/usecases/recover_receipt.dart';
import '../../domain/usecases/save_kept_transfer.dart';
import '../../domain/usecases/upload_receipt.dart';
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
///
/// The receipt picture is kept on the phone as soon as it is chosen, then
/// uploaded, and the upload outlives the page (X10-X16). A picture that was
/// not uploaded uploads by itself once the order is seen waiting: at the
/// start of the app, and once more when the connection is back.
class WaitingTransferBloc
    extends Bloc<WaitingTransferEvent, WaitingTransferState> {
  WaitingTransferBloc(
    this._loadKeptTransfer,
    this._saveKeptTransfer,
    this._forgetKeptTransfer,
    this._watchOrder,
    this._pickReceipt,
    this._recoverReceipt,
    this._uploadReceipt, {
    this._recheckAfter = const Duration(seconds: 5),
    this._keepSenderAfter = const Duration(milliseconds: 500),
  }) : super(const WaitingTransferState()) {
    on<TransferAccountChanged>(_onAccountChanged);
    on<TransferFollowed>(_onFollowed);
    on<TransferAnswered>(_onAnswered);
    on<TransferPageShown>(_onPageShown);
    on<TransferItemsHandled>(_onItemsHandled);
    on<TransferOnlineChanged>(_onOnlineChanged);
    on<TransferPictureAsked>(_onPictureAsked, transformer: droppable());
    on<TransferUploadRetried>(_onUploadRetried);
    on<TransferPictureMissing>(_onPictureMissing);
    on<TransferSenderChanged>(_onSenderChanged);
    on<_TransferOrderReceived>(_onOrderReceived);
    on<_TransferAnswerChecked>(_onAnswerChecked);
    on<_TransferUploadStepped>(_onUploadStepped);
    on<_TransferSenderDue>(_onSenderDue);
  }

  final LoadKeptTransfer _loadKeptTransfer;
  final SaveKeptTransfer _saveKeptTransfer;
  final ForgetKeptTransfer _forgetKeptTransfer;
  final WatchOrder _watchOrder;
  final PickReceipt _pickReceipt;
  final RecoverReceipt _recoverReceipt;
  final UploadReceipt _uploadReceipt;

  /// How long the order may stay unchanged after a call of the page
  /// succeeded before the listener is started again.
  final Duration _recheckAfter;

  /// How long after the last letter the sender is kept on the phone.
  final Duration _keepSenderAfter;

  bool _online = true;

  /// Grows with each upload started or stopped: a step of an older upload is
  /// ignored.
  int _upload = 0;

  /// Grows with each notice.
  int _notice = 0;

  StreamSubscription<ApiResult<UploadStep>>? _uploading;
  Timer? _senderTimer;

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
    _stopReceipt();
    _keptRead = null;
    emit(WaitingTransferState(uid: uid, isPageShown: state.isPageShown));
    if (uid == null) return;
    final read = _keptRead = _loadKeptTransfer(uid);
    final loaded = await read;
    if (identical(_keptRead, read)) _keptRead = null;
    if (_isLate(emit, follow)) return;
    switch (loaded) {
      // Already kept: it is followed as it is, not saved again. A picture
      // that the system kept while it closed the app takes the place of the
      // kept one before the order is read (X16).
      case ApiSuccess(data: final kept?):
        emit(
          WaitingTransferState(
            uid: uid,
            orderId: kept.orderId,
            isPageShown: state.isPageShown,
            receipt: _receiptOf(kept),
            sender: kept.sender,
          ),
        );
        await _recover(emit, follow);
        if (_isLate(emit, follow)) return;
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
  /// An order that may not be a transfer leaves one that still waits, or is
  /// still on its way, as it is: a cash order found after a restart would
  /// take its card, its picture and its hold over.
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
    if (event.isTransfer != true && _mayWait) return;
    final follow = ++_follow;
    _stopListening();
    _stopReceipt();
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
      // The other transfer now: the picture stays, the sender goes (P2).
      case ApiSuccess(data: final order)
          when order.status == OrderStatus.awaitingReceipt:
        final dropsSender =
            _isOtherTransfer(state.order, order) && state.sender.isNotEmpty;
        emit(
          state.copyWith(
            order: order,
            load: TransferLoad.ready,
            sender: dropsSender ? '' : null,
          ),
        );
        if (state.receipt case ReceiptUploading(:final picture)
            when _uploading == null) {
          _uploadPicture(picture, emit);
        }
        if (dropsSender) {
          _senderTimer?.cancel();
          await _keep();
        }
      case ApiSuccess(data: final order):
        await _end(order, emit);
      case ApiFailure(failure: NetworkFailure()):
        if (state.order == null) {
          emit(state.copyWith(load: TransferLoad.offline));
        }
      // Not on the server: nothing to wait for, the kept data goes.
      case ApiFailure(failure: NotFoundFailure()):
        _stopListening();
        _stopReceipt();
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
    _stopReceipt();
    final receipt = switch (state.receipt) {
      ReceiptUploading(:final picture) => ReceiptFailed(picture),
      final other => other,
    };
    emit(
      state.copyWith(
        order: order,
        load: TransferLoad.ready,
        end: end,
        receipt: receipt,
      ),
    );
    if (end is! TransferHoldOver) await _forget(state.uid);
  }

  /// A failed forget shows nothing: the order stays on the phone, and the
  /// next start follows it, sees it ended and forgets it again.
  Future<void> _forget(String? uid) async {
    if (uid != null) await _forgetKeptTransfer(uid);
  }

  /// The connection is back: a failed upload is tried once more by itself
  /// (X14).
  void _onOnlineChanged(
    TransferOnlineChanged event,
    Emitter<WaitingTransferState> emit,
  ) {
    final isBack = event.online && !_online;
    _online = event.online;
    if (!isBack || !_isWaiting) return;
    if (state.receipt case ReceiptFailed(:final picture)) {
      _uploadPicture(picture, emit);
    }
  }

  /// One picker at a time. Closed with no picture → no change (X11). A
  /// problem leaves a picture in the box, with a notice (X13).
  Future<void> _onPictureAsked(
    TransferPictureAsked event,
    Emitter<WaitingTransferState> emit,
  ) async {
    if (state.orderId == null || state.end != null) return;
    final follow = _follow;
    final picked = await _pickReceipt(event.source);
    if (_isLate(emit, follow) || state.end != null) return;
    switch (picked) {
      case ApiSuccess(data: final picture?):
        await _choose(picture, emit);
      case ApiSuccess(data: null):
        return;
      case ApiFailure(
        failure: ValidationFailure(fieldErrors: {'picture': 'bad'}),
      ):
        _showProblem(ReceiptProblem.badFile, emit);
      case ApiFailure(
        failure: ValidationFailure(fieldErrors: {'camera': 'denied'}),
      ):
        _showProblem(ReceiptProblem.cameraDenied, emit);
      case ApiFailure():
        _notify(switch (event.source) {
          ReceiptSource.camera => ReceiptNoticeKind.cameraFailed,
          ReceiptSource.gallery => ReceiptNoticeKind.galleryFailed,
        }, emit);
    }
  }

  /// A new try under a new name.
  void _onUploadRetried(
    TransferUploadRetried event,
    Emitter<WaitingTransferState> emit,
  ) {
    if (state.receipt case ReceiptFailed(:final picture)) {
      _uploadPicture(picture, emit);
    }
  }

  /// The server has no uploaded picture: it can be uploaded again.
  Future<void> _onPictureMissing(
    TransferPictureMissing event,
    Emitter<WaitingTransferState> emit,
  ) async {
    if (state.end != null) return;
    if (state.receipt case ReceiptUploaded(:final picture)) {
      emit(state.copyWith(receipt: ReceiptFailed(picture)));
      await _keep();
    }
  }

  /// The sender is in the state at once, and kept on the phone once the
  /// customer stopped typing.
  void _onSenderChanged(
    TransferSenderChanged event,
    Emitter<WaitingTransferState> emit,
  ) {
    if (state.orderId == null || state.end != null) return;
    emit(state.copyWith(sender: event.text));
    _senderTimer?.cancel();
    final follow = _follow;
    _senderTimer = Timer(
      _keepSenderAfter,
      () => add(_TransferSenderDue(follow)),
    );
  }

  Future<void> _onSenderDue(
    _TransferSenderDue event,
    Emitter<WaitingTransferState> emit,
  ) async {
    if (event.follow != _follow) return;
    await _keep();
  }

  Future<void> _onUploadStepped(
    _TransferUploadStepped event,
    Emitter<WaitingTransferState> emit,
  ) async {
    if (event.upload != _upload) return;
    final receipt = state.receipt;
    if (receipt is! ReceiptUploading) return;
    final picture = receipt.picture;
    switch (event.result) {
      case ApiSuccess(data: UploadProgress(:final fraction)):
        emit(state.copyWith(receipt: ReceiptUploading(picture, fraction)));
      case ApiSuccess(data: UploadDone(:final file)):
        _stopUpload();
        emit(state.copyWith(receipt: ReceiptUploaded(picture, file)));
        await _keep();
      // The phone cleared the picture: the box is empty again, with no
      // error (X15).
      case ApiFailure(
        failure: ValidationFailure(fieldErrors: {'picture': 'bad'}),
      ):
        _stopUpload();
        emit(state.copyWith(receipt: const ReceiptEmpty()));
        await _keep();
      // A hold that ended meanwhile is told by the order itself.
      case ApiFailure():
        _stopUpload();
        emit(state.copyWith(receipt: ReceiptFailed(picture)));
    }
  }

  /// The picture the system kept while it closed the app, if any (X16). A
  /// bad one is told as a bad choice; any other failure leaves the box as it
  /// was kept.
  Future<void> _recover(Emitter<WaitingTransferState> emit, int follow) async {
    final recovered = await _recoverReceipt(const NoParams());
    if (_isLate(emit, follow)) return;
    switch (recovered) {
      case ApiSuccess(data: final picture?):
        await _choose(picture, emit);
      case ApiSuccess(data: null):
        return;
      case ApiFailure(
        failure: ValidationFailure(fieldErrors: {'picture': 'bad'}),
      ):
        _showProblem(ReceiptProblem.badFile, emit);
      case ApiFailure():
        return;
    }
  }

  /// [picture] takes the place of the one in the box (X13): it is kept on
  /// the phone, then uploaded.
  Future<void> _choose(
    ReceiptPicture picture,
    Emitter<WaitingTransferState> emit,
  ) async {
    _stopUpload();
    emit(
      state.copyWith(
        receipt: _online
            ? ReceiptUploading(picture, 0)
            : ReceiptFailed(picture),
      ),
    );
    final kept = _keep();
    if (_online) _uploadPicture(picture, emit);
    await kept;
  }

  /// Uploads [picture] under a new name. Known offline: failed at once, with
  /// no call. Before the order is seen waiting the upload only waits: the
  /// order starts it.
  void _uploadPicture(
    ReceiptPicture picture,
    Emitter<WaitingTransferState> emit,
  ) {
    if (state.end != null) return;
    _stopUpload();
    if (!_online) {
      emit(state.copyWith(receipt: ReceiptFailed(picture)));
      return;
    }
    emit(state.copyWith(receipt: ReceiptUploading(picture, 0)));
    final uid = state.uid;
    final orderId = state.orderId;
    if (uid == null || orderId == null || !_isWaiting) return;
    final upload = _upload;
    _uploading = _uploadReceipt((uid: uid, orderId: orderId, picture: picture))
        .listen((result) => add(_TransferUploadStepped(upload, result)));
  }

  /// On an empty box the [problem] shows in it. A picture in the box stays,
  /// with a notice.
  void _showProblem(
    ReceiptProblem problem,
    Emitter<WaitingTransferState> emit,
  ) {
    switch (state.receipt) {
      case ReceiptEmpty():
        emit(state.copyWith(receipt: ReceiptEmpty(problem: problem)));
      case ReceiptUploading() || ReceiptUploaded() || ReceiptFailed():
        _notify(switch (problem) {
          ReceiptProblem.badFile => ReceiptNoticeKind.badFile,
          ReceiptProblem.cameraDenied => ReceiptNoticeKind.cameraDenied,
        }, emit);
    }
  }

  void _notify(ReceiptNoticeKind kind, Emitter<WaitingTransferState> emit) {
    emit(state.copyWith(notice: ReceiptNotice(++_notice, kind)));
  }

  /// Keeps the followed order with its picture and sender on the phone
  /// (X4). Not once the order ended: its kept data goes, or waits for its
  /// items. A failed save shows nothing: only a restart would lose it.
  Future<void> _keep() async {
    final uid = state.uid;
    final orderId = state.orderId;
    if (uid == null || orderId == null || state.end != null) return;
    final (picture, file) = switch (state.receipt) {
      ReceiptEmpty() => (null, null),
      ReceiptUploading(:final picture) ||
      ReceiptFailed(:final picture) => (picture, null),
      ReceiptUploaded(:final picture, :final file) => (picture, file),
    };
    await _saveKeptTransfer((
      uid: uid,
      kept: KeptTransfer(
        orderId: orderId,
        picture: picture,
        file: file,
        sender: state.sender,
      ),
    ));
  }

  /// The box as the phone kept it. A picture that was not uploaded waits to
  /// upload until the order is seen waiting (X14).
  static ReceiptState _receiptOf(KeptTransfer kept) => switch (kept) {
    KeptTransfer(picture: null) => const ReceiptEmpty(),
    KeptTransfer(:final picture?, :final file?) => ReceiptUploaded(
      picture,
      file,
    ),
    KeptTransfer(:final picture?) => ReceiptUploading(picture, 0),
  };

  /// Whether the order went from one transfer method to the other.
  static bool _isOtherTransfer(Order? before, Order after) => switch ((
    before?.payment,
    after.payment,
  )) {
    (TransferPayment(method: final was), TransferPayment(method: final now)) =>
      was != now,
    _ => false,
  };

  bool get _isWaiting =>
      state.end == null && state.order?.status == OrderStatus.awaitingReceipt;

  /// A followed order that waits, or whose first answer has not come yet.
  bool get _mayWait =>
      _isWaiting ||
      (state.orderId != null &&
          state.end == null &&
          state.order == null &&
          state.load != TransferLoad.failed);

  void _stopUpload() {
    _upload++;
    unawaited(_uploading?.cancel());
    _uploading = null;
  }

  /// The upload stops and a sender not kept yet is dropped.
  void _stopReceipt() {
    _stopUpload();
    _senderTimer?.cancel();
    _senderTimer = null;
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
    _stopReceipt();
    return super.close();
  }
}
