import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/domain/entities/session.dart';
import 'package:hika_app/features/auth/domain/usecases/watch_session.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockWatchSession extends Mock implements WatchSession {}

void main() {
  late _MockWatchSession mockWatchSession;
  late StreamController<Session> sessionController;

  const user = AppUser(uid: 'uid-1', hasProfile: true);
  const userWithoutProfile = AppUser(uid: 'uid-1', hasProfile: false);

  setUp(() {
    mockWatchSession = _MockWatchSession();
    sessionController = StreamController<Session>();
    when(() => mockWatchSession()).thenAnswer((_) => sessionController.stream);
  });

  tearDown(() {
    sessionController.close();
  });

  group('AuthBloc', () {
    test('should start as AuthUnknown', () {
      final bloc = AuthBloc(mockWatchSession);
      expect(bloc.state, const AuthUnknown());
      bloc.close();
    });

    blocTest<AuthBloc, AuthState>(
      'should emit AuthSignedIn when the session has a user',
      build: () => AuthBloc(mockWatchSession),
      act: (bloc) {
        bloc.add(const AuthStarted());
        sessionController.add(const SessionUser(user));
      },
      expect: () => [const AuthSignedIn(user)],
    );

    blocTest<AuthBloc, AuthState>(
      'should emit AuthGuest when the session is null',
      build: () => AuthBloc(mockWatchSession),
      act: (bloc) {
        bloc.add(const AuthStarted());
        sessionController.add(const SessionGuest());
      },
      expect: () => [const AuthGuest()],
    );

    blocTest<AuthBloc, AuthState>(
      'should emit AuthGuest with sessionLost when the session was lost',
      build: () => AuthBloc(mockWatchSession),
      act: (bloc) {
        bloc.add(const AuthStarted());
        sessionController
          ..add(const SessionUser(user))
          ..add(const SessionGuest(lost: true));
      },
      expect: () => [
        const AuthSignedIn(user),
        const AuthGuest(sessionLost: true),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'should emit AuthNeedsPhone when the user has no profile',
      build: () => AuthBloc(mockWatchSession),
      act: (bloc) {
        bloc.add(const AuthStarted());
        sessionController.add(const SessionUser(userWithoutProfile));
      },
      expect: () => [const AuthNeedsPhone(userWithoutProfile)],
    );

    blocTest<AuthBloc, AuthState>(
      'should emit signed in then needs phone then guest when the session changes in that order',
      build: () => AuthBloc(mockWatchSession),
      act: (bloc) {
        bloc.add(const AuthStarted());
        sessionController
          ..add(const SessionUser(user))
          ..add(const SessionUser(userWithoutProfile))
          ..add(const SessionGuest());
      },
      expect: () => [
        const AuthSignedIn(user),
        const AuthNeedsPhone(userWithoutProfile),
        const AuthGuest(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'should follow session changes in order',
      build: () => AuthBloc(mockWatchSession),
      act: (bloc) {
        bloc.add(const AuthStarted());
        sessionController
          ..add(const SessionGuest())
          ..add(const SessionUser(user))
          ..add(const SessionGuest());
      },
      expect: () => [
        const AuthGuest(),
        const AuthSignedIn(user),
        const AuthGuest(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'should emit AuthGuest when the session stream fails',
      build: () => AuthBloc(mockWatchSession),
      act: (bloc) {
        bloc.add(const AuthStarted());
        sessionController.addError(Exception('auth error'));
      },
      expect: () => [const AuthGuest()],
    );

    final authError = Exception('auth error');

    blocTest<AuthBloc, AuthState>(
      'should report the error when the session stream fails',
      build: () => AuthBloc(mockWatchSession),
      act: (bloc) {
        bloc.add(const AuthStarted());
        sessionController.addError(authError);
      },
      errors: () => [authError],
    );

    blocTest<AuthBloc, AuthState>(
      'should keep following the session after a stream error',
      build: () => AuthBloc(mockWatchSession),
      act: (bloc) {
        bloc.add(const AuthStarted());
        sessionController
          ..addError(authError)
          ..add(const SessionUser(user));
      },
      expect: () => [const AuthGuest(), const AuthSignedIn(user)],
    );

    group('AuthProfileCompleted', () {
      blocTest<AuthBloc, AuthState>(
        'should emit AuthSignedIn with a profile when the user needs the phone step',
        build: () => AuthBloc(mockWatchSession),
        seed: () => const AuthNeedsPhone(userWithoutProfile),
        act: (bloc) => bloc.add(const AuthProfileCompleted()),
        expect: () => [const AuthSignedIn(user)],
      );

      blocTest<AuthBloc, AuthState>(
        'should keep the name when the phone step completes',
        build: () => AuthBloc(mockWatchSession),
        seed: () => const AuthNeedsPhone(
          AppUser(uid: 'uid-1', hasProfile: false, name: 'أحمد علي'),
        ),
        act: (bloc) => bloc.add(const AuthProfileCompleted()),
        expect: () => [
          const AuthSignedIn(
            AppUser(uid: 'uid-1', hasProfile: true, name: 'أحمد علي'),
          ),
        ],
      );

      blocTest<AuthBloc, AuthState>(
        'should emit nothing when the session is unknown',
        build: () => AuthBloc(mockWatchSession),
        act: (bloc) => bloc.add(const AuthProfileCompleted()),
        expect: () => <AuthState>[],
      );

      blocTest<AuthBloc, AuthState>(
        'should emit nothing when the user is a guest',
        build: () => AuthBloc(mockWatchSession),
        seed: () => const AuthGuest(),
        act: (bloc) => bloc.add(const AuthProfileCompleted()),
        expect: () => <AuthState>[],
      );

      blocTest<AuthBloc, AuthState>(
        'should emit nothing when the user is already signed in',
        build: () => AuthBloc(mockWatchSession),
        seed: () => const AuthSignedIn(user),
        act: (bloc) => bloc.add(const AuthProfileCompleted()),
        expect: () => <AuthState>[],
      );
    });

    group('AuthSessionLostSeen', () {
      blocTest<AuthBloc, AuthState>(
        'should emit AuthGuest without sessionLost when the session was lost',
        build: () => AuthBloc(mockWatchSession),
        seed: () => const AuthGuest(sessionLost: true),
        act: (bloc) => bloc.add(const AuthSessionLostSeen()),
        expect: () => [const AuthGuest()],
      );

      blocTest<AuthBloc, AuthState>(
        'should show the next lost session when an earlier one was seen',
        build: () => AuthBloc(mockWatchSession),
        act: (bloc) async {
          bloc.add(const AuthStarted());
          sessionController.add(const SessionGuest(lost: true));
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AuthSessionLostSeen());
          await Future<void>.delayed(Duration.zero);
          sessionController
            ..add(const SessionUser(user))
            ..add(const SessionGuest(lost: true));
        },
        expect: () => [
          const AuthGuest(sessionLost: true),
          const AuthGuest(),
          const AuthSignedIn(user),
          const AuthGuest(sessionLost: true),
        ],
      );

      blocTest<AuthBloc, AuthState>(
        'should emit nothing when the user is a guest without a lost session',
        build: () => AuthBloc(mockWatchSession),
        seed: () => const AuthGuest(),
        act: (bloc) => bloc.add(const AuthSessionLostSeen()),
        expect: () => <AuthState>[],
      );

      blocTest<AuthBloc, AuthState>(
        'should emit nothing when the session is unknown',
        build: () => AuthBloc(mockWatchSession),
        act: (bloc) => bloc.add(const AuthSessionLostSeen()),
        expect: () => <AuthState>[],
      );

      blocTest<AuthBloc, AuthState>(
        'should emit nothing when the user is signed in',
        build: () => AuthBloc(mockWatchSession),
        seed: () => const AuthSignedIn(user),
        act: (bloc) => bloc.add(const AuthSessionLostSeen()),
        expect: () => <AuthState>[],
      );

      blocTest<AuthBloc, AuthState>(
        'should emit nothing when the user needs the phone step',
        build: () => AuthBloc(mockWatchSession),
        seed: () => const AuthNeedsPhone(userWithoutProfile),
        act: (bloc) => bloc.add(const AuthSessionLostSeen()),
        expect: () => <AuthState>[],
      );
    });

    group('restart', () {
      late StreamController<Session> latestController;

      setUp(() {
        latestController = StreamController<Session>();
        final streams = [sessionController.stream, latestController.stream];
        when(() => mockWatchSession()).thenAnswer((_) => streams.removeAt(0));
      });

      tearDown(() {
        latestController.close();
      });

      blocTest<AuthBloc, AuthState>(
        'should only follow the latest session stream when AuthStarted is added again',
        build: () => AuthBloc(mockWatchSession),
        act: (bloc) async {
          bloc.add(const AuthStarted());
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AuthStarted());
          await Future<void>.delayed(Duration.zero);
          sessionController.add(
            const SessionUser(AppUser(uid: 'old', hasProfile: true)),
          );
          latestController.add(const SessionUser(user));
        },
        expect: () => [const AuthSignedIn(user)],
      );
    });
  });
}
