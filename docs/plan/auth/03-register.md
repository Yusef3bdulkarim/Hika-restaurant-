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

## After all tasks
`@code-reviewer` **opus** on `git diff develop...HEAD` → fix round if needed → manual flow → PR to `develop`.
