import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/entities/session.dart';
import '../../domain/usecases/watch_session.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// App-wide session state. Registered as a lazy singleton and started once
/// from `App`.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._watchSession) : super(const AuthUnknown()) {
    on<AuthStarted>(_onStarted, transformer: restartable());
    on<AuthProfileCompleted>(_onProfileCompleted);
    on<AuthSessionLostSeen>(_onSessionLostSeen);
  }

  final WatchSession _watchSession;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    await emit.forEach<Session>(
      _watchSession(),
      onData: (session) => switch (session) {
        SessionGuest(:final lost) => AuthGuest(sessionLost: lost),
        SessionUser(:final user) when user.hasProfile => AuthSignedIn(user),
        SessionUser(:final user) => AuthNeedsPhone(user),
      },
      // Firebase keeps the user on disk, so the next start restores it.
      // Guest browsing is the safe fallback and never blocks the splash.
      // The error is still reported so it is not lost.
      onError: (error, stackTrace) {
        addError(error, stackTrace);
        return const AuthGuest();
      },
    );
  }

  /// Only a user who still needs the phone step can complete it; in any other
  /// state the event is stale and ignored.
  void _onProfileCompleted(
    AuthProfileCompleted event,
    Emitter<AuthState> emit,
  ) {
    if (state case AuthNeedsPhone(:final user)) {
      emit(
        AuthSignedIn(AppUser(uid: user.uid, hasProfile: true, name: user.name)),
      );
    }
  }

  /// Only a lost session is cleared; in any other state the event is stale
  /// and ignored.
  void _onSessionLostSeen(AuthSessionLostSeen event, Emitter<AuthState> emit) {
    if (state case AuthGuest(sessionLost: true)) emit(const AuthGuest());
  }
}
