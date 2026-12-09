# E3 Auth / 05 — Profile session

_Status: **approved** · 2026-12-09 (D1 = (a), D2 = (a), A1-A7 not objected) · breakdown rows 05 / 07 updated_

- **Goal:** the session knows whether the signed-in user has a profile (`users/{uid}`): `AuthBloc` emits
  `AuthGuest` / `AuthNeedsPhone` / `AuthSignedIn`, and the splash routes a user without a profile correctly
- **Branch:** `feat/auth-profile-session` (from `develop` after PR #22 — `git pull` local `develop` first)
- **API:** Firestore `get users/{uid}` (own doc, rules already allow `get`, no rules change) · Firebase Auth
  `authStateChanges()` (as today)
- **Out of scope:** Google sign-in (06) · phone page + `completeProfile` call (07) · `requireAccount` + session
  lost sheet (08) · reading profile fields (name, phone) — only "exists" is needed now · Firestore rules ·
  splash timeout (known issue F6) · `FirestoreProvider` `!kReleaseMode` (known issue F4)
- **Decision points for the user:** D1-D2 below (decided: both (a))

## How it works

```
authStateChanges()  ──►  uid?            (AuthRepository.watchUid)
                          │ null  → null (guest, no read)
                          │ uid   → ProfileRepository.hasProfile(uid)
                          │          ApiSuccess(true)  → AppUser(uid, hasProfile: true)
                          │          ApiSuccess(false) → AppUser(uid, hasProfile: false)
                          │          ApiFailure        → AppUser(uid, hasProfile: true)   ← D3 (approved)
                          ▼
WatchSession (domain, owns the D3 rule)  ──►  AuthBloc
   null → AuthGuest · hasProfile → AuthSignedIn(user) · !hasProfile → AuthNeedsPhone(user)
Splash _entryRoute: AuthSignedIn → home · AuthNeedsPhone → D1 · AuthGuest → welcome / home (as today)
```

The D3 fallback lives in the use case (business rule), not in the data layer: the repository reports the
failure as is.

## Decisions (user)

- **D1 Pieces whose first caller is 07.** The approved breakdown puts `signOut`, the `AuthProfileCompleted`
  event and a splash → `/phone` route in 05, but the phone page (their only caller) comes in 07, and today
  nobody can sign in (Google is 06), so `AuthNeedsPhone` cannot happen before 06.
  (a) Move them to 07: 05 = 3 tasks, no code without a caller (CLAUDE.md «no dead code»). Splash sends
  `AuthNeedsPhone` → home in 05 (same as signed in), 07 changes that one arm to the phone route ·
  (b) Keep the breakdown: a 4th task adds `SignOut` use case + repository + data source, `AuthProfileCompleted`
  event, and `/phone` route with a placeholder page until 07 — tested but unused until 07
- **D2 Where the profile read goes.** (a) Server only (`GetOptions(source: Source.server)`): Firestore caches a
  "document missing" result, so with the default read a user who just saved a phone and relaunches offline
  could read the stale "missing" from the cache and be sent to the phone screen again. Server only + offline
  → failure → D3 → signed in. Cost: 1 document read per launch / sign-in · (b) Default read (server, cache
  fallback) — works offline for a known profile, but has the stale "missing" case above

## Assumptions (say if any is wrong)

- A1 "Has profile" = `users/{uid}` exists. The doc is only written by `completeProfile`, which needs a phone
- A2 `AppUser` = `uid` + `hasProfile` (both required, no default). Name / phone fields come when a screen needs them (E10)
- A3 `AuthRepository.watchSession()` → `watchUid()` (`Stream<String?>`): the repository no longer builds
  `AppUser`, the use case does (it is the one that knows `hasProfile`)
- A4 New `ProfileRepository` (`hasProfile(uid)` now, `completeProfile` in 07) next to `AuthRepository` in the
  `auth` feature — profile and session are different data (Firestore vs Firebase Auth)
- A5 The profile read happens on every session value (start, sign-in). Sign-out emits `null`, no read
- A6 No timeout on the profile read: same as the config read; a slow read shows the splash slow hint
- A7 Session events stay in order (`asyncMap`): a sign-out while a read is running is emitted after it

---

## 01 — Profile read (contract + data)
- **Layer:** domain + data + wiring
- **Goal:** `ProfileRepository.hasProfile(uid)` → `ApiResult<bool>` from `users/{uid}` (D2)
- **Touch:**
  - `lib/features/auth/domain/repositories/profile_repository.dart` — new: `Future<ApiResult<bool>> hasProfile(String uid)`
  - `lib/features/auth/data/data_sources/profile_remote_data_source.dart` — new: `Future<bool> profileExists(String uid)`
    → `collection('users').doc(uid).get(GetOptions(source: Source.server))` → `snapshot.exists`; errors pass through
  - `lib/features/auth/data/repositories/profile_repository_impl.dart` — new: `ApiSuccess(exists)` ·
    `FirebaseException` → `mapFirebaseException` · other `Exception` / `Error` → `ServerFailure` (same shape as
    `AppConfigRepositoryImpl`)
  - `lib/core/di/injection.dart` — data source + `ProfileRepository` lazy singletons
  - `test/features/auth/data/data_sources/profile_remote_data_source_test.dart` — new: exists → true · missing →
    false · reads `users/{uid}` with `Source.server` (captured `GetOptions`) · `FirebaseException` passes through
  - `test/features/auth/data/repositories/profile_repository_impl_test.dart` — new: true · false ·
    `unavailable` → `NetworkFailure` · `permission-denied` → `PermissionFailure` · other exception → `ServerFailure`
- **Do NOT touch:** `AuthRepository` · `WatchSession` · `AuthBloc` · `firestore.rules`
- **Done when:** analyze clean · all tests pass · mutations killed: `Source.server` removed · wrong collection / uid
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done 2026-12-09 — 10 tests (data source 4, repository 6: +1 `Error` → `ServerFailure`) · 766 pass ·
  mutations 3/3 killed (`serverAndCache`, collection, uid)

## 02 — Session carries the profile
- **Layer:** domain + data + wiring
- **Goal:** `WatchSession` emits `AppUser(uid, hasProfile)` or `null`, with the D3 rule (A2, A3, A5, A7)
- **Touch:**
  - `lib/features/auth/domain/entities/app_user.dart` — `hasProfile` (required) + props + doc
  - `lib/features/auth/domain/repositories/auth_repository.dart` — `watchSession()` → `Stream<String?> watchUid()`
  - `lib/features/auth/data/repositories/auth_repository_impl.dart` — `watchUid()` = `user?.uid`
  - `lib/features/auth/domain/usecases/watch_session.dart` — `WatchSession(authRepository, profileRepository)` ·
    `asyncMap`: `null` → `null` (no read) · uid → `hasProfile` → `switch` on `ApiResult` (failure → `true`, doc
    comment states D3)
  - `lib/core/di/injection.dart` — `WatchSession(sl(), sl())`
  - `test/features/auth/domain/usecases/watch_session_test.dart` — null → null + no read · true · false ·
    failure → `hasProfile: true` · two values keep order
  - `test/features/auth/data/repositories/auth_repository_impl_test.dart` — `watchUid`
  - `test/features/auth/presentation/bloc/auth_bloc_test.dart` + `test/features/app_config/presentation/bloc/splash_bloc_test.dart`
    — `AppUser(uid:, hasProfile: true)` only (compile, no new tests)
- **Do NOT touch:** `AuthBloc` logic (task 03) · splash logic · profile data source
- **Done when:** analyze clean · all tests pass · mutations killed: failure → `false` · no read skip for `null`
  (read called for a guest)
- **Model:** Opus (auth session)
- **Owner:** Claude
- **Status:** done 2026-12-09 — 5 use case tests + 3 `watchUid` · 770 pass · mutations 2/2 killed

## 03 — `AuthNeedsPhone` + splash
- **Layer:** presentation
- **Goal:** `AuthBloc` tells "signed in without a profile" apart; the splash never sends that user to welcome
- **Touch:**
  - `lib/features/auth/presentation/bloc/auth_state.dart` — `AuthNeedsPhone(AppUser user)` + doc
  - `lib/features/auth/presentation/bloc/auth_bloc.dart` — `onData`: `null` → guest · `hasProfile` →
    `AuthSignedIn` · else → `AuthNeedsPhone` (`onError` unchanged)
  - `lib/features/app_config/presentation/bloc/splash_bloc.dart` — `_entryRoute`: `AuthNeedsPhone` → `home`
    with D1 (a) (07 changes it to the phone route) · doc comment updated; config-error branch: needs phone
    → home like signed in (already true: only the welcome route shows the problem)
  - `test/features/auth/presentation/bloc/auth_bloc_test.dart` — needs phone · signed in → needs phone →
    guest sequence
  - `test/features/app_config/presentation/bloc/splash_bloc_test.dart` — `session` group: needs phone on first
    launch → home (not welcome) · needs phone + config error → home · waits past `AuthUnknown` to needs phone
- **Do NOT touch:** router · pages · `app.dart` (bloc is started there already)
- **Done when:** analyze clean · all tests pass · mutations killed: needs phone → `AuthSignedIn` · splash needs
  phone → welcome check
- **Model:** Opus
- **Owner:** Claude
- **Status:** done 2026-12-09 — auth bloc 2 + splash 3 tests · 775 pass · mutations 2/2 killed

D1 = (a): `signOut`, `AuthProfileCompleted` and the splash → `/phone` arm moved to 07 (breakdown updated).

## Done (sub-feature)

All tasks done · `@code-reviewer` **opus** on `git diff develop...HEAD` · manual check: fresh install → welcome →
home · relaunch → home (guest path unchanged; signed-in paths are checked on device after 06 / 07) · PR to `develop`
