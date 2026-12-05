# Auth / 01 — Auth session

- **Goal:** the app knows on every start whether a user is signed in (`AuthBloc`, global), and the splash
  sends a signed-in user straight home (no welcome). iOS gets its Firebase options.
- **Branch:** `feat/auth-session` (exists, from `develop`)
- **API:** Firebase Auth SDK only — `FirebaseAuth.authStateChanges()`. No callable, no Firestore read
- **Out of scope:**
  - Sign-in / sign-up / reset (03-05) · `signOut` + session-lost sheet `M2-01-Splash-Session` / `M8-33-Session` (06)
  - `AuthFailure(reason)` + `FirebaseAuthException` mapping (moved to 04, first use)
  - `users/{uid}` profile (name, phone) on `AppUser` — added when a screen needs it
  - iOS schemes / flavors / build configs in Xcode (need a Mac) · iOS signing (needs the Apple Developer account)
- **Decision points for the user:** all settled 2026-12-05 (see below)

## Decisions (user, 2026-12-05)

1. **iOS = Firebase only.** Register the iOS apps in both Firebase projects + iOS options in
   `firebase_options_*.dart` (closes the `UnsupportedError` known issue) + real bundle IDs in
   `project.pbxproj`. Xcode schemes wait for a Mac (hand-editing them on Windows cannot be tested).
2. **First use rule** (same as `cloud_functions` → 03): `AuthFailure` + mapping → 04 (login),
   `signOut` → 06 (A5 needs "user signed out" vs "session lost"). The breakdown row is updated.
3. **Splash reads the session through `AuthBloc`** (user's pick, same as the recommendation).
   `SplashBloc` waits for the first state that is not `AuthUnknown`, like it waits for `AppConfigBloc`.
   Alternatives: a `GetCurrentUser` use case reading `currentUser` (a second path to the same fact; on a
   cold start `currentUser` can still be `null` before Firebase restores the user) · a `go_router` redirect
   (spreads the start-up order over two places; the splash already owns it)

## Assumptions (say if any is wrong)

- S1 `authStateChanges()` emits once right after subscribe (restored user or `null`), so `AuthUnknown`
  never lasts long. No timeout; the splash slow hint covers a slow start
- S2 Order on the splash: force update → optional update → maintenance → **session** → first launch.
  Signed-in → home even on first launch (iOS keeps the Firebase user in the Keychain after a reinstall)
- S3 Config fails + signed in → home (a signed-in user is a returning user; same as today's
  "not first launch" branch)
- S4 Stream error in `AuthBloc` → `AuthGuest`. Firebase keeps the user on disk, so the next start restores
  it; guest browsing is the safe fallback and never blocks the splash. 06 decides if this needs the sheet
- S5 `AppUser` holds only `uid` for now (nothing reads more in 01)
- S6 Auth emulator opt-in with the same `USE_EMULATOR` flag as Firestore, port `9099` (`firebase.json`)
- S7 No sign-in UI exists yet, so the signed-in path is covered by tests only; device check after 04

---

## 01 — iOS Firebase options

- **Layer:** wiring (ops + config)
- **Goal:** `firebaseOptionsFor(flavor)` works on iOS for dev and prod.
- **Touch:**
  - Firebase console (user): add iOS app `com.hika.app.dev` in `hika-dev-3fb2e`, `com.hika.app` in `hika-279b8`
  - `flutterfire configure` per flavor with **both** `android,ios` platforms (one platform only would drop the
    Android options) → `lib/core/firebase/firebase_options_dev.dart`, `firebase_options_prod.dart`, `firebase.json`
  - `ios/Runner.xcodeproj/project.pbxproj`: `com.example.hikaApp` → `com.hika.app` (Runner),
    `com.hika.app.RunnerTests` (tests). No scheme / config changes
  - `GoogleService-Info.plist`: keep it only if flutterfire writes it on Windows; not needed by
    `firebase_core` (options are passed in Dart). Say what happened in the Handoff
  - `test/core/firebase/firebase_options_test.dart`: add iOS cases
- **Do NOT touch:** Android options (diff must show them unchanged), `ios/Runner/Info.plist`, schemes,
  `lib/bootstrap.dart`
- **Done when:** `should return ios options when platform is iOS` (dev + prod, `debugDefaultTargetPlatformOverride`)
  pass · Android tests unchanged and passing · known issue "iOS: Firebase options not generated" closed in
  `docs/progress.md` (rewrite it as "iOS schemes / flavors need a Mac") · analyze clean
- **Model:** Sonnet · **Owner:** Shared (user: console + `flutterfire`; Claude: pbxproj, tests) · **Status:** done

## 02 — `firebase_auth` + `FirebaseAuthProvider`

- **Layer:** data (core)
- **Goal:** one place that owns `FirebaseAuth.instance` and the emulator switch.
- **Touch:**
  - `pubspec.yaml`: `flutter pub add firebase_auth` (latest stable)
  - create `lib/core/firebase/firebase_auth_provider.dart`: `FirebaseAuthProvider` like `FirestoreProvider`
    (`USE_EMULATOR` → `useAuthEmulator('localhost', 9099)`)
  - `lib/core/di/injection.dart`: `registerLazySingleton<FirebaseAuthProvider>`
  - create `test/core/firebase/firebase_auth_provider_test.dart` following `firestore_provider_test.dart`
- **Do NOT touch:** `FirestoreProvider`, `firebase_failure_mapper.dart`
- **Done when:** provider test passes · `flutter run --flavor dev -t lib/main_dev.dart` starts on the phone ·
  analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 03 — `AppUser` + `AuthRepository` + `WatchSession`

- **Layer:** domain
- **Goal:** a pure contract for "who is signed in, over time".
- **Touch:**
  - create `lib/features/auth/domain/entities/app_user.dart`: `final class AppUser extends Equatable` (`uid`)
  - create `lib/features/auth/domain/repositories/auth_repository.dart`: `Stream<AppUser?> watchSession()`
  - create `lib/features/auth/domain/usecases/watch_session.dart`: `WatchSession` returns the stream
    (same shape as `ObserveConnectivity`)
  - create `test/features/auth/domain/usecases/watch_session_test.dart`
- **Do NOT touch:** anything outside `features/auth/domain` + its test
- **Done when:** `should forward the repository session stream when called` passes · no `package:flutter`
  import under `domain/` · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 04 — Auth data source + repository + DI

- **Layer:** data + wiring
- **Goal:** map `authStateChanges()` to `AppUser?`.
- **Touch:**
  - create `lib/features/auth/data/data_sources/auth_remote_data_source.dart`: `Stream<User?> authStateChanges()`
    from `FirebaseAuthProvider`
  - create `lib/features/auth/data/repositories/auth_repository_impl.dart`: `User` → `AppUser(uid)`, `null` → `null`
  - `lib/core/di/injection.dart`: data source, repository, `WatchSession` (lazy singletons)
  - tests: `test/features/auth/data/data_sources/auth_remote_data_source_test.dart`,
    `test/features/auth/data/repositories/auth_repository_impl_test.dart` (mock `FirebaseAuth`, `User`)
- **Do NOT touch:** domain files (03), splash
- **Done when:** `should emit AppUser with the uid when Firebase has a user` · `should emit null when Firebase
  has no user` · `should follow sign-in then sign-out in order` pass · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 05 — `AuthBloc` (global)

- **Layer:** presentation + wiring
- **Goal:** app-wide session state.
- **Touch:**
  - create `lib/features/auth/presentation/bloc/auth_bloc.dart` (+ `auth_event.dart`, `auth_state.dart` as `part`s):
    events `sealed AuthEvent` → `AuthStarted`; states `sealed AuthState` → `AuthUnknown` (initial) /
    `AuthGuest` / `AuthSignedIn(AppUser)`. `AuthStarted` with `restartable()` + `emit.forEach` over
    `WatchSession` · `onError` → `AuthGuest` (S4, commented)
  - `lib/core/di/injection.dart`: `registerLazySingleton<AuthBloc>`
  - `lib/app.dart`: `BlocProvider<AuthBloc>.value` in `MultiBlocProvider`, `add(AuthStarted())` in `initState`
  - create `test/features/auth/presentation/bloc/auth_bloc_test.dart`; `test/app_test.dart`: `AuthBloc` is provided
- **Do NOT touch:** splash files (06), router
- **Done when:** `should start as AuthUnknown` · `should emit AuthSignedIn when the session has a user` ·
  `should emit AuthGuest when the session is null` · `should follow session changes in order` ·
  `should emit AuthGuest when the session stream fails` · app test pass · analyze clean
- **Model:** Sonnet · **Owner:** Claude (Bloc stage 1) · **Status:** done

## 06 — Splash routes by session

- **Layer:** presentation + wiring
- **Goal:** signed-in → home (skip welcome) on every entry route of the splash (S2, S3).
- **Touch:**
  - `lib/features/app_config/presentation/bloc/splash_bloc.dart`: take `AuthBloc`; one helper
    (e.g. `_entryRoute()`) waits for the first non-`AuthUnknown` state (current state first, then the stream,
    same `emit.onEach` + `take(1)` pattern as the config), then `AuthSignedIn` → home, `AuthGuest` → today's
    first-launch check. Used by `_routeForConfig`, the config-error branch, and `DismissOptionalUpdate`.
    Update the class doc (now depends on two global blocs)
  - `lib/core/di/injection.dart`: pass `sl<AuthBloc>()` to `SplashBloc`
  - `test/features/app_config/presentation/bloc/splash_bloc_test.dart`: `MockAuthBloc`; existing tests stay
    green with a guest session
- **Do NOT touch:** `splash_page.dart` (no new UI state), router, welcome
- **Done when:** new tests pass — `should go home when signed in on first launch` ·
  `should go welcome when guest on first launch` · `should wait for the session when auth is unknown` ·
  `should go home when config fails and the user is signed in` ·
  `should go home when the optional update is dismissed and the user is signed in` ·
  `should still go to force update when signed in` · mutation checked (drop the session check → tests fail) ·
  manual: guest flows on the phone unchanged (first launch → welcome, then home) · analyze clean
- **Model:** Opus (start-up order, global blocs) · **Owner:** Claude · **Status:** done

## 07 — Fix round after `@code-reviewer` (PASS WITH NITS, 2026-12-05)

- **Layer:** presentation + core
- **Goal:** fix review findings 1-4 and 8. Findings 5 (`AuthFailure` mapping → 04), 6 (no splash timeout, S1)
  and 7 (iOS dev bundle ID, needs a Mac) go to known issues in `docs/progress.md`
- **Touch:**
  - `lib/features/auth/presentation/bloc/auth_bloc.dart`: `onError` reports with `addError`, then `AuthGuest` (F1)
  - `test/features/auth/presentation/bloc/auth_bloc_test.dart`: F1 + F2 tests
  - `test/features/app_config/presentation/bloc/splash_bloc_test.dart`: F3 tests
  - `lib/core/firebase/firebase_auth_provider.dart`: emulator only when `!kReleaseMode`, `unawaited` (F4)
  - `pubspec.yaml`: `firebase_auth` next to `firebase_core` (F8)
- **Do NOT touch:** `FirestoreProvider` (same F4 issue, outside this branch → known issue)
- **Done when:** `should report the error when the session stream fails` ·
  `should only follow the latest session stream when AuthStarted is added again` ·
  `should keep following the session after a stream error` ·
  `should go welcome when auth turns guest on first launch` ·
  `should wait for the session when the optional update is dismissed` ·
  `should emit nothing when the session never becomes known` · analyze clean · all tests pass
- **Model:** Opus · **Owner:** Claude (stage 1) · **Status:** done

---

## After all tasks
- `@code-reviewer` (**`opus`**, auth) on `git diff develop...HEAD` → PR to `develop`.
- Next: `02-auth_backend`.
