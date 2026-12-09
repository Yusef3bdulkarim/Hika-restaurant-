import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:hika_app/features/auth/domain/signup/signup_rules.dart';
import 'package:hika_app/features/auth/domain/usecases/create_account.dart';
import 'package:hika_app/features/auth/domain/usecases/sign_in_with_email.dart';
import 'package:hika_app/features/auth/presentation/bloc/signup_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockCreateAccount extends Mock implements CreateAccount {}

class _MockSignInWithEmail extends Mock implements SignInWithEmail {}

const SignupInput _input = (
  firstName: 'Ali',
  lastName: 'Hassan',
  email: ' Ali@Hika.com ',
  phone: '01012345678',
  password: 'pass1234',
);

const _loading = SignupState(status: SignupStatus.loading);
const _created = SignupState(
  status: SignupStatus.loading,
  accountCreated: true,
);

void main() {
  late _MockCreateAccount mockCreateAccount;
  late _MockSignInWithEmail mockSignIn;

  setUpAll(() {
    registerFallbackValue(_input);
    registerFallbackValue((email: '', password: ''));
  });

  setUp(() {
    mockCreateAccount = _MockCreateAccount();
    mockSignIn = _MockSignInWithEmail();
  });

  SignupBloc buildBloc() => SignupBloc(mockCreateAccount, mockSignIn);

  void stubCreate(ApiResult<void> result) =>
      when(() => mockCreateAccount(any())).thenAnswer((_) async => result);

  void stubSignIn(ApiResult<void> result) =>
      when(() => mockSignIn(any())).thenAnswer((_) async => result);

  group('SignupBloc', () {
    test('should start idle with no errors and no strength', () {
      final bloc = buildBloc();
      expect(bloc.state, const SignupState());
      bloc.close();
    });

    group('SignupSubmitted', () {
      blocTest<SignupBloc, SignupState>(
        'should create the account then sign in and emit success when both '
        'succeed',
        setUp: () {
          stubCreate(const ApiSuccess(null));
          stubSignIn(const ApiSuccess(null));
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
        expect: () => const [
          _loading,
          _created,
          SignupState(status: SignupStatus.success, accountCreated: true),
        ],
        verify: (_) {
          verify(() => mockCreateAccount(_input)).called(1);
          verify(
            () => mockSignIn((email: _input.email, password: _input.password)),
          ).called(1);
        },
      );

      blocTest<SignupBloc, SignupState>(
        'should show field errors and not sign in when the input is invalid',
        setUp: () => stubCreate(
          const ApiFailure(
            ValidationFailure({'lastName': 'tooShort', 'email': 'invalid'}),
          ),
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
        expect: () => const [
          _loading,
          SignupState(
            fieldErrors: {
              SignupField.lastName: SignupFieldError.tooShort,
              SignupField.email: SignupFieldError.invalid,
            },
          ),
        ],
        verify: (_) => verifyNever(() => mockSignIn(any())),
      );

      blocTest<SignupBloc, SignupState>(
        'should show exists on the field when the server says it is taken',
        setUp: () => stubCreate(
          const ApiFailure(ValidationFailure({'phone': 'exists'})),
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
        expect: () => const [
          _loading,
          SignupState(
            fieldErrors: {SignupField.phone: SignupFieldError.exists},
          ),
        ],
      );

      blocTest<SignupBloc, SignupState>(
        'should emit error when a validation key is unknown',
        setUp: () => stubCreate(
          const ApiFailure(
            ValidationFailure({'email': 'invalid', 'age': 'invalid'}),
          ),
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
        expect: () => const [_loading, SignupState(status: SignupStatus.error)],
      );

      blocTest<SignupBloc, SignupState>(
        'should emit error when a validation code is unknown',
        setUp: () => stubCreate(
          const ApiFailure(ValidationFailure({'email': 'blocked'})),
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
        expect: () => const [_loading, SignupState(status: SignupStatus.error)],
      );

      blocTest<SignupBloc, SignupState>(
        'should emit error when the validation failure has no fields',
        setUp: () => stubCreate(const ApiFailure(ValidationFailure({}))),
        build: buildBloc,
        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
        expect: () => const [_loading, SignupState(status: SignupStatus.error)],
      );

      blocTest<SignupBloc, SignupState>(
        'should emit offline when creating the account has no network',
        setUp: () => stubCreate(const ApiFailure(NetworkFailure())),
        build: buildBloc,
        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
        expect: () => const [
          _loading,
          SignupState(status: SignupStatus.offline),
        ],
        verify: (_) => verifyNever(() => mockSignIn(any())),
      );

      blocTest<SignupBloc, SignupState>(
        'should emit error when creating the account fails on the server',
        setUp: () => stubCreate(const ApiFailure(RateLimitFailure())),
        build: buildBloc,
        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
        expect: () => const [_loading, SignupState(status: SignupStatus.error)],
      );

      blocTest<SignupBloc, SignupState>(
        'should keep accountCreated and emit error when sign-in fails after '
        'the account is created',
        setUp: () {
          stubCreate(const ApiSuccess(null));
          stubSignIn(const ApiFailure(ServerFailure()));
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
        expect: () => const [
          _loading,
          _created,
          SignupState(status: SignupStatus.error, accountCreated: true),
        ],
      );

      blocTest<SignupBloc, SignupState>(
        'should emit offline with accountCreated when sign-in has no network',
        setUp: () {
          stubCreate(const ApiSuccess(null));
          stubSignIn(const ApiFailure(NetworkFailure()));
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
        expect: () => const [
          _loading,
          _created,
          SignupState(status: SignupStatus.offline, accountCreated: true),
        ],
      );

      blocTest<SignupBloc, SignupState>(
        'should only sign in when retrying after the account was created',
        setUp: () => stubSignIn(const ApiSuccess(null)),
        build: buildBloc,
        seed: () =>
            const SignupState(status: SignupStatus.error, accountCreated: true),
        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
        expect: () => const [
          _created,
          SignupState(status: SignupStatus.success, accountCreated: true),
        ],
        verify: (_) {
          verifyNever(() => mockCreateAccount(any()));
          verify(() => mockSignIn(any())).called(1);
        },
      );

      blocTest<SignupBloc, SignupState>(
        'should clear the old field errors and keep the strength when '
        'submitting again',
        setUp: () {
          stubCreate(const ApiSuccess(null));
          stubSignIn(const ApiSuccess(null));
        },
        build: buildBloc,
        seed: () => const SignupState(
          fieldErrors: {SignupField.email: SignupFieldError.exists},
          strength: PasswordStrength.strong,
        ),
        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
        expect: () => const [
          SignupState(
            status: SignupStatus.loading,
            strength: PasswordStrength.strong,
          ),
          SignupState(
            status: SignupStatus.loading,
            strength: PasswordStrength.strong,
            accountCreated: true,
          ),
          SignupState(
            status: SignupStatus.success,
            strength: PasswordStrength.strong,
            accountCreated: true,
          ),
        ],
      );

      final pendingCreate = Completer<ApiResult<void>>();
      blocTest<SignupBloc, SignupState>(
        'should drop a second submit when the first is still running',
        setUp: () =>
            when(() => mockCreateAccount(any()))
                .thenAnswer((_) => pendingCreate.future),
        build: buildBloc,
        act: (bloc) async {
          bloc
            ..add(const SignupSubmitted(_input))
            ..add(const SignupSubmitted(_input));
          await Future<void>.delayed(Duration.zero);
          pendingCreate.complete(const ApiFailure(ServerFailure()));
        },
        expect: () => const [_loading, SignupState(status: SignupStatus.error)],
        verify: (_) => verify(() => mockCreateAccount(any())).called(1),
      );
    });

    group('SignupFieldEdited', () {
      blocTest<SignupBloc, SignupState>(
        'should clear only the edited field error when that field has one',
        build: buildBloc,
        seed: () => const SignupState(
          fieldErrors: {
            SignupField.email: SignupFieldError.exists,
            SignupField.phone: SignupFieldError.invalid,
          },
        ),
        act: (bloc) => bloc.add(const SignupFieldEdited(SignupField.email)),
        expect: () => const [
          SignupState(
            fieldErrors: {SignupField.phone: SignupFieldError.invalid},
          ),
        ],
      );

      blocTest<SignupBloc, SignupState>(
        'should emit nothing when the edited field has no error',
        build: buildBloc,
        seed: () => const SignupState(
          fieldErrors: {SignupField.phone: SignupFieldError.invalid},
        ),
        act: (bloc) => bloc.add(const SignupFieldEdited(SignupField.firstName)),
        expect: () => const <SignupState>[],
      );
    });

    group('SignupPasswordChanged', () {
      for (final (password, strength) in const [
        ('pass', PasswordStrength.weak),
        ('password', PasswordStrength.medium),
        ('pass1234', PasswordStrength.strong),
      ]) {
        blocTest<SignupBloc, SignupState>(
          'should set strength ${strength.name} when the password is '
          '"$password"',
          build: buildBloc,
          act: (bloc) => bloc.add(SignupPasswordChanged(password)),
          expect: () => [SignupState(strength: strength)],
        );
      }

      blocTest<SignupBloc, SignupState>(
        'should set strength none when the password is cleared',
        build: buildBloc,
        seed: () => const SignupState(strength: PasswordStrength.weak),
        act: (bloc) => bloc.add(const SignupPasswordChanged('')),
        expect: () => const [SignupState()],
      );
    });
  });
}
