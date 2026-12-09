import 'package:equatable/equatable.dart';

/// Typed error passed from the data layer up to presentation.
/// Carries no message: presentation maps each type to an l10n key.
/// Unknown errors are mapped to [ServerFailure].
sealed class Failure extends Equatable {
  const Failure();

  @override
  List<Object?> get props => [];
}

final class ServerFailure extends Failure {
  const ServerFailure();
}

final class NetworkFailure extends Failure {
  const NetworkFailure();
}

final class CacheFailure extends Failure {
  const CacheFailure();
}

final class PermissionFailure extends Failure {
  const PermissionFailure();
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure();
}

/// An external app (store, dialer) could not be opened, or there was no
/// valid target to open.
final class LaunchFailure extends Failure {
  const LaunchFailure();
}

/// The user closed a flow on purpose (e.g. the Google account chooser).
/// Not an error: presentation shows no message.
final class CancelledFailure extends Failure {
  const CancelledFailure();
}

final class RateLimitFailure extends Failure {
  const RateLimitFailure({this.retryAfter});

  final Duration? retryAfter;

  @override
  List<Object?> get props => [retryAfter];
}

/// [fieldErrors] maps a field key to an error code, e.g. `'email': 'invalid'`.
final class ValidationFailure extends Failure {
  const ValidationFailure(this.fieldErrors);

  final Map<String, String> fieldErrors;

  @override
  List<Object?> get props => [fieldErrors];
}
