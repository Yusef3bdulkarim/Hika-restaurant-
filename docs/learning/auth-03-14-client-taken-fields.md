# auth-03-14 — Client: map `already-exists {fields}`

## Problem
- Server (03-13) now sends `already-exists` with `details.fields: [..]` (list) instead of `{field}` → the old client parser saw an unknown shape → `ServerFailure` → generic error, the "email exists" / "phone exists" messages never showed
- Client must read the list and show one message per taken field (email + phone at once)

## Assumptions
- Old `{field}` shape → `ServerFailure` (no backward compatibility): server and app ship together, no old server is live
- `profile` in `fields` (from `saveProfile`) is not a signup field → `ServerFailure` here; `completeProfile` maps its own errors later
- Bloc + page already handle many field errors at once (map) → no presentation code change, one widget test proves it

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| One shared `_fieldsFailure(details, error)` for `invalid-argument` + `already-exists` | Two copies of the same `switch` pattern | Same contract on the server → one parser; only the error name differs | Both codes must keep the same shape (they do, decision 1) |
| All-or-nothing: any non-string / unknown key → `ServerFailure` | Keep the known keys, drop the rest | Never show a partial or guessed field error; a bad payload is a server bug | One bad key hides the good ones |
| Empty list → `ServerFailure` | `ValidationFailure({})` | An empty map = failure with nothing to show → silent failure | none |
| Drop the old `{field}` shape | Accept both shapes | No old server exists; dual parsing = dead code | none now |

## Thinking steps
1. What changed on the wire? `{field: 'email'}` → `{fields: ['email', 'phone']}`
2. `invalid-argument` already parses `{fields}` with the same rules → extract it, pass the error kind
3. Keep the guard (non-empty, every item a known `String`) so bad payloads fail loudly as `ServerFailure`
4. Bloc/page already render a `Map<SignupField, SignupFieldError>` → only prove it with one widget test
5. Update the old `{field}` tests to the new shape, keep one that proves the old shape is now rejected

## Files
- `lib/features/auth/data/repositories/auth_repository_impl.dart` — `_mapCreateAccountError` → `_fieldsFailure` for both codes
- `test/features/auth/data/repositories/auth_repository_impl_test.dart` — 5 old `{field}` tests → 8 `{fields}` tests
- `test/features/auth/presentation/pages/signup_page_test.dart` — +1: both "exists" messages show

## Principles & patterns
- **Extract function (DRY on real duplication)** — two identical `switch` blocks → one helper with a parameter — overkill for a single use
- **Parse, don't validate / fail loudly** — the payload is either fully valid or `ServerFailure`, never half-trusted — overkill for data you fully control in-process
- **Contract tests at the boundary** — one test per shape the server can send — overkill for internal calls with typed signatures

## Tests
- `should return email exists when already-exists fields names the email` — single field path
- `should return phone exists when already-exists fields names the phone` — second key
- `should return both exists errors when already-exists fields names email and phone` — the bug this fix round is for
- `should return ServerFailure when already-exists has no details` — null details
- `should return ServerFailure when already-exists uses the old single field shape` — proves the old contract is gone, no silent fallback
- `should return ServerFailure when already-exists fields is empty` — no empty `ValidationFailure`
- `should return ServerFailure when already-exists fields has a non string` — type guard
- `should return ServerFailure when already-exists fields has the profile key` — known server key that is not a signup field
- `signup_page_test`: `should show both messages when the email and phone exist` — UI shows two errors at once
- Mutations 2/2 killed: `exists` ↔ `invalid` swapped · empty list allowed
- Not tested: unknown string key under `already-exists` — same `_fieldsFailure` path as the `invalid-argument` unknown-key test
- Review nit (not fixed): the phone message literal appears twice in `signup_page_test`; a `_phoneExists` const like `_emailExists` would be cleaner

## Quiz
1. Why return `ServerFailure` for `{fields: []}` instead of `ValidationFailure({})`?
2. `fields: ['email', 'birthday']` — why not show the email error and ignore `birthday`?
3. Why is the `profile` key rejected here even though the server sends it?
4. What would break if `_fieldsFailure` took the error as a `String` instead of `SignupFieldError`?
5. When would keeping support for the old `{field}` shape be the right call?

## Diff
````diff
diff --git a/lib/features/auth/data/repositories/auth_repository_impl.dart b/lib/features/auth/data/repositories/auth_repository_impl.dart
index 64759d3..ba184ee 100644
--- a/lib/features/auth/data/repositories/auth_repository_impl.dart
+++ b/lib/features/auth/data/repositories/auth_repository_impl.dart
@@ -64,20 +64,19 @@ final Set<String> _fieldKeys = {for (final f in SignupField.values) f.name};
 /// [ServerFailure] (never a partial or guessed field error).
 Failure _mapCreateAccountError(FirebaseFunctionsException e) =>
     switch (e.code) {
-      'invalid-argument' => switch (e.details) {
-        {'fields': final List<Object?> fields}
-            when fields.isNotEmpty &&
-                fields.every((f) => f is String && _fieldKeys.contains(f)) =>
-          ValidationFailure({
-            for (final f in fields.cast<String>())
-              f: SignupFieldError.invalid.name,
-          }),
-        _ => const ServerFailure(),
-      },
-      'already-exists' => switch (e.details) {
-        {'field': final String field} when _fieldKeys.contains(field) =>
-          ValidationFailure({field: SignupFieldError.exists.name}),
-        _ => const ServerFailure(),
-      },
+      'invalid-argument' => _fieldsFailure(e.details, SignupFieldError.invalid),
+      'already-exists' => _fieldsFailure(e.details, SignupFieldError.exists),
       _ => mapFirebaseException(e),
     };
+
+/// `{fields: [..]}` with known keys only → every field gets [error].
+Failure _fieldsFailure(Object? details, SignupFieldError error) =>
+    switch (details) {
+      {'fields': final List<Object?> fields}
+          when fields.isNotEmpty &&
+              fields.every((f) => f is String && _fieldKeys.contains(f)) =>
+        ValidationFailure({
+          for (final f in fields.cast<String>()) f: error.name,
+        }),
+      _ => const ServerFailure(),
+    };
diff --git a/test/features/auth/data/repositories/auth_repository_impl_test.dart b/test/features/auth/data/repositories/auth_repository_impl_test.dart
index 3f76ca9..a3319ca 100644
--- a/test/features/auth/data/repositories/auth_repository_impl_test.dart
+++ b/test/features/auth/data/repositories/auth_repository_impl_test.dart
@@ -184,19 +184,16 @@ void main() {
         },
       );
 
-      test(
-        'should return ServerFailure when invalid-argument fields is not a list',
-        () async {
-          // Arrange
-          stubCallableError('invalid-argument', details: {'fields': 'email'});
+      test('should return ServerFailure when invalid-argument fields is not a list', () async {
+        // Arrange
+        stubCallableError('invalid-argument', details: {'fields': 'email'});
 
-          // Act
-          final result = await act();
+        // Act
+        final result = await act();
 
-          // Assert
-          expect(result, const ApiFailure<void>(ServerFailure()));
-        },
-      );
+        // Assert
+        expect(result, const ApiFailure<void>(ServerFailure()));
+      });
 
       test(
         'should return ServerFailure when invalid-argument fields is empty',
@@ -215,53 +212,52 @@ void main() {
         },
       );
 
-      test(
-        'should return ServerFailure when invalid-argument fields has a non string',
-        () async {
-          // Arrange
-          stubCallableError(
-            'invalid-argument',
-            details: {
-              'fields': ['email', 1],
-            },
-          );
+      test('should return ServerFailure when invalid-argument fields has a non string', () async {
+        // Arrange
+        stubCallableError(
+          'invalid-argument',
+          details: {
+            'fields': ['email', 1],
+          },
+        );
 
-          // Act
-          final result = await act();
+        // Act
+        final result = await act();
 
-          // Assert
-          expect(result, const ApiFailure<void>(ServerFailure()));
-        },
-      );
+        // Assert
+        expect(result, const ApiFailure<void>(ServerFailure()));
+      });
+
+      test('should return ServerFailure when invalid-argument has an unknown field key', () async {
+        // Arrange
+        stubCallableError(
+          'invalid-argument',
+          details: {
+            'fields': ['email', 'birthday'],
+          },
+        );
+
+        // Act
+        final result = await act();
+
+        // Assert
+        expect(result, const ApiFailure<void>(ServerFailure()));
+      });
 
       test(
-        'should return ServerFailure when invalid-argument has an unknown field key',
+        'should return email exists when already-exists fields names the email',
         () async {
           // Arrange
           stubCallableError(
-            'invalid-argument',
+            'already-exists',
             details: {
-              'fields': ['email', 'birthday'],
+              'fields': ['email'],
             },
           );
 
           // Act
           final result = await act();
 
-          // Assert
-          expect(result, const ApiFailure<void>(ServerFailure()));
-        },
-      );
-
-      test(
-        'should return email exists when already-exists names the email',
-        () async {
-          // Arrange
-          stubCallableError('already-exists', details: {'field': 'email'});
-
-          // Act
-          final result = await act();
-
           // Assert
           expect(
             result,
@@ -271,10 +267,15 @@ void main() {
       );
 
       test(
-        'should return phone exists when already-exists names the phone',
+        'should return phone exists when already-exists fields names the phone',
         () async {
           // Arrange
-          stubCallableError('already-exists', details: {'field': 'phone'});
+          stubCallableError(
+            'already-exists',
+            details: {
+              'fields': ['phone'],
+            },
+          );
 
           // Act
           final result = await act();
@@ -287,6 +288,27 @@ void main() {
         },
       );
 
+      test('should return both exists errors when already-exists fields names email and phone', () async {
+        // Arrange
+        stubCallableError(
+          'already-exists',
+          details: {
+            'fields': ['email', 'phone'],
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
+            ValidationFailure({'email': 'exists', 'phone': 'exists'}),
+          ),
+        );
+      });
+
       test(
         'should return ServerFailure when already-exists has no details',
         () async {
@@ -301,25 +323,22 @@ void main() {
         },
       );
 
-      test(
-        'should return ServerFailure when already-exists field is not a string',
-        () async {
-          // Arrange
-          stubCallableError('already-exists', details: {'field': 1});
+      test('should return ServerFailure when already-exists uses the old single field shape', () async {
+        // Arrange
+        stubCallableError('already-exists', details: {'field': 'email'});
 
-          // Act
-          final result = await act();
+        // Act
+        final result = await act();
 
-          // Assert
-          expect(result, const ApiFailure<void>(ServerFailure()));
-        },
-      );
+        // Assert
+        expect(result, const ApiFailure<void>(ServerFailure()));
+      });
 
       test(
-        'should return ServerFailure when already-exists has an unknown field key',
+        'should return ServerFailure when already-exists fields is empty',
         () async {
           // Arrange
-          stubCallableError('already-exists', details: {'field': 'profile'});
+          stubCallableError('already-exists', details: {'fields': <Object?>[]});
 
           // Act
           final result = await act();
@@ -329,6 +348,38 @@ void main() {
         },
       );
 
+      test('should return ServerFailure when already-exists fields has a non string', () async {
+        // Arrange
+        stubCallableError(
+          'already-exists',
+          details: {
+            'fields': ['email', 1],
+          },
+        );
+
+        // Act
+        final result = await act();
+
+        // Assert
+        expect(result, const ApiFailure<void>(ServerFailure()));
+      });
+
+      test('should return ServerFailure when already-exists fields has the profile key', () async {
+        // Arrange
+        stubCallableError(
+          'already-exists',
+          details: {
+            'fields': ['profile'],
+          },
+        );
+
+        // Act
+        final result = await act();
+
+        // Assert
+        expect(result, const ApiFailure<void>(ServerFailure()));
+      });
+
       test(
         'should return NetworkFailure when the callable is unavailable',
         () async {
diff --git a/test/features/auth/presentation/pages/signup_page_test.dart b/test/features/auth/presentation/pages/signup_page_test.dart
index aa3674f..7b6295e 100644
--- a/test/features/auth/presentation/pages/signup_page_test.dart
+++ b/test/features/auth/presentation/pages/signup_page_test.dart
@@ -310,6 +310,27 @@ void main() {
       expect(find.text('يوجد حساب بهذا البريد الإلكتروني'), findsOneWidget);
     });
 
+    testWidgets('should show both messages when the email and phone exist', (
+      tester,
+    ) async {
+      // Arrange
+      when(() => bloc.state).thenReturn(
+        const SignupState(
+          fieldErrors: {
+            SignupField.email: SignupFieldError.exists,
+            SignupField.phone: SignupFieldError.exists,
+          },
+        ),
+      );
+
+      // Act
+      await _pump(tester, bloc);
+
+      // Assert
+      expect(find.text(_emailExists), findsOneWidget);
+      expect(find.text('يوجد حساب بهذا الرقم'), findsOneWidget);
+    });
+
     testWidgets('should show the hint when the password has no error', (
       tester,
     ) async {
````
