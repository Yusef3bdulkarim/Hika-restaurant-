# E3 Auth / 06 — Google auth

_Status: **approved** · 2026-12-09 (D1-D3 = (a), A1-A11 approved) · breakdown rows 06 / 09 updated_

- **Goal:** a guest can open the Auth screen (`M2-07`) and sign in with Google; the session then flows through the
  existing `AuthBloc` (`AuthSignedIn` / `AuthNeedsPhone`)
- **Branch:** `feat/auth-google` (from `develop` at `e2d2459`). First commit: the uncommitted `docs/progress.md`
  (`docs(auth): profile session merged`), then this plan
- **API:** Google Sign-In (`google_sign_in` **7.2.0**: `GoogleSignIn.instance.initialize` once + `authenticate()`
  → `idToken`) · Firebase Auth `signInWithCredential(GoogleAuthProvider.credential(idToken:))`. No server change
- **Out of scope:** phone screen + `/phone` route + `signOut` (07; `signOut` there must also call
  `GoogleSignIn.instance.signOut()` so the account chooser shows next time) · `requireAccount`, return to origin,
  account tab gate, session lost (08) · Apple button + `sign_in_with_apple` (09) · raw auth stream errors →
  `AuthFailure` (known issue F5, stays) · release keystore / Play App Signing SHA (release epic)
- **Decision points for the user:** D1-D3 below (decided: all (a))

## How it works

```
Auth page (reason)  ──tap Google──►  SignInBloc (droppable)  ──►  SignInWithGoogle (use case)
                                                                      │
AuthRepository.signInWithGoogle() → ApiResult<void>                   ▼
   AuthRemoteDataSource.signInWithGoogle()
      GoogleSignIn.initialize (once; iOS clientId = Firebase.app().options.iosClientId)
      authenticate() → idToken → GoogleAuthProvider.credential → signInWithCredential
   errors → Failure:
      GoogleSignInException canceled / interrupted        → CancelledFailure      → SignInIdle (no message, A3)
      FirebaseAuthException network-request-failed        → NetworkFailure        → offline alert
      FirebaseAuthException other codes                   → mapFirebaseException (account-exists → ServerFailure until 09, D2)
      anything else                                       → ServerFailure         → error alert
Success → page pops `true` · authStateChanges() emits → WatchSession → AuthBloc (as today, no change)
```

## Decisions (user)

- **D1 How to open the Auth screen before 08.** Nothing calls `/auth` until `requireAccount` (08), but the Google
  setup (SHA, `google-services.json`) must be checked on a device now, not after 08.
  (a) Dev gallery gets one «Auth» row that pushes `/auth` — dev flavor only, stays as a dev tool ·
  (b) Account tab for a guest opens `/auth` now — that is 08's job, 08 would rework it ·
  (c) No entry point; device check waits for 08 (risk: setup bugs found late)
- **D2 «OtherProvider» state.** The design text «الإيميل ده مسجل بـ Google ادخل بيه» only fits an **Apple** sign-in
  that hits a Google account. With Google only (06), `account-exists-with-different-credential` cannot happen in
  practice (Google is a trusted provider: it takes over the email, A2 of the breakdown).
  (a) Move the state + `AccountExistsFailure` + ARB key to 09 (first real use); in 06 that code falls into
  `ServerFailure` → error alert · (b) Keep it in 06 as the breakdown says — tested, but unreachable until 09
- **D3 Task count.** Breakdown said ~5; this plan has **7** (ops first, data split from domain, page split from
  its states) so each task stays under ~150 diff lines. (a) 7 tasks as below · (b) merge 05 + 06 (page states +
  wiring) → 6 tasks, ~200 lines

## Assumptions (say if any is wrong)

- A1 Reasons (`AuthReason` enum, `?reason=` query): `general` (default, also cart add + account tab) · `checkout` ·
  `favorites` · `orders` · `loyalty`. Unknown / missing value → `general`
- A2 Route `/auth` is top level (outside the shell), opened with `push`, shown as a full-screen dialog
  (`MaterialPage(fullscreenDialog: true)`); X and system back → `pop(false)`, success → `pop(true)`
- A3 While loading: Google button busy (spinner, design `-Loading`), X and system back blocked (`PopScope`) — so
  the page cannot close under a running sign-in and leave the user signed in without the origin knowing
- A4 Offline: no connectivity pre-check. We rely on `network-request-failed` from Firebase. If on the device the
  Google sheet reports offline as «cancelled» or an unknown error, I report it in task 07 and we decide then
- A5 Android `serverClientId` is read by the plugin from `default_web_client_id` (generated from
  `google-services.json` once it has the web OAuth client). Task 02 verifies this in the plugin source before
  coding; if wrong, the web client ID comes from a flavor constant (I ask first)
- A6 iOS: one `Info.plist` for both flavors (no schemes until a Mac) → `CFBundleURLTypes` lists **both** reversed
  client IDs (dev + prod). `clientId` passed from `Firebase.app().options.iosClientId`. Device check waits for a Mac
- A7 Google button keeps Google's brand colors (white, `#747775` border, `#1F1F1F` text) as fixed values inside
  one widget, not theme tokens. The multicolor «G» is a new asset `assets/brand/google_g.svg` drawn untinted
- A8 Shield icon for «تسجيل الدخول آمن»: new `HikaIcons.shieldCheck` (regular + fill SVG from the design path)
- A9 Alerts use the existing `InlineAlert` (`error` / `warning` tones match the design colors 1:1)
- A10 Terms links open `termsUrl` / `privacyUrl` from `AppConfigBloc` through `UrlLauncherService.openWebPage`
  (same pattern as `ForceUpdatePage(launcher:)`); `LaunchFailure` (also a missing URL) → snackbar «تعذر فتح الصفحة»
- A11 Success pops right away; it does not wait for the profile read. 07 changes this to «needs phone → `/phone`»

## ARB keys (new, Arabic without tashkeel / punctuation)

`authTitle` سجل دخولك · `authSubtitleGeneral` سجل دخولك عشان تستمتع بكل مميزات هيكا · `authSubtitleCheckout`
سجل دخولك عشان تكمل طلبك · `authSubtitleFavorites` سجل دخولك عشان تحفظ أكلاتك المفضلة · `authSubtitleOrders`
سجل دخولك عشان تتابع طلباتك · `authSubtitleLoyalty` سجل دخولك عشان تجمع نقاطك · `authGoogleButton` المتابعة
باستخدام Google · `authSigningIn` جار تسجيل الدخول · `authTermsPrefix` بالمتابعة أنت توافق على · `authTermsLink`
الشروط والأحكام · `authTermsJoin` و · `authPrivacyLink` سياسة الخصوصية · `authSecure` تسجيل الدخول آمن ·
`authOffline` مفيش انترنت جرب تاني · `authError` حصلت مشكلة جرب تاني · `authLinkOpenFailed` تعذر فتح الصفحة ·
Close reuses `sheetClose` «إغلاق»

---

## 01 — Ops: Google client setup (dev + prod)
- **Layer:** wiring (config only, no Dart logic)
- **Goal:** both Firebase Android apps know the signing SHA, the config files carry the OAuth clients, iOS has the URL schemes
- **Touch:**
  - Firebase Console (User): add debug keystore SHA-1 + SHA-256 (Claude prints them with `keytool` / `gradlew signingReport`)
    to `com.hika.app.dev` and `com.hika.app` (prod release uses the debug config today)
  - `flutterfire configure` per flavor (User, same commands as 01-01) → `android/app/src/{dev,prod}/google-services.json`
    (non-empty `oauth_client`) + `lib/core/firebase/firebase_options_{dev,prod}.dart` (`iosClientId` filled)
  - `ios/Runner/Info.plist` — `CFBundleURLTypes` with both `REVERSED_CLIENT_ID`s (A6)
- **Do NOT touch:** `firebase.json` formatting (revert EOL-only churn like 01-01) · generated plugin files
- **Done when:** both JSON files have a type-3 (web) client · both options have `iosClientId` · analyze clean ·
  all tests pass · Known issue added: release / Play App Signing SHA needed before store release
- **Model:** Sonnet
- **Owner:** Shared (Console + flutterfire = User; SHA print, plist, checks = Claude)
- **Status:** done 2026-12-09 (SHA added by Claude via CLI, `google-services.json` re-downloaded via `apps:sdkconfig`)

## 02 — Google sign-in data source
- **Layer:** data + wiring
- **Goal:** `AuthRemoteDataSource.signInWithGoogle()` signs Firebase in with a Google ID token; errors pass through
- **Touch:**
  - `pubspec.yaml` — `google_sign_in: ^7.2.0` (`flutter pub add`)
  - `lib/core/firebase/google_sign_in_provider.dart` — new: holds `GoogleSignIn.instance`, `ensureInitialized()` runs
    `initialize(clientId: iOS ? Firebase.app().options.iosClientId : null)` once (cached `Future`)
  - `lib/features/auth/data/data_sources/auth_remote_data_source.dart` — takes the provider · `signInWithGoogle()`:
    `ensureInitialized` → `authenticate()` → `authentication.idToken` (null → `FirebaseAuthException('invalid-credential')`)
    → `signInWithCredential`
  - `lib/core/di/injection.dart` — provider lazy singleton, data source gets it
  - `test/features/auth/data/data_sources/auth_remote_data_source_test.dart` — credential carries the ID token ·
    init once over two calls · `GoogleSignInException` passes through · null token → `invalid-credential` ·
    `FirebaseAuthException` passes through
- **Do NOT touch:** repository · domain · `watchUid` behavior
- **Done when:** A5 checked in the plugin source first · analyze clean · all tests pass · mutations killed: init
  every call · token not passed
- **Model:** Opus (auth)
- **Owner:** Claude
- **Status:** done 2026-12-09 (A5 confirmed in plugin source · failed init not cached, retried next call)

## 03 — Sign-in contract + failures + use case
- **Layer:** domain + data + wiring
- **Goal:** `SignInWithGoogle` returns `ApiResult<void>` with typed failures (mapping table above)
- **Touch:**
  - `lib/core/error/failure.dart` — `CancelledFailure` — `Failure` is sealed,
    so they live here
  - `lib/features/auth/domain/repositories/auth_repository.dart` — `Future<ApiResult<void>> signInWithGoogle()`
  - `lib/features/auth/data/repositories/auth_repository_impl.dart` — mapping: `canceled` / `interrupted` →
    `CancelledFailure` · other `GoogleSignInException` → `ServerFailure` · `FirebaseAuthException` →
    `mapFirebaseException` (D2: no `account-exists` case until 09) · other → `ServerFailure`
  - `lib/features/auth/domain/usecases/sign_in_with_google.dart` — new: `UseCase<void, NoParams>`
  - `lib/core/di/injection.dart` — use case lazy singleton
  - tests: repository (success · each mapping row) · use case (delegates, passes failure through)
- **Do NOT touch:** `WatchSession` · `AuthBloc` · `mapFirebaseException`
- **Done when:** analyze clean · all tests pass · mutations killed: `canceled` → `ServerFailure` · network → `ServerFailure`
- **Model:** Opus
- **Owner:** Claude
- **Status:** done 2026-12-09 (`too-many-requests` → `RateLimitFailure` via `mapFirebaseException`: 04 maps it to `error`)

## 04 — `SignInBloc`
- **Layer:** presentation
- **Goal:** page state for one sign-in attempt
- **Touch:**
  - `lib/features/auth/presentation/bloc/sign_in_bloc.dart` + `sign_in_event.dart` + `sign_in_state.dart` (part files) —
    event `SignInWithGooglePressed` (`droppable`) · sealed states `SignInIdle` · `SignInLoading` ·
    `SignInFailed(SignInError)` (`offline` · `error`) · `SignInSucceeded`
  - `test/features/auth/presentation/bloc/sign_in_bloc_test.dart` — loading → succeeded · cancelled → idle ·
    network → offline · server → error · second tap while loading ignored · retry after failure
- **Do NOT touch:** `AuthBloc` · DI (task 06)
- **Done when:** analyze clean · all tests pass · mutations killed: `droppable` removed · cancelled → error
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done 2026-12-09 (8 tests, incl. rate limit → error)

## 05 — Auth page (layout + reasons + links)
- **Layer:** presentation
- **Goal:** `AuthPage` per `M2-07` default state, all 5 reasons, close, terms links (A1, A7-A10)
- **Touch:**
  - `lib/features/auth/domain/entities/auth_reason.dart` — enum + `fromQuery(String?)` (unknown → `general`)
  - `lib/features/auth/presentation/pages/auth_page.dart` — `primaryDeep` bg + `_Backdrop` painter (4 circles from the
    design) · `HikaSystemBars.onPrimary` · close X 48 top start · scrollable centered card (`primaryPressed`, radius 20,
    border `background` 18 %) · `HikaLogoBadge` 72 + ring · title `h1`-like 28/38 · subtitle by reason ·
    `_GoogleButton` (A7) · `_TermsLine` (A10) · `_SecureLine` (A8) · `Semantics` dialog label = title
  - `assets/brand/google_g.svg` · `assets/icons/ic_shield_check.svg` + `_fill` · `pubspec.yaml` asset folder ·
    `lib/core/widgets/hika_icon.dart` — `shieldCheck`
  - `lib/core/l10n/app_ar.arb` + `app_en.arb` — keys above (except alert keys → 06)
  - tests: `auth_reason_test.dart` · `auth_page_test.dart` (subtitle per reason · close pops `false` · terms / privacy
    call `openWebPage` with config URLs · failure → snackbar · 360×800 + 430×932 × 100 / 130 % no overflow)
- **Do NOT touch:** router · `SignInBloc` logic · `InlineAlert`
- **Done when:** analyze clean · ARB guard test passes · all tests pass
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done 2026-12-09 (terms link rows stay 48 high, design line 24 — user) · `_LogoRing` → core in 05b

## 05b — Logo ring in core
- **Layer:** presentation (core widget)
- **Goal:** one logo-with-ring widget instead of the two local `_LogoRing` copies (welcome: 56 / ring 4 /
  `primaryPressed` · auth: 72 / ring 6 / `primaryDeep`) — user decision 2026-12-09
- **Touch:** `lib/core/widgets/hika_logo.dart` — `HikaLogoBadge` gets ring width + ring color (no ring by default) ·
  `welcome_page.dart` + `auth_page.dart` drop `_LogoRing` · `test/core/widgets/hika_logo_test.dart` (ring drawn,
  no ring by default, takes no layout space)
- **Do NOT touch:** logo sizes, colors or layout of either page
- **Done when:** analyze clean · all tests pass (welcome + auth unchanged) · mutation killed: ring color ignored
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done 2026-12-09 (ring = one record `({width, color})?`)

## 06 — Page states + route + DI
- **Layer:** presentation + wiring
- **Goal:** the page drives `SignInBloc` and is reachable at `/auth?reason=` (A2, A3, D1)
- **Touch:**
  - `auth_page.dart` — `BlocProvider` + `BlocConsumer` on the smallest parts: button busy + label `authSigningIn` ·
    `PopScope` / X blocked while loading · `InlineAlert` above the button for `offline` (warning) / `error` (error) ·
    `SignInSucceeded` → `pop(true)`
  - `lib/core/router/app_routes.dart` + `app_router.dart` — `/auth` top-level, `fullscreenDialog`, reason from query
  - `lib/core/di/injection.dart` — `SignInBloc` `registerFactory`
  - D1 (a): `lib/core/dev/design_gallery/…` — one «Auth» row → `push(AppRoutes.auth)`
  - ARB: `authOffline` · `authError`
  - tests: page states (loading busy + close blocked · each alert · success pops `true`) · router (`/auth?reason=orders`
    → orders subtitle · bad reason → general)
- **Do NOT touch:** splash · shell tabs · `AuthBloc`
- **Done when:** analyze clean · all tests pass · mutations killed: `PopScope` removed · success not popping
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done 2026-12-09 (`SignInBloc` from the router `BlocProvider`, not the page)

## 07 — Device check (Android dev)
- **Layer:** wiring (manual, no code unless a bug is found)
- **Goal:** real Google sign-in works on the phone (Hika Dev)
- **Checks:** gallery → Auth → Google → account chosen → page closes · Firebase Console dev: user with provider
  `google.com` · relaunch → splash → home (`AuthNeedsPhone` → home until 07) · cancel the sheet → default state, no
  message · airplane mode → offline alert (A4) · 130 % font. Test user deleted after (Auth only, no `users/{uid}`)
- **Model:** Sonnet
- **Owner:** Shared
- **Status:** done 2026-12-09 (all checks passed on RMX2001 · test user deleted from dev Auth, no `users/{uid}`)

## 08 — Review fix: system back pops `false`
- **Layer:** presentation
- **Goal:** `@code-reviewer` opus F1 — system back while idle popped `null`; the route contract (A2,
  `AppRoutes.auth`) is `true` after a sign-in, else `false`
- **Touch:** `lib/features/auth/presentation/pages/auth_page.dart` (`_CloseGuard`: `PopScope<bool>(canPop: false)`,
  `onPopInvokedWithResult` pops `false` when not loading) · `test/features/auth/presentation/pages/auth_page_test.dart`
  (idle back test expects `[false]`)
- **Model:** Opus
- **Owner:** Claude
- **Status:** done 2026-12-09 (839 pass · mutations 2/2 killed: back while loading closes · back pops `null`)

## Done (sub-feature)

All tasks done · `@code-reviewer` **opus** on `git diff develop...HEAD` · task 07 passed · PR to `develop`
