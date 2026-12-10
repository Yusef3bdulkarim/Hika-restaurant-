part of 'phone_bloc.dart';

sealed class PhoneEvent extends Equatable {
  const PhoneEvent();

  @override
  List<Object?> get props => [];
}

/// The user changed the number: hides the current error.
final class PhoneEdited extends PhoneEvent {
  const PhoneEdited();
}

/// Save and back share one handler so they can never run together.
sealed class _PhoneAction extends PhoneEvent {
  const _PhoneAction();
}

final class PhoneSubmitted extends _PhoneAction {
  const PhoneSubmitted(this.raw);

  /// The number as typed, before any check or normalizing.
  final String raw;

  @override
  List<Object?> get props => [raw];
}

/// Back on the Phone page signs the user out.
final class PhoneBackPressed extends _PhoneAction {
  const PhoneBackPressed();
}
