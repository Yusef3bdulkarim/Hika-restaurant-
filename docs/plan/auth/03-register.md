# Auth / 03 — Register

- **Goal:** a guest creates an account from the signup page (`M2-04`, 8 states), ends signed in, lands
  home with the snackbar «حسابك جاهز تبدأ نقاطك مع أول طلب».
- **Branch:** `feat/auth-register` (from `develop` after PR #19 + #20)
- **API:**
  - callable `createAccount` (`europe-west1`) `{name, email, phone, password}` → `{uid}`.
    Errors: `invalid-argument {fields: [..]}` · `already-exists {field: 'email' | 'phone'}` · `internal`
  - Firebase Auth `signInWithEmailAndPassword`
- **Out of scope:** login page + full `FirebaseAuthException` mapping (04) · guest sheet + return to origin
  (06; here success always → home, A6) · Google / Apple (07) · email verification · App Check (E11)
- **Decision points for the user:** settled 2026-12-05 (below)

## Decisions (user, 2026-12-05, all = recommended)

1. **Created but sign-in failed → retry signs in only.** `SignupBloc` keeps `accountCreated`; the next
   submit skips `createAccount` and only signs in. So 03 brings a minimal `signIn` into the repository
   (04 adds login-specific mapping: `invalid-credential`, `too-many-requests` → locked).
   Two use cases (`CreateAccount`, `SignInWithEmail`) instead of one `RegisterUser`: the retry needs
   them apart. Alternatives: let it show «email exists» (bad UX until 04) · send to login (needs 04).
   Trade-off: one more state field + tests in the Bloc.
2. **Strength meter = 3 levels.** empty → no label · `< 8` weak (1 red segment) · `≥ 8`, no digit →
   medium (2 segments, not designed, from tokens) · `≥ 8` + digit → strong (3). Replaces A2.
3. **Terms / privacy links from config.** `termsUrl`, `privacyUrl` = nullable fields in `config/app`,
   opened with `UrlLauncherService` (https only). Missing URL → plain text, no link. Dev + prod config
   get the fields as `null` (no content yet).

## Assumptions (say if any is wrong)

- R1 Client checks mirror the server (`functions/src/auth/validators.ts`): name trimmed 2-50, no
  `[\p{Cc}\p{Cf}]` · email trimmed + lowercased, same regex, ≤ 254 · phone `^01\d{9}$` after Arabic-Indic /
  Persian digits → ASCII and spaces removed · password 8-128, not trimmed. No NFC on the client (Dart has
  no built-in; the server normalizes)
- R2 Errors show on submit only (design `-Errors`), not while typing; editing a field clears its error
- R3 Button disabled until all 4 fields are non-empty (design `M2-04-Signup` empty = disabled)
- R4 Offline = the exception says so (`unavailable` / `network-request-failed` → `NetworkFailure`). No
  `ConnectivityBloc` pre-check (Blocs depend only on use cases). Check on the device in task 11 which code
  the callable throws with no network
- R5 Server `invalid-argument` → same field messages as the client · `already-exists` → «exists» message on
  that field only (`-Exists` shows both; the server returns one) · email exists shows the «تسجيل الدخول»
  link → `push(login)` (placeholder until 04)
- R6 `RateLimitFailure` / `ServerFailure` / anything else → the error alert (`-Error`)
- R7 While loading, fields are read-only and back still works (a closed Bloc drops the result)
- R8 Success → `context.go(home)` + snackbar; `AuthBloc` gets `AuthSignedIn` from the stream by itself
- R9 Copy from the design is cleaned per project text rules (no tashkeel / punctuation); a name that is too
  long or has hidden chars gets a new line «الاسم غير صالح» (not designed)

---

## 01 — Signup rules (domain)
- **Layer:** domain
- **Goal:** pure functions: `validateSignup(...)` → `Map<SignupField, SignupFieldError>` (empty = valid),
  `normalizeDigits(String)`, `passwordStrength(String)` → `enum PasswordStrength {none, weak, medium, strong}`.
  `enum SignupField {name, email, phone, password}`, `enum SignupFieldError {tooShort, invalid, exists}`
- **Touch:** `lib/features/auth/domain/signup/signup_rules.dart` · `test/features/auth/domain/signup/signup_rules_test.dart`
- **Do NOT touch:** `functions/` (server rules stay the source of truth)
- **Done when:** a test per rule and per edge (each field valid / short / long / wrong format, hidden char,
  `٠١٠١٢٣٤٥٦٧٨` → valid, spaces in phone, password with spaces kept, the 4 strength levels) · analyze clean
- **Model:** Sonnet · **Owner:** Claude (stage 1) · **Status:** done

## 02 — Repository contract + use cases (domain)
- **Layer:** domain
- **Goal:** `AuthRepository.createAccount(SignupInput)` → `ApiResult<void>` and
  `signIn({email, password})` → `ApiResult<void>`. `CreateAccount` validates first (`ValidationFailure`
  with field keys, no call) then normalizes (digits, trim, lowercase) and calls the repository.
  `SignInWithEmail` forwards. `SignupInput` = record `({String name, String email, String phone, String password})`
- **Touch:** `domain/repositories/auth_repository.dart` · `domain/usecases/create_account.dart` ·
  `domain/usecases/sign_in_with_email.dart` · tests for both use cases · `AuthRepositoryImpl` gets
  `UnimplementedError` stubs so the project compiles (filled in 05)
- **Do NOT touch:** `watchSession`, `AuthBloc`
- **Done when:** invalid input → `ValidationFailure`, repo never called · valid input → repo called with
  the normalized values · repo failure passes through · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 03 — `cloud_functions` + `FunctionsProvider` (core)
- **Layer:** data (core)
- **Goal:** add `cloud_functions` (latest stable); `lib/core/firebase/functions_provider.dart` =
  `FirebaseFunctions.instanceFor(region: 'europe-west1')`, emulator `localhost:5001` only
  `!kReleaseMode && USE_EMULATOR` (same as `FirebaseAuthProvider`); DI lazy singleton
- **Touch:** `pubspec.yaml` · `functions_provider.dart` · `lib/core/di/injection.dart` (one line, do not
  format the file whole) · `test/core/firebase/functions_provider_test.dart`
- **Do NOT touch:** `linux/` `macos/` `windows/` generated files (do not commit)
- **Done when:** test passes · app builds and opens on the phone (dev) · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 04 — Data source calls
- **Layer:** data
- **Goal:** `AuthRemoteDataSource.createAccount(Map)` → `httpsCallable('createAccount').call(...)`,
  `signIn(email, password)` → `signInWithEmailAndPassword`. Exceptions pass through (mapped in 05)
- **Touch:** `data/data_sources/auth_remote_data_source.dart` (+ `FunctionsProvider` dependency) · DI ·
  its test
- **Do NOT touch:** `authStateChanges()`
- **Done when:** tests: callable name + payload keys exact, sign-in forwards args, errors rethrown · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 05 — Repository error mapping
- **Layer:** data
- **Goal:** `AuthRepositoryImpl.createAccount` / `signIn` → `ApiResult`. `FirebaseFunctionsException`:
  `invalid-argument` + `details.fields` → `ValidationFailure({field: 'invalid'})` · `already-exists` +
  `details.field` → `ValidationFailure({field: 'exists'})` · bad / missing details → `ServerFailure` ·
  other codes → `mapFirebaseException` (`unavailable` → `NetworkFailure`). `FirebaseAuthException` →
  `mapFirebaseException`. Unknown error → `ServerFailure`. Details are parsed defensively (external input)
- **Touch:** `data/repositories/auth_repository_impl.dart` · its test
- **Done when:** one test per mapping above + unknown field key in details → `ServerFailure` · analyze clean
- **Model:** Opus (auth) · **Owner:** Claude · **Status:** done

## 06 — `SignupBloc`
- **Layer:** presentation
- **Goal:** events (`sealed`): `SignupPasswordChanged(password)` · `SignupFieldEdited(field)` ·
  `SignupSubmitted(input)` (`droppable`). State = one `final class SignupState` with
  `status` (`enum SignupStatus {idle, loading, success, offline, error}`), `fieldErrors`, `strength`,
  `accountCreated`. Submit: not created → `CreateAccount` → created ✓ → `SignInWithEmail` → success.
  `ValidationFailure` → field errors · `NetworkFailure` → offline · else → error
- **Touch:** `presentation/bloc/signup_bloc.dart` + `signup_event.dart` + `signup_state.dart` · bloc test
- **Done when:** `bloc_test` per path: success · validation · exists · offline · error · created + sign-in
  fails → retry calls only `SignInWithEmail` · edit clears one field error · strength levels · double submit dropped
- **Model:** Opus · **Owner:** Claude (stage 1) · **Status:** done

## 07 — `PasswordStrengthMeter` widget
- **Layer:** presentation
- **Goal:** 3 segments 4 px, gap 4, label 13/500 min width 48 (design), colors from tokens
  (weak = `error`, medium / strong = `textPrimary`, track = `border` token), one semantics label
- **Touch:** `presentation/widgets/password_strength_meter.dart` · ARB (weak / medium / strong) · widget test
- **Done when:** each level paints the right segments + label · none = no label · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 08 — Signup page: form + field errors
- **Layer:** presentation
- **Goal:** page per `M2-04-Signup`: `HikaAppBar` back, title `h1`, `HikaTextField` × 3 (email + phone LTR,
  keyboard types, autofill hints), `HikaPasswordField` + meter + hint line, `HikaButton.primary` large
  (disabled until all filled, R3), terms line (plain text here, links in 10). Controllers + focus nodes
  in `State`, disposed. Field errors from state, edit → `SignupFieldEdited`. Scrolls at 360 / 130 %
- **Touch:** `presentation/pages/signup_page.dart` · `presentation/widgets/` (small private parts) · ARB ·
  page test
- **Done when:** tests: disabled / enabled button · submit sends trimmed input · each error text shows ·
  editing clears it · no overflow at 360 px and 130 % · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

## 09 — Signup page: states + success
- **Layer:** presentation
- **Goal:** loading (button spinner, fields read-only) · offline `InlineAlert` (neutral, data kept) ·
  error `InlineAlert` error · email exists + «تسجيل الدخول» link → `push(login)` · success → `go(home)` +
  `showHikaSnackbar` «حسابك جاهز تبدأ نقاطك مع أول طلب»
- **Touch:** `signup_page.dart` · ARB · page test
- **Done when:** a test per state · typed text survives offline → retry · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 10 — Terms + privacy links
- **Layer:** data + presentation
- **Goal:** `AppConfig.termsUrl`, `privacyUrl` (nullable, blank → `null` like `_phone`) ·
  `UrlLauncherService.openWebPage(String?)` (https only, else `LaunchFailure`) · terms line: link only
  when the URL exists, failure → snackbar · dev + prod `config/app` get both fields `null` (ops)
- **Touch:** `app_config/domain/entities/app_config.dart` · `core/launcher/url_launcher_service.dart` ·
  `signup_page.dart` · tests (entity, launcher, page)
- **Done when:** tests: null / blank / http / https · link shown only with a URL · tap opens it · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done
- **Note:** if > ~150 lines split 10a (data) / 10b (page)

## 11 — Wiring + device check
- **Layer:** wiring
- **Goal:** DI (`CreateAccount`, `SignInWithEmail` lazy, `SignupBloc` factory) · router `/register` →
  `BlocProvider(create: sl<SignupBloc>)` + `SignupPage` (placeholder gone; welcome button already pushes it)
- **Touch:** `injection.dart` · `app_router.dart` · `app_test.dart` / router test if they register mocks
- **Done when:** analyze clean · all tests pass · phone (dev): welcome → register → account made →
  home + snackbar · restart → still signed in · same email → exists · same phone → exists · airplane mode →
  offline alert, data kept (record the error code, R4) · delete the test users after
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

## Fix round (user phone test, 2026-12-08)

**Feedback:** F1 email + phone both taken → show both errors · F2 Google / Apple → no change (07) ·
F3 name → first + last side by side, stored as `firstName` + `lastName` · F4 remove the «تسجيل الدخول»
link under email exists · F5 (new) no example text inside fields: the label sits inside and floats onto
the border when the user types

**Decisions (user, 2026-12-08):**
1. `already-exists` → `details.fields: [..]` (list) in **every** callable (`createAccount`,
   `saveProfile`, `completeProfile`), same shape as `invalid-argument`. `profile` stays a key there.
   Replaces R5 «the server returns one»
2. `completeProfile` gets `firstName` + `lastName` now too: every `users/{uid}` has the same shape
3. Each name part: trimmed, 2-50, no hidden chars (same rule as today, per part). NFC on the server
4. Labels «الاسم الأول» · «الاسم الأخير»
5. F5 = **all app fields** (core change, not a signup flag). Every `placeholder` goes, phone and email
   too. Deviates from `M1-Inputs` (label above + example inside) on the user's request

**Order:** 12 (tiny, alone) → 13-14 (F1 server → client) → 15-16 (F3 server → client) → 17 (F5 core) →
18 (F3 page, on the new fields) → 19 (deploy + phone). Server tasks run on the emulator tests; dev
functions are deployed once in 19, so the phone build stays on the old contract until then

## 12 — Remove the login link under email exists (F4)
- **Layer:** presentation
- **Goal:** `_EmailSection` → plain `_ErrorSelector` like the other fields; ARB `signupEmailExistsLogin`
  removed. The «exists» message stays
- **Touch:** `signup_page.dart` · `app_ar.arb` · `signup_page_test.dart`
- **Done when:** email exists → message, no link (test) · analyze clean · all tests pass
- **Model:** Sonnet · **Owner:** Claude · **Status:** done (2026-12-09)

## 13 — Server: report every taken field (F1, decision 1)
- **Layer:** server (`functions/`)
- **Goal:** `handleCreateAccount` checks phone (`phone_index`) and email (`getAuth().getUserByEmail`,
  `auth/user-not-found` = free, any other error → rethrown → `internal`) **in parallel, before**
  `createUser` → any taken → `already-exists {fields: [...]}` in a fixed order (`email`, `phone`).
  Race paths keep working with the new shape: `createUser` email exists → `{fields: ['email']}` ·
  `saveProfile` → `{fields: ['phone']}` / `{fields: ['profile']}` (`completeProfile` gets it from there)
- **Touch:** `src/auth/create-account.ts` · `src/auth/save-profile.ts` · `test/functions/create-account.test.ts` ·
  `save-profile.test.ts` · `complete-profile.test.ts`
- **Do NOT touch:** validators (15), the Flutter app
- **Done when:** emulator tests: both taken → `['email', 'phone']`, no Auth user created · email only ·
  phone only · `getUserByEmail` failure → `internal` · race paths use `fields` · no test still expects
  `field` · `npm test` + lint clean
- **Model:** Opus (auth) · **Owner:** Claude · **Status:** done (2026-12-09)

## 14 — Client: map `already-exists {fields}` (F1)
- **Layer:** data
- **Goal:** `_mapCreateAccountError`: `already-exists` + non-empty `fields` of known keys →
  `ValidationFailure({each: 'exists'})`. Old `{field}` shape, empty list, unknown key (incl. `profile`)
  → `ServerFailure`. Bloc + page already handle many field errors
- **Touch:** `auth_repository_impl.dart` · its test · `signup_page_test.dart` (one test: both messages show)
- **Done when:** one test per mapping above · analyze clean · all tests pass
- **Model:** Opus (auth) · **Owner:** Claude · **Status:** done

## 15 — Server: `firstName` + `lastName` (F3, decisions 2-3)
- **Layer:** server (`functions/`)
- **Goal:** `FieldKey` = `firstName | lastName | email | phone | password` (`name` gone) ·
  `parseSignup` / `parseProfile` read both (same `parseName` rule each) · `ProfileData` + stored doc
  = `firstName`, `lastName` · Auth `displayName` = `` `${firstName} ${lastName}` `` · `completeProfile` passes both
- **Touch:** `validators.ts` · `create-account.ts` · `save-profile.ts` · `complete-profile.ts` · their tests ·
  `test/rules/firestore.rules.test.ts` only if its seed docs use `name`
- **Done when:** validator tests per part (short / long / hidden char / NFC / wrong type / missing) · stored
  doc has both and no `name` · displayName joined · `npm test` + lint clean
- **Model:** Opus (auth) · **Owner:** Claude · **Status:** done (2026-12-09)
- **Note:** if > ~150 lines split 15a (validators) / 15b (handlers + profile)

## 16 — Client: `firstName` + `lastName` (domain + data, F3)
- **Layer:** domain + data
- **Goal:** `SignupField {firstName, lastName, email, phone, password}` · `validateSignup` + `SignupInput`
  take both · `CreateAccount` trims both · data source payload keys `firstName`, `lastName` (server
  `FieldKey` names, so the repository key set follows the enum)
- **Touch:** `signup_rules.dart` · `auth_repository.dart` · `create_account.dart` ·
  `auth_remote_data_source.dart` · `auth_repository_impl.dart` · their tests · `signup_page.dart` /
  bloc test only as far as needed to compile (the UI comes in 18)
- **Done when:** rule tests per part · use case sends trimmed parts · payload keys exact · analyze clean ·
  all tests pass
- **Model:** Sonnet · **Owner:** Claude · **Status:** done (2026-12-09)
- **Note:** if > ~150 lines split 16a (domain) / 16b (data)

## 17 — Floating label in all fields (F5, decision 5)
- **Layer:** presentation (core)
- **Goal:** `HikaFieldFrame` no longer draws the label above; `hikaFieldDecoration` gets `labelText` with
  `FloatingLabelBehavior.auto` (inside when empty, on the border when focused or filled). Label colors
  from tokens: idle `textSecondary`, focused `primary`, error `errorFg`, disabled as today. `placeholder`
  parameter removed from text / password / multiline / dropdown (search field untouched: no label) and
  from every caller (gallery, signup) + their ARB keys. Screen reader still reads the label once
- **Touch:** `core/widgets/hika_field_parts.dart` · `hika_text_field.dart` · `hika_password_field.dart` ·
  `hika_multiline_field.dart` · `hika_dropdown_field.dart` · design gallery · `signup_page.dart` · ARB ·
  core widget tests
- **Done when:** tests: label inside when empty, floats on focus / text, error color, no placeholder
  param left · signup page still has no overflow at 360 px / 130 % · gallery shows all states · analyze
  clean · all tests pass
- **Model:** Opus (design-system change) · **Owner:** Claude · **Status:** done
- **Note:** if > ~150 lines split 17a (frame + text / password) / 17b (multiline / dropdown + gallery)

## 18 — Signup page: first + last name side by side (F3, decision 4)
- **Layer:** presentation
- **Goal:** one `Row` of 2 `Expanded` fields (first on the start side = right in RTL), gap from tokens,
  each with its own error line · 2 controllers + autofill (`givenName`, `familyName`) · ARB:
  `signupFirstNameLabel` «الاسم الأول», `signupLastNameLabel` «الاسم الأخير», tooShort / invalid per part
  (4 keys replace `signupName*`). Button enabled when all 5 fields are filled
- **Touch:** `signup_page.dart` · `app_ar.arb` · `signup_page_test.dart`
- **Done when:** tests: each part's errors · editing one clears only its error · submit sends both ·
  button rule with 5 fields · no overflow at 360 px / 130 % with both errors showing · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done (2026-12-09)

## 19 — Deploy dev functions + phone check
- **Layer:** ops
- **Goal:** deploy `createAccount` + `completeProfile` to dev (user runs the command) · phone (dev):
  F1 same email + same phone → both messages · F3 two fields, Firestore `users/{uid}` has `firstName` +
  `lastName`, Auth displayName joined · F4 no link · F5 labels float in signup and gallery · delete the test
  users after. Prod deploy waits for the PR
- **Done when:** all checks pass · analyze clean · all tests pass
- **Model:** Sonnet · **Owner:** user + Claude · **Status:** dropped (pivot, 2026-12-09) → replaced by 25
- **Note:** the deploy can run any time (20-21 are client only); the phone check runs after 21 so it
  covers 20-21 too

## Fix round 2 (user request, 2026-12-09)

**Decisions (user, 2026-12-09):** order of sub-features stays (Google / Apple in 07) · confirm password
mismatch shows on submit, like every other field · terms line stays a line under the button (sign-in
wrap, same as Uber / Airbnb / talabat), new wording, both links underlined + more visible color

## 20 — Confirm password + remove the password hint
- **Layer:** domain + presentation
- **Goal:** new field «تأكيد كلمة المرور» under the strength meter (`HikaPasswordField`, autofill
  `newPassword`, `TextInputAction.done`; password field → `next`) · rule: not equal to the password →
  `mismatch` error «كلمتا المرور غير متطابقتين», checked on submit in `validateSignup`, cleared when the
  field is edited (same as the others) · client only: not sent to the server · button enabled when all 6
  fields are filled · `signupPasswordHint` text + ARB key removed (strength meter stays)
- **Touch:** `signup_rules.dart` (`SignupField.confirmPassword`, `SignupFieldError.mismatch`) ·
  `auth_repository.dart` (`SignupInput.confirmPassword`) · `create_account.dart` · `signup_page.dart` ·
  `app_ar.arb` · their tests
- **Open point for the task:** `SignupField` names = server `FieldKey`, and the repository key set
  follows the enum → `confirmPassword` becomes a key the server never sends (harmless). Check
  `auth_repository_impl.dart` and keep the server key set exact if it is cheap
- **Done when:** rule tests (equal · different · empty confirm · not trimmed) · use case does not call the
  data source on mismatch · payload has no confirm key · page: error under the confirm field, edit
  clears it, button rule with 6 fields, no hint text · no overflow at 360 px / 130 % · analyze clean · all
  tests pass
- **Model:** Sonnet · **Owner:** Claude · **Status:** dropped (pivot, 2026-12-09; half 1 was coded, never committed)
- **Note:** if > ~150 lines split 20a (domain) / 20b (page + ARB)

## 21 — Terms line: new wording + clearer links
- **Layer:** presentation
- **Goal:** `signupTerms` → «بالمتابعة أنت توافق على {terms} و{privacy}» · `signupTermsLink` → «الشروط
  والأحكام» · `signupPrivacyLink` stays «سياسة الخصوصية» · link words: `TextDecoration.underline` +
  color `primary` (was `primaryDeep`), still semibold · plain text when the URL is missing (no underline,
  so it does not look tappable) · place stays under the button, centered, caption, `textSecondary`
- **Touch:** `signup_page.dart` (`_TermsLine._word`) · `app_ar.arb` · `signup_page_test.dart`
- **Done when:** tests: link word underlined + `primary` when its URL exists · plain when missing ·
  taps still open the right URL · no overflow at 360 px / 130 % · analyze clean · all tests pass
- **Model:** Sonnet · **Owner:** Claude · **Status:** dropped (pivot, 2026-12-09) → the terms line moves to
  the Auth page (06, breakdown A7)

---

## Pivot cleanup (new auth flow, 2026-12-09)

_Status: **approved** by the user (2026-12-09)_

- **Goal:** the branch holds no email / password sign-up anymore, only what the Google / Apple flow
  reuses. Server: `createAccount` gone, `completeProfile` = phone from the payload + name from the ID token.
  Dev Firebase: Email/Password OFF, Google ON
- **Branch:** `feat/auth-register` (D1 a) → PR to `develop` after 25
- **API:** callable `completeProfile` (`europe-west1`) `{phone}` → `{uid}`. Errors: `unauthenticated` ·
  `invalid-argument {fields: ['phone']}` · `already-exists {fields: ['phone' | 'profile']}` ·
  `failed-precondition` (provider not `google.com` / `apple.com`, or no email) · `internal`.
  Not called by the app until 07
- **Out of scope:** `AuthBloc` profile state + splash (05) · Google sign-in + Auth page (06) · phone page
  (07) · welcome redesign (04) · Apple (09)
- **Decisions (user, 2026-12-09, all = recommended):**
  1. Branch: keep `feat/auth-register` and clean it (D1 a)
  2. One optional `name` from the ID token `name` claim, no name on the Phone screen (D2 a)
  3. Token name rule: NFC + trimmed, 2-**100** chars, no hidden chars. Anything else → the profile is saved
     **without** `name` (no error: the name is optional)
  4. Welcome «إنشاء حساب» + «تسجيل الدخول» buttons removed here, guest button stays until 04
  5. Handoff `## Diff`: a deleted file = one line `deleted: path (N lines)`; edits in kept files in full

### What stays / goes (net vs `develop` after 25)

| Stays (used later) | Goes |
|---|---|
| `cloud_functions` + `FunctionsProvider` + test (07) | `signup_page`, `SignupBloc` + event + state, `PasswordStrengthMeter` + their tests |
| `UrlLauncherService.openWebPage` + `AppConfig.termsUrl` / `privacyUrl` (06) | `CreateAccount`, `SignInWithEmail`, `SignupInput`, `signup_rules.dart` + tests |
| floating labels in all fields (17) · `HikaAppBar` optional title | repo `createAccount` / `signIn` + `_mapCreateAccountError` / `_fieldsFailure` |
| `normalizePhone` + phone check → `domain/profile/phone_rules.dart` (07) | data source `createAccount` / `signIn` |
| server `{fields}` error shape, `saveProfile`, `phone_index`, `errors.ts` | routes `/register` + `/login`, welcome 2 buttons, ARB `signup*` + `welcomeCreateAccount` / `welcomeLogin` |
| | server `createAccount`, `parseSignup`, email / password validators, provider `password` |

### Assumptions (say if any is wrong)

- P1 Kept code with no caller until 06 / 07 (`FunctionsProvider` in DI, `openWebPage`, `termsUrl`,
  `phone_rules.dart`) is not dead code: it is tested and the breakdown names its user. Re-adding it later
  from git history would cost more than keeping it
- P2 The client `{fields}` mapper goes with `createAccount` (private, analyzer flags it unused). 07 writes the
  `completeProfile` mapping (`phone` / `profile` only), using git history as the reference
- P3 `name` missing → the `users/{uid}` doc has no `name` key (not `null`). A Dart reader uses `as String?`
- P4 The `name` claim exists when the Firebase user has a `displayName` (Google always sets it). Apple: 09
  sets `displayName` and refreshes the ID token before `completeProfile`
- P5 Order is top-down (presentation → domain / data → server), the reverse of a build: each task removes
  the callers first, so every commit compiles and all tests pass
- P6 Dev test users from the email sign-up (provider `password`) are deleted in 25: they could never use
  the app again (Email/Password OFF) and would block their phones in `phone_index`

---

## 22 — Drop 03-20 + remove the signup page and its routes
- **Layer:** presentation + wiring
- **Goal:** start from the last commit (03-20 code thrown away), then nothing in the app opens or builds the
  signup page
- **Steps:** (1) user runs `git restore` on the 03-20 code files only (`lib/`, `test/`, ARB + generated
  l10n; not `docs/`, not `linux/` `macos/` `windows/`) · (2) delete `signup_page.dart`, `signup_bloc.dart`,
  `signup_event.dart`, `signup_state.dart`, `password_strength_meter.dart` + their 3 tests · (3) `app_router.dart`:
  `/register` + `/login` routes gone · `app_routes.dart`: `register*` + `login*` gone · `injection.dart`:
  `SignupBloc` factory gone · (4) `welcome_page.dart` `_Actions`: only the guest button (same spacing
  tokens) · (5) ARB: every `signup*` key + `welcomeCreateAccount` + `welcomeLogin` gone, `flutter gen-l10n`
- **Touch:** the files above · `app_ar.arb` + generated l10n · `app_router_test.dart` (register + login tests
  and `SignupBloc` mock gone) · `welcome_page_test.dart` (2 push tests + register / login stub routes gone,
  «3 buttons» test → guest only)
- **Do NOT touch:** domain / data of auth (23) · `CreateAccount` / `SignInWithEmail` DI lines (23) ·
  `functions/` · welcome design (04)
- **Done when:** `grep` finds no `Signup`, `PasswordStrength`, `AppRoutes.register`, `AppRoutes.login`,
  `welcomeCreateAccount`, `welcomeLogin` under `lib/` + `test/` · welcome test: guest button shown, the 2
  texts absent, guest tap still adds `StartApp` · no overflow at 360 px / 130 % (existing welcome test) ·
  analyze clean · all tests pass
- **Model:** Sonnet · **Owner:** Claude · **Status:** done (2026-12-09)

## 23 — Remove email / password from auth domain + data, move the phone rules
- **Layer:** domain + data + wiring
- **Goal:** `AuthRepository` = `watchSession` only; phone rules live on for 07
- **Steps:** new `lib/features/auth/domain/profile/phone_rules.dart` = `normalizePhone` (as today) +
  `isValidPhone(String raw)` (normalizes, then `^01[0-9]{9}$`) · delete `signup_rules.dart`,
  `create_account.dart`, `sign_in_with_email.dart` + tests · `auth_repository.dart`: `SignupInput`,
  `createAccount`, `signIn` gone · `auth_repository_impl.dart`: both methods + `_fieldKeys` /
  `_mapCreateAccountError` / `_fieldsFailure` gone · `auth_remote_data_source.dart`: both calls +
  `FunctionsProvider` param gone · `injection.dart`: `CreateAccount` + `SignInWithEmail` gone, data source
  gets one arg (`FunctionsProvider` stays registered, P1)
- **Touch:** the files above · `phone_rules_test.dart` (new, phone cases moved from `signup_rules_test`:
  valid · Arabic-Indic + Persian digits · spaces · wrong start · 10 / 12 digits · letters · empty) ·
  `auth_repository_impl_test.dart` + `auth_remote_data_source_test.dart` (only `watchSession` /
  `authStateChanges` tests left)
- **Do NOT touch:** `AuthBloc`, `WatchSession`, `AppUser` (05) · `functions/`
- **Done when:** `grep` finds no `createAccount`, `SignInWithEmail`, `signInWithEmailAndPassword`,
  `SignupInput`, `signup_rules` under `lib/` + `test/` · phone rules tests pass with a mutation check
  (pattern `01` → `0`, no digit mapping) · analyze clean · all tests pass
- **Model:** Sonnet · **Owner:** Claude · **Status:** done (2026-12-09)

## 24 — Server: delete `createAccount`, `completeProfile` = phone + token name
- **Layer:** functions (data boundary)
- **Goal:** the only auth callable takes `{phone}`; name + email + provider come from the ID token
- **Steps:**
  - delete `create-account.ts` + `create-account.test.ts` · `index.ts`: export + import gone
  - `validators.ts`: `FieldKey` = `'phone'` · `ProfileInput` = `{phone}` · `parseProfile` reads `phone`
    only (other keys ignored) · `parseSignup`, `SignupInput`, email / password parts gone · `parseName` →
    exported `parseTokenName(value: unknown): string | null` (NFC, trim, 2-100, no `[\p{Cc}\p{Cf}]`)
  - `save-profile.ts`: `Provider` = `'google' | 'apple'` · `ProfileData` = `{name?, email, phone,
    provider}` · `name` key written only when defined (P3)
  - `complete-profile.ts`: `CallerAuth.token.name?: unknown` · `PROVIDERS` without `password` ·
    `name = parseTokenName(auth.token.name)` · `saveProfile(uid, {email, phone, provider, ...name})`
- **Touch:** the files above · tests: `validators.test.ts` (`parseProfile`: valid · missing · wrong type ·
  bad pattern · old `firstName` ignored · `parseTokenName`: trim · NFC · 2 + 100 ok · 1 + 101 → null · hidden
  char → null · not a string → null) · `complete-profile.test.ts` (stores the token name · no claim → no
  `name` key · bad claim → saved, no `name` key · payload `name` ignored · provider `password` →
  `failed-precondition` · bad phone → `{fields: ['phone']}`) · `save-profile.test.ts` + rules test seed →
  `name`, provider `google` · `index.test.ts` → `completeProfile` only
- **Do NOT touch:** `firestore.rules` (never reads profile fields) · `errors.ts` · `seed/`
- **Done when:** lint + build clean · unit + functions + rules tests pass · `lib/` (built JS) has no
  `create-account` · mutations killed: name max 100 → 50 · `name` written as `null` when missing · `password`
  provider allowed again
- **Model:** Opus (auth = security) · **Owner:** Claude · **Status:** done (2026-12-09)
- **Note:** if > ~150 lines (not counting deleted files), split 24a (validators + save) / 24b (complete
  profile + index)

## 25 — Ops: dev deploy + Auth providers + device check
- **Layer:** ops
- **Goal:** dev Firebase matches the code
- **Steps:** (1) list dev test users first (Auth + `users` + `phone_index`), user confirms, delete them
  (P6) · (2) user deploys `--only functions` to dev; the CLI asks to delete `createAccount` → yes · (3) dev
  Auth: Email/Password OFF, Google ON (support email = the project owner's choice) · (4) phone (dev):
  fresh install → splash → welcome (guest button only) → home · restart → home · no crash in the log
- **Done when:** dev functions list = `completeProfile` only · Email/Password OFF, Google ON (read back) ·
  phone check passed · analyze clean · all tests pass
- **Model:** Sonnet · **Owner:** user + Claude · **Status:** done (2026-12-09)
- **Note:** prod (`hika-279b8`) gets the same 3 steps after the PR is merged (prod has `createAccount`
  from 02)

## Review fix round (`@code-reviewer` opus, 2026-12-09)

_Status: **approved** by the user (2026-12-09)_

Review verdict: **PASS WITH NITS** (no blocker). User decision: fix R1 R2 N3 N4 N5 N6 in one task (26);
I7 (no `email_verified` check · phone enumeration via `already-exists` + no App Check) → Known issues,
revisit in 07.

## 26 — Review fixes (test leftovers, hidden line breaks in the token name, `CLAUDE.md`)
- **Layer:** functions (data boundary) + test + core widget + docs
- **Goal:** no signup leftovers in tests, the token name rejects line / paragraph separators, project rules
  say Google / Apple
- **Steps:**
  - R1 `test/core/router/app_router_test.dart`: back to the `develop` shape: one
    `BlocProvider<ConnectivityBloc>`, `_MockAppConfigBloc` + `bloc_test` + `app_config_bloc` imports gone
    (check the `develop` file with `git show origin/develop:test/core/router/app_router_test.dart`)
  - R2 `CLAUDE.md` «Auth» line → `Google / Apple sign-in + phone (guest browsing allowed). Firebase Auth +
    callable completeProfile` (wording approved by the user)
  - N3 `functions/test/unit/errors.test.ts`: `fn: 'createAccount'` → `'completeProfile'` (2 places) ·
    `{ field: 'phone' }` → `{ fields: ['phone'] }`
  - N4 `functions/test/functions/complete-profile.test.ts`: the 2 `not.toHaveProperty('firstName' |
    'lastName')` lines gone (can never fail; `validators.test.ts` covers the old keys)
  - N5 `functions/src/auth/validators.ts`: `HIDDEN_CHAR_PATTERN` → `/[\p{Cc}\p{Cf}\p{Zl}\p{Zp}]/u` ·
    `validators.test.ts` `parseTokenName`: U+2028 + U+2029 inside the name → `null` (written as `\u`
    escapes, never literal chars)
  - N6 `lib/core/widgets/hika_field_parts.dart`: `floatingLabelBehavior: FloatingLabelBehavior.auto`
    gone (it is the default)
- **Touch:** only the 7 files above
- **Do NOT touch:** `complete-profile.ts`, `save-profile.ts`, `firestore.rules` · `email_verified` /
  App Check (I7, 07) · `docs/plan/00-project-overview.md` (after the PR, see below)
- **Done when:** `grep` finds no `createAccount` under `functions/src` + `functions/test` and no
  `AppConfigBloc` in `app_router_test.dart` · Flutter analyze clean, all tests pass · functions lint +
  build clean · unit + functions + rules tests pass · mutation killed: pattern back to `[\p{Cc}\p{Cf}]` →
  the new test fails · router + field widget tests unchanged in count except removed scaffolding
- **Model:** Opus (auth validator) · **Owner:** Claude · **Status:** todo
- **Note:** no deploy in 26: the dev functions get the new validator with the prod ops after the merge
  (25 note), or earlier if the user asks

## After all tasks
`@code-reviewer` **opus** on `git diff develop...HEAD` ✓ (PASS WITH NITS, 2026-12-09) → fix round 26 →
manual flow (task 25) → PR to `develop` → prod ops (25 note) + dev functions redeploy (26 validator) · docs:
`docs/plan/00-project-overview.md` → Google / Apple (user approves the wording; `CLAUDE.md` moved to 26)
