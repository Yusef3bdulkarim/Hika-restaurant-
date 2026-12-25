import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/order_payment.dart';
import '../../domain/usecases/cancel_waiting_order.dart';
import '../../domain/usecases/change_payment.dart';
import '../../domain/usecases/submit_receipt.dart';
import '../../domain/utils/check_sender.dart';

part 'transfer_action_event.dart';
part 'transfer_action_state.dart';

/// Sends the receipt, changes the method or cancels a waiting order: one call
/// at a time, each with a clear end. One bloc for the transfer page, or for a
/// sheet.
///
/// The sender is checked first, so its error shows with or without a
/// connection (X20). Known offline → no call. A refusal because the order
/// does not wait any more is [TransferActionDone]: the order itself says what
/// happened (X23, X25, X31).
class TransferActionBloc
    extends Bloc<TransferActionEvent, TransferActionState> {
  TransferActionBloc(
    this._submitReceipt,
    this._changePayment,
    this._cancelWaitingOrder,
  ) : super(const TransferActionIdle()) {
    on<TransferActionOnlineChanged>(_onOnlineChanged);
    // One handler for the three taps, so a tap of another kind is dropped too.
    on<_TransferActionAsked>(_onAsked, transformer: droppable());
  }

  final SubmitReceipt _submitReceipt;
  final ChangePayment _changePayment;
  final CancelWaitingOrder _cancelWaitingOrder;

  /// Unknown counts as online until the page says otherwise.
  bool _online = true;

  /// Grows with each end.
  int _seq = 0;

  void _onOnlineChanged(
    TransferActionOnlineChanged event,
    Emitter<TransferActionState> emit,
  ) {
    _online = event.online;
  }

  Future<void> _onAsked(
    _TransferActionAsked event,
    Emitter<TransferActionState> emit,
  ) async {
    final kind = switch (event) {
      TransferSubmitted() => TransferActionKind.submit,
      TransferMethodChanged() => TransferActionKind.change,
      TransferCancelled() => TransferActionKind.cancel,
    };
    String? sender;
    if (event case TransferSubmitted(:final method, sender: final typed)) {
      final TransferActionRefusal? refusal;
      switch (checkSender(method, typed)) {
        case SenderOk(:final value):
          sender = value;
          refusal = null;
        case SenderMissing():
          refusal = TransferActionRefusal.senderMissing;
        case SenderInvalid():
          refusal = TransferActionRefusal.senderInvalid;
        case SenderTooLong():
          refusal = TransferActionRefusal.senderTooLong;
      }
      if (refusal != null) {
        emit(TransferActionRefused(kind, refusal, ++_seq));
        return;
      }
    }
    if (!_online) {
      emit(TransferActionRefused(kind, TransferActionRefusal.offline, ++_seq));
      return;
    }
    emit(TransferActionWorking(kind));
    final result = await switch (event) {
      TransferSubmitted(:final orderId, :final file) => _submitReceipt((
        orderId: orderId,
        file: file,
        sender: sender,
      )),
      TransferMethodChanged(:final orderId, :final method) => _changePayment((
        orderId: orderId,
        method: method,
      )),
      TransferCancelled(:final orderId) => _cancelWaitingOrder(orderId),
    };
    emit(switch (result) {
      ApiSuccess() => TransferActionDone(kind, ++_seq),
      ApiFailure(:final failure) => switch (_refusalOf(failure)) {
        null => TransferActionDone(kind, ++_seq),
        final reason => TransferActionRefused(kind, reason, ++_seq),
      },
    });
  }

  /// Null when the order does not wait any more: that is an end, not a
  /// refusal.
  static TransferActionRefusal? _refusalOf(Failure failure) =>
      switch (failure) {
        ValidationFailure(fieldErrors: {'order': 'notWaiting'}) => null,
        ValidationFailure(fieldErrors: {'method': 'off'}) =>
          TransferActionRefusal.methodOff,
        ValidationFailure(fieldErrors: {'picture': 'missing'}) =>
          TransferActionRefusal.pictureMissing,
        NetworkFailure() => TransferActionRefusal.offline,
        _ => TransferActionRefusal.failed,
      };
}
