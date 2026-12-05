# auth-01-03 — `AppUser` + `AuthRepository` + `WatchSession`

## Problem
- The app needs a pure domain contract for "who is signed in, over time" before the data layer (04) and `AuthBloc` (05) exist

## Assumptions
- S5: `AppUser` holds only `uid` (nothing reads more in 01)
- `null` in the stream = guest (no separate "guest" entity)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `Stream<AppUser?>` (nullable) | `sealed Session` (`SignedIn` / `Guest`) · `Stream<ApiResult<AppUser?>>` | Matches `authStateChanges()` 1:1; the Bloc turns it into sealed states | "guest" is implicit as `null` |
| No `ApiResult` around the stream | Wrap each event in `ApiResult` | Errors are stream errors; `emit.forEach(onError:)` in 05 handles them (S4) | Errors skip the typed `Failure` path |
| `WatchSession` not extending `UseCase<T, Params>` | Use the base `UseCase` with `NoParams` | Base `UseCase` returns `Future<ApiResult>`; same shape as `ObserveConnectivity` | Two use-case shapes in the codebase |
| `watchSession()` method | Getter like `onlineStream` | Named as the plan; each call may start a new subscription | Not identical to `ConnectivityRepository` |
| `AppUser` with `Equatable` | Plain class · record | Bloc states compare users; same as `AppConfig` | One small dependency (already used) |

## Thinking steps
1. Read the plan: domain only, 3 files + 1 test
2. Find the existing stream use case → `ObserveConnectivity`
3. Smallest entity that 05 / 06 need → `uid` only
4. Contract returns what Firebase gives, in domain terms (`AppUser?`)
5. Use case forwards the stream; test proves the order and completion are kept

## Files
- `lib/features/auth/domain/entities/app_user.dart` — signed-in user (`uid`)
- `lib/features/auth/domain/repositories/auth_repository.dart` — contract `watchSession()`
- `lib/features/auth/domain/usecases/watch_session.dart` — use case the Bloc depends on
- `test/features/auth/domain/usecases/watch_session_test.dart` — forwards the stream

## Principles & patterns
- **Dependency inversion** — domain owns the `AuthRepository` interface, data (04) implements it — overkill for a one-screen app with no tests
- **Thin use case** — only forwards; keeps "Bloc depends only on use cases" — overkill if the project allowed Blocs to use repositories directly
- **Domain purity** — no Firebase `User` leaks out; `AppUser` is ours

## Tests
- `should forward the repository session stream when called` — `null → user → null` arrives in order and the stream completes; `verify` shows the repository was called once
- Not tested: `AppUser` equality on its own — `Equatable` is library code; 04 / 05 tests compare users anyway
- Mutation: returning `Stream.empty()` in `WatchSession` fails the test

## Quiz
1. Why is the stream `AppUser?` and not `ApiResult<AppUser?>`?
2. Why doesn't `WatchSession` extend the base `UseCase` class?
3. What breaks if the domain returned Firebase's `User` directly?
4. Why does the test list `emitsDone` at the end?
5. When would a `sealed Session` type be better than `null` for guest?

## Diff
````diff
diff --git a/lib/features/auth/domain/entities/app_user.dart b/lib/features/auth/domain/entities/app_user.dart
new file mode 100644
index 0000000..7af7d31
--- /dev/null
+++ b/lib/features/auth/domain/entities/app_user.dart
@@ -0,0 +1,12 @@
+import 'package:equatable/equatable.dart';
+
+/// The signed-in user. Holds only the Firebase `uid` for now; profile fields
+/// are added when a screen needs them.
+final class AppUser extends Equatable {
+  const AppUser({required this.uid});
+
+  final String uid;
+
+  @override
+  List<Object> get props => [uid];
+}
diff --git a/lib/features/auth/domain/repositories/auth_repository.dart b/lib/features/auth/domain/repositories/auth_repository.dart
new file mode 100644
index 0000000..e2bce8a
--- /dev/null
+++ b/lib/features/auth/domain/repositories/auth_repository.dart
@@ -0,0 +1,6 @@
+import '../entities/app_user.dart';
+
+abstract interface class AuthRepository {
+  /// Emits the signed-in user, or `null` for a guest, on every session change.
+  Stream<AppUser?> watchSession();
+}
diff --git a/lib/features/auth/domain/usecases/watch_session.dart b/lib/features/auth/domain/usecases/watch_session.dart
new file mode 100644
index 0000000..0f37b3c
--- /dev/null
+++ b/lib/features/auth/domain/usecases/watch_session.dart
@@ -0,0 +1,10 @@
+import '../entities/app_user.dart';
+import '../repositories/auth_repository.dart';
+
+class WatchSession {
+  WatchSession(this._repository);
+
+  final AuthRepository _repository;
+
+  Stream<AppUser?> call() => _repository.watchSession();
+}
diff --git a/test/features/auth/domain/usecases/watch_session_test.dart b/test/features/auth/domain/usecases/watch_session_test.dart
new file mode 100644
index 0000000..7f2fff2
--- /dev/null
+++ b/test/features/auth/domain/usecases/watch_session_test.dart
@@ -0,0 +1,30 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/features/auth/domain/entities/app_user.dart';
+import 'package:hika_app/features/auth/domain/repositories/auth_repository.dart';
+import 'package:hika_app/features/auth/domain/usecases/watch_session.dart';
+import 'package:mocktail/mocktail.dart';
+
+class MockAuthRepository extends Mock implements AuthRepository {}
+
+void main() {
+  late MockAuthRepository mockRepository;
+  late WatchSession useCase;
+
+  setUp(() {
+    mockRepository = MockAuthRepository();
+    useCase = WatchSession(mockRepository);
+  });
+
+  group('WatchSession', () {
+    test('should forward the repository session stream when called', () {
+      const user = AppUser(uid: 'uid-1');
+      when(() => mockRepository.watchSession())
+          .thenAnswer((_) => Stream.fromIterable([null, user, null]));
+
+      final stream = useCase();
+
+      expect(stream, emitsInOrder(<Object?>[null, user, null, emitsDone]));
+      verify(() => mockRepository.watchSession()).called(1);
+    });
+  });
+}
````
