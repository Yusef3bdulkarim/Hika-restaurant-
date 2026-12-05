# auth-03-02 — Repository contract + use cases (domain)

## Problem
- The signup Bloc (06) needs two domain actions: create the account, then sign in — apart, so a retry after "created but sign-in failed" only signs in (decision 1)
- Bad input must never reach the server, and the server must get the same normalized values it validates

## Assumptions
- `SignInWithEmail` **normalizes the email** (trim + lowercase) — the plan said "forwards". Reason: the Bloc retries with the raw form input; `' Ali@Hika.com '` would not match the created `ali@hika.com`. Login (04) gets the same benefit
- New public `normalizeEmail` in `signup_rules.dart` (+1 test) — not in the touch list; it is the one source for the email rule, used by the validator and both use cases
- `ValidationFailure` keys = enum names (`'name'`, `'tooShort'`): the server already returns `'invalid'` / `'exists'` with the same field names, so 05 and 06 read one format
- `SignupInput` typedef lives in `auth_repository.dart` (the contract that needs it), not its own file

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `SignupInput` = record typedef | an entity class with `Equatable` | records have value equality for free (mocktail `verify` works), no boilerplate | no methods / doc per field |
| Validate inside `CreateAccount` | validate only in the Bloc | domain does not trust the UI; Bloc stays thin | validation runs twice if the page also validates (it will not) |
| Map `SignupField` → `String` keys | put the enum in `ValidationFailure` | `Failure` is in `core/`, must not know auth enums | 06 maps strings back to enums |
| Two use cases | one `RegisterUser` | the retry needs sign-in alone (decision 1) | the Bloc orders two calls |
| `UnimplementedError` stubs in the impl | fill them now | the data source has no calls yet (04); keeps the task small | calling them crashes until 05 — nothing calls them yet |

## Thinking steps
1. Contract first: what does the Bloc need? → `createAccount(SignupInput)`, `signIn(email, password)`, both `ApiResult<void>` (uid comes from the session stream)
2. Validate with the 03-01 rules → map to `ValidationFailure` → return early, no repo call
3. Normalize exactly like the server (name trim, email trim+lowercase, phone digits/spaces, password as typed)
4. Spot the retry bug (raw email in sign-in) → normalize there too → extract `normalizeEmail` so the rule lives once
5. Stub the impl so the project compiles

## Files
- `lib/features/auth/domain/repositories/auth_repository.dart` — `SignupInput` + 2 new methods
- `lib/features/auth/domain/usecases/create_account.dart` — validate → normalize → repo
- `lib/features/auth/domain/usecases/sign_in_with_email.dart` — normalize email → repo
- `lib/features/auth/domain/signup/signup_rules.dart` — `normalizeEmail` extracted
- `lib/features/auth/data/repositories/auth_repository_impl.dart` — stubs (05 fills them)
- tests: `create_account_test.dart` (5), `sign_in_with_email_test.dart` (3), `signup_rules_test.dart` (+1)

## Principles & patterns
- **Guard clause / fail fast** — invalid input returns before any I/O — overkill for a pass-through use case
- **Single source of truth** — `normalizeEmail` used by validator + 2 use cases — overkill if only one caller
- **Use case as policy** — business rules (what is valid, what the server gets) in domain, not Bloc — overkill when a use case only forwards (`WatchSession`)
- **Records for params** — `UseCase<void, SignupInput>` — a class is better when params need behavior

## Tests
- `should return ValidationFailure with field keys when the input is invalid` — exact map proves keys + codes format; phone valid → not in the map
- `should not call the repository when the input is invalid` — the core promise: bad input never hits the server
- `should send normalized values when the input is valid` — Arabic digits + spaces, caps email, padded name; password spaces **kept**
- `should return success / pass the failure through ...` — the use case does not swallow or remap repo results
- `SignInWithEmail should send a trimmed lowercase email ...` — the retry bug guard
- Not tested: impl stubs (replaced in 05)

## Quiz
1. Why does `CreateAccount` validate even though the page disables the button until all fields are filled?
2. Why is `ValidationFailure.fieldErrors` a `Map<String, String>` and not `Map<SignupField, SignupFieldError>`?
3. What bug appears if `SignInWithEmail` forwards the raw email after a "created but sign-in failed" retry?
4. Why is the password not trimmed, while the name is?
5. Why can `verify(() => repo.createAccount((name: ..., ...)))` compare a record without `Equatable`?

## Diff
````diff
diff --git a/lib/features/auth/data/repositories/auth_repository_impl.dart b/lib/features/auth/data/repositories/auth_repository_impl.dart
index 0a80966..26b4bb0 100644
--- a/lib/features/auth/data/repositories/auth_repository_impl.dart
+++ b/lib/features/auth/data/repositories/auth_repository_impl.dart
@@ -1,3 +1,4 @@
+import '../../../../core/result/api_result.dart';
 import '../../domain/entities/app_user.dart';
 import '../../domain/repositories/auth_repository.dart';
 import '../data_sources/auth_remote_data_source.dart';
@@ -11,4 +12,16 @@ class AuthRepositoryImpl implements AuthRepository {
   Stream<AppUser?> watchSession() => _dataSource.authStateChanges().map(
     (user) => user == null ? null : AppUser(uid: user.uid),
   );
+
+  // Filled in auth 03-05 (repository error mapping).
+  @override
+  Future<ApiResult<void>> createAccount(SignupInput input) =>
+      throw UnimplementedError();
+
+  // Filled in auth 03-05 (repository error mapping).
+  @override
+  Future<ApiResult<void>> signIn({
+    required String email,
+    required String password,
+  }) => throw UnimplementedError();
 }
diff --git a/lib/features/auth/domain/repositories/auth_repository.dart b/lib/features/auth/domain/repositories/auth_repository.dart
index e2bce8a..684ccb2 100644
--- a/lib/features/auth/domain/repositories/auth_repository.dart
+++ b/lib/features/auth/domain/repositories/auth_repository.dart
@@ -1,6 +1,24 @@
+import '../../../../core/result/api_result.dart';
 import '../entities/app_user.dart';
 
+/// Signup form values. Raw from the form, or normalized when passed to
+/// [AuthRepository.createAccount].
+typedef SignupInput = ({
+  String name,
+  String email,
+  String phone,
+  String password,
+});
+
 abstract interface class AuthRepository {
   /// Emits the signed-in user, or `null` for a guest, on every session change.
   Stream<AppUser?> watchSession();
+
+  /// Creates the account on the server. Does not sign in.
+  Future<ApiResult<void>> createAccount(SignupInput input);
+
+  Future<ApiResult<void>> signIn({
+    required String email,
+    required String password,
+  });
 }
diff --git a/lib/features/auth/domain/signup/signup_rules.dart b/lib/features/auth/domain/signup/signup_rules.dart
index 5bfb925..dd6cbc1 100644
--- a/lib/features/auth/domain/signup/signup_rules.dart
+++ b/lib/features/auth/domain/signup/signup_rules.dart
@@ -51,6 +51,9 @@ Map<SignupField, SignupFieldError> validateSignup({
 String normalizePhone(String phone) =>
     _toAsciiDigits(phone).replaceAll(_whitespacePattern, '');
 
+/// Trimmed and lowercased, same as the server.
+String normalizeEmail(String email) => email.trim().toLowerCase();
+
 PasswordStrength passwordStrength(String password) {
   if (password.isEmpty) return PasswordStrength.none;
   if (password.length < _passwordMin) return PasswordStrength.weak;
@@ -68,7 +71,7 @@ SignupFieldError? _validateName(String value) {
 }
 
 bool _isValidEmail(String value) {
-  final email = value.trim().toLowerCase();
+  final email = normalizeEmail(value);
   return email.length <= _emailMax && _emailPattern.hasMatch(email);
 }
 
diff --git a/lib/features/auth/domain/usecases/create_account.dart b/lib/features/auth/domain/usecases/create_account.dart
new file mode 100644
index 0000000..d2a4673
--- /dev/null
+++ b/lib/features/auth/domain/usecases/create_account.dart
@@ -0,0 +1,38 @@
+import '../../../../core/error/failure.dart';
+import '../../../../core/result/api_result.dart';
+import '../../../../core/usecase/usecase.dart';
+import '../repositories/auth_repository.dart';
+import '../signup/signup_rules.dart';
+
+/// Validates the raw form input, then sends the normalized values.
+/// Invalid input → [ValidationFailure] keyed by [SignupField] name
+/// (e.g. `'email': 'invalid'`) and the server is not called.
+class CreateAccount implements UseCase<void, SignupInput> {
+  CreateAccount(this._repository);
+
+  final AuthRepository _repository;
+
+  @override
+  Future<ApiResult<void>> call(SignupInput params) async {
+    final errors = validateSignup(
+      name: params.name,
+      email: params.email,
+      phone: params.phone,
+      password: params.password,
+    );
+    if (errors.isNotEmpty) {
+      return ApiFailure(
+        ValidationFailure({
+          for (final MapEntry(:key, :value) in errors.entries)
+            key.name: value.name,
+        }),
+      );
+    }
+    return _repository.createAccount((
+      name: params.name.trim(),
+      email: normalizeEmail(params.email),
+      phone: normalizePhone(params.phone),
+      password: params.password,
+    ));
+  }
+}
diff --git a/lib/features/auth/domain/usecases/sign_in_with_email.dart b/lib/features/auth/domain/usecases/sign_in_with_email.dart
new file mode 100644
index 0000000..9c0fcf8
--- /dev/null
+++ b/lib/features/auth/domain/usecases/sign_in_with_email.dart
@@ -0,0 +1,20 @@
+import '../../../../core/result/api_result.dart';
+import '../../../../core/usecase/usecase.dart';
+import '../repositories/auth_repository.dart';
+import '../signup/signup_rules.dart';
+
+/// Normalizes the email the same way as [normalizeEmail] at signup, so a
+/// retry after signup with the raw form input matches the created account.
+class SignInWithEmail
+    implements UseCase<void, ({String email, String password})> {
+  SignInWithEmail(this._repository);
+
+  final AuthRepository _repository;
+
+  @override
+  Future<ApiResult<void>> call(({String email, String password}) params) =>
+      _repository.signIn(
+        email: normalizeEmail(params.email),
+        password: params.password,
+      );
+}
diff --git a/test/features/auth/domain/signup/signup_rules_test.dart b/test/features/auth/domain/signup/signup_rules_test.dart
index d4787ea..a85f5a9 100644
--- a/test/features/auth/domain/signup/signup_rules_test.dart
+++ b/test/features/auth/domain/signup/signup_rules_test.dart
@@ -255,6 +255,15 @@ void main() {
     });
   });
 
+  group('normalizeEmail', () {
+    test(
+      'should trim and lowercase when the email has spaces and capitals',
+      () {
+        expect(normalizeEmail('  Ali@Hika.COM\t'), 'ali@hika.com');
+      },
+    );
+  });
+
   group('passwordStrength', () {
     test('should return none when the password is empty', () {
       expect(passwordStrength(''), PasswordStrength.none);
diff --git a/test/features/auth/domain/usecases/create_account_test.dart b/test/features/auth/domain/usecases/create_account_test.dart
new file mode 100644
index 0000000..5509ecb
--- /dev/null
+++ b/test/features/auth/domain/usecases/create_account_test.dart
@@ -0,0 +1,112 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/failure.dart';
+import 'package:hika_app/core/result/api_result.dart';
+import 'package:hika_app/features/auth/domain/repositories/auth_repository.dart';
+import 'package:hika_app/features/auth/domain/usecases/create_account.dart';
+import 'package:mocktail/mocktail.dart';
+
+class _MockAuthRepository extends Mock implements AuthRepository {}
+
+const SignupInput _validInput = (
+  name: 'Ali Hassan',
+  email: 'ali@hika.com',
+  phone: '01012345678',
+  password: 'pass1234',
+);
+
+void main() {
+  late _MockAuthRepository mockRepository;
+  late CreateAccount useCase;
+
+  setUpAll(() => registerFallbackValue(_validInput));
+
+  setUp(() {
+    mockRepository = _MockAuthRepository();
+    useCase = CreateAccount(mockRepository);
+  });
+
+  group('CreateAccount', () {
+    test('should return ValidationFailure with field keys when the input is '
+        'invalid', () async {
+      // Arrange
+      const input = (
+        name: 'A',
+        email: 'not-an-email',
+        phone: '01012345678',
+        password: 'short',
+      );
+
+      // Act
+      final result = await useCase(input);
+
+      // Assert
+      expect(
+        result,
+        const ApiFailure<void>(
+          ValidationFailure({
+            'name': 'tooShort',
+            'email': 'invalid',
+            'password': 'tooShort',
+          }),
+        ),
+      );
+    });
+
+    test('should not call the repository when the input is invalid', () async {
+      // Act
+      await useCase((name: '', email: '', phone: '', password: ''));
+
+      // Assert
+      verifyNever(() => mockRepository.createAccount(any()));
+    });
+
+    test('should send normalized values when the input is valid', () async {
+      // Arrange
+      when(() => mockRepository.createAccount(any()))
+          .thenAnswer((_) async => const ApiSuccess<void>(null));
+      const input = (
+        name: '  Ali Hassan ',
+        email: ' Ali@Hika.COM ',
+        phone: '٠١٠ ١٢٣٤ ٥٦٧٨',
+        password: ' pass 1234 ',
+      );
+
+      // Act
+      await useCase(input);
+
+      // Assert
+      verify(
+        () => mockRepository.createAccount((
+          name: 'Ali Hassan',
+          email: 'ali@hika.com',
+          phone: '01012345678',
+          password: ' pass 1234 ',
+        )),
+      ).called(1);
+    });
+
+    test('should return success when the repository succeeds', () async {
+      // Arrange
+      when(() => mockRepository.createAccount(any()))
+          .thenAnswer((_) async => const ApiSuccess<void>(null));
+
+      // Act
+      final result = await useCase(_validInput);
+
+      // Assert
+      expect(result, const ApiSuccess<void>(null));
+    });
+
+    test('should pass the failure through when the repository fails', () async {
+      // Arrange
+      when(() => mockRepository.createAccount(any()))
+          .thenAnswer((_) async => const ApiFailure<void>(NetworkFailure()));
+
+      // Act
+      final result = await useCase(_validInput);
+
+      // Assert
+      expect(result, const ApiFailure<void>(NetworkFailure()));
+    });
+  });
+}
diff --git a/test/features/auth/domain/usecases/sign_in_with_email_test.dart b/test/features/auth/domain/usecases/sign_in_with_email_test.dart
new file mode 100644
index 0000000..e8dbc5c
--- /dev/null
+++ b/test/features/auth/domain/usecases/sign_in_with_email_test.dart
@@ -0,0 +1,72 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/failure.dart';
+import 'package:hika_app/core/result/api_result.dart';
+import 'package:hika_app/features/auth/domain/repositories/auth_repository.dart';
+import 'package:hika_app/features/auth/domain/usecases/sign_in_with_email.dart';
+import 'package:mocktail/mocktail.dart';
+
+class _MockAuthRepository extends Mock implements AuthRepository {}
+
+void main() {
+  late _MockAuthRepository mockRepository;
+  late SignInWithEmail useCase;
+
+  setUp(() {
+    mockRepository = _MockAuthRepository();
+    useCase = SignInWithEmail(mockRepository);
+  });
+
+  void stubSignIn(ApiResult<void> result) => when(
+    () => mockRepository.signIn(
+      email: any(named: 'email'),
+      password: any(named: 'password'),
+    ),
+  ).thenAnswer((_) async => result);
+
+  group('SignInWithEmail', () {
+    test('should send a trimmed lowercase email and the password as typed '
+        'when called', () async {
+      // Arrange
+      stubSignIn(const ApiSuccess<void>(null));
+
+      // Act
+      await useCase((email: ' Ali@Hika.COM ', password: ' pass 1234 '));
+
+      // Assert
+      verify(
+        () => mockRepository.signIn(
+          email: 'ali@hika.com',
+          password: ' pass 1234 ',
+        ),
+      ).called(1);
+    });
+
+    test('should return success when the repository succeeds', () async {
+      // Arrange
+      stubSignIn(const ApiSuccess<void>(null));
+
+      // Act
+      final result = await useCase((
+        email: 'ali@hika.com',
+        password: 'pass1234',
+      ));
+
+      // Assert
+      expect(result, const ApiSuccess<void>(null));
+    });
+
+    test('should pass the failure through when the repository fails', () async {
+      // Arrange
+      stubSignIn(const ApiFailure<void>(ServerFailure()));
+
+      // Act
+      final result = await useCase((
+        email: 'ali@hika.com',
+        password: 'pass1234',
+      ));
+
+      // Assert
+      expect(result, const ApiFailure<void>(ServerFailure()));
+    });
+  });
+}
````
