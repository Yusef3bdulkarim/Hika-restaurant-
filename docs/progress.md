# Progress

_Last updated: 2026-12-05 (auth 02-08 done, waiting for commit)_

## Now
- **Epic:** E3 — `auth` · sub-feature 02 `auth_backend` (plan approved) · task 02-05b done (review PASS, uncommitted) · 01 `auth_session` done, PR #19 open
- E0 done (PR #1-#6) · E1 done (PR #7-#14, all merged)
- E2 done 2026-12-03 (PR #15, #17, #18 merged) → **M1 Skeleton reached**
- **Branch:** `feat/auth-backend`
- E2 04-splash_welcome_gates: 7 tasks + fix round 04-09 … 04-28 ✓ · re-review PASS WITH NITS (N1 N3 fixed) · merged in PR #18

## Next
- ✓ 2026-12-03 M2-00/01/02 + M8 design pages (21 files) pulled into `docs/brief/design/project/` (uncommitted)
- Decided: F7 store links (`androidStoreUrl`, `iosStoreUrl`) + `restaurantPhone` → nullable fields in `config/app` · F5 → `flutter_native_splash` (dev_dependency)
- Decided: welcome shows all 3 buttons, auth ones push a «قريبا» placeholder until E3 · optional update sheet line = fixed ARB line
- ✓ Fix tasks `04-09` … `04-21` planned in `docs/plan/app_shell/04-splash_welcome_gates.md` (section «Fix round») — approved
- ✓ 04-09 F9 retry reloads config
- ✓ 04-10 Splash problem states + retry (F1 logic fixed; UI in 04-12)
- ✓ 04-11 Slow loading flag (F6 logic; UI in 04-12)
- ✓ 04-12 Splash UI per design (F3, F6 UI) — `HikaLogoBadge` gallery section deferred to 15 / 20 (first reuse)
- ✓ 04-13 System bar style outside the shell (F4) — device check pending
- ✓ 04-14 Native launch screen (F5) — device check pending
- ✓ 04-15 Welcome per design (F3, F8) — `HikaLogoBadge` gallery section still open (do it in 20, or now if the user wants)
- ✓ 04-16 Config fields for store + phone (F7)
- ✓ 04-17 URL launcher service (F7)
- ✓ 04-18 Force update page per design (F3, F7, F8) — `ForceUpdatePage(launcher:)` (router passes `sl<UrlLauncherService>()`), `storeOpenFailed`, 7 tests, device check ✓
- 04-19 decisions approved (4, see plan section 19) · split 19a / 19b
- ✓ 04-19a (uncommitted): `showHikaBottomSheet(title:)` nullable (no header, no close) + 3 tests · `HikaIllustrationSize.sheet` (96) + test · gallery `Illustrations` sizes row · analyze clean, tests pass, mutation checked
- ✓ 04-19b code (uncommitted): `openStore(context, launcher)` → `bool` in `app_config/presentation/utils/open_store.dart` (force page uses it) · `SplashPage(launcher:)` + router `sl<UrlLauncherService>()` · `_OptionalUpdateSheet` (StatefulWidget, `_openFailed` → error line, decision 3 changed: no snackbar, see plan 19) · every sheet exit → `DismissOptionalUpdate` · ARB title / line / «ليس الآن» (F8) · `app_test` registers a launcher mock · splash tests: dialog tests → 6 sheet tests · analyze clean, 653 tests pass, mutation checked
- ✓ 04-19 review PASS (analyze clean, 653 tests) · Handoff `docs/learning/app_shell-04-19-optional-update-sheet.md`
- ✓ 04-19 committed (`b5f208e`, `4fe3faf`) · device check ✓ (store opens + sheet stays, later / back / drag / scrim continue, `http` link → error line) · dev `config/app` back to 1.0.0 / 1.0.0 + https `androidStoreUrl`
- 04-20 decision 1 approved: `maintenanceReturnTime` → `Timestamp` / `DateTime?` + `l10n.time()` · split 20a (data + domain) / 20b (page per design + dialer) — see plan 20
- ✓ 04-20a code (uncommitted): entity `maintenanceReturnTime` → `DateTime?` · data source maps `Timestamp` → `toDate()` (other types pass through → `fromJson` TypeError → repo `ServerFailure`, already tested) · page compiles with `l10n.time()` (design in 20b) · tests: entity +2, data source +2, page test uses `DateTime` · analyze clean, 657 tests pass · review PASS (mutation checked) · Handoff `docs/learning/app_shell-04-20a-return-time-datetime.md` · committed (`a5bd91b`, `3ec4f0f`)
- Format only the touched files (`dart format <file>`), not whole folders — a folder run reflows untouched files (happened in 20a, restored with `git show HEAD:<file> > <file>`)
- 04-20 decisions 2 + 3 approved: `HikaButton.secondary(icon:)` in core · dial failure → snackbar `callOpenFailed`
- ✓ 04-20b (committed `c0c9484`, `b8b26c4`): page per `M8-33-General` maintenance (title, message, blue return-time chip, large retry + secondary call with phone icon, call hidden when no phone) · `MaintenancePage(launcher:)` + router · gallery row · ARB (title, call, chip, `callOpenFailed`) · tests: button +1, page 11 · analyze clean, 664 tests pass · review PASS (mutations: phone guard, snackbar, icon) · Handoff `docs/learning/app_shell-04-20b-maintenance-page.md` · device check ✓ (design, dialer opens, no phone → call hidden, retry reloads, maintenance off → home) · dev `config/app` back to no maintenance, no phone
- Retest note: `ForceUpdatePage` button is 48 (medium), design is 52 (large) like maintenance
- ✓ 04-21 (ops, no code): prod `hika-279b8` — Firestore API enabled · `(default)` Native / Standard / `europe-west1` / delete protection ON · rules deployed (same as `firestore.rules`) · `config/app` seeded (1.0.0 / 1.0.0, no maintenance, `androidStoreUrl` = `com.hika.app`, `iosStoreUrl` + `restaurantPhone` null) · device check ✓ (Hika Prod first launch → splash → welcome) · F2 closed
- The user's terminal is PowerShell 5.1: give commands as one line with `curl.exe` (plain `curl` = `Invoke-WebRequest`, `\` does not continue lines)
- ✓ 04-22: `_SplashBrand` logo exactly centered (`_logoLift` removed) + test `should center the logo…` (failed before the fix) · analyze clean, 665 tests pass · review PASS · Handoff `docs/learning/app_shell-04-22-center-splash-logo.md` · committed (`c7985ea`, `ced1b56`) · device check ✓ (no jump)
- Retest: R1 ✓ R2 ✓ R3 ✓ R4 ✓ R5 skipped (no weak net) · R6 ✓ · R7 ✓ · R8 ✓ · R9 ✓ · R10 ✓ · R11 ✓ · R12 ✓ (130 %: splash, welcome, force, maintenance) — retest done · dev config reset to default
- ✓ 2026-12-03 «Review fix round» plan approved with 2 changes (25: exact host match + test · 26: blank phone → `null` in `AppConfig.fromJson`, maintenance page untouched)
- ✓ 04-23: `AppConfig._version` + `FormatException` (4 new tests, failed before the fix) · analyze clean · 669 tests pass · review PASS · Handoff `docs/learning/app_shell-04-23-validate-config-versions.md` · waiting for user commit
- ✓ 04-23 committed (`97fcd25`, `d1976ff`)
- ✓ 04-24: `WelcomeBloc` handles the `MarkFirstLaunchDone` result with a `switch` (both → home, comment states the decision) + new `welcome_bloc_test.dart` (3 tests, mutation checked) · analyze clean · 672 tests pass · review PASS · Handoff `docs/learning/app_shell-04-24-welcome-bloc-failure.md` · waiting for user commit
- ✓ 04-24 committed (`b10a8c3`, `83aa0ce`)
- ✓ 04-25: `openStore` exact host allowlist per platform (`play.google.com` · `apps.apple.com`, `itunes.apple.com`) via `(raw, hosts)` record switch · 5 new tests (android / ios bad host, `play.google.com.evil.com`, apple url on android, itunes ok) · mutations checked · dev + prod `androidStoreUrl` host = `play.google.com` ✓ · analyze clean · 677 tests pass · review PASS · Handoff `docs/learning/app_shell-04-25-store-host-allowlist.md` · waiting for user commit
- ✓ 04-25 committed (`63ccc8e`, `2b5778e` — docs landed first, fine)
- 04-26 code (uncommitted): `AppConfig.fromJson` → `_phone()` maps `""` / spaces-only `restaurantPhone` to `null` · `dial` strips `[ ()-]` before the digit check · tests: `should map a blank phone to null when fromJson has one` (`''`, `'   '`) · `should dial when the phone has dashes and brackets` · analyze clean · 679 tests pass · mutations checked (separators → space only, no blank mapping, no `trim()` → each fails)
- ✓ 04-26 review PASS · Handoff `docs/learning/app_shell-04-26-phone-normalize.md` · waiting for user commit
- ✓ 04-26 committed (`7a288f0`, `a6b96d4`)
- ✓ 04-27: 3 comments in `splash_bloc.dart` (R6 class doc · R3 `_isFirstLaunch` doc · stale error-branch comment fixed) · analyze clean · 679 tests pass · review PASS · Handoff `docs/learning/app_shell-04-27-document-splash-choices.md` · waiting for user commit
- ✓ 04-27 committed (`3035700`, `c8bce2b`)
- ✓ 2026-12-03 re-review (`@code-reviewer` sonnet, `db89510..HEAD`): **PASS WITH NITS** · R1 R2 R4 R5 closed · 679 tests pass. Nits: N1 version regex allows huge digit runs → `int.parse` throws in `compareVersions` (splash stuck; admin-only input) · N2 non-blank phone with tab / nbsp fails dial · N3 welcome failure test has no `verify(markFirstLaunchDone)` · (N4 format nit was wrong: that file is formatted)
- ✓ 04-28: N1 version part ≤ 9 digits (`\d{1,9}`) + N3 `verify` in welcome failure test · N2 skipped (user) · analyze clean · 681 tests pass · mutation checked · review PASS · Handoff `docs/learning/app_shell-04-28-re-review-nits.md` · waiting for user commit
- ✓ 04-28 committed (`50a6d26`, `909cff9`) · PR #18 to `develop` opened (2026-12-03)
- ✓ PR #18 merged 2026-12-03 (`2d67b16`) after the last manual check
- ✓ 2026-12-03 E3 design pages pulled (28 files: `M2-03` … `M2-06W`, `M2-C-GuestSheet`, `M2-C-HomeBg`) into `docs/brief/design/project/` (uncommitted)
- ✓ 2026-12-03 E3 decisions approved (user picked all recommended): callable `signIn` with lock · Firebase reset email + `M2-06W` on Hosting · callable `createAccount` (phone unique) · complete-profile page for Google / Apple
- E3 breakdown **draft** → `docs/plan/auth/00-breakdown.md` (7 sub-features, ~33 tasks, 7 assumptions, 3 open questions) — waiting for user approval
- ✓ 2026-12-03 E3 breakdown **approved** after a review round (user picked all recommended): decision 1 → Firebase built-in throttling (`signInWithEmailAndPassword`, `too-many-requests` → locked; own lock was bypassable via the public Auth REST endpoint) · no custom tokens, no `login_attempts`, no `signIn` callable · `cloud_functions` + `FunctionsProvider` moved 01 → 03 (first use) · **iOS in scope**: set up everything that needs no Apple Developer account now (01 gets an iOS setup task); Apple sign-in stays in 07, account-bound parts wait · ~34 tasks
- ✓ 2026-12-05 plan `docs/plan/auth/01-auth_session.md` drafted (6 tasks). User decisions: iOS = Firebase only (schemes wait for a Mac) · `AuthFailure` → 04, `signOut` → 06 (first use) · splash waits for `AuthBloc` (user's pick = recommendation). Breakdown rows 01 / 04 / 06 updated
- ✓ 2026-12-05 auth 01-01 iOS Firebase options
- 01-02 code (uncommitted): `firebase_auth ^7.1.0` added · `lib/core/firebase/firebase_auth_provider.dart` (`USE_EMULATOR` → `useAuthEmulator('localhost', 9099)`) · `registerLazySingleton<FirebaseAuthProvider>` in `injection.dart` · `test/core/firebase/firebase_auth_provider_test.dart` (1 test) · analyze clean · 684 tests pass · pub add also changed generated plugin registrants (macos, windows) — keep them, they belong to the package add. Note: `dart format` on `injection.dart` reflows an unrelated `ConnectivityBloc` line — do not format that file whole
- ✓ 01-02 device run on the phone (dev flavor) — app opens (first Gradle build after `firebase_auth` was slow, ~minutes)
- ✓ 01-02 review PASS (analyze clean, 684 tests) · Handoff `docs/learning/auth-01-02-firebase-auth-provider.md` · waiting for commit
- ✓ 01-03 review PASS (analyze clean, 685 tests) · Handoff `docs/learning/auth-01-03-app-user-watch-session.md` · waiting for commit
- ✓ 01-04 code: `AuthRemoteDataSource` (forwards `authStateChanges()`) · `AuthRepositoryImpl` (`User?` → `AppUser?`, errors pass through to 05) · DI lazy singletons (data source, `AuthRepository`, `WatchSession`) · 4 tests · analyze clean, 689 tests pass · review PASS (mutation: hardcoded uid → fails) · Handoff `docs/learning/auth-01-04-auth-data-repository-di.md` · waiting for commit
- 01-05 code (uncommitted): `auth_bloc.dart` + `auth_event.dart` / `auth_state.dart` parts (`AuthUnknown` / `AuthGuest` / `AuthSignedIn(AppUser)`, `restartable()` + `emit.forEach`, `onError` → `AuthGuest` S4) · `registerLazySingleton<AuthBloc>` · `App`: `BlocProvider<AuthBloc>.value` + `AuthStarted` in `initState` · 5 bloc tests + 2 app tests · analyze clean, 696 tests pass. Note: `dart format` on `lib/app.dart` / `test/app_test.dart` reflows unrelated lines — do not format them whole
- ✓ 01-05 review PASS (analyze clean, 696 tests; mutation: onError → Unknown, null → SignedIn, no `AuthStarted` → each fails a test) · Handoff `docs/learning/auth-01-05-auth-bloc.md` · waiting for commit
- ✓ 01-06 code: `SplashBloc` takes `AuthBloc` · `_entryRoute()` (signed in → home, guest → first-launch check) used by config route, config-error branch (only guest + first launch → problem) and `DismissOptionalUpdate` · `_knownSession()` waits past `AuthUnknown` (state first, then stream) · DI passes `sl<AuthBloc>()` · 6 tests (`session` group) · analyze clean, 702 tests pass · mutations: signed-in → first-launch check (4 fail), no wait (1), config error ignores session (1) — the dismiss test first passed for the wrong reason (config state `AppConfigInitial`), fixed · review PASS · Handoff `docs/learning/auth-01-06-splash-routes-by-session.md` · waiting for commit
- ✓ 2026-12-05 manual check on the phone: guest flows unchanged (first launch → welcome → home, relaunch → home, hot restart → home)
- ✓ 2026-12-05 `@code-reviewer` (opus) on `origin/develop...HEAD` (local `develop` is stale — `git pull` it): **PASS WITH NITS** · 702 tests. Fixed in 01-07: F1 `AuthBloc` `onError` → `addError` + guest · F2 restart + after-error tests · F3 splash wait tests (guest, dismiss, never known) · F4 auth emulator only `!kReleaseMode` + `unawaited` · F8 `firebase_auth` next to `firebase_core`. F5 / F6 / F7 → Known issues
- ✓ 01-07 review fix round: analyze clean, 708 tests pass · mutations (sequential, no addError, null → home, no wait) each fail a test · review PASS · Handoff `docs/learning/auth-01-07-review-fix-round.md` · waiting for commit
- (old) PR `feat/auth-session` → `develop` (01-07 committed + pushed, manual check done). Then `02-auth_backend`
- ✓ 2026-12-05 plan `docs/plan/auth/02-auth_backend.md` drafted (6 tasks). User decisions (all = recommended): `createAccount` = Auth first + compensate (orphan Auth user → `completeProfile` accepts `password` too) · dev → Blaze + deploy dev + prod in 06 · hand-written validators · `HttpsError` + `details` (`fields` / `field`). Region `europe-west1` (Firestore location, both projects). Breakdown row 02 → 6 tasks
- ✓ 2026-12-05 02 plan approved as is (assumptions B1-B9 accepted)
- ✓ 2026-12-05 02-01 Validators (branch `feat/auth-backend` made from `feat/auth-session`, PR #19 still open — fine once #19 merges)
- ✓ 2026-12-05 02-02 Rules: `users/{uid}` = `get` own only (stricter than breakdown `read`: no list / query), writes closed · `phone_index` via deny-all · 14 new rules tests, 28 pass · mutations (get→read, no uid check, client write) each fail a test · Handoff `docs/learning/auth-02-02-rules-users-phone-index.md`
- ✓ 2026-12-05 02-03 `saveProfile`: transaction (`getAll` → profile check, then phone → `HttpsError already-exists {field}`) · `test:functions` script (auth + firestore emulators) · 4 tests · mutations (checks swapped, no phone check) each fail a test · dev emulator stopped by Claude (user OK) to free 8080 → `npm run seed:config` after restart · Handoff `docs/learning/auth-02-03-save-profile-transaction.md`
- 02-04 code (uncommitted): `functions/src/auth/create-account.ts` (`handleCreateAccount`: parse → phone pre-check → `createUser` (`auth/email-already-exists` → `already-exists email`) → `saveProfile`, on error `deleteUser` (delete failure logged, original error kept) → non-`HttpsError` → `internal`) · `src/index.ts` exports `createAccount` (`onCall`, `europe-west1`) · `test/functions/test-env.ts` + `clearAuth()` (not in the Touch list, needed to reset the Auth emulator) · `create-account.test.ts` 6 tests (race test via `vi.mock` wrapping the real `saveProfile`) · build, lint clean · `test:functions` 10 pass
- ✓ 02-04 second half: emulator lists `europe-west1-createAccount` · mutations: no delete → 2 fail, no email map → 1 fails, no pre-check **survived** → phone test now asserts `saveProfile` not called → fails · lint clean · `test:functions` 10 pass · review PASS · Handoff `docs/learning/auth-02-04-create-account.md` · waiting for user commit
- ✓ 02-04 committed (`015ee62`, `0091908`)
- 02-05 first half (uncommitted): `functions/src/auth/complete-profile.ts` (`handleCompleteProfile(data, auth)`: no auth → `unauthenticated` → `parseProfile` → `invalid-argument {fields}` → provider map (`password` / `google.com` / `apple.com`, else `failed-precondition`) → no token email → `failed-precondition` → `saveProfile` · non-`HttpsError` → `internal`, log uid + code) · `CallerAuth` = small interface for `request.auth` (`AuthData` fits; tests pass a plain object) · `PROVIDERS` typed `Partial<Record>` (lint `no-unnecessary-condition`) · `src/index.ts` exports `completeProfile` · `complete-profile.test.ts` 11 tests · build, lint clean · `test:functions` 21 pass
- ✓ errors.ts question → user: move it (task 05b added to the plan)
- ✓ 02-05 second half: emulator lists `europe-west1-completeProfile` · mutations 5/5 killed (no auth check, no provider check, payload email, no email check, raw `internal` text) · review PASS · Handoff `docs/learning/auth-02-05-complete-profile.md`
- Do not commit: `linux/` `macos/` `windows/` generated plugin files (changed by a `flutter pub get`, not part of any task)
- ✓ 02-05b shared `functions/src/auth/errors.ts` (`errorCode`, `toHttpsError(error, { fn, uid? })`) · 6 unit tests · build, lint clean · `test:unit` 49, `test:functions` 21 pass · review PASS · Handoff `docs/learning/auth-02-05b-shared-errors.md`
- ✓ 05b committed (`9181511`, `7613a39`)
- ✓ 2026-12-05 `@code-reviewer` (opus) on `feat/auth-session...HEAD`: **PASS WITH NITS** · build, lint clean · unit 49, functions 21, rules pass. Findings:
  - F1 Minor (likelihood unverified): commit succeeds but looks failed (lost response / retry → `already-exists profile`) → `createAccount` deletes the Auth user → `users` + `phone_index` orphaned, phone locked. Fix: re-read `users/{uid}` in the inner catch; profile with this uid → return success + test
  - F2 Minor: Auth `invalid-email` / `invalid-password` / `password-does-not-meet-requirements` → `internal`. Fix: map to `invalid-argument {fields}` (or tighten email regex: no `..`, ASCII)
  - F3 Minor (ops, 06): client `createUserWithEmailAndPassword` + `completeProfile` skips the 8-128 password rule (B5). Fix: Auth password policy min 8, enforce, both projects (keep sign-up on for Google / Apple)
  - F4 Minor (product): phone lookup without auth + phone claim without OTP. Fix: add phone to B6 accepted risks · App Check firm in E11 · admin «free phone» note in E10
  - F5 Minor: name allows control / bidi / zero-width chars. Fix: reject `[\p{Cc}\p{Cf}]`, `normalize('NFC')` + tests
  - F6 Nit: `createAccount` inner catch logs no uid → pass `uid` to `toHttpsError`
  - F7 test gaps: `deleteUser` failure (original error + log), success stores name / email, email trim + lowercase end to end, `completeProfile` empty token email
- ✓ 2026-12-05 user approved the fix round: 07 (F1 F6 F7 createAccount) · 08 (F2 F5 F7 Auth codes + names) · F3 → 06 password policy · F4 → B6 + breakdown note (written in `docs/plan/auth/02-auth_backend.md`)
- **Next:** 02-07 → 02-08 → 06 ops + deploy → PR
- 02-07 first half (uncommitted): `create-account.ts` inner catch → `profileExists(uid)` (read `users/{uid}`; read fails → log `{uid, code}` + `false`) → true: return `{ uid }` · else `deleteAuthUser` + `toHttpsError(error, { fn, uid })` · `create-account.test.ts`: `afterEach(vi.restoreAllMocks)`, `codedError` helper, success checks name + email, 4 new tests (email trim/lowercase, write-then-throw keeps user, uid in log, delete fails → original error + log) · build, lint clean · `test:functions` 25 pass
- ✓ 02-07 second half: mutations 2/2 killed (no `users/{uid}` read → write-then-throw test fails · no `uid` → log test fails) · build, lint clean · `test:functions` 25 pass · review PASS · Handoff `docs/learning/auth-02-07-create-account-saved-profile.md` · waiting for user commit
- **Next:** 02-08 Auth field errors + safe names (F2 F5 F7) — Opus, new chat
- ✓ 02-07 committed (`386a571`, `c4e6f29`)
- 02-08 first half (uncommitted): `create-account.ts` `createAuthUser` → `AUTH_FIELD_ERRORS` map (`auth/invalid-email` → `email` · `auth/invalid-password` + `auth/password-does-not-meet-requirements` → `password`, all 3 exist in `firebase-admin` `AuthClientErrorCode`; the last one is mapped from backend `PASSWORD_DOES_NOT_MEET_REQUIREMENTS`) → `invalid-argument {fields: [field]}` · `validators.ts` `parseName`: `normalize('NFC').trim()` then reject `/[\p{Cc}\p{Cf}]/u` (checked after trim) · tests: validators +4 (U+202E / U+0000 / U+200B, decomposed `ا` + U+0654 → `أ`; Arabic name with a space already covered by the «every field valid» test) · create-account +3 (Auth email, 2 password codes, 0 Auth users) · complete-profile +1 (token email `''`) · build, lint clean · `test:unit` 53, `test:functions` 29 pass
- ✓ 02-08 second half: mutations 3/3 killed (no `Cf` → 2 fail · no NFC → 1 · no Auth email map → 1) · build, lint clean · `test:unit` 53, `test:functions` 29 pass · review PASS · Handoff `docs/learning/auth-02-08-auth-field-errors-safe-names.md` · plan 08 done · waiting for user commit
- **Next:** 02-06 ops + deploy (password policy F3 in both projects, dev → Blaze, deploy dev + prod) → PR
- (old) E3 `auth` epic breakdown (Opus, Plan Mode, new chat) → `docs/plan/auth/00-breakdown.md`. `@code-reviewer` opus is mandatory for E3. Carry over: `style` commit for 16 files `dart format` would change · `ForceUpdatePage` button 48 vs design 52 · 2 files with line-ending-only changes (`firestore_provider.dart`, `app_config_bloc_test.dart`) → `git checkout -- <file>` to drop
- ✓ 2026-12-03 `@code-reviewer` (sonnet) on `develop...HEAD`: **PASS WITH NITS** · analyze clean · 665 tests pass. Findings (R1-R2 verified in code):
  - R1 Major: `compareVersions` uses `int.parse` with no guard → a malformed Firestore version (`""`, `1.2.0-beta`) throws in the `StartSplash` handler → stuck on splash, no retry. Fix: validate versions in `AppConfig.fromJson` (→ `ServerFailure` → `SplashProblem`) + tests
  - R2 Major: `WelcomeBloc` ignores the `MarkFirstLaunchDone` result + no `welcome_bloc_test.dart`. Decide the failure behavior + add bloc tests
  - R3 Minor: `_isFirstLaunch()` maps a failure → `false` (skips welcome); tested but undocumented
  - R4 Minor (security): store URLs accept any https host → allowlist `play.google.com`, `apps.apple.com`, `itunes.apple.com`
  - R5 Minor: maintenance call button shows for `""` phone; `-` / `()` rejected by `dial`
  - R6 Minor: `SplashBloc` depends on `AppConfigBloc` + `PackageInfo` (not only use cases) — deliberate, document it
  - R7 By design: config fails + not first launch → home (force update bypassed offline)
  - R8 Nit: `ForceUpdatePage` button 48 vs 52 · R9 test gaps: `RetrySplash` that fails again, `openStore` when config not loaded
  - User approved (2026-12-03): fix R1 R2 R4 R5, document R3 R6 · R2 failure → still go home · tasks 04-23 … 04-27 drafted (plan section «Review fix round») — draft, the user wants to discuss it in a new chat before approving
- `lib/core/firebase/firestore_provider.dart`, `app_config_repository_impl_test.dart`, `app_config_bloc_test.dart` show modified (line endings only, no content diff) — not part of any task, do not commit them
- Testing setup: phone over USB, `.vscode/launch.json` has Hika Dev / Prod (local only, gitignored). Change dev `config/app` with Firestore REST + `gcloud auth print-access-token` (send Arabic from a UTF-8 file)

## Notes for the next chat (E1 conventions so far)
- Tokens: colors and text styles via `context.colors` / `context.textStyles` (ThemeExtension); spacing, radii, shadows and motion are `const` (`HikaSpacing`, `HikaRadii`, `HikaShadows`, `HikaMotion`)
- Assets: `HikaIcon(HikaIcons.x)` (tinted from `IconTheme`, decorative unless `semanticLabel` is given), `HikaIllustration`, `HikaLogo`
- Text: `l10n.money(n)`, `l10n.time(dt)` from `core/utils/formatters.dart`. Every UI string is an ARB key
- Every component task adds a section to `DesignGalleryPage` and to the section list in the gallery overflow test (360 / 430 px, 130 % font)
- Widgets (04): taps go through `HikaPressable` (scale, pressed colors, semantics); disabled = null callback; fields reuse `hika_field_parts.dart`; caller owns controllers; every tap target ≥ 48 (`HikaSpacing.minTouchTarget`)
- Mutation checks: restore from a backup copy, never `git checkout` (it wipes uncommitted work and rewrites LF → CRLF)
- Test font (FlutterTest) draws every glyph as wide as the font size → size tests on text-hugging widgets differ from the device; shrink the text (`TextScaler`) to test a min size
- Semantics matchers: `containsSemantics` is deprecated (3.40) → use `isSemantics`; `matchesSemantics` is fine
- Check tests with a mutation (break the code on purpose, the test must fail). Check that scripted edits (`sed` / `perl`) really changed the file: `dart format` reflows lines, and on Windows `\u` in `sed`/`perl` is the uppercase escape, so use `\x5C`
- Workflow: one commit per task. When the user says «كمّل», Claude runs git

## E2 04 manual test findings (all 8 cases run 2026-12-03 — next: split into fix tasks)
- Cases: 1 ✓ first launch online · 2 ✓ second launch · 3 ❌ first launch offline (F1 confirmed) · 4 ✓ force update (logic + back blocked; F7 button) · 5 ✓ optional update (both buttons continue → welcome, flag unset since case 3) · 6 ❌ maintenance + message (page ✓, retry F9, call F7) · 7 ✓ maintenance no message (lines hidden, no gaps; check M8-33 for a default message) · 8 ✓ force + maintenance priority (force update wins)
- F1 Bug: config load fails → splash goes home and skips the first-launch check (`splash_bloc.dart` config error branch) → welcome never shows offline
- F2 Env: dev project had no Firestore → created 2026-12-02 (`europe-west1`, rules deployed, `config/app` = 1.0.0 / 1.0.0 / false). Prod most likely has none either
- F3 Design: welcome, splash, force update, optional update, maintenance were not built from the design (M2 + M8 pages never pulled into `docs/brief/design/project/`); welcome texts are placeholders. Need `M2-01-Splash*`, `M2-02-Directions`, `M2-02-Welcome-C`, `M8-33*`
- F4 UI (user confirmed): status bar is gray on every page outside the shell (splash, welcome, force update), home matches the background (pages outside the shell do not set the system bar style)
- F5 UI (user confirmed): Android native launch screen is white with a black status bar → white-to-cream flash before the Flutter splash; match `launch_background.xml` (and iOS) to the splash
- F6 Design states: `HO-00-States` lists 5 splash states — `M2-01-Splash`, `-Offline` (no net first time), `-Slow`, `-Error`, `-ToHome` (no net but cached data). Only the plain one is built. F1 must be fixed together with F6 (case 3 should show `M2-01-Splash-Offline`, not home)
- F7 Bug: force update button does nothing (`onPressed: () {}`), same for optional dialog «حدث» and maintenance «اتصل بنا» (needs restaurant phone, likely in config) — needs store links in config + `url_launcher` (was in Known issues)
- F8 Copy: missing hamza — force update «هذا الاصدار لا يعمل بعد الان» (الإصدار / الآن), optional dialog «يوجد اصدار احدث من التطبيق يمكنك تحميله الان» (إصدار / أحدث / الآن); hamza is not tashkeel. Recheck all E2 copy against the design
- F9 Bug: maintenance «إعادة المحاولة» never reloads config — splash skips `LoadAppConfig` when `AppConfigBloc` is already `AppConfigLoaded` (`splash_bloc.dart:52`) → stays on maintenance with the old message after maintenance is turned off; only a full app restart gets out. Retry must force a fresh load

- F10 UI (user, device, 2026-12-03): logo jumps 20 dp up when the Flutter splash replaces the native launch screen — native centers it, `_SplashBrand` lifts it with `Padding(bottom: 40)` (`splash_page.dart`). Decided: center it in Flutter → task 04-22

## Open decisions
- Discovery: Telegram cost decision + iOS-later confirmation still marked pending in `00-discovery-notes.md`

## Known issues
- `npm run test:rules` fails with "port 8080 taken" while a dev emulator (`emulators:start`) is running — stop it first (02-02)
- Commits 04-04 … 04-07 do not compile alone (splash state + welcome files landed in the 04-08 commit) — fine after merge, but `git bisect` skips them
- Empty photo url (`''`) shows the failed tile with a useless retry — map `''` → `null` in the E3 menu DTO (review 07)
- No text scale clamp: `HikaBottomNav` overflows at ≥ 150 % font — decide a clamp in E2 (review 07)
- `go_router` pages opened with `context.go` have no route below → `HikaAppBar` shows no back; use `push` or a shell-aware back in E2 (review 07)
- `ApiSuccess` / `ApiFailure` have no value equality — add `Equatable` when the first repository test needs `expect(result, ApiSuccess(x))` (review 02)
- iOS schemes / flavors need a Mac — `pbxproj` has `com.hika.app` for all build configs; the dev scheme (`com.hika.app.dev`, matches the dev Firebase iOS app) waits for Xcode. No `GoogleService-Info.plist` (options come from Dart)
- Emulators need Java 21+ — JDK 25 (Temurin) installed, first on PATH; Flutter still uses Android Studio JBR 21
- Lower-case drive path (`f:\`, how VS Code opens the folder) breaks tools: Vitest (fixed by `functions/scripts/vitest.mjs`) and `flutter pub get` sometimes deletes `lib/core/l10n/generated/*` → run `flutter gen-l10n`. Better: open the folder as `F:\work\hika\hika_app`
- `functions/package.json` `overrides` pins `@grpc/grpc-js ^1.14.7` under `@firebase/firestore` — remove when `firebase` ships a fixed version
- Kotlin incremental compile disabled (`android/gradle.properties`) — cross-drive cache bug (project F:, pub cache C:)
- Plain `flutter run` fails (no `lib/main.dart`) — always `--flavor dev -t lib/main_dev.dart`
- `NotFoundPage` has no way back home — add a "go home" action in E2 (splash/shell) or E11 (deep links)
- `showHikaBottomSheet` ignores keyboard insets — add `viewInsets` padding when the first sheet with a text field comes (06-07). Its 90 % cap is also read once at open (stale on rotation) — fix both together (review 06)
- Auth stream errors reach `AuthBloc` as raw `FirebaseAuthException` — map to `AuthFailure` in the repository in auth 04 (review F5)
- Splash waits for the session with no timeout — if `AuthBloc` stays `AuthUnknown`, the splash shows the slow hint forever (S1, low risk). Revisit if it shows up (review F6)
- iOS dev build runs as `com.hika.app` while the dev Firebase iOS app is `com.hika.app.dev` → Firebase warnings, auth rejected if the key is bundle-restricted. Needs the Mac scheme; also restrict both iOS API keys to their bundle IDs in GCP (review F7)
- `FirestoreProvider` turns on the emulator from `USE_EMULATOR` alone — add `!kReleaseMode` + `unawaited` like `FirebaseAuthProvider` (review F4 follow-up)
- `docs/brief/*.md.crdownload` — files have the Chrome partial-download extension

## Learning stages
| Skill | Stage (1-3) | Notes |
|---|---|---|
| Tests | 1 | |
| Bloc | 1 | |
| Git | 1 | |

## Done log
- 2026-11-27 · foundation 01-01 Strict lints — `analysis_options.yaml`
- 2026-11-27 · foundation 01-02 Flavor + entrypoints — `bootstrap.dart`, `main_dev/prod.dart`, `app.dart`
- 2026-11-27 · foundation 01-03 Android flavors + package id — `com.hika.app` / `.dev`
- 2026-11-27 · foundation 01-04 l10n + RTL — `l10n.yaml`, `app_ar.arb`, forced `ar` locale
- 2026-11-27 · foundation 02-01 ApiResult + Failure + UseCase — `core/result`, `core/error`, `core/usecase`
- 2026-11-27 · foundation 02-02 LocalStorage — `core/storage`, `CacheException`
- 2026-11-27 · foundation 02-03 DI container — `core/di/injection.dart`, `kotlin.incremental=false`
- 2026-11-27 · foundation 03-01 FlutterFire config — options + google-services per flavor, `firebase_core`
- 2026-11-27 · foundation 03-02 Firebase init by flavor — `firebaseOptionsFor`, `bootstrap`
- 2026-11-28 · foundation 03-03 Firebase exception mapper — `mapFirebaseException`
- 2026-11-28 · foundation 04-01 Firebase config + deny-all Rules — `.firebaserc`, `firebase.json`, rules
- 2026-11-28 · foundation 04-02 Functions TS package — Node 24, TS ~6.0.3 (typescript-eslint limit), ESLint flat
- 2026-11-28 · foundation 04-03 Rules test harness — Vitest + rules-unit-testing, 9 deny-all tests, grpc-js override
- 2026-11-28 · foundation 05-01 Router config — `go_router` 18, `AppRoutes`, `createRouter()`, not-found page
- 2026-11-28 · foundation 05-02 Wire router into App — `MaterialApp.router`, router owned + disposed by `App`
- 2026-11-28 · E0 done (PR #6 merged) · E1 design pages pulled into `docs/brief/design/project/` · E1 breakdown draft
- 2026-11-28 · design_system 01-01 Bundle fonts — static TTFs (Baloo 700, Readex 400-700), OFL in `LicenseRegistry`
- 2026-11-28 · design_system 01-02 Colors — `HikaColors` ThemeExtension, 34 tokens from `M1-Colors` (+ `borderInput`)
- 2026-11-28 · design_system 01-03 Typography — `HikaTextStyles` ThemeExtension, 12 styles, no color
- 2026-11-28 · design_system 01-04 Const tokens — `HikaSpacing`, `HikaRadii`, `HikaShadows`, `HikaMotion`
- 2026-11-28 · design_system 01-05 ThemeData + App — full `ColorScheme`, 15 `TextTheme` slots, letterSpacing 0, `context.colors`
- 2026-11-28 · design_system 01-06 Design gallery — dev-only route, `App(flavor:)`, token sections, overflow test 360 / 130 %
- 2026-11-28 · design_system 02-01 Icon assets — 118 SVGs, `flutter_svg` 2.5.1, masks verified by render; icons drawn for RTL
- 2026-11-28 · design_system 02-02 HikaIcon — enum of 59, IconTheme color, mirror in LTR, gallery section
- 2026-11-28 · design_system 02-03 Illustrations — 15 SVGs, `HikaIllustration` (120 / 140), gallery section
- 2026-11-28 · design_system 02-04 Logo — potrace from PNG masks, pixel diff ≤ 0.6 %, `HikaLogo`
- 2026-11-28 · design_system 03-01 Numbers + money — `formatNumber` (`en` locale: `ar_EG` gives Arabic-Indic digits), `l10n.money()`, ARB `moneyAmount`
- 2026-11-28 · design_system 03-02 Clock time — `formatClock`, `l10n.time()`, midnight `12 ص`, NBSP before ص/م
- 2026-11-28 · E1 01-03 merged (PR #7, #8, #10)
- 2026-11-28 · design_system 04 plan approved (decision 1 = c: custom buttons, Material fields)
- 2026-11-28 · design_system 04-01 HikaPressable — scale 0.97 / `fast`, reduced motion, pressed reset on disable, semantics
- 2026-11-28 · design_system 04-02 HikaButton — 4 variants (named ctors), 52/48, color switch, disabled reason as hint, gallery `Buttons`
- 2026-11-28 · design_system 04-03 HikaButton loading + price — same-width spinner (Opacity), `buttonLoading` / `buttonWithPrice` ARB, keyed fade, reduced motion
- 2026-11-28 · design_system 04-04 HikaIconButton — 40 circle / 48 touch, neutral + tint, loading, `HikaSpinner` moved to core
- 2026-11-28 · design_system 04-05 HikaTextField — Material `TextField`, label on top (`MergeSemantics`), error line + live region, lock when disabled, LTR, gallery `Inputs`
- 2026-11-28 · `HikaSpacing.inline = 6` token (user decision a), used in button + field
- 2026-11-28 · design_system 04-06 Password + multiline fields — shared `hika_field_parts.dart`, eye toggle 48, counter inside border (Stack), top-aligned text
- 2026-11-28 · Rule: every Handoff ends with a `## Diff` (CLAUDE.md, template); diffs added to 04-01 / 04-02
- 2026-11-28 · design_system 04-07 Dropdown + search fields — `InputDecorator` dropdown (onTap only), pill search with clear (`onChanged('')`), `disabledReason`, `searchClear` ARB
- 2026-11-28 · design_system 04-08 Review fixes — counter `IgnorePointer`, search reason over typed text + `onSubmitted` + clear 48, 6 button tests
- 2026-11-28 · design_system 04 PR #11 opened → `develop` (manual gallery check done)
- 2026-11-28 · E1 04 merged (PR #11)
- 2026-11-28 · design_system 05 plan approved (11 tasks; Material Switch + TabBar, off thumb 16 accepted; `bodySemibold`; `HikaIcons.check`; tab badge → 06)
- 2026-11-28 · design_system 05-01 `bodySemibold` token — 15/600/24, button uses it (same look), gallery `Type` row
- 2026-11-28 · design_system 05-02 Check icon — `HikaIcons.check` (path from design, stroke 2.25), SVG parse test
- 2026-11-28 · design_system 05-03 HikaChoiceChip — `HikaPressable` `checked` + `inMutuallyExclusiveGroup`, dashed painter (private), 48 / 64, gallery `Chips`; gallery test scrolls the page list by name
- 2026-11-28 · design_system 05-04 HikaToggleChip — pill 48, check 16 when selected, `onTap` required (no disabled in design), gallery `Chips` wrap row
- 2026-11-29 · design_system 05-05 HikaCheckRow — whole row on `Hika

Pressable`, `onChanged(!value)`, reason only when unavailable, semantics unchecked when sold out, gallery `Checks`
- 2026-11-29 · design_system 05-06 HikaRadioCard — `HikaPressable` radio semantics, 22 ring + 10 dot, icon 22 in 40 circle, `onTap` required, gallery `Checks` payment cards
- 2026-11-29 · design_system 05-07 QtyStepper — compact 40 pill / 48 touch (Stack), large 52, trash at 1 when removable, live «الكمية n», 4 ARB keys, gallery `Quantity`
- 2026-11-29 · design_system 05-08 HikaSegmented<T> — `AnimatedAlign` thumb (`base`, none with reduced motion), 52 touch per segment, re-tap ignored, gallery `Segmented` (tappable)
- 2026-11-29 · design_system 05-09 HikaSwitch + HikaSwitchRow — Material `Switch` colors by state, `.positive` for balance, whole-row toggle (`MergeSemantics`), gallery `Segmented and switch`
- 2026-11-29 · design_system 05-10 StarRating — 5 × 48 radios, star 40 gap 4, `ratingStar1-5` ARB, only star `value` checked, gallery `Rating`
- 2026-11-29 · design_system 05-11 HikaTabs — Material `TabBar`, `.menu` (scroll, under label, `primaryDeep`) / `.page` (equal, whole tab), 48 `PreferredSizeWidget`, no splash, gallery `Tabs`
- 2026-11-29 · design_system 05-12 Review fixes — `@code-reviewer` PASS; chip unavailable not checked, disabled-on switch thumb, segmented n=3 / icon / throw, `maxStars`, test names; stepper stays 40 × 48 (user)
- 2026-11-29 · design_system 05 PR #12 opened → `develop` (manual gallery check done)
- 2026-11-29 · E1 05 merged (PR #12)
- 2026-11-29 · design_system 06 plan approved (11 tasks; enum `ViewStatus` + A1 rule note, `bodySmall` + `labelStrong`, `dangerTonal`, Material overlays)

- 2026-11-29 · design_system 06-01 Text tokens — `bodySmall` 14/400/22, `labelStrong` 14/600/20, gallery `Type` rows, lerp test
- 2026-11-29 · design_system 06-02 Badges — `HikaBadge` (4 tones), `HikaCountBadge` (min 20, `formatNumber`), `HikaTabs.page(counts:)`, private `_Pill` hugs text, gallery `Badges`
- 2026-11-29 · design_system 06-03 InlineAlert — 5 tones, title-only = `label`, icon swap, live region; `HikaLinkButton` (14/600, 48, `onDark`, `padding`), gallery `Alerts`
- 2026-11-29 · Backfill — `## Diff` added to the 27 old Handoffs (E0 + E1 01-03); review-fix commits split per task file, generated / asset files listed by stat
- 2026-11-29 · design_system 06-04 Snackbar — `showHikaSnackbar` / `showHikaUndoSnackbar` on Material `SnackBar` (transparent, own box, `Clip.none`), replaces current, 4 s / undo 6 s, `slowIn`/`slowOut` or no animation, `snackbarUndo` ARB, gallery `Snackbar`
- 2026-11-29 · design_system 06-05 dangerTonal — `HikaButton.dangerTonal` (`errorBg` / `errorFg`, fills width, 52 / 48, disabled like primary, no pressed color), gallery `Buttons`
- 2026-11-29 · design_system 06-05b Clean app strings — no tashkeel / punctuation in ARB, gallery and test strings (`ج.م` and number formats kept), `buttonWithPrice` = `{label} {price}`, ARB guard test
- 2026-11-29 · design_system 06-06 showHikaDialog — Material `showDialog` + transparent `Dialog` with own box (`surface`, `lg`, `elevation2`), `Future<bool>` (back = false), scrim does not close, `dangerTonal` / `primary` over `secondary` 52, `alertDialog` role + title names route, scrolls when too tall, gallery `Overlays`
- 2026-11-29 · design_system 06-07 showHikaBottomSheet — `showModalBottomSheet` (`isScrollControlled`, max 90 %, transparent + own box `lg` top, `elevation2`), own handle 36 × 4, header `h2` + bare close 48 «إغلاق» (`sheetClose` ARB), body scrolls, `bottom` in the 72 fixed bar, safe area, in 300 / out 200 or none, gallery `Overlays`
- 2026-11-29 · design_system 06-08 HikaShimmer + SkeletonBox — one controller, `ShaderMask(srcATop)` sweep from the design CSS (1.2 s linear), stops with reduced motion (live), one «جار التحميل» node (`loadingLabel` ARB), `SkeletonBox(width?, height, radius = sm)` + `.circle`, gallery `Skeleton`
- 2026-11-29 · design_system 06-09 State views — `EmptyState` (120, `h2`, `bodySmall`), `ErrorFullScreen` / `OfflineFullScreen` (140, `h1`, `body`, retry), one private layout, centered + scrolls, button hugs (`IntrinsicWidth`), 4 ARB keys, gallery `States`
- 2026-11-29 · design_system 06-10 Small states — `InlineErrorBlock` (surface + border, error 22, message + retry link in an `OverflowBar`), `OfflineBar` (`textPrimary`, offline 18, 13/500 white, live region, no margin), `HikaRefresh` (`RefreshIndicator` `primary` on `surface`), gallery `States`
- 2026-11-29 · design_system 06-11 ViewStatus — `enum ViewStatus` (8 values, exhaustive `hasContent`), `HikaStatusView` (status → skeleton / builder / bar + builder / empty / offline / error, all params required), gallery `Status view` (chips), gallery test jumps instead of drag, `CLAUDE.md` A1 rule
- 2026-11-29 · design_system 06-12 Review fixes — `@code-reviewer` PASS; snackbar action fires once (bug, test first), sheet title `namesRoute`, status view keeps content State (one `Column`), shimmer reduced-motion runtime tests; not fixed: sheet cap at open time (known issue), shimmer `RepaintBoundary` (optional)
- 2026-11-29 · design_system 06 PR #13 opened → `develop` (manual gallery check: user said «كمّل»)
- 2026-11-29 · design_system 07 plan approved (11 tasks; custom bottom nav (user), 2 caption tokens, `HO` stamp motion + haptic, 9 assumptions)
- 2026-11-29 · design_system 07-01 Caption tokens — `captionStrong` 13/500/20, `captionSemibold` 13/600/20, gallery `Type` rows, lerp test
- 2026-11-29 · design_system 07-02 HikaIconButton.bare — 48, icon 24 `textPrimary` / `textDisabled`, no circle, private `_Look` enum, sheet close uses it, gallery `Buttons`
- 2026-11-29 · design_system 07-03 HikaAppBar — Material `AppBar` 56, `background`, no elevation, back = `.bare` when `canPop` (`maybePop`), title `title` one line + header, actions 4 apart, `appBarBack` ARB, gallery `Navigation`
- 2026-11-29 · design_system 07-04 HikaBottomNav tabs — `enum HikaNavTab` (icon + ARB label), 64 + bottom safe area, `surface` + top `border`, active pill `primaryTint` + fill icon + `captionSemibold primary`, `null` = no active tab, `selected` semantics, gallery tab picker
- 2026-11-29 · design_system 07-05 Nav count + dot — `cartCount` (`HikaCountBadge` ring `surface`, end 6, 99+ at end 0), `hasActiveOrder` dot (ring `primaryTint` when active), `navCartItems` plural + `navOrdersActive` spoken labels; `HikaCountBadge` caps at «99+» (LTR) + `ringColor`
- 2026-11-29 · design_system 07-06 HikaNetworkImage — `cached_network_image` 4.0.7 + `flutter_cache_manager` 3.5.0 (regular dep, test seam), dev `file`; `HikaImageRounded` / `HikaImageCircle`, shimmer skeleton, `surface` + `border` frame in `imageBuilder`, inset, fade `base` (0 with reduced motion), `imageOff` icon, gallery `Images`, `test/helpers/fake_cache_manager.dart` (precache in `runAsync` for loaded tests)
- 2026-11-29 · design_system 07-07 HikaNetworkImage no image + failed + retry — stateful, `ValueKey(_attempt)` reload + `evictFromCache`, big = short side ≥ 120, failed tile via `HikaPressable` (every size tappable), ARB `imageFailed` / `imageRetry` / `imageFailedLabel`, `FakeCacheManager.failing()`
- 2026-11-29 · design_system 07-08 CategoryCircle — 64 block, `HikaNetworkImage` circle inset 3, name `captionStrong` one line, gap 6, one `HikaPressable` button with the name, gallery scroll row
- 2026-11-29 · design_system 07-09 HikaStamp static — `.order(number)` / `.delivered(amount)`, 168, −8°, 0.94, `HikaLogo` rings + word, number styles from `priceLarge`, one spoken label, ARB `stampOrderNumber` / `stampAddedToBalance`, gallery `Stamp`
- 2026-11-30 · design_system 07-10 HikaStamp motion — one controller (400 delay + 450 via `Interval`), `TweenSequence` scale / turn / fade, `mediumImpact` once at 2/3, reduced motion = fade `base` + haptic, `animate` flag, gallery replay
- 2026-11-30 · design_system 07-11 Review fixes — `CategoryCircle` `IgnorePointer` + `cacheManager` pass-through, `HikaAppBar` `ModalRoute.canPop`, `assert(cartCount >= 0)`, stamp clipping doc; recheck PASS
- 2026-11-30 · design_system 07 PR #14 merged → E1 done
- 2026-11-30 · app_shell 01-01 Packages + FirestoreProvider — `flutter_bloc`, `bloc_concurrency`, `cloud_firestore`, `bloc_test`; `FirestoreProvider` with emulator opt-in; registered in DI
- 2026-11-30 · app_shell 01-02 ApiResult Equatable — `ApiResult extends Equatable`, `props` on `ApiSuccess` and `ApiFailure`, 4 equality tests
- 2026-11-30 · app_shell 01-03 AppConfig entity + data source — `AppConfig` entity (5 fields, `fromJson`, `Equatable`), `AppConfigRemoteDataSource` reads `config/app`, mocktail for sealed Firestore classes, 5 tests
- 2026-11-30 · app_shell 01-04 Repository + use case + AppConfigBloc — full vertical slice: `AppConfigRepositoryImpl` (3 catch clauses), `GetAppConfig` use case, `AppConfigBloc` (sealed events/states), DI wiring, `MultiBlocProvider` in `App`, 9 tests (521 total)
- 2026-11-30 · app_shell 01-05 Firestore rules + seed data — `config/{docId}` public read, `seed-config.ts` Admin SDK script, 5 rules tests (14 total rules, 521 Flutter)
- 2026-12-01 · app_shell 01 PR #15 merged → `develop`
- 2026-12-02 · app_shell 02-01 Connectivity data source + ConnectivityBloc — `connectivity_plus ^7.3.2`, `ConnectivityDataSource`, `ConnectivityBloc` (sealed events/states), DI + App wiring, 7 tests (530 total)
- 2026-12-02 · app_shell 02-02 Integration check — `app_test.dart` verifies both global Blocs accessible from widget tree
- 2026-12-02 · app_shell 02-03 Review fixes — domain layer added (repository + use case), `emit.forEach` + `restartable()`, `StartListening` moved to `initState`, error handling, 7 new tests (537 total); `@code-reviewer` PASS after fixes
- 2026-12-02 · app_shell 03-01 Text scale clamp — `builder:` on `MaterialApp.router` clamps to 1.3; test in `app_test.dart`
- 2026-12-02 · app_shell 03-02 StatefulShellRoute + ShellPage — `StatefulShellRoute.indexedStack` 5 tabs, `ShellPage` (`HikaBottomNav` + `OfflineBar`), `PlaceholderTabPage`, `NotFoundPage` go-home button, `notFoundGoHome` ARB, 3 new test files (544 total)
- 2026-12-02 · app_shell 03-03 Navigation pattern — `/detail` placeholder sub-route under home branch, 2 push-navigation tests (back button + pop), 546 total
- 2026-12-02 · app_shell 03-04 Gallery route cleanup — verification task; no code changes (gallery already outside shell, tests already in 03-02); 546 total
- 2026-12-02 · app_shell 04-01 Packages + first-launch flag — `package_info_plus: ^10.2.2`, `FirstLaunchLocalDataSource` (bool flag in SharedPreferencesAsync, key `is_first_launch`, default `true`), DI lazySingleton, 4 tests (550 total)
- 2026-12-02 · app_shell 04-02 Version comparison utility — `compareVersions(a, b)` pure function, splits on `.` compares as int, returns negative/0/positive, 5 tests (555 total)
- 2026-12-02 · app_shell 04-03 SplashBloc — `StartSplash` orchestrates: config → version gates → maintenance → first launch → `SplashNavigate(SplashRoute)`, `PackageInfo` as `registerSingletonAsync`, `await sl.allReady()` in bootstrap, 7 tests (562 total)
- 2026-12-02 · app_shell 04-04 Splash screen UI — `SplashPage` (`StatefulWidget`, `initState` dispatches `StartSplash`, `BlocListener` navigates), `/splash` route in `createRouter`, `overrideInitialLocation` test seam, 3 widget tests (565 total)
- 2026-12-02 · app_shell 04-05 Welcome screen — `WelcomeBloc` (`StartApp` → `markFirstLaunchDone` → `WelcomeNavigateHome`), `WelcomePage` (logo + branding text + start button), `/welcome` GoRoute, 3 ARB keys, `registerFactory<WelcomeBloc>`, 3 widget tests (568 total)
- 2026-12-02 · app_shell 04-06 Force update + maintenance screens — `ForceUpdatePage` (`PopScope(canPop: false)`, illustration + title + message + update button), `MaintenancePage` (reads `AppConfigBloc`, optional message + return time, retry → splash, call link), `/force-update` + `/maintenance` GoRoutes, 6 ARB keys, 6 widget tests (574 total)

- 2026-12-02 · app_shell 04-07 Optional update dialog + full wiring — `showHikaDialog` on `optionalUpdate` route, `DismissOptionalUpdate` event continues gate checks, 4 ARB keys, `_MockStreamSplashBloc` for dialog tests, full-flow smoke test, 7 new tests (581 total)
- 2026-12-02 · app_shell 04-08 Review fixes — `@code-reviewer` PASS after fixes; domain layer for first launch (`FirstLaunchRepository` + `CheckFirstLaunch` + `MarkFirstLaunchDone` use cases), Blocs depend on use cases not data source, error handling (CacheFailure → default home), optional update confirm dispatches `DismissOptionalUpdate`, `compareVersions` handles <3 segments; 13 new tests (594 total)
- 2026-12-03 · app_shell 04-09 Retry always reloads config (F9) — `StartSplash` always adds `LoadAppConfig` and waits with `emit.onEach` (no duplicate `SplashLoading`); tests stub a real load (`givenConfigLoads`) + F9 bug test (595 total)
- 2026-12-03 · app_shell 04-10 Splash problem states + retry (F1, F6 logic) — `SplashProblem(offline | error)` on first-launch config failure, home when cached; `RetrySplash` (droppable) emits loading and reruns `_runFlow`; result read from the awaited stream (599 total)
- 2026-12-03 · app_shell 04-11 Slow loading flag (F6 logic) — `SplashLoading(isSlow)` after `SplashBloc.slowAfter` (3 s); `Timer` in `_runFlow` cancelled in `finally`, guarded by `emit.isDone`; tests with `fake_async` (added as dev_dependency, not exported by `flutter_test`) (601 total)
- 2026-12-03 · app_shell 04-12 Splash UI — brand (white logo 148 on `primary`), slow line (spinner + `splashSlow`, live region), offline / error views (`HikaLogoBadge` + illustration + retry → `RetrySplash`); `BlocBuilder` skips `SplashNavigate`; `HikaLogoBadge` in `core/widgets/hika_logo.dart` (user decision, ratio 0.7 = assumption); 3 ARB keys (615 total)
- 2026-12-03 · app_shell 04-13 System bar style (F4) — `HikaSystemBars.onLight` / `.onPrimary` (status fields only, transparent, contrast off, like `AppBar`), `AnnotatedRegion` on splash (per state), welcome, force update, maintenance; `test/helpers/system_bars.dart` (620 total)
- 2026-12-03 · app_shell 04-14 Native launch screen (F5) — `flutter_native_splash` 2.4.8 (dev), `primary` + white logo 148 dp (PNGs rendered from `logo_full.svg` in a throwaway test), Android 12 image 1152 px canvas, `LaunchTheme` status bar set by hand (tool resets it, note in `flutter_native_splash.yaml`), `Info.plist` reverted; apk dev build ✓ (620 total)
- 2026-12-03 · app_shell 04-15 Welcome per design (F3, F8) — `M2-02-Welcome-C`: `HikaLogoBadge` 56, 72/82 headline (local `display.copyWith`, user), 3 lines last `textPrimary`, bar 48 × 4, line `body` `textSecondary`, 3 buttons; `/register` + `/login` push `PlaceholderTabPage(message: «قريبا»)` (E3 swaps builders); `SliverFillRemaining` scrolls at 360 / 130 %; 8 ARB keys, old 3 removed (629 total)
- 2026-12-03 · app_shell 04-16 Config fields (F7) — `AppConfig` + nullable `androidStoreUrl` / `iosStoreUrl` / `restaurantPhone` (`as String?`, wrong type throws), in `props`; seed writes `null`; seed path is `functions/seed/` (plan said `scripts/`) (631 total)
- 2026-12-03 · app_shell 04-17 URL launcher service (F7) — `url_launcher ^6.3.3`, `core/launcher/UrlLauncherService` (`openStore` https-only by injected `TargetPlatform`, `dial` digits / leading `+`, spaces removed), new `LaunchFailure`, injected `launch` fn (no platform-interface mock), `externalApplication`, Android `<queries>` + iOS schemes; extra file `failure.dart` (642 total)
- 2026-12-03 · app_shell 04-18 Force update page (F3, F7, F8) — `M8-33-General` force variant: content centered + scrolls, full-width «تحديث التطبيق» pinned at the bottom → `openStore` with config links (null when config not loaded → failure → snackbar `storeOpenFailed`), `launcher` constructor param (router passes it, 1 line outside plan), copy with hamza (646 total)
- 2026-12-05 · auth 01-01 iOS Firebase options — flutterfire `android,ios` per flavor (user), iOS apps `com.hika.app.dev` / `com.hika.app`, `pbxproj` bundle IDs, 2 iOS tests with `debugDefaultTargetPlatformOverride`; EOL-only `google-services.json` reverted, `firebase.json` re-indented, no plist (683 total)
- 2026-12-05 · auth 01-02 `firebase_auth` + `FirebaseAuthProvider` — `firebase_auth ^7.1.0`, provider mirrors `FirestoreProvider` (emulator `localhost:9099` via `USE_EMULATOR`), lazy singleton in DI, generated registrants (macos, windows) kept, device run ✓ (684 total)
- 2026-12-05 · auth 01-03 `AppUser` + `AuthRepository` + `WatchSession` — domain contract `Stream<AppUser?> watchSession()`, `AppUser(uid)` Equatable, thin use case like `ObserveConnectivity`, 1 stream test (685 total)
- 2026-12-05 · auth 01-04 auth data source + repository + DI — `AuthRemoteDataSource`, `AuthRepositoryImpl` maps `User?` → `AppUser?`, 3 lazy singletons, 4 tests (689 total)
- 2026-12-05 · auth 01-05 `AuthBloc` — `AuthUnknown` / `AuthGuest` / `AuthSignedIn`, `restartable()` + `emit.forEach`, error → guest (S4), lazy singleton + `BlocProvider.value` + `AuthStarted` in `App.initState`, 5 bloc + 2 app tests (696 total)
- 2026-12-05 · auth 01-06 Splash routes by session — `SplashBloc` takes `AuthBloc`, `_entryRoute()` (signed in → home before the first-launch check) in all 3 paths, waits past `AuthUnknown`, 6 tests (702 total)
- 2026-12-05 · auth 01-07 Review fix round — `@code-reviewer` opus PASS WITH NITS; `AuthBloc` reports stream errors (`addError`), auth emulator gated by `!kReleaseMode`, `firebase_auth` moved in pubspec, 3 auth bloc + 3 splash tests (708 total); F5-F7 → known issues
- 2026-12-05 · auth 02-01 Validators — `functions/src/auth/validators.ts` (`parseSignup` / `parseProfile` → `{ ok, value } | { ok, fields }`, `FieldKey` type, `String.length` since lint bans string spread), script `test:unit`, 43 unit tests
- 2026-12-05 · auth 02-02 Rules users + phone_index — `allow get` own profile, list + write closed, `phone_index` deny-all, 14 rules tests (28 total)
- 2026-12-05 · auth 02-03 saveProfile transaction — `functions/src/auth/save-profile.ts`, profile-then-phone check, `HttpsError` + `details.field`, script `test:functions`, 4 tests
- 2026-12-05 · auth 02-05 completeProfile — `handleCompleteProfile(data, auth)`, email + provider from the token only (B7), provider allowlist, 11 tests, 5/5 mutations killed
- 2026-12-05 · auth 02-05b Shared errors.ts — `errorCode` + `toHttpsError(error, { fn, uid? })` in one file, 6 unit tests, no behavior change

## Starter message for a new chat
> كمّل من docs/progress.md — التاسك الجاية: auth 02 `@code-reviewer` (opus) على `git diff feat/auth-session...HEAD` (PR #19 لسه مش merged)
