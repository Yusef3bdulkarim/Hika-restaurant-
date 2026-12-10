import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:hika_app/features/auth/presentation/bloc/sign_in_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockSignInWithGoogle extends Mock implements SignInWithGoogle {}

void main() {
  late _MockSignInWithGoogle mockSignInWithGoogle;

  setUpAll(() {
    registerFallbackValue(const NoParams());
  });

  setUp(() {
    mockSignInWithGoogle = _MockSignInWithGoogle();
  });

  void stubResult(ApiResult<String> result) {
    when(() => mockSignInWithGoogle(any())).thenAnswer((_) async => result);
  }

  group('SignInBloc', () {
    test('should start in SignInIdle when created', () {
      final bloc = SignInBloc(mockSignInWithGoogle);

      expect(bloc.state, const SignInIdle());

      bloc.close();
    });

    group('SignInWithGooglePressed', () {
      blocTest<SignInBloc, SignInState>(
        'should emit loading then succeeded when sign-in succeeds',
        build: () {
          stubResult(const ApiSuccess('uid-1'));
          return SignInBloc(mockSignInWithGoogle);
        },
        act: (bloc) => bloc.add(const SignInWithGooglePressed()),
        expect: () => const [SignInLoading(), SignInSucceeded('uid-1')],
        verify: (_) {
          verify(() => mockSignInWithGoogle(any())).called(1);
        },
      );

      blocTest<SignInBloc, SignInState>(
        'should emit loading then idle when the user cancels',
        build: () {
          stubResult(const ApiFailure<String>(CancelledFailure()));
          return SignInBloc(mockSignInWithGoogle);
        },
        act: (bloc) => bloc.add(const SignInWithGooglePressed()),
        expect: () => const [SignInLoading(), SignInIdle()],
      );

      blocTest<SignInBloc, SignInState>(
        'should emit loading then offline when the network fails',
        build: () {
          stubResult(const ApiFailure<String>(NetworkFailure()));
          return SignInBloc(mockSignInWithGoogle);
        },
        act: (bloc) => bloc.add(const SignInWithGooglePressed()),
        expect: () => const [
          SignInLoading(),
          SignInFailed(SignInError.offline),
        ],
      );

      blocTest<SignInBloc, SignInState>(
        'should emit loading then error when the server fails',
        build: () {
          stubResult(const ApiFailure<String>(ServerFailure()));
          return SignInBloc(mockSignInWithGoogle);
        },
        act: (bloc) => bloc.add(const SignInWithGooglePressed()),
        expect: () => const [SignInLoading(), SignInFailed(SignInError.error)],
      );

      blocTest<SignInBloc, SignInState>(
        'should emit loading then error when sign-in is rate limited',
        build: () {
          stubResult(const ApiFailure<String>(RateLimitFailure()));
          return SignInBloc(mockSignInWithGoogle);
        },
        act: (bloc) => bloc.add(const SignInWithGooglePressed()),
        expect: () => const [SignInLoading(), SignInFailed(SignInError.error)],
      );

      blocTest<SignInBloc, SignInState>(
        'should ignore a second tap when a sign-in is still loading',
        build: () {
          final pending = Completer<ApiResult<String>>();
          when(() => mockSignInWithGoogle(any()))
              .thenAnswer((_) => pending.future);
          addTearDown(() => pending.complete(const ApiSuccess('uid-1')));
          return SignInBloc(mockSignInWithGoogle);
        },
        act: (bloc) async {
          bloc.add(const SignInWithGooglePressed());
          await Future<void>.delayed(Duration.zero);
          bloc.add(const SignInWithGooglePressed());
        },
        expect: () => const [SignInLoading()],
        verify: (_) {
          verify(() => mockSignInWithGoogle(any())).called(1);
        },
      );

      blocTest<SignInBloc, SignInState>(
        'should sign in again when the user retries after a failure',
        build: () {
          final results = [
            const ApiFailure<String>(NetworkFailure()),
            const ApiSuccess('uid-1'),
          ];
          when(() => mockSignInWithGoogle(any()))
              .thenAnswer((_) async => results.removeAt(0));
          return SignInBloc(mockSignInWithGoogle);
        },
        act: (bloc) async {
          bloc.add(const SignInWithGooglePressed());
          await Future<void>.delayed(Duration.zero);
          bloc.add(const SignInWithGooglePressed());
        },
        expect: () => const [
          SignInLoading(),
          SignInFailed(SignInError.offline),
          SignInLoading(),
          SignInSucceeded('uid-1'),
        ],
        verify: (_) {
          verify(() => mockSignInWithGoogle(any())).called(2);
        },
      );
    });

    group('SignInHandOffTimedOut', () {
      blocTest<SignInBloc, SignInState>(
        'should emit error when the sign-in succeeded',
        build: () => SignInBloc(mockSignInWithGoogle),
        seed: () => const SignInSucceeded('uid-1'),
        act: (bloc) => bloc.add(const SignInHandOffTimedOut()),
        expect: () => const [SignInFailed(SignInError.error)],
      );

      blocTest<SignInBloc, SignInState>(
        'should emit nothing when idle',
        build: () => SignInBloc(mockSignInWithGoogle),
        act: (bloc) => bloc.add(const SignInHandOffTimedOut()),
        expect: () => const <SignInState>[],
      );

      blocTest<SignInBloc, SignInState>(
        'should emit nothing when loading',
        build: () => SignInBloc(mockSignInWithGoogle),
        seed: () => const SignInLoading(),
        act: (bloc) => bloc.add(const SignInHandOffTimedOut()),
        expect: () => const <SignInState>[],
      );

      blocTest<SignInBloc, SignInState>(
        'should emit nothing when the sign-in already failed',
        build: () => SignInBloc(mockSignInWithGoogle),
        seed: () => const SignInFailed(SignInError.offline),
        act: (bloc) => bloc.add(const SignInHandOffTimedOut()),
        expect: () => const <SignInState>[],
      );
    });
  });
}
