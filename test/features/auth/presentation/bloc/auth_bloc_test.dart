import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/domain/usecases/watch_session.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockWatchSession extends Mock implements WatchSession {}

void main() {
  late _MockWatchSession mockWatchSession;
  late StreamController<AppUser?> sessionController;

  const user = AppUser(uid: 'uid-1', hasProfile: true);
  const userWithoutProfile = AppUser(uid: 'uid-1', hasProfile: false);

  setUp(() {
    mockWatchSession = _MockWatchSession();
    sessionController = StreamController<AppUser?>();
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
        sessionController.add(user);
      },
      expect: () => [const AuthSignedIn(user)],
    );

    blocTest<AuthBloc, AuthState>(
      'should emit AuthGuest when the session is null',
      build: () => AuthBloc(mockWatchSession),
      act: (bloc) {
        bloc.add(const AuthStarted());
        sessionController.add(null);
      },
      expect: () => [const AuthGuest()],
    );

    blocTest<AuthBloc, AuthState>(
      'should emit AuthNeedsPhone when the user has no profile',
      build: () => AuthBloc(mockWatchSession),
      act: (bloc) {
        bloc.add(const AuthStarted());
        sessionController.add(userWithoutProfile);
      },
      expect: () => [const AuthNeedsPhone(userWithoutProfile)],
    );

    blocTest<AuthBloc, AuthState>(
      'should emit signed in then needs phone then guest when the session changes in that order',
      build: () => AuthBloc(mockWatchSession),
      act: (bloc) {
        bloc.add(const AuthStarted());
        sessionController
          ..add(user)
          ..add(userWithoutProfile)
          ..add(null);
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
          ..add(null)
          ..add(user)
          ..add(null);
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
          ..add(user);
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

    group('restart', () {
      late StreamController<AppUser?> latestController;

      setUp(() {
        latestController = StreamController<AppUser?>();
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
          sessionController.add(const AppUser(uid: 'old', hasProfile: true));
          latestController.add(user);
        },
        expect: () => [const AuthSignedIn(user)],
      );
    });
  });
}
