# auth-03-06 — SignupBloc

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- The signup page (08-09) needs one place that runs submit (create → sign in), turns failures into field errors / offline / error, and drives the strength meter
- A "created but sign-in failed" retry must only sign in (decision 1), and a double tap must not create twice

## Assumptions
- Retry after "created" signs in with the *current* form email/password. If the user edits the email after the account was created, sign-in fails → error. Accepted (rare; login in 04 covers it)
- The page sends `SignupFieldEdited(password)` **and** `SignupPasswordChanged` on each password keystroke (two concerns: clear the error, update the meter)
- A `ValidationFailure` with an unknown field key, unknown code or no fields → `error`, not silently ignored: the page could not show it on any field
- Field errors after a validation failure use `status: idle` (the form is editable again, errors are inline)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| One `final class SignupState` + `SignupStatus` enum | sealed states (`Loading`, `Success`, ...) | form keeps `fieldErrors`, `strength`, `accountCreated` across every status; sealed states would copy them into each subclass | invalid combos are possible (e.g. `success` + field errors) — the handlers never build them |
| `accountCreated` in state | a private field in the Bloc | visible in tests (`seed`) and to Equatable; survives in one place | the page sees a field it does not need |
| `droppable()` on `SignupSubmitted` | `sequential` / default concurrent | a second tap while loading is ignored → never two `createAccount` calls | a tap is lost silently (button is disabled while loading anyway) |
| Loading clears `fieldErrors` | keep them until the result | old errors next to a spinner are confusing; result sets fresh ones | errors flicker away even if the same ones come back |
| String keys → enums with `asNameMap()` in the Bloc | enums inside `ValidationFailure` | `Failure` is in `core/` and must not know auth enums (see 03-02) | mapping lives in presentation; one helper |
| `SignupFieldEdited` emits nothing when the field has no error | always emit a copy | no rebuild per keystroke; Equatable would dedupe anyway, but intent is explicit | one extra `if` |
| Bloc passes the raw form email to `SignInWithEmail` | normalize in the Bloc | the use case already normalizes (03-02); Bloc stays thin | none |

## Thinking steps
1. List the outcomes the page must show: idle, loading, success, offline, error + inline field errors + meter → one state class, status enum
2. Submit flow: loading → (not created? create; fail → map) → mark created → sign in → success / map
3. Map failures once (`_failed`): validation → field errors (or error if unmappable) · network → offline · rest → error
4. Retry: skip create when `accountCreated` is true; keep the flag on every failure after it
5. Concurrency: double tap → `droppable`; test it with a `Completer` that holds the first submit open
6. Small events: edit clears one error, password updates strength — no async, no use cases

## Files
- `lib/features/auth/presentation/bloc/signup_bloc.dart` — handlers, failure mapping, key → enum helper
- `lib/features/auth/presentation/bloc/signup_event.dart` — sealed events (part)
- `lib/features/auth/presentation/bloc/signup_state.dart` — `SignupStatus` + `SignupState` + `copyWith` (part)
- `test/features/auth/presentation/bloc/signup_bloc_test.dart` — 20 tests

## Principles & patterns
- **Single state + status enum** — form screens with data that outlives a status — overkill-ish for a screen with 2 states (use sealed then)
- **Idempotent retry via state flag** — `accountCreated` turns a 2-step operation into "resume where it failed" — overkill if the first step is cheap and repeatable
- **Event transformer as concurrency policy** — `droppable` on submit — overkill for sync events like `SignupFieldEdited`
- **Fail loudly on unknown data** — unknown server key → `error` — overkill when the data is fully typed end to end
- **Bloc depends only on use cases** — no repo, no Firebase — keeps it testable with two mocks

## Tests
- `should create the account then sign in and emit success when both succeed` — happy path + exact calls (raw email goes to the use case)
- `should show field errors and not sign in ...` / `should show exists on the field ...` — string keys map to enums; sign-in never runs after a failed create
- `should emit error when a validation key is unknown` / `code is unknown` / `has no fields` — no silent drop of server data (one key known, one not → still error)
- `should emit offline when creating the account has no network` · `should emit error when ... fails on the server` — the two non-validation paths
- `should keep accountCreated and emit error|offline when sign-in fails ...` — the flag survives the failure
- `should only sign in when retrying after the account was created` — decision 1; `verifyNever(createAccount)`
- `should clear the old field errors and keep the strength when submitting again` — loading clears errors but not the meter
- `should drop a second submit when the first is still running` — `Completer` holds create open; 1 call only
- `SignupFieldEdited`: clears only that field · emits nothing when it has no error
- `SignupPasswordChanged`: weak / medium / strong (loop) + cleared → none
- Mutations caught: remove `droppable` · drop the `accountCreated` check · ignore unknown keys
- Not tested: sign-in returning `ValidationFailure` (cannot happen: `SignInWithEmail` does not validate; it would still map correctly)

## Quiz
1. Why is `SignupState` one class with a status enum and not a sealed hierarchy here?
2. What would break for the user if `accountCreated` were reset to `false` when sign-in fails?
3. Why `droppable()` and not `restartable()` for submit? What would `restartable` do to a running `createAccount`?
4. Why does an unknown key like `'age'` give `error` instead of showing only the known field errors?
5. In the double-submit test, why is `await Future<void>.delayed(Duration.zero)` needed before completing the `Completer`?

## Diff
````diff
diff --git a/lib/features/auth/presentation/bloc/signup_bloc.dart b/lib/features/auth/presentation/bloc/signup_bloc.dart
new file mode 100644
index 0000000..83dcb2f
--- /dev/null
+++ b/lib/features/auth/presentation/bloc/signup_bloc.dart
@@ -0,0 +1,94 @@
+import 'package:bloc_concurrency/bloc_concurrency.dart';
+import 'package:equatable/equatable.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
+
+import '../../../../core/error/failure.dart';
+import '../../../../core/result/api_result.dart';
+import '../../domain/repositories/auth_repository.dart';
+import '../../domain/signup/signup_rules.dart';
+import '../../domain/usecases/create_account.dart';
+import '../../domain/usecases/sign_in_with_email.dart';
+
+part 'signup_event.dart';
+part 'signup_state.dart';
+
+class SignupBloc extends Bloc<SignupEvent, SignupState> {
+  SignupBloc(this._createAccount, this._signInWithEmail)
+    : super(const SignupState()) {
+    on<SignupPasswordChanged>(_onPasswordChanged);
+    on<SignupFieldEdited>(_onFieldEdited);
+    on<SignupSubmitted>(_onSubmitted, transformer: droppable());
+  }
+
+  final CreateAccount _createAccount;
+  final SignInWithEmail _signInWithEmail;
+
+  void _onPasswordChanged(
+    SignupPasswordChanged event,
+    Emitter<SignupState> emit,
+  ) => emit(state.copyWith(strength: passwordStrength(event.password)));
+
+  void _onFieldEdited(SignupFieldEdited event, Emitter<SignupState> emit) {
+    if (!state.fieldErrors.containsKey(event.field)) return;
+    emit(
+      state.copyWith(
+        fieldErrors: Map.of(state.fieldErrors)..remove(event.field),
+      ),
+    );
+  }
+
+  Future<void> _onSubmitted(
+    SignupSubmitted event,
+    Emitter<SignupState> emit,
+  ) async {
+    emit(state.copyWith(status: SignupStatus.loading, fieldErrors: const {}));
+
+    if (!state.accountCreated) {
+      final created = await _createAccount(event.input);
+      if (created case ApiFailure(:final failure)) {
+        emit(_failed(failure));
+        return;
+      }
+      emit(state.copyWith(accountCreated: true));
+    }
+
+    final signedIn = await _signInWithEmail((
+      email: event.input.email,
+      password: event.input.password,
+    ));
+    emit(switch (signedIn) {
+      ApiSuccess() => state.copyWith(status: SignupStatus.success),
+      ApiFailure(:final failure) => _failed(failure),
+    });
+  }
+
+  SignupState _failed(Failure failure) => switch (failure) {
+    ValidationFailure(:final fieldErrors) => switch (_toFieldErrors(
+      fieldErrors,
+    )) {
+      final errors? => state.copyWith(
+        status: SignupStatus.idle,
+        fieldErrors: errors,
+      ),
+      null => state.copyWith(status: SignupStatus.error),
+    },
+    NetworkFailure() => state.copyWith(status: SignupStatus.offline),
+    _ => state.copyWith(status: SignupStatus.error),
+  };
+
+  /// `null` when a key or code is unknown (or there are none): the page
+  /// could not show it on a field, so it is treated as a general error.
+  static Map<SignupField, SignupFieldError>? _toFieldErrors(
+    Map<String, String> raw,
+  ) {
+    if (raw.isEmpty) return null;
+    final errors = <SignupField, SignupFieldError>{};
+    for (final MapEntry(:key, :value) in raw.entries) {
+      final field = SignupField.values.asNameMap()[key];
+      final error = SignupFieldError.values.asNameMap()[value];
+      if (field == null || error == null) return null;
+      errors[field] = error;
+    }
+    return errors;
+  }
+}
diff --git a/lib/features/auth/presentation/bloc/signup_event.dart b/lib/features/auth/presentation/bloc/signup_event.dart
new file mode 100644
index 0000000..ccb175b
--- /dev/null
+++ b/lib/features/auth/presentation/bloc/signup_event.dart
@@ -0,0 +1,38 @@
+part of 'signup_bloc.dart';
+
+sealed class SignupEvent extends Equatable {
+  const SignupEvent();
+
+  @override
+  List<Object?> get props => [];
+}
+
+/// Updates the strength meter on every keystroke.
+final class SignupPasswordChanged extends SignupEvent {
+  const SignupPasswordChanged(this.password);
+
+  final String password;
+
+  @override
+  List<Object?> get props => [password];
+}
+
+/// The user typed in [field]: its error is cleared, the others stay.
+final class SignupFieldEdited extends SignupEvent {
+  const SignupFieldEdited(this.field);
+
+  final SignupField field;
+
+  @override
+  List<Object?> get props => [field];
+}
+
+/// Raw form values; the use cases validate and normalize them.
+final class SignupSubmitted extends SignupEvent {
+  const SignupSubmitted(this.input);
+
+  final SignupInput input;
+
+  @override
+  List<Object?> get props => [input];
+}
diff --git a/lib/features/auth/presentation/bloc/signup_state.dart b/lib/features/auth/presentation/bloc/signup_state.dart
new file mode 100644
index 0000000..40f6a71
--- /dev/null
+++ b/lib/features/auth/presentation/bloc/signup_state.dart
@@ -0,0 +1,35 @@
+part of 'signup_bloc.dart';
+
+enum SignupStatus { idle, loading, success, offline, error }
+
+final class SignupState extends Equatable {
+  const SignupState({
+    this.status = SignupStatus.idle,
+    this.fieldErrors = const {},
+    this.strength = PasswordStrength.none,
+    this.accountCreated = false,
+  });
+
+  final SignupStatus status;
+  final Map<SignupField, SignupFieldError> fieldErrors;
+  final PasswordStrength strength;
+
+  /// The server made the account but sign-in has not succeeded yet:
+  /// the next submit only signs in.
+  final bool accountCreated;
+
+  SignupState copyWith({
+    SignupStatus? status,
+    Map<SignupField, SignupFieldError>? fieldErrors,
+    PasswordStrength? strength,
+    bool? accountCreated,
+  }) => SignupState(
+    status: status ?? this.status,
+    fieldErrors: fieldErrors ?? this.fieldErrors,
+    strength: strength ?? this.strength,
+    accountCreated: accountCreated ?? this.accountCreated,
+  );
+
+  @override
+  List<Object?> get props => [status, fieldErrors, strength, accountCreated];
+}
diff --git a/test/features/auth/presentation/bloc/signup_bloc_test.dart b/test/features/auth/presentation/bloc/signup_bloc_test.dart
new file mode 100644
index 0000000..01da1f3
--- /dev/null
+++ b/test/features/auth/presentation/bloc/signup_bloc_test.dart
@@ -0,0 +1,320 @@
+import 'dart:async';
+
+import 'package:bloc_test/bloc_test.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/failure.dart';
+import 'package:hika_app/core/result/api_result.dart';
+import 'package:hika_app/features/auth/domain/repositories/auth_repository.dart';
+import 'package:hika_app/features/auth/domain/signup/signup_rules.dart';
+import 'package:hika_app/features/auth/domain/usecases/create_account.dart';
+import 'package:hika_app/features/auth/domain/usecases/sign_in_with_email.dart';
+import 'package:hika_app/features/auth/presentation/bloc/signup_bloc.dart';
+import 'package:mocktail/mocktail.dart';
+
+class _MockCreateAccount extends Mock implements CreateAccount {}
+
+class _MockSignInWithEmail extends Mock implements SignInWithEmail {}
+
+const SignupInput _input = (
+  name: 'Ali Hassan',
+  email: ' Ali@Hika.com ',
+  phone: '01012345678',
+  password: 'pass1234',
+);
+
+const _loading = SignupState(status: SignupStatus.loading);
+const _created = SignupState(
+  status: SignupStatus.loading,
+  accountCreated: true,
+);
+
+void main() {
+  late _MockCreateAccount mockCreateAccount;
+  late _MockSignInWithEmail mockSignIn;
+
+  setUpAll(() {
+    registerFallbackValue(_input);
+    registerFallbackValue((email: '', password: ''));
+  });
+
+  setUp(() {
+    mockCreateAccount = _MockCreateAccount();
+    mockSignIn = _MockSignInWithEmail();
+  });
+
+  SignupBloc buildBloc() => SignupBloc(mockCreateAccount, mockSignIn);
+
+  void stubCreate(ApiResult<void> result) =>
+      when(() => mockCreateAccount(any())).thenAnswer((_) async => result);
+
+  void stubSignIn(ApiResult<void> result) =>
+      when(() => mockSignIn(any())).thenAnswer((_) async => result);
+
+  group('SignupBloc', () {
+    test('should start idle with no errors and no strength', () {
+      final bloc = buildBloc();
+      expect(bloc.state, const SignupState());
+      bloc.close();
+    });
+
+    group('SignupSubmitted', () {
+      blocTest<SignupBloc, SignupState>(
+        'should create the account then sign in and emit success when both '
+        'succeed',
+        setUp: () {
+          stubCreate(const ApiSuccess(null));
+          stubSignIn(const ApiSuccess(null));
+        },
+        build: buildBloc,
+        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
+        expect: () => const [
+          _loading,
+          _created,
+          SignupState(status: SignupStatus.success, accountCreated: true),
+        ],
+        verify: (_) {
+          verify(() => mockCreateAccount(_input)).called(1);
+          verify(
+            () => mockSignIn((email: _input.email, password: _input.password)),
+          ).called(1);
+        },
+      );
+
+      blocTest<SignupBloc, SignupState>(
+        'should show field errors and not sign in when the input is invalid',
+        setUp: () => stubCreate(
+          const ApiFailure(
+            ValidationFailure({'name': 'tooShort', 'email': 'invalid'}),
+          ),
+        ),
+        build: buildBloc,
+        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
+        expect: () => const [
+          _loading,
+          SignupState(
+            fieldErrors: {
+              SignupField.name: SignupFieldError.tooShort,
+              SignupField.email: SignupFieldError.invalid,
+            },
+          ),
+        ],
+        verify: (_) => verifyNever(() => mockSignIn(any())),
+      );
+
+      blocTest<SignupBloc, SignupState>(
+        'should show exists on the field when the server says it is taken',
+        setUp: () => stubCreate(
+          const ApiFailure(ValidationFailure({'phone': 'exists'})),
+        ),
+        build: buildBloc,
+        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
+        expect: () => const [
+          _loading,
+          SignupState(
+            fieldErrors: {SignupField.phone: SignupFieldError.exists},
+          ),
+        ],
+      );
+
+      blocTest<SignupBloc, SignupState>(
+        'should emit error when a validation key is unknown',
+        setUp: () => stubCreate(
+          const ApiFailure(
+            ValidationFailure({'email': 'invalid', 'age': 'invalid'}),
+          ),
+        ),
+        build: buildBloc,
+        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
+        expect: () => const [_loading, SignupState(status: SignupStatus.error)],
+      );
+
+      blocTest<SignupBloc, SignupState>(
+        'should emit error when a validation code is unknown',
+        setUp: () => stubCreate(
+          const ApiFailure(ValidationFailure({'email': 'blocked'})),
+        ),
+        build: buildBloc,
+        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
+        expect: () => const [_loading, SignupState(status: SignupStatus.error)],
+      );
+
+      blocTest<SignupBloc, SignupState>(
+        'should emit error when the validation failure has no fields',
+        setUp: () => stubCreate(const ApiFailure(ValidationFailure({}))),
+        build: buildBloc,
+        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
+        expect: () => const [_loading, SignupState(status: SignupStatus.error)],
+      );
+
+      blocTest<SignupBloc, SignupState>(
+        'should emit offline when creating the account has no network',
+        setUp: () => stubCreate(const ApiFailure(NetworkFailure())),
+        build: buildBloc,
+        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
+        expect: () => const [
+          _loading,
+          SignupState(status: SignupStatus.offline),
+        ],
+        verify: (_) => verifyNever(() => mockSignIn(any())),
+      );
+
+      blocTest<SignupBloc, SignupState>(
+        'should emit error when creating the account fails on the server',
+        setUp: () => stubCreate(const ApiFailure(RateLimitFailure())),
+        build: buildBloc,
+        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
+        expect: () => const [_loading, SignupState(status: SignupStatus.error)],
+      );
+
+      blocTest<SignupBloc, SignupState>(
+        'should keep accountCreated and emit error when sign-in fails after '
+        'the account is created',
+        setUp: () {
+          stubCreate(const ApiSuccess(null));
+          stubSignIn(const ApiFailure(ServerFailure()));
+        },
+        build: buildBloc,
+        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
+        expect: () => const [
+          _loading,
+          _created,
+          SignupState(status: SignupStatus.error, accountCreated: true),
+        ],
+      );
+
+      blocTest<SignupBloc, SignupState>(
+        'should emit offline with accountCreated when sign-in has no network',
+        setUp: () {
+          stubCreate(const ApiSuccess(null));
+          stubSignIn(const ApiFailure(NetworkFailure()));
+        },
+        build: buildBloc,
+        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
+        expect: () => const [
+          _loading,
+          _created,
+          SignupState(status: SignupStatus.offline, accountCreated: true),
+        ],
+      );
+
+      blocTest<SignupBloc, SignupState>(
+        'should only sign in when retrying after the account was created',
+        setUp: () => stubSignIn(const ApiSuccess(null)),
+        build: buildBloc,
+        seed: () =>
+            const SignupState(status: SignupStatus.error, accountCreated: true),
+        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
+        expect: () => const [
+          _created,
+          SignupState(status: SignupStatus.success, accountCreated: true),
+        ],
+        verify: (_) {
+          verifyNever(() => mockCreateAccount(any()));
+          verify(() => mockSignIn(any())).called(1);
+        },
+      );
+
+      blocTest<SignupBloc, SignupState>(
+        'should clear the old field errors and keep the strength when '
+        'submitting again',
+        setUp: () {
+          stubCreate(const ApiSuccess(null));
+          stubSignIn(const ApiSuccess(null));
+        },
+        build: buildBloc,
+        seed: () => const SignupState(
+          fieldErrors: {SignupField.email: SignupFieldError.exists},
+          strength: PasswordStrength.strong,
+        ),
+        act: (bloc) => bloc.add(const SignupSubmitted(_input)),
+        expect: () => const [
+          SignupState(
+            status: SignupStatus.loading,
+            strength: PasswordStrength.strong,
+          ),
+          SignupState(
+            status: SignupStatus.loading,
+            strength: PasswordStrength.strong,
+            accountCreated: true,
+          ),
+          SignupState(
+            status: SignupStatus.success,
+            strength: PasswordStrength.strong,
+            accountCreated: true,
+          ),
+        ],
+      );
+
+      final pendingCreate = Completer<ApiResult<void>>();
+      blocTest<SignupBloc, SignupState>(
+        'should drop a second submit when the first is still running',
+        setUp: () =>
+            when(() => mockCreateAccount(any()))
+                .thenAnswer((_) => pendingCreate.future),
+        build: buildBloc,
+        act: (bloc) async {
+          bloc
+            ..add(const SignupSubmitted(_input))
+            ..add(const SignupSubmitted(_input));
+          await Future<void>.delayed(Duration.zero);
+          pendingCreate.complete(const ApiFailure(ServerFailure()));
+        },
+        expect: () => const [_loading, SignupState(status: SignupStatus.error)],
+        verify: (_) => verify(() => mockCreateAccount(any())).called(1),
+      );
+    });
+
+    group('SignupFieldEdited', () {
+      blocTest<SignupBloc, SignupState>(
+        'should clear only the edited field error when that field has one',
+        build: buildBloc,
+        seed: () => const SignupState(
+          fieldErrors: {
+            SignupField.email: SignupFieldError.exists,
+            SignupField.phone: SignupFieldError.invalid,
+          },
+        ),
+        act: (bloc) => bloc.add(const SignupFieldEdited(SignupField.email)),
+        expect: () => const [
+          SignupState(
+            fieldErrors: {SignupField.phone: SignupFieldError.invalid},
+          ),
+        ],
+      );
+
+      blocTest<SignupBloc, SignupState>(
+        'should emit nothing when the edited field has no error',
+        build: buildBloc,
+        seed: () => const SignupState(
+          fieldErrors: {SignupField.phone: SignupFieldError.invalid},
+        ),
+        act: (bloc) => bloc.add(const SignupFieldEdited(SignupField.name)),
+        expect: () => const <SignupState>[],
+      );
+    });
+
+    group('SignupPasswordChanged', () {
+      for (final (password, strength) in const [
+        ('pass', PasswordStrength.weak),
+        ('password', PasswordStrength.medium),
+        ('pass1234', PasswordStrength.strong),
+      ]) {
+        blocTest<SignupBloc, SignupState>(
+          'should set strength ${strength.name} when the password is '
+          '"$password"',
+          build: buildBloc,
+          act: (bloc) => bloc.add(SignupPasswordChanged(password)),
+          expect: () => [SignupState(strength: strength)],
+        );
+      }
+
+      blocTest<SignupBloc, SignupState>(
+        'should set strength none when the password is cleared',
+        build: buildBloc,
+        seed: () => const SignupState(strength: PasswordStrength.weak),
+        act: (bloc) => bloc.add(const SignupPasswordChanged('')),
+        expect: () => const [SignupState()],
+      );
+    });
+  });
+}
````
