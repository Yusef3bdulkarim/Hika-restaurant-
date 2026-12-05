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

  const user = AppUser(uid: 'uid-1');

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
  });
}
