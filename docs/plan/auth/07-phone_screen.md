# E3 Auth / 07 — Phone screen

_Status: **approved** · 2026-12-09 (D1-D4 = (a), A1-A14 approved) · breakdown row 07 updated_

- **Goal:** a user signed in without a profile adds a phone once (`M2-08`), from the Auth screen or from the splash
  after a restart. Back on the Phone screen signs out. Session reads stay in order when a user signs out
- **Branch:** `feat/auth-phone` (from `develop` at `9cd15ae`, PR #24 merged)
- **API:** callable `completeProfile` (`europe-west1`) · payload `{phone}` (normalized `01xxxxxxxxx`) · result
  `{uid}` (ignored) · errors: `invalid-argument {fields: ['phone']}` · `already-exists {fields: ['phone']}` ·
  `already-exists {fields: ['profile']}` · `failed-precondition` (provider / no email) · `unauthenticated` ·
  `internal`. Firebase Auth `signOut` + `GoogleSignIn.instance.signOut()`. **No server change**
- **Out of scope:** `requireAccount`, return to origin from real account actions, account tab gate, session lost
  sheet (08) · re-read the profile before an account action after a failed read (08, review 05 R1) · logout
  button, edit phone (E10) · `email_verified` check (09, check Apple private relay first) · App Check (E11) ·
  Apple (09)
- **Decision points for the user:** D1-D4 below

## How it works

```
Auth page ── Google OK ──► SignInSucceeded ──► wait for AuthBloc: AuthSignedIn → pop(true)
                                                                AuthNeedsPhone → push /phone, then pop(result)
Splash ── AuthNeedsPhone ──► go /phone

Phone page ──► PhoneBloc (droppable)
   PhoneSubmitted(raw) ──► CompleteProfile(raw)
        isValidPhone false              → ValidationFailure {phone: invalid}  (no call)
        callable completeProfile({phone: normalizePhone(raw)})
          already-exists {phone}        → ValidationFailure {phone: taken}
          invalid-argument {phone}      → ValidationFailure {phone: invalid}
          already-exists {profile}      → success (D2)
          network codes                 → NetworkFailure
          anything else                 → ServerFailure
        success → PhoneSaved → page: AuthBloc.add(AuthProfileCompleted) → leave with `true` + snackbar
   PhoneBackPressed ──► SignOut → Google signOut, then Firebase signOut
        success → PhoneSignedOut → page: leave with `false`  (AuthBloc → AuthGuest by itself)
        failure → error alert, stays
   leave = pop(result) when a route is below (Auth) · else go home (opened from splash)

WatchSession: uid stream ──switchMap──► profile read  (a newer uid drops the older read, D3)
AuthBloc: AuthProfileCompleted → AuthNeedsPhone(user) becomes AuthSignedIn(user with hasProfile true)
```

## Decisions (user)

- **D1 Auth → Phone hand-off.** In `go_router` 18.1.4 `pushReplacement` and `replace` drop the replaced route's
  completer (`parser.dart` `_updateRouteMatchList`): whoever did `push('/auth')` would wait forever.
  (a) Auth page pushes `/phone` on top of itself, waits, then pops itself with the Phone result — the origin
  awaits one future (`/auth` → `true` / `false`), 08's `requireAccount` stays simple, and the flow is testable
  on a device now from the gallery «Auth» row · (b) Auth pops `true` right away; 08's `requireAccount` pushes
  `/phone` — in 07 the Phone screen is reachable only through a restart (splash)
- **D2 `already-exists {fields: ['profile']}`** (the profile was saved but the answer was lost, then a retry).
  (a) Treat as success: the user has a profile, so continue · (b) Show the error alert — the user is stuck on the
  Phone screen until a restart
- **D3 Review 05 R2 (stale profile read).** `asyncMap` keeps a slow read of the old uid in front of a sign-out.
  (a) `switchMap` from `stream_transform` (pure Dart, dart.dev publisher, already in `pubspec.lock` through
  `bloc_concurrency`; becomes a direct dependency, latest stable) · (b) hand-written switch (~30 lines +
  cancel / error tests, easy to get wrong) · Timeout on the read: **not added** (a slow read only delays, it is
  never wrong; the splash slow hint covers it)
- **D4 Task count.** Breakdown said 5; this plan has **8** (sign-out and the callable apart, the shared dark
  frame moved out before the page, wiring apart from the page) so each stays under ~150 diff lines.
  (a) 8 tasks as below · (b) merge 01 + 02 → 7 tasks, ~220 lines

## Assumptions (say if any is wrong)

- A1 Save button disabled only while the field is empty (`M2-08-Phone`); with any text it is enabled and the
  rules run on tap (`-Invalid` shows 7 digits with the button enabled). Errors on submit only (breakdown A5)
- A2 Any edit of the number hides the current error (invalid / taken / offline / error) → back to idle
- A3 Invalid and taken show as an `InlineAlert` error under the field, field border in the error color,
  `aria-invalid` → `Semantics` on the field. Offline = `InlineAlert` warning, error = `InlineAlert` error
- A4 Field: LTR, phone keyboard, digits only (ASCII, Arabic-Indic, Persian) via `FilteringTextInputFormatter`,
  max 11 characters; the payload is `normalizePhone(raw)`
- A5 Saving: button busy (spinner, `-Loading`), field read-only, back blocked (`PopScope`) — same as Auth A3.
  Signing out: same busy look on the back button
- A6 Back (top button and system back) = sign out right away, no confirm dialog. Sign-out order: Google first,
  then Firebase — if Google fails, the user is still signed in and the page shows the error alert (no half state)
- A7 Done: snackbar `success` tone «حسابك جاهز تبدأ نقاطك مع أول طلب» shown on the screen below
  (`M2-08-Phone-Done` shows it over Home), through the app `ScaffoldMessenger` taken before leaving
- A8 Auth page after `SignInSucceeded` keeps the Google button busy until `AuthBloc` is `AuthSignedIn` or
  `AuthNeedsPhone`. A failed profile read counts as signed in (D3 of the breakdown) → pop `true`
- A9 Opened from the splash (`go`, nothing below): save → `go` home · back → sign out → `go` home as a guest
  (not welcome: the first launch flag is already done or the user was signed in before)
- A10 Offline: the callable's offline code is not documented. `mapFirebaseException` covers `unavailable` /
  `deadline-exceeded`; if the device check shows another code (e.g. `internal`), I report it in task 08 and we
  decide then (same as 06 A4)
- A11 Dark field: a page-local `_PhoneField` (design colors, floating label like `HikaTextField`). First dark
  field in the app → moves to `core/widgets/` only at a second use
- A12 Dark frame: `_Backdrop`, `_CirclesPainter`, close button frame and the card shell move from `auth_page.dart`
  to `features/auth/presentation/widgets/auth_dark_frame.dart` as is — no visual change on Auth (same circles
  and card in `M2-08`)
- A13 Phone page route `/phone` is top level, `MaterialPage(fullscreenDialog: true)` like `/auth`; pops `true`
  after save, `false` after sign-out, never `null`
- A14 ARB (new): `phoneTitle` رقم موبايلك · `phoneSubtitle` هنستخدم الرقم ده عشان المندوب يكلمك لما يوصل طلبك ·
  `phoneLabel` رقم الموبايل · `phoneSave` حفظ ومتابعة · `phoneInvalid` الرقم لازم يبدأ بـ 01 ويكون 11 رقم ·
  `phoneTaken` الرقم ده مسجل بحساب تاني · `phoneDone` حسابك جاهز تبدأ نقاطك مع أول طلب. Reused: `appBarBack`
  رجوع · `authOffline` · `authError`

---

## 01 — Sign out (domain + data)
- **Layer:** data → domain
- **Goal:** `SignOut` use case signs out of Google and Firebase
- **Touch:** `features/auth/data/data_sources/auth_remote_data_source.dart` (`signOut`: `ensureInitialized` →
  Google `signOut` → Firebase `signOut`, errors pass through) · `features/auth/data/repositories/auth_repository_impl.dart`
  (`signOut` → `ApiResult<void>`, same catch chain as `signInWithGoogle`) · `features/auth/domain/repositories/auth_repository.dart` ·
  new `features/auth/domain/usecases/sign_out.dart` · `core/di/injection.dart` (`SignOut` lazy) · tests: data source,
  repository, new `sign_out_test.dart`
- **Do NOT touch:** presentation, `AuthBloc`, router
- **Done when:** data source test: Google before Firebase, Google failure → Firebase not called · repo: success,
  `FirebaseAuthException` → mapped, other → `ServerFailure` · use case passes through · analyze clean, all pass
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done (2026-12-10)

## 02 — Complete profile (domain + data)
- **Layer:** data → domain
- **Goal:** `CompleteProfile(raw)` checks the phone, then calls `completeProfile`
- **Touch:** `features/auth/data/data_sources/profile_remote_data_source.dart` (+ `FunctionsProvider`,
  `completeProfile(phone)` → `httpsCallable('completeProfile').call<void>({'phone': phone})`) ·
  `features/auth/data/repositories/profile_repository_impl.dart` (`completeProfile` + `{fields}` mapping per the
  diagram, D2) · `features/auth/domain/repositories/profile_repository.dart` · new
  `features/auth/domain/usecases/complete_profile.dart` (invalid → `ValidationFailure({'phone': 'invalid'})`
  without a call · else normalized) · `core/di/injection.dart` · tests: data source (exact payload), repository
  (taken · invalid · profile exists → success · no / bad details → `ServerFailure` · network · other), use case
  (invalid skips the repo · Arabic-Indic digits normalized)
- **Do NOT touch:** `phone_rules.dart`, functions, presentation
- **Done when:** tests above pass · mutations: `profile` → error, no normalize, `taken` ↔ `invalid` each fail a
  test · analyze clean
- **Model:** Opus (auth)
- **Owner:** Claude
- **Status:** done 2026-12-10 (review PASS, waiting for commit)

## 03 — Session order + profile completed (domain + presentation bloc)
- **Layer:** domain → presentation (global bloc)
- **Goal:** a newer uid drops an older profile read (D3) · `AuthProfileCompleted` turns needs phone into signed in
- **Touch:** `pubspec.yaml` (`stream_transform`, if D3 (a)) · `features/auth/domain/usecases/watch_session.dart`
  (`switchMap`) · `features/auth/presentation/bloc/auth_event.dart` (`AuthProfileCompleted`) · `auth_bloc.dart`
  (handler: only from `AuthNeedsPhone`, else ignored) · tests: `watch_session_test.dart` (slow read of uid A, then
  `null` → only `null` · slow A then B → only B), `auth_bloc_test.dart` (needs phone → completed → signed in ·
  guest / signed in → completed → no state)
- **Do NOT touch:** repositories, splash, pages
- **Done when:** tests above pass · mutation: back to `asyncMap` → the stale test fails · analyze clean
- **Model:** Opus (auth)
- **Owner:** Claude
- **Status:** done 2026-12-10 (review PASS, waiting for commit)

## 04 — PhoneBloc (presentation)
- **Layer:** presentation
- **Goal:** one bloc for save and back on the Phone page
- **Touch:** new `features/auth/presentation/bloc/phone_bloc.dart` + `phone_event.dart` + `phone_state.dart` ·
  events `PhoneEdited` · `PhoneSubmitted(raw)` · `PhoneBackPressed` (submit + back share one `droppable` handler
  group so they cannot run together) · states `PhoneIdle` · `PhoneSaving` · `PhoneSigningOut` ·
  `PhoneFailed(PhoneError { invalid, taken, offline, error })` · `PhoneSaved` · `PhoneSignedOut` · test file
- **Do NOT touch:** pages, router, DI
- **Done when:** `bloc_test`: valid → saving → saved · invalid / taken / offline / error · edit after a failure →
  idle · back → signing out → signed out · back failure → error · submit while saving dropped · analyze clean
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done 2026-12-10 (review PASS, waiting for commit)

## 05 — Shared dark frame (presentation refactor)
- **Layer:** presentation
- **Goal:** move the Auth backdrop + card shell to a widget the Phone page can use (A12)
- **Touch:** new `features/auth/presentation/widgets/auth_dark_frame.dart` · `features/auth/presentation/pages/auth_page.dart`
- **Do NOT touch:** auth page behavior, ARB, `SignInBloc`
- **Done when:** existing `auth_page_test.dart` passes unchanged · Auth page looks the same in the gallery
  (screenshot before / after) · analyze clean
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done 2026-12-10 (same pixels checked with temporary goldens, review PASS, waiting for commit)

## 06 — Phone page (presentation)
- **Layer:** presentation
- **Goal:** `PhonePage` per `M2-08` with all states
- **Touch:** new `features/auth/presentation/pages/phone_page.dart` (back button, title, subtitle, `_PhoneField`,
  alert, save button, `PopScope`) · `core/l10n/app_ar.arb` + `app_en.arb` (A14) · test `phone_page_test.dart`
- **Do NOT touch:** router, DI, `AuthPage`, `AuthBloc`
- **Done when:** widget tests: empty → button off · text → on · each error shows its message · saving → busy,
  back blocked · edit → `PhoneEdited` · saved → `AuthProfileCompleted` added + leaves `true` + snackbar · signed
  out → leaves `false` · no route below → `go` home · 130 % font at 360 wide: no overflow · analyze clean
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** half 1 done 2026-12-10 (code; also touched by user decision: `hika_button.dart` + test (inverse disabled per `M2-08`), `auth_dark_frame.dart` (`AuthDarkLogo`, `AuthDarkTitle`, `busy`), `auth_page.dart` (uses them)) · half 2 done 2026-12-10 (36 page tests, `onSubmitted` busy check removed: unreachable, a read-only field has no keyboard connection)

## 07 — Wiring (router, splash, Auth hand-off, DI)
- **Layer:** wiring
- **Goal:** `/phone` reachable from Auth (D1) and from the splash
- **Touch:** `core/router/app_routes.dart` (`phone`, `phoneName`) · `core/router/app_router.dart` (`/phone` +
  `BlocProvider(create: sl<PhoneBloc>)`) · `core/di/injection.dart` (`PhoneBloc` factory) ·
  `features/app_config/presentation/bloc/splash_state.dart` (`SplashRoute.phone`) · `splash_bloc.dart`
  (`AuthNeedsPhone` → `phone`, also on a config error) · `splash_page.dart` (`go` phone) ·
  `features/auth/presentation/pages/auth_page.dart` (A8 wait + D1 hand-off) · tests: router, splash bloc (needs
  phone → phone, with config error → phone), splash page, auth page (signed in → pop `true` · needs phone →
  `/phone` pushed → its result popped)
- **Do NOT touch:** domain, data, `PhonePage` UI
- **Done when:** tests above pass · analyze clean · all pass
- **Model:** Opus (navigation + auth)
- **Owner:** Claude
- **Status:** done 2026-12-10 (half 1 route, DI, splash · half 2 Auth hand-off + tests)

## 08 — Device check + ops
- **Layer:** —
- **Goal:** the whole flow on the phone (RMX2001, Hika Dev, dev Firebase)
- **Steps (user, Claude reads back data):** gallery → Auth → new Google account → Phone · empty → button off ·
  7 digits → invalid · airplane → offline alert (A10: report the code) · valid → saved → snackbar → gallery ·
  restart → home, no phone screen · 2nd Google account, same phone → taken · back → guest, Google chooser shows
  again next time · sign in, kill the app on Phone → splash → Phone · back there → home as guest · 130 % font ·
  then delete the test users (Auth + `users/{uid}` + `phone_index/{phone}`)
- **Done when:** all steps pass · then `@code-reviewer` opus on `develop...HEAD` → PR
- **Model:** Opus
- **Owner:** Shared
- **Status:** done (2026-12-10)

## Review fix round (`@code-reviewer` opus 2026-12-10, PASS WITH NITS)
User decisions (all = recommended): F1 Google sign-out best effort (changes A6: Google failure no longer
blocks) · report the Google error with `FlutterError.reportError` · F2 hand-off timeout 20 s (the first pick,
`AuthGuest` → error, cannot work: `AuthGuest` has no props, an equal state is never emitted) · F3 leave only
when the `AuthBloc` uid = the signed-in uid · nits F4 F5 F6 F7 all fixed. Findings text: `docs/progress.md`.

## 09 — Google sign-out best effort (F1 F5 F6)
- **Layer:** data
- **Goal:** back on Phone always signs out of Firebase, even when Google fails
- **Touch:** `features/auth/data/data_sources/auth_remote_data_source.dart` (`signOut`: `ensureInitialized` +
  Google `signOut` in try / catch → `FlutterError.reportError(FlutterErrorDetails(exception, stack, library:
  'auth'))`, then Firebase `signOut` always; Firebase errors still pass through · doc reworded, F5) ·
  `test/.../auth_remote_data_source_test.dart` (Google fails → Firebase still called + error reported ·
  init fails → same · Firebase error rethrown stays) · `dart format` on that test + `auth_repository_impl_test.dart` (F6)
- **Do NOT touch:** repository, use case, `PhoneBloc`
- **Done when:** tests pass (old «Google fails → Firebase not called» test replaced) · analyze clean · all pass ·
  mutation: no Firebase call after a Google failure → fails · no report → fails
- **Model:** Opus (auth)
- **Owner:** Claude
- **Status:** done

## 10 — Sign-in returns the uid (F3, domain + data)
- **Layer:** domain + data
- **Goal:** the Auth page can tell the new user from an old session
- **Touch:** `auth_remote_data_source.dart` (`signInWithGoogle` → `Future<String>` uid from the credential;
  `user == null` → `FirebaseAuthException(invalid-credential)`) · `domain/repositories/auth_repository.dart` +
  `data/repositories/auth_repository_impl.dart` (`ApiResult<String>`) · `domain/usecases/sign_in_with_google.dart`
  (`UseCase<String, NoParams>`) · their 3 tests (uid passed up · null user → failure)
- **Do NOT touch:** presentation (`SignInBloc` keeps compiling: `ApiSuccess()` pattern ignores the value)
- **Done when:** tests pass · analyze clean · all pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done (extra: `sign_in_bloc_test.dart` stubs retyped to `ApiResult<String>`, types only, to compile)

## 11 — Hand-off checks the uid (F3 + F7 auth page)
- **Layer:** presentation
- **Goal:** a stale `AuthSignedIn` / `AuthNeedsPhone` of another uid never ends the hand-off
- **Touch:** `sign_in_state.dart` (`SignInSucceeded(uid)` + props) · `sign_in_bloc.dart` · `auth_page.dart`
  (`_tryLeave`: `AuthSignedIn(:user)` / `AuthNeedsPhone(:user)` with `user.uid == succeeded.uid`, else wait) ·
  tests: sign-in bloc (uid in state) · auth page: old uid signed in → stays busy, then new uid needs phone →
  `/phone` · needs phone **before** succeeded → `/phone` · phone route returns `null` → pop `false`
- **Do NOT touch:** domain, data, `AuthBloc`
- **Done when:** tests pass · analyze clean · all pass · mutation: no uid check → stale test fails
- **Model:** Opus (navigation + auth)
- **Owner:** Claude
- **Status:** done

## 12 — Hand-off timeout (F2)
- **Layer:** presentation
- **Goal:** the Auth page never stays busy forever after a succeeded sign-in
- **Touch:** `sign_in_event.dart` (`SignInHandOffTimedOut`) · `sign_in_bloc.dart` (own handler: only
  `SignInSucceeded` → `SignInFailed(error)`, else nothing) · `auth_page.dart` (`_HandOff`: `Timer` 20 s
  started on `SignInSucceeded`, cancelled on leave and in `dispose`, fires → event) · tests: bloc (succeeded →
  failed error · idle / loading → nothing) · page (20 s no session → error alert + close works · leaves before
  20 s → no event · disposed → no event)
- **Do NOT touch:** domain, data, `AuthBloc`
- **Done when:** tests pass · analyze clean · all pass · mutation: no timer → timeout test fails
- **Model:** Opus
- **Owner:** Claude
- **Status:** done

## 13 — Phone page nits (F4 + F7 rest)
- **Layer:** presentation
- **Goal:** save looks off while signing out · small test gaps closed
- **Touch:** `phone_page.dart` (`_SaveButton`: `onPressed: null` while `PhoneSigningOut`) · `phone_page_test.dart`
  (signing out → save off · split «saved → pop `true` + snackbar» into 2 tests) · `auth_bloc_test.dart`
  (`AuthUnknown` + `AuthProfileCompleted` → nothing)
- **Do NOT touch:** domain, data
- **Done when:** tests pass · analyze clean · all pass
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done

Then: short device check (back on Phone → guest · gallery → Auth while signed in → other account → Phone) → PR.

## Re-review fix (`@code-reviewer` opus re-review 2026-12-10, PASS WITH NITS)
User decisions: G1 fix now (keep the uid in the page) · G2 rename the test. Findings text: `docs/progress.md`.

## 14 — Late session after the hand-off timeout (G1 + G2)
- **Layer:** presentation (+ one data test name)
- **Goal:** a session for the signed-in uid that arrives after the 20 s timeout still leaves the Auth page
  (signed in → pop `true` · needs phone → push `/phone`), so the page never shows an error while signed in
- **Touch:** `auth_page.dart` `_HandOffState` (`String? _uid` set in `_onSucceeded` from `SignInSucceeded`,
  cleared when a new attempt starts (`SignInLoading`) · `_tryLeave` matches the `AuthBloc` user against `_uid`
  instead of reading the current `SignInBloc` state · the `SignInBloc` listener also fires on `SignInLoading`
  to clear it · doc updated) · `auth_page_test.dart` group `hand-off timeout` (timed out, then same uid needs
  phone → `/phone` · timed out, then same uid signed in → pops `true` · timed out, retry starts (loading),
  then old uid session → stays) · `auth_repository_impl_test.dart:229` rename «Google sign-out fails» → a
  generic data source sign-out failure (body unchanged)
- **Do NOT touch:** `SignInBloc`, domain, data `lib/`
- **Done when:** tests pass (each new test fails with the old `_tryLeave`) · analyze clean · all pass
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done

Then: PR (no new device check: the timeout path cannot be forced on a device without a code change).
