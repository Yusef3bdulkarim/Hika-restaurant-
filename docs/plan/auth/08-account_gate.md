# E3 Auth / 08 — Account gate

_Status: **approved** · 2026-12-10 (D1-D4 = (a)) · breakdown row 08 updated_

- **Goal:** one call, `requireAccount(context, reason)`, lets any account action ask for an account and continue
  when it gets one. Guest taps on account tabs open Auth. A session Firebase drops on its own (disabled, deleted,
  revoked) is shown once (`M2-01-Splash-Session` / `M8-33-Session`)
- **Branch:** `feat/auth-gate` (from `develop` at `8e2f0b6`, PR #25 merged)
- **API:** none new. Firebase Auth `authStateChanges` only. **No server change**
- **Out of scope:** real account actions (add to cart, favorite, checkout, loyalty: they call `requireAccount` in
  their own epics) · logout button, delete account (E10) · Apple (09) · App Check (E11) · page transitions
  (own sub-feature, decided 2026-12-10)
- **Decision points for the user:** D1-D4 below

## How it works

```
requireAccount(context, reason) ──► reads AuthBloc state
   AuthSignedIn    → true                              (no navigation)
   AuthGuest       → push /auth?reason= → true / false (07 already handles Auth → Phone → back)
   AuthNeedsPhone  → push /phone        → true / false
   AuthUnknown     → false                             (not reachable after the splash)
   a 2nd call while one is open → the same Future     (double tap opens one Auth)

ShellPage tab tap (guest, gated tab) ──► requireAccount(reason) ── true → goBranch(tab) · false → stay

Session lost:
   AuthRepositoryImpl knows its own signOut()  ──► uid → null it did NOT ask for = lost
   WatchSession → SessionGuest(lost: true) ──► AuthBloc → AuthGuest(sessionLost: true)
   ShellPage:  lost already when the shell first builds (found during the splash) → snackbar + «تسجيل الدخول»
               becomes lost while the shell is open                              → sheet (M8-33-Session)
   shown → AuthSessionLostSeen → AuthGuest()   (once)
   «تسجيل الدخول» → requireAccount(general)
```

## Decisions (user)

- **D1 Session lost UI.** (a) Both designs: lost at startup → Home + snackbar with a «تسجيل الدخول» action
  (`M2-01-Splash-Session`) · lost while using the app → sheet once (`M8-33-Session`, lock icon, «تسجيل الدخول»,
  «لاحقا») · (b) the sheet in both cases — one UI, `M2-01-Splash-Session` not built
- **D2 Review 05 R1 (profile read failed → treated as signed in).** (a) No client re-read in 08: the client
  `hasProfile` stays a UX gate, the server checks `users/{uid}` on every profile call; E7 maps the order call's
  «no profile» refusal → `/phone`. Known issue updated · (b) `requireAccount` re-reads the profile when the last
  read failed: `AppUser.profile` saved / missing / unknown, new `AuthBloc` event, the gate waits for the read
  (offline that is up to ~10 s with no feedback before `unavailable`) · +1 task. The case is rare (a new user who
  left the Phone screen by killing the app, then opened it offline)
- **D3 Gated tabs.** (a) cart + orders + account (breakdown A1) · (b) orders + account only (the `M2-00-Flow`
  list; a guest cart is always empty because adding to cart asks for an account)
- **D4 Task count.** Breakdown said 3; this plan has **6** (gate, tabs, lost signal, lost state, lost UI, device
  check) so each stays under ~150 diff lines. (a) 6 tasks as below · (b) merge 03 + 04 → 5 tasks, ~200 lines

## Assumptions (say if any is wrong)

- A1 `requireAccount` lives in `features/auth/presentation/account_gate.dart`, not `core/`: it needs `AuthBloc`
  and the auth routes. `core/router/shell_page.dart` already imports a feature bloc (connectivity), so it calls it
- A2 Result `null` from a route → `false`. The gate never shows a message itself
- A3 After `true` the caller does the action (tab: switches to it). After `false` nothing happens, the user stays
  where they were (still guest)
- A4 Tab reasons: cart → `general` · orders → `orders` · account → `general` (`AuthReason` doc). Signed-in users and
  the open tabs (home, menu) work as today, active-tab reset unchanged
- A5 Session lost = signed in (or needs phone) → guest **without** the app asking for a sign-out. Firebase gives no
  reason (it signs out by itself when a token refresh fails: disabled, deleted, revoked), so every drop the app did
  not ask for counts
- A6 The repository marks its own sign-out: flag set before `signOut`, cleared by the next guest value, cleared on a
  sign-out failure. `AuthRepositoryImpl` is a lazy singleton (checked in task 03). E10 logout / delete must go
  through the same `signOut`
- A7 `AuthGuest(sessionLost: true)`; the splash routes it like any guest (→ Home). `AuthSessionLostSeen` turns it
  into `AuthGuest()` — any other state ignores the event. Shown once per loss
- A8 Sheet: `showHikaBottomSheet`, lock icon 72 circle (`ic_lock`, `primarySoft` / `primary`), title, body,
  `HikaButton` primary «تسجيل الدخول» (closes, then `requireAccount(general)`), link button «لاحقا». Swipe / back /
  «لاحقا» = close. Snackbar: `showHikaSnackbar` with the title and a «تسجيل الدخول» action (same gate)
- A9 Lost while on the Auth or Phone page: no special handling (the page under it is the shell, which shows the
  sheet when the user returns — the listener only fires on changes, so it shows at once, above the page)
- A10 ARB (new, `app_ar.arb`): `sessionLostTitle` يلزم تسجيل الدخول مرة أخرى · `sessionLostBody` السلة كما هي
  وبعد الدخول تكمل من نفس المكان · `sessionLostSignIn` تسجيل الدخول · `sessionLostLater` لاحقا (design text
  without punctuation)
- A11 Device check of session lost: Firebase refreshes the ID token about every hour, so after disabling the test
  user (console or `auth_update_user`) the drop shows up to ~1 h later (or at once on a cold start after the token
  expired)
- A12 No gallery change: the gallery «Auth» row stays a direct `push` (dev only)

---

## 01 — Account gate
- **Layer:** presentation
- **Goal:** `Future<bool> requireAccount(BuildContext context, AuthReason reason)` per the diagram
- **Touch:** new `features/auth/presentation/account_gate.dart` · new
  `test/features/auth/presentation/account_gate_test.dart`
- **Do NOT touch:** `AuthBloc`, routes, Auth / Phone pages
- **Done when:** tests (mock `AuthBloc`, `GoRouter` with stub `/auth` + `/phone` pages that pop `true` / `false` /
  `null`): signed in → `true`, nothing pushed · guest → `/auth` pushed with `reason` (`general` → no query) →
  `true` / `false` / `null` → `false` · needs phone → `/phone` → result · unknown → `false`, nothing pushed · 2nd call
  while open → one route, both get the same result · after the route closes a new call pushes again · mutations
  (no `null` → `false`, no in-flight guard, wrong route for needs phone) each fail a test · analyze clean
- **Model:** Opus (auth)
- **Owner:** Claude
- **Status:** done (2026-12-10)

## 02 — Gated tabs
- **Layer:** presentation (shell)
- **Goal:** a guest tapping a gated tab (D3) opens Auth; the tab switches only after `true`
- **Touch:** `core/router/shell_page.dart` (tab → reason map, `onTap` async through `requireAccount`) ·
  `test/core/router/shell_page_test.dart`
- **Do NOT touch:** `HikaBottomNav`, router, auth files
- **Done when:** tests: guest taps each gated tab → Auth opens with the right reason, tab stays · Auth `true` → tab
  switches · `false` → stays · signed in → switches at once, no Auth · open tabs never gated · active tab reset still
  works · mutations (gate skipped, switch on `false`) fail a test · analyze clean
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done (2026-12-10)

## 03 — Session lost signal (data + domain)
- **Layer:** data → domain
- **Goal:** the session stream says when a guest value was not asked for
- **Touch:** `features/auth/domain/repositories/auth_repository.dart` (`watchUid()` → `Stream<({String? uid,
  bool lost})>`) · `features/auth/data/repositories/auth_repository_impl.dart` (flag per A6, last uid) · new
  `features/auth/domain/entities/session.dart` (`sealed Session`: `SessionGuest(lost)` · `SessionUser(AppUser)`) ·
  `features/auth/domain/usecases/watch_session.dart` (`Stream<Session>`, `switchMap` kept) · tests: repository
  (user → null unasked → lost · after `signOut` → not lost · `signOut` fails → next drop lost · first value null →
  not lost · needs-phone uid → null → lost), `watch_session_test.dart` (lost passed through, existing cases retyped)
- **Do NOT touch:** `AuthBloc` beyond retyping its `emit.forEach` to compile (task 04 adds the state), presentation
- **Done when:** tests above pass · mutations (flag never set, flag not cleared, lost on first null) each fail a test
  · analyze clean
- **Model:** Opus (auth)
- **Owner:** Claude
- **Status:** done (2026-12-10) · flag cleared by any next value (not only a guest one, see progress)

## 04 — Session lost state (AuthBloc)
- **Layer:** presentation (global bloc)
- **Goal:** `AuthGuest(sessionLost: true)` + `AuthSessionLostSeen`
- **Touch:** `features/auth/presentation/bloc/auth_state.dart` (`sessionLost` in props) · `auth_event.dart` ·
  `auth_bloc.dart` · `test/.../bloc/auth_bloc_test.dart` · splash bloc test only if a guest pattern breaks
- **Do NOT touch:** pages, shell
- **Done when:** tests: lost session → `AuthGuest(sessionLost: true)` · normal guest → `AuthGuest()` · seen while lost
  → `AuthGuest()` · seen in any other state → nothing · splash still routes a lost guest home · mutation (seen
  ignored) fails a test · analyze clean
- **Model:** Opus (auth)
- **Owner:** Claude
- **Status:** done (2026-12-10)

## 05 — Session lost UI
- **Layer:** presentation
- **Goal:** snackbar at startup, sheet later (D1), each once, «تسجيل الدخول» opens the gate
- **Touch:** new `features/auth/presentation/widgets/session_lost_sheet.dart` · `core/router/shell_page.dart`
  (first build check + `BlocListener` `listenWhen` → lost) · `app_ar.arb` (A10) + gen-l10n ·
  `test/core/router/shell_page_test.dart` · new `test/.../widgets/session_lost_sheet_test.dart`
- **Do NOT touch:** `HikaBottomSheet`, `HikaSnackbar`, Auth / Phone pages
- **Done when:** tests: lost at first build → snackbar, no sheet, seen sent · lost later → sheet once, seen sent ·
  sheet «تسجيل الدخول» → closes + Auth opens (`general`) · «لاحقا» / back → closes, nothing pushed · snackbar action
  → Auth opens · sheet at 360 wide 130 % font no overflow · mutations (no seen, sheet at startup) fail a test ·
  analyze clean · ARB rule (no tashkeel / punctuation) checked
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done 2026-12-10 (05a sheet + ARB · 05b shell wiring)

## 06 — Device check
- **Layer:** wiring (manual)
- **Goal:** the whole E3 main line runs on the phone
- **Steps:** (1) guest taps account tab → Auth → close → still guest, tab unchanged · (2) account tab → Google new
  account → Phone → save → account tab open + snackbar · (3) kill + open → Home signed in, tabs open at once · (4)
  disable the user (A11) → snackbar or sheet once → «تسجيل الدخول» → Auth · (5) orders tab as guest → Auth subtitle
  for orders · (6) double tap a gated tab → one Auth screen · cleanup: test users + `users/{uid}` + `phone_index`
- **Model:** Sonnet
- **Owner:** Shared (user runs, Claude checks data + cleans up)
- **Status:** done 2026-12-10 · steps 1-3, 5, 6 pass · step 4 not seen on device (session dropped while nobody watched, closed by user decision, covered by tests) · cleanup done

## 07 — Review fixes (`@code-reviewer` PASS WITH NITS, 2026-12-10)
- **Layer:** data (test + doc) · presentation (doc) · shell (test)
- **Goal:** cover the riskiest lines in CI and write down the hidden contracts
- **Files:** `test/features/auth/data/repositories/auth_repository_impl_test.dart` (null sent while `signOut`
  runs → not lost) · `test/core/router/shell_page_test.dart` (two taps on a gated tab in one frame → one Auth) · `lib/features/auth/data/repositories/auth_repository_impl.dart` (doc: one subscriber,
  `_signOutAsked` is shared) · `lib/features/auth/presentation/account_gate.dart` (doc: nothing may `go()` over
  Auth / Phone, the guard clears only on pop)
- **Known issues (progress, no code):** gate guard stuck after a `go()` over Auth / Phone · sheet «تسجيل الدخول»
  does nothing while the gate's Phone is open · lost guest stays on a gated tab (E7 / E10 build a guest state)
- **Done when:** both tests pass, and fail with the mutation (flag set after the await · no guard) · analyze clean
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done 2026-12-10
