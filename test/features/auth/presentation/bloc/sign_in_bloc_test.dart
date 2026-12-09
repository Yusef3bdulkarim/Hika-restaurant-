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

  void stubResult(ApiResult<void> result) {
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
          stubResult(const ApiSuccess<void>(null));
          return SignInBloc(mockSignInWithGoogle);
        },
        act: (bloc) => bloc.add(const SignInWithGooglePressed()),
        expect: () => const [SignInLoading(), SignInSucceeded()],
        verify: (_) {
          verify(() => mockSignInWithGoogle(any())).called(1);
        },
      );

      blocTest<SignInBloc, SignInState>(
        'should emit loading then idle when the user cancels',
        build: () {
          stubResult(const ApiFailure<void>(CancelledFailure()));
          return SignInBloc(mockSignInWithGoogle);
        },
        act: (bloc) => bloc.add(const SignInWithGooglePressed()),
        expect: () => const [SignInLoading(), SignInIdle()],
      );

      blocTest<SignInBloc, SignInState>(
        'should emit loading then offline when the network fails',
        build: () {
          stubResult(const ApiFailure<void>(NetworkFailure()));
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
          stubResult(const ApiFailure<void>(ServerFailure()));
          return SignInBloc(mockSignInWithGoogle);
        },
        act: (bloc) => bloc.add(const SignInWithGooglePressed()),
        expect: () => const [SignInLoading(), SignInFailed(SignInError.error)],
      );

      blocTest<SignInBloc, SignInState>(
        'should emit loading then error when sign-in is rate limited',
        build: () {
          stubResult(const ApiFailure<void>(RateLimitFailure()));
          return SignInBloc(mockSignInWithGoogle);
        },
        act: (bloc) => bloc.add(const SignInWithGooglePressed()),
        expect: () => const [SignInLoading(), SignInFailed(SignInError.error)],
      );

      blocTest<SignInBloc, SignInState>(
        'should ignore a second tap when a sign-in is still loading',
        build: () {
          final pending = Completer<ApiResult<void>>();
          when(() => mockSignInWithGoogle(any()))
              .thenAnswer((_) => pending.future);
          addTearDown(() => pending.complete(const ApiSuccess<void>(null)));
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
            const ApiFailure<void>(NetworkFailure()),
            const ApiSuccess<void>(null),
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
          SignInSucceeded(),
        ],
        verify: (_) {
          verify(() => mockSignInWithGoogle(any())).called(2);
        },
      );
    });
  });
}
