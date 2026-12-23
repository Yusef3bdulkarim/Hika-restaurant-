part of 'transfer_action_bloc.dart';

/// The call a tap makes.
enum TransferActionKind {
  /// `submitReceipt`.
  submit,

  /// `changePayment`.
  change,

  /// `cancelWaitingOrder`.
  cancel,
}

/// Why a call was not made, or did not succeed.
enum TransferActionRefusal {
  /// No connection: known before the call, or the call could not reach the
  /// server.
  offline,

  /// Any other failure. The same tap can be tried again.
  failed,

  /// The restaurant switched the new method off.
  methodOff,

  /// The server does not have the uploaded picture.
  pictureMissing,

  /// Vodafone Cash with no number. No call was made.
  senderMissing,

  /// Vodafone Cash with a number that is not an Egyptian mobile. No call was
  /// made.
  senderInvalid,

  /// An InstaPay name or address over 60 characters. No call was made.
  senderTooLong,
}

sealed class TransferActionState extends Equatable {
  const TransferActionState();

  @override
  List<Object?> get props => [];
}

/// No call runs.
final class TransferActionIdle extends TransferActionState {
  const TransferActionIdle();
}

/// The call of [kind] runs: the page is locked (X22).
final class TransferActionWorking extends TransferActionState {
  const TransferActionWorking(this.kind);

  final TransferActionKind kind;

  @override
  List<Object?> get props => [kind];
}

/// The call of [kind] ended well, or the order did not wait any more: the
/// order itself says what happened. [seq] grows with each end.
final class TransferActionDone extends TransferActionState {
  const TransferActionDone(this.kind, this.seq);

  final TransferActionKind kind;
  final int seq;

  @override
  List<Object?> get props => [kind, seq];
}

/// The tap of [kind] ended with [reason]. The same [reason] twice is two
/// states: [seq] grows with each end.
final class TransferActionRefused extends TransferActionState {
  const TransferActionRefused(this.kind, this.reason, this.seq);

  final TransferActionKind kind;
  final TransferActionRefusal reason;
  final int seq;

  @override
  List<Object?> get props => [kind, reason, seq];
}
