# auth-03-16 — Client: `firstName` + `lastName` (domain + data)

## Problem
- Server (03-15) now reads `firstName` + `lastName` and reports errors with those keys; the client still sent `name` → every signup failed `invalid-argument`
- Client domain + data must validate, trim and send both parts, and understand the new error keys

## Assumptions
- Interim until 18 (only to compile): the page keeps one name field = `firstName` and submits `lastName: ''` → client validation always returns `lastName tooShort`, and the page has no field to show it. Accepted: signup is already broken against the deployed dev functions until 19, and 18 adds the second field
- Old `name` key in a server error → `ServerFailure` (no backward compatibility): server and app ship together
- `_errorText` maps `firstName || lastName` to the same name messages now; 18 replaces the messages with per-part ARB keys

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Enum values `firstName` / `lastName` = server `FieldKey` names | Client names (`first`, `last`) + a mapping table | The repo builds `_fieldKeys` from `SignupField.values` and the bloc uses `asNameMap()` → same names = zero mapping code | Renaming a server key forces an enum rename (they move together anyway) |
| Same `_validateName` for each part | Separate rules per part | Server uses one `parseName` for both (2-50, no hidden chars) | none |
| One task, not 16a / 16b | Split domain / data | lib diff only ~43 lines; the rest is test reshaping; a split would leave the app not compiling between commits | ~200-line diff, over the ~150 guide |
| Page keeps 4 fields, `lastName: ''` | Build the 2-field row now | 18 owns the UI (labels, ARB, layout); keep this task domain + data | Signup broken locally until 18 |
| Test helper `_validateNamePart(part, value)` + `for` over both parts | Copy the 9 name tests per part | Same rules, one list; each part still has its own named tests | Slight indirection in the tests |

## Thinking steps
1. Server contract changed (`name` → `firstName` + `lastName`) → follow the keys from the outside in: data source payload → repo → `SignupInput` → use case → rules
2. Error keys: repo accepts only `SignupField` names → renaming the enum is enough, no new mapping
3. Validation: same rule per part → call `_validateName` twice, each error under its own key
4. Use case: trim each part separately (the old single name was trimmed once)
5. Presentation: smallest change that compiles; the real UI waits for 18
6. Tests: prove each part independently (a bug in one part must fail its own tests)

## Files
- `lib/features/auth/domain/signup/signup_rules.dart` — enum gets both parts · `validateSignup` checks both
- `lib/features/auth/domain/repositories/auth_repository.dart` — `SignupInput` record has both parts
- `lib/features/auth/domain/usecases/create_account.dart` — validates + trims both
- `lib/features/auth/data/data_sources/auth_remote_data_source.dart` — payload keys `firstName`, `lastName`
- `lib/features/auth/data/repositories/auth_repository_impl.dart` — passes both to the data source
- `lib/features/auth/presentation/pages/signup_page.dart` — interim: name field → `firstName`, `lastName: ''`, both map to the name messages
- Tests: rules · use case · data source · repo · bloc · page (renames + new cases)

## Principles & patterns
- **Single source of names (enum = wire keys)** — `SignupField.name` is the payload / error key — overkill when client and server names must differ (then use an explicit map)
- **Outside-in change** — start from the contract (payload) and follow the type errors inward — overkill for a change that does not cross a boundary
- **Data-driven tests (`for` over cases)** — same 9 rule tests run for each part — overkill when cases differ per item; then plain tests read better
- **Interim step, stated** — the page compiles but is knowingly incomplete, documented here and in progress — not needed when a task leaves nothing incomplete

## Tests
- `signup_rules_test` `firstName` / `lastName` groups — 9 tests each (2 / 1 / trimmed 1 / 50 / spaced 50 / 51 / zero width / bidi / control); the other part stays valid, so each test proves only its part
- `should return an error for every field when all fields are empty` — both parts listed
- `create_account_test` invalid input — both parts `tooShort` in the `ValidationFailure`
- `create_account_test` trimmed input — each part trimmed on its own (`'  Ali '` → `Ali`, `' Hassan  '` → `Hassan`)
- `auth_remote_data_source_test` — exact payload map: `firstName`, `lastName`, no `name`
- `should return invalid for both name parts when invalid-argument fields has firstName and lastName` — new server keys are known
- `should return ServerFailure when invalid-argument fields has the old name key` — old key rejected, no silent fallback
- Bloc + page tests: renames only (`lastName` / `firstName`)
- Mutations 4/4 killed: lastName validated with firstName's value · lastName not trimmed · payload lastName = firstName · repo lastName = firstName
- Not tested: page error rows for `lastName` and a page test that `lastName: ''` gives an error — interim; 18 adds the field and its tests

## Quiz
1. Why does renaming the enum value make the repo accept `firstName` with no other change?
2. What would go wrong if `CreateAccount` trimmed `firstName` but sent `params.lastName` raw?
3. Why should `{fields: ['name']}` be a `ServerFailure` and not a name error?
4. In the rules tests, why keep the other part valid in each name test?
5. When would a mapping table between enum names and wire keys be worth it?

## Diff
````diff
diff --git a/lib/features/auth/data/data_sources/auth_remote_data_source.dart b/lib/features/auth/data/data_sources/auth_remote_data_source.dart
index 1550fcb..cde4cee 100644
--- a/lib/features/auth/data/data_sources/auth_remote_data_source.dart
+++ b/lib/features/auth/data/data_sources/auth_remote_data_source.dart
@@ -16,7 +16,8 @@ class AuthRemoteDataSource {
   /// Calls the `createAccount` callable. Throws `FirebaseFunctionsException`
   /// on failure (mapped by the repository).
   Future<void> createAccount({
-    required String name,
+    required String firstName,
+    required String lastName,
     required String email,
     required String phone,
     required String password,
@@ -24,7 +25,8 @@ class AuthRemoteDataSource {
     // Keys must match `parseSignup` in `functions/src/auth/validators.ts`.
     await _functionsProvider.instance.httpsCallable('createAccount').call<void>(
       <String, String>{
-        'name': name,
+        'firstName': firstName,
+        'lastName': lastName,
         'email': email,
         'phone': phone,
         'password': password,
diff --git a/lib/features/auth/data/repositories/auth_repository_impl.dart b/lib/features/auth/data/repositories/auth_repository_impl.dart
index ba184ee..fcb8303 100644
--- a/lib/features/auth/data/repositories/auth_repository_impl.dart
+++ b/lib/features/auth/data/repositories/auth_repository_impl.dart
@@ -23,7 +23,8 @@ class AuthRepositoryImpl implements AuthRepository {
   Future<ApiResult<void>> createAccount(SignupInput input) async {
     try {
       await _dataSource.createAccount(
-        name: input.name,
+        firstName: input.firstName,
+        lastName: input.lastName,
         email: input.email,
         phone: input.phone,
         password: input.password,
diff --git a/lib/features/auth/domain/repositories/auth_repository.dart b/lib/features/auth/domain/repositories/auth_repository.dart
index 684ccb2..8b0bbce 100644
--- a/lib/features/auth/domain/repositories/auth_repository.dart
+++ b/lib/features/auth/domain/repositories/auth_repository.dart
@@ -4,7 +4,8 @@ import '../entities/app_user.dart';
 /// Signup form values. Raw from the form, or normalized when passed to
 /// [AuthRepository.createAccount].
 typedef SignupInput = ({
-  String name,
+  String firstName,
+  String lastName,
   String email,
   String phone,
   String password,
diff --git a/lib/features/auth/domain/signup/signup_rules.dart b/lib/features/auth/domain/signup/signup_rules.dart
index dd6cbc1..955b9e4 100644
--- a/lib/features/auth/domain/signup/signup_rules.dart
+++ b/lib/features/auth/domain/signup/signup_rules.dart
@@ -2,7 +2,8 @@
 // The server stays the source of truth: these only give early feedback.
 // Lengths are UTF-16 units (String.length), same as the server.
 
-enum SignupField { name, email, phone, password }
+// Names match the server `FieldKey`: they are the payload and error keys.
+enum SignupField { firstName, lastName, email, phone, password }
 
 enum SignupFieldError { tooShort, invalid, exists }
 
@@ -28,14 +29,17 @@ const _asciiZero = 0x0030;
 /// Returns the errors per field; an empty map means the input is valid.
 /// Never returns [SignupFieldError.exists]: only the server knows that.
 Map<SignupField, SignupFieldError> validateSignup({
-  required String name,
+  required String firstName,
+  required String lastName,
   required String email,
   required String phone,
   required String password,
 }) {
   final errors = <SignupField, SignupFieldError>{};
-  final nameError = _validateName(name);
-  if (nameError != null) errors[SignupField.name] = nameError;
+  final firstNameError = _validateName(firstName);
+  if (firstNameError != null) errors[SignupField.firstName] = firstNameError;
+  final lastNameError = _validateName(lastName);
+  if (lastNameError != null) errors[SignupField.lastName] = lastNameError;
   if (!_isValidEmail(email)) {
     errors[SignupField.email] = SignupFieldError.invalid;
   }
@@ -61,6 +65,7 @@ PasswordStrength passwordStrength(String password) {
   return PasswordStrength.strong;
 }
 
+// One name part (first or last).
 SignupFieldError? _validateName(String value) {
   final name = value.trim();
   if (name.length < _nameMin) return SignupFieldError.tooShort;
diff --git a/lib/features/auth/domain/usecases/create_account.dart b/lib/features/auth/domain/usecases/create_account.dart
index d2a4673..c2c8d39 100644
--- a/lib/features/auth/domain/usecases/create_account.dart
+++ b/lib/features/auth/domain/usecases/create_account.dart
@@ -15,7 +15,8 @@ class CreateAccount implements UseCase<void, SignupInput> {
   @override
   Future<ApiResult<void>> call(SignupInput params) async {
     final errors = validateSignup(
-      name: params.name,
+      firstName: params.firstName,
+      lastName: params.lastName,
       email: params.email,
       phone: params.phone,
       password: params.password,
@@ -29,7 +30,8 @@ class CreateAccount implements UseCase<void, SignupInput> {
       );
     }
     return _repository.createAccount((
-      name: params.name.trim(),
+      firstName: params.firstName.trim(),
+      lastName: params.lastName.trim(),
       email: normalizeEmail(params.email),
       phone: normalizePhone(params.phone),
       password: params.password,
diff --git a/lib/features/auth/presentation/pages/signup_page.dart b/lib/features/auth/presentation/pages/signup_page.dart
index f2af0cd..4d183c0 100644
--- a/lib/features/auth/presentation/pages/signup_page.dart
+++ b/lib/features/auth/presentation/pages/signup_page.dart
@@ -75,7 +75,8 @@ class _SignupPageState extends State<SignupPage> {
     FocusScope.of(context).unfocus();
     context.read<SignupBloc>().add(
       SignupSubmitted((
-        name: _name.text,
+        firstName: _name.text,
+        lastName: '',
         email: _email.text,
         phone: _phone.text,
         password: _password.text,
@@ -125,7 +126,7 @@ class _SignupPageState extends State<SignupPage> {
                       child: Text(l10n.signupTitle, style: textStyles.h1),
                     ),
                     _ErrorSelector(
-                      field: SignupField.name,
+                      field: SignupField.firstName,
                       builder: (errorText) => HikaTextField(
                         label: l10n.signupNameLabel,
                         placeholder: l10n.signupNamePlaceholder,
@@ -134,7 +135,7 @@ class _SignupPageState extends State<SignupPage> {
                         keyboardType: TextInputType.name,
                         textInputAction: TextInputAction.next,
                         autofillHints: const [AutofillHints.name],
-                        onChanged: (_) => _edited(SignupField.name),
+                        onChanged: (_) => _edited(SignupField.firstName),
                       ),
                     ),
                     _ErrorSelector(
@@ -411,8 +412,9 @@ String _errorText(
   SignupField field,
   SignupFieldError error,
 ) => switch ((field, error)) {
-  (SignupField.name, SignupFieldError.tooShort) => l10n.signupNameTooShort,
-  (SignupField.name, _) => l10n.signupNameInvalid,
+  (SignupField.firstName || SignupField.lastName, SignupFieldError.tooShort) =>
+    l10n.signupNameTooShort,
+  (SignupField.firstName || SignupField.lastName, _) => l10n.signupNameInvalid,
   (SignupField.email, SignupFieldError.exists) => l10n.signupEmailExists,
   (SignupField.email, _) => l10n.signupEmailInvalid,
   (SignupField.phone, SignupFieldError.exists) => l10n.signupPhoneExists,
diff --git a/test/features/auth/data/data_sources/auth_remote_data_source_test.dart b/test/features/auth/data/data_sources/auth_remote_data_source_test.dart
index e6c6c58..83e1c89 100644
--- a/test/features/auth/data/data_sources/auth_remote_data_source_test.dart
+++ b/test/features/auth/data/data_sources/auth_remote_data_source_test.dart
@@ -68,7 +68,8 @@ void main() {
 
     group('createAccount', () {
       Future<void> act() => dataSource.createAccount(
-        name: 'Ahmed',
+        firstName: 'Ahmed',
+        lastName: 'Ali',
         email: 'a@b.co',
         phone: '01012345678',
         password: 'secret123',
@@ -87,7 +88,8 @@ void main() {
         verify(() => mockFunctions.httpsCallable('createAccount')).called(1);
         verify(
           () => mockCallable.call<void>(<String, String>{
-            'name': 'Ahmed',
+            'firstName': 'Ahmed',
+            'lastName': 'Ali',
             'email': 'a@b.co',
             'phone': '01012345678',
             'password': 'secret123',
diff --git a/test/features/auth/data/repositories/auth_repository_impl_test.dart b/test/features/auth/data/repositories/auth_repository_impl_test.dart
index a3319ca..e179469 100644
--- a/test/features/auth/data/repositories/auth_repository_impl_test.dart
+++ b/test/features/auth/data/repositories/auth_repository_impl_test.dart
@@ -16,7 +16,8 @@ class _MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}
 class _MockUser extends Mock implements User {}
 
 const SignupInput _input = (
-  name: 'Ahmed',
+  firstName: 'Ahmed',
+  lastName: 'Ali',
   email: 'ahmed@example.com',
   phone: '01012345678',
   password: 'secret123',
@@ -89,7 +90,8 @@ void main() {
       void stubCreateAccountSucceeds() {
         when(
           () => mockDataSource.createAccount(
-            name: any(named: 'name'),
+            firstName: any(named: 'firstName'),
+            lastName: any(named: 'lastName'),
             email: any(named: 'email'),
             phone: any(named: 'phone'),
             password: any(named: 'password'),
@@ -100,7 +102,8 @@ void main() {
       void stubCreateAccountThrows(Object error) {
         when(
           () => mockDataSource.createAccount(
-            name: any(named: 'name'),
+            firstName: any(named: 'firstName'),
+            lastName: any(named: 'lastName'),
             email: any(named: 'email'),
             phone: any(named: 'phone'),
             password: any(named: 'password'),
@@ -138,7 +141,8 @@ void main() {
         // Assert
         verify(
           () => mockDataSource.createAccount(
-            name: 'Ahmed',
+            firstName: 'Ahmed',
+            lastName: 'Ali',
             email: 'ahmed@example.com',
             phone: '01012345678',
             password: 'secret123',
@@ -170,6 +174,48 @@ void main() {
         },
       );
 
+      test('should return invalid for both name parts when invalid-argument '
+          'fields has firstName and lastName', () async {
+        // Arrange
+        stubCallableError(
+          'invalid-argument',
+          details: {
+            'fields': ['firstName', 'lastName'],
+          },
+        );
+
+        // Act
+        final result = await act();
+
+        // Assert
+        expect(
+          result,
+          const ApiFailure<void>(
+            ValidationFailure({'firstName': 'invalid', 'lastName': 'invalid'}),
+          ),
+        );
+      });
+
+      test(
+        'should return ServerFailure when invalid-argument fields has the old '
+        'name key',
+        () async {
+          // Arrange
+          stubCallableError(
+            'invalid-argument',
+            details: {
+              'fields': ['name'],
+            },
+          );
+
+          // Act
+          final result = await act();
+
+          // Assert
+          expect(result, const ApiFailure<void>(ServerFailure()));
+        },
+      );
+
       test(
         'should return ServerFailure when invalid-argument has no details',
         () async {
diff --git a/test/features/auth/domain/signup/signup_rules_test.dart b/test/features/auth/domain/signup/signup_rules_test.dart
index a85f5a9..e346fdb 100644
--- a/test/features/auth/domain/signup/signup_rules_test.dart
+++ b/test/features/auth/domain/signup/signup_rules_test.dart
@@ -1,18 +1,33 @@
 import 'package:flutter_test/flutter_test.dart';
 import 'package:hika_app/features/auth/domain/signup/signup_rules.dart';
 
-const _validName = 'احمد علي';
+const _validFirstName = 'احمد';
+const _validLastName = 'علي';
 const _validEmail = 'ahmed@hika.com';
 const _validPhone = '01012345678';
 const _validPassword = 'pass1234';
 
 Map<SignupField, SignupFieldError> _validate({
-  String name = _validName,
+  String firstName = _validFirstName,
+  String lastName = _validLastName,
   String email = _validEmail,
   String phone = _validPhone,
   String password = _validPassword,
-}) =>
-    validateSignup(name: name, email: email, phone: phone, password: password);
+}) => validateSignup(
+  firstName: firstName,
+  lastName: lastName,
+  email: email,
+  phone: phone,
+  password: password,
+);
+
+/// Puts [value] in the given name part, the other part stays valid.
+Map<SignupField, SignupFieldError> _validateNamePart(
+  SignupField part,
+  String value,
+) => part == SignupField.firstName
+    ? _validate(firstName: value)
+    : _validate(lastName: value);
 
 void main() {
   group('validateSignup', () {
@@ -25,10 +40,17 @@ void main() {
     test(
       'should return an error for every field when all fields are empty',
       () {
-        final errors = _validate(name: '', email: '', phone: '', password: '');
+        final errors = _validate(
+          firstName: '',
+          lastName: '',
+          email: '',
+          phone: '',
+          password: '',
+        );
 
         expect(errors, {
-          SignupField.name: SignupFieldError.tooShort,
+          SignupField.firstName: SignupFieldError.tooShort,
+          SignupField.lastName: SignupFieldError.tooShort,
           SignupField.email: SignupFieldError.invalid,
           SignupField.phone: SignupFieldError.invalid,
           SignupField.password: SignupFieldError.tooShort,
@@ -36,61 +58,72 @@ void main() {
       },
     );
 
-    group('name', () {
-      test('should accept the name when it has exactly 2 letters', () {
-        final errors = _validate(name: 'اب');
+    for (final part in [SignupField.firstName, SignupField.lastName]) {
+      group(part.name, () {
+        test('should accept the part when it has exactly 2 letters', () {
+          final errors = _validateNamePart(part, 'اب');
 
-        expect(errors, isEmpty);
-      });
+          expect(errors, isEmpty);
+        });
 
-      test('should return tooShort when the name has 1 letter', () {
-        final errors = _validate(name: 'ا');
+        test('should return tooShort when the part has 1 letter', () {
+          final errors = _validateNamePart(part, 'ا');
 
-        expect(errors, {SignupField.name: SignupFieldError.tooShort});
-      });
+          expect(errors, {part: SignupFieldError.tooShort});
+        });
 
-      test('should return tooShort when the name is only 2 letters after trimming spaces', () {
-        final errors = _validate(name: '  ا  ');
+        test('should return tooShort when the part is 1 letter after trimming spaces', () {
+          final errors = _validateNamePart(part, '  ا  ');
 
-        expect(errors, {SignupField.name: SignupFieldError.tooShort});
-      });
+          expect(errors, {part: SignupFieldError.tooShort});
+        });
 
-      test('should accept the name when it has exactly 50 letters', () {
-        final errors = _validate(name: 'ا' * 50);
+        test('should accept the part when it has exactly 50 letters', () {
+          final errors = _validateNamePart(part, 'ا' * 50);
 
-        expect(errors, isEmpty);
-      });
+          expect(errors, isEmpty);
+        });
 
-      test('should accept the name when spaces around it bring it over 50', () {
-        final errors = _validate(name: '  ${'ا' * 50}  ');
+        test(
+          'should accept the part when spaces around it bring it over 50',
+          () {
+            final errors = _validateNamePart(part, '  ${'ا' * 50}  ');
 
-        expect(errors, isEmpty);
-      });
+            expect(errors, isEmpty);
+          },
+        );
 
-      test('should return invalid when the name has 51 letters', () {
-        final errors = _validate(name: 'ا' * 51);
+        test('should return invalid when the part has 51 letters', () {
+          final errors = _validateNamePart(part, 'ا' * 51);
 
-        expect(errors, {SignupField.name: SignupFieldError.invalid});
-      });
+          expect(errors, {part: SignupFieldError.invalid});
+        });
 
-      test('should return invalid when the name has a zero width space', () {
-        final errors = _validate(name: 'احمد${String.fromCharCode(0x200B)}علي');
+        test('should return invalid when the part has a zero width space', () {
+          final errors = _validateNamePart(
+            part,
+            'احمد${String.fromCharCode(0x200B)}علي',
+          );
 
-        expect(errors, {SignupField.name: SignupFieldError.invalid});
-      });
+          expect(errors, {part: SignupFieldError.invalid});
+        });
 
-      test('should return invalid when the name has a bidi override', () {
-        final errors = _validate(name: 'احمد${String.fromCharCode(0x202E)}علي');
+        test('should return invalid when the part has a bidi override', () {
+          final errors = _validateNamePart(
+            part,
+            'احمد${String.fromCharCode(0x202E)}علي',
+          );
 
-        expect(errors, {SignupField.name: SignupFieldError.invalid});
-      });
+          expect(errors, {part: SignupFieldError.invalid});
+        });
 
-      test('should return invalid when the name has a control character', () {
-        final errors = _validate(name: 'احمد\u0000علي');
+        test('should return invalid when the part has a control character', () {
+          final errors = _validateNamePart(part, 'احمد\u0000علي');
 
-        expect(errors, {SignupField.name: SignupFieldError.invalid});
+          expect(errors, {part: SignupFieldError.invalid});
+        });
       });
-    });
+    }
 
     group('email', () {
       test(
diff --git a/test/features/auth/domain/usecases/create_account_test.dart b/test/features/auth/domain/usecases/create_account_test.dart
index 5509ecb..3eda8b7 100644
--- a/test/features/auth/domain/usecases/create_account_test.dart
+++ b/test/features/auth/domain/usecases/create_account_test.dart
@@ -8,7 +8,8 @@ import 'package:mocktail/mocktail.dart';
 class _MockAuthRepository extends Mock implements AuthRepository {}
 
 const SignupInput _validInput = (
-  name: 'Ali Hassan',
+  firstName: 'Ali',
+  lastName: 'Hassan',
   email: 'ali@hika.com',
   phone: '01012345678',
   password: 'pass1234',
@@ -30,7 +31,8 @@ void main() {
         'invalid', () async {
       // Arrange
       const input = (
-        name: 'A',
+        firstName: 'A',
+        lastName: 'H',
         email: 'not-an-email',
         phone: '01012345678',
         password: 'short',
@@ -44,7 +46,8 @@ void main() {
         result,
         const ApiFailure<void>(
           ValidationFailure({
-            'name': 'tooShort',
+            'firstName': 'tooShort',
+            'lastName': 'tooShort',
             'email': 'invalid',
             'password': 'tooShort',
           }),
@@ -54,7 +57,13 @@ void main() {
 
     test('should not call the repository when the input is invalid', () async {
       // Act
-      await useCase((name: '', email: '', phone: '', password: ''));
+      await useCase((
+        firstName: '',
+        lastName: '',
+        email: '',
+        phone: '',
+        password: '',
+      ));
 
       // Assert
       verifyNever(() => mockRepository.createAccount(any()));
@@ -65,7 +74,8 @@ void main() {
       when(() => mockRepository.createAccount(any()))
           .thenAnswer((_) async => const ApiSuccess<void>(null));
       const input = (
-        name: '  Ali Hassan ',
+        firstName: '  Ali ',
+        lastName: ' Hassan  ',
         email: ' Ali@Hika.COM ',
         phone: '٠١٠ ١٢٣٤ ٥٦٧٨',
         password: ' pass 1234 ',
@@ -77,7 +87,8 @@ void main() {
       // Assert
       verify(
         () => mockRepository.createAccount((
-          name: 'Ali Hassan',
+          firstName: 'Ali',
+          lastName: 'Hassan',
           email: 'ali@hika.com',
           phone: '01012345678',
           password: ' pass 1234 ',
diff --git a/test/features/auth/presentation/bloc/signup_bloc_test.dart b/test/features/auth/presentation/bloc/signup_bloc_test.dart
index 01da1f3..07fa649 100644
--- a/test/features/auth/presentation/bloc/signup_bloc_test.dart
+++ b/test/features/auth/presentation/bloc/signup_bloc_test.dart
@@ -16,7 +16,8 @@ class _MockCreateAccount extends Mock implements CreateAccount {}
 class _MockSignInWithEmail extends Mock implements SignInWithEmail {}
 
 const SignupInput _input = (
-  name: 'Ali Hassan',
+  firstName: 'Ali',
+  lastName: 'Hassan',
   email: ' Ali@Hika.com ',
   phone: '01012345678',
   password: 'pass1234',
@@ -84,7 +85,7 @@ void main() {
         'should show field errors and not sign in when the input is invalid',
         setUp: () => stubCreate(
           const ApiFailure(
-            ValidationFailure({'name': 'tooShort', 'email': 'invalid'}),
+            ValidationFailure({'lastName': 'tooShort', 'email': 'invalid'}),
           ),
         ),
         build: buildBloc,
@@ -93,7 +94,7 @@ void main() {
           _loading,
           SignupState(
             fieldErrors: {
-              SignupField.name: SignupFieldError.tooShort,
+              SignupField.lastName: SignupFieldError.tooShort,
               SignupField.email: SignupFieldError.invalid,
             },
           ),
@@ -288,7 +289,7 @@ void main() {
         seed: () => const SignupState(
           fieldErrors: {SignupField.phone: SignupFieldError.invalid},
         ),
-        act: (bloc) => bloc.add(const SignupFieldEdited(SignupField.name)),
+        act: (bloc) => bloc.add(const SignupFieldEdited(SignupField.firstName)),
         expect: () => const <SignupState>[],
       );
     });
diff --git a/test/features/auth/presentation/pages/signup_page_test.dart b/test/features/auth/presentation/pages/signup_page_test.dart
index 7b6295e..5f1fc6c 100644
--- a/test/features/auth/presentation/pages/signup_page_test.dart
+++ b/test/features/auth/presentation/pages/signup_page_test.dart
@@ -130,13 +130,22 @@ bool _anyFieldFocused(WidgetTester tester) => tester
     .widgetList<EditableText>(find.byType(EditableText))
     .any((e) => e.focusNode.hasFocus);
 
-/// The four inputs in form order: name, email, phone, password.
-Finder _input(SignupField field) => find.byType(TextField).at(field.index);
+/// The four inputs in form order: one name field (first name), email, phone,
+/// password.
+const _formOrder = [
+  SignupField.firstName,
+  SignupField.email,
+  SignupField.phone,
+  SignupField.password,
+];
+
+Finder _input(SignupField field) =>
+    find.byType(TextField).at(_formOrder.indexOf(field));
 
 VoidCallback? _onSubmit(WidgetTester tester) => _button(tester).onPressed;
 
 Future<void> _fillAll(WidgetTester tester) async {
-  await tester.enterText(_input(SignupField.name), ' أحمد ');
+  await tester.enterText(_input(SignupField.firstName), ' أحمد ');
   await tester.enterText(_input(SignupField.email), 'A@B.com ');
   await tester.enterText(_input(SignupField.phone), '٠١٠ 12345678');
   await tester.enterText(_input(SignupField.password), 'secret12');
@@ -147,7 +156,7 @@ void main() {
   late _MockSignupBloc bloc;
 
   setUpAll(() {
-    registerFallbackValue(const SignupFieldEdited(SignupField.name));
+    registerFallbackValue(const SignupFieldEdited(SignupField.firstName));
   });
 
   setUp(() {
@@ -163,7 +172,7 @@ void main() {
       await _pump(tester, bloc);
 
       // Act: three of four filled
-      await tester.enterText(_input(SignupField.name), 'أحمد');
+      await tester.enterText(_input(SignupField.firstName), 'أحمد');
       await tester.enterText(_input(SignupField.email), 'a@b.com');
       await tester.enterText(_input(SignupField.phone), '01012345678');
       await tester.pump();
@@ -200,7 +209,8 @@ void main() {
       verify(
         () => bloc.add(
           const SignupSubmitted((
-            name: ' أحمد ',
+            firstName: ' أحمد ',
+            lastName: '',
             email: 'A@B.com ',
             phone: '٠١٠ 12345678',
             password: 'secret12',
@@ -210,7 +220,7 @@ void main() {
     });
 
     for (final field in [
-      SignupField.name,
+      SignupField.firstName,
       SignupField.email,
       SignupField.phone,
     ]) {
@@ -246,9 +256,9 @@ void main() {
     );
 
     const errorTexts = [
-      (SignupField.name, SignupFieldError.tooShort, 'الاسم قصير جدا'),
-      (SignupField.name, SignupFieldError.invalid, 'الاسم غير صالح'),
-      (SignupField.name, SignupFieldError.exists, 'الاسم غير صالح'),
+      (SignupField.firstName, SignupFieldError.tooShort, 'الاسم قصير جدا'),
+      (SignupField.firstName, SignupFieldError.invalid, 'الاسم غير صالح'),
+      (SignupField.firstName, SignupFieldError.exists, 'الاسم غير صالح'),
       (
         SignupField.email,
         SignupFieldError.invalid,
@@ -384,7 +394,7 @@ void main() {
         when(() => bloc.state).thenReturn(
           const SignupState(
             fieldErrors: {
-              SignupField.name: SignupFieldError.tooShort,
+              SignupField.firstName: SignupFieldError.tooShort,
               SignupField.email: SignupFieldError.exists,
               SignupField.phone: SignupFieldError.invalid,
               SignupField.password: SignupFieldError.tooShort,
@@ -424,7 +434,7 @@ void main() {
       await _pump(tester, bloc);
 
       // Act
-      await tester.tap(_input(SignupField.name), warnIfMissed: false);
+      await tester.tap(_input(SignupField.firstName), warnIfMissed: false);
       await tester.pump();
 
       // Assert
@@ -506,7 +516,8 @@ void main() {
       verify(
         () => bloc.add(
           const SignupSubmitted((
-            name: ' أحمد ',
+            firstName: ' أحمد ',
+            lastName: '',
             email: 'A@B.com ',
             phone: '٠١٠ 12345678',
             password: 'secret12',
````
