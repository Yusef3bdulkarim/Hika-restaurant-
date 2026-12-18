# Known issues (open)

_Owner: Build. One entry per issue; delete it when fixed. Moved from the old progress file on 2026-12-18._

- menu 04 review F5: favorites rules do not bound `itemId` nor cap the doc count (owner-only, tiny docs, low impact) · the phone step is checked client side only, same as `users/{uid}`
- go_router 18 detects the app type with `material_ui`'s `MaterialApp`, not `flutter/material`'s → every `builder:` route is a `NoTransitionPage` (no motion, theme builder unused). Today: shell tabs, `NotFoundPage`, dev gallery. **E4+: every pushed detail route must use `pageBuilder: MaterialPage(key: state.pageKey, …)`** (like `/home/detail`, 08-05) or it opens with no motion
- auth 03 review I7 (revisit in 07): `completeProfile` has no `token.email_verified` check (always true for Google / Apple today; check Apple private relay first) · a signed-in caller can probe registered phones via `already-exists {fields: ['phone']}` (stops at the first free phone) + no App Check → consider `enforceAppCheck` when the app calls it
- auth 02 re-review R2: `firebase.json` functions `ignore` misses `seed` (harmless upload) · `functions/lib/` not cleaned before `tsc` (stale files would deploy)
- auth 02 re-review R3: `PROVIDERS[...]` / `AUTH_FIELD_ERRORS[...]` lookups see prototype keys (not exploitable today) → `Object.hasOwn` or `Map` when touched
- `npm run test:rules` fails with "port 8080 taken" while a dev emulator (`emulators:start`) is running — stop it first (02-02)
- Commits 04-04 … 04-07 do not compile alone (splash state + welcome files landed in the 04-08 commit) — fine after merge, but `git bisect` skips them
- Empty photo url (`''`) shows the failed tile with a useless retry — map `''` → `null` in the E3 menu DTO (review 07)
- No text scale clamp: `HikaBottomNav` overflows at ≥ 150 % font — decide a clamp in E2 (review 07)
- `go_router` pages opened with `context.go` have no route below → `HikaAppBar` shows no back; use `push` or a shell-aware back in E2 (review 07)
- iOS schemes / flavors need a Mac — `pbxproj` has `com.hika.app` for all build configs; the dev scheme (`com.hika.app.dev`, matches the dev Firebase iOS app) waits for Xcode. No `GoogleService-Info.plist` (options come from Dart)
- Emulators need Java 21+ — JDK 25 (Temurin) installed, first on PATH; Flutter still uses Android Studio JBR 21
- Lower-case drive path (`f:\`, how VS Code opens the folder) breaks tools: Vitest (fixed by `functions/scripts/vitest.mjs`) and `flutter pub get` sometimes deletes `lib/core/l10n/generated/*` → run `flutter gen-l10n`. Better: open the folder as `F:\work\hika\hika_app`
- `functions/package.json` `overrides` pins `@grpc/grpc-js ^1.14.7` under `@firebase/firestore` — remove when `firebase` ships a fixed version
- Kotlin incremental compile disabled (`android/gradle.properties`) — cross-drive cache bug (project F:, pub cache C:)
- Plain `flutter run` fails (no `lib/main.dart`) — always `--flavor dev -t lib/main_dev.dart`
- `NotFoundPage` has no way back home — add a "go home" action in E2 (splash/shell) or E11 (deep links)
- `showHikaBottomSheet` ignores keyboard insets — add `viewInsets` padding when the first sheet with a text field comes (06-07). Its 90 % cap is also read once at open (stale on rotation) — fix both together (review 06)
- Auth stream errors reach `AuthBloc` as raw `FirebaseAuthException` — map to `AuthFailure` in the repository in auth 04 (review F5)
- Splash waits for the session with no timeout — if `AuthBloc` stays `AuthUnknown`, the splash shows the slow hint forever (S1, low risk). Revisit if it shows up (review F6). Since 05 a signed-in user's splash also waits on the server profile read (up to ~10 s offline before `unavailable`), and a slow read delays later auth events (`asyncMap`, no cancel) → fix in 07 (review 05 R2)
- Profile read failure → «has profile» (D3, fail-open) with no re-read and no report — client `hasProfile` is a UX gate only; every profile-needing callable must check `users/{uid}` on the server · no client re-read (plan 08 D2) → E7 maps the order call's «no profile» refusal → `/phone` · report non-network failures once crash reporting exists (E11) (review 05 R1)
- iOS dev build runs as `com.hika.app` while the dev Firebase iOS app is `com.hika.app.dev` → Firebase warnings, auth rejected if the key is bundle-restricted. Needs the Mac scheme; also restrict both iOS API keys to their bundle IDs in GCP (review F7)
- `docs/brief/*.md.crdownload` — files have the Chrome partial-download extension
- `GoogleSignInProvider.ensureInitialized` clears the cache inside `_initialize` — if `initialize` ever throws synchronously, the failed Future stays cached (no retry until restart). Not reachable in `google_sign_in` 7.2.0 (`async`); recheck on a package bump (review 06 F2)
- Account gate guard (`_open` in `account_gate.dart`) clears only when Auth / Phone pops — a `go()` over them (deep link, redirect) leaves it set and every later `requireAccount` hangs until restart; since menu 09 the `_adding` guard in `add_to_cart.dart` also stays set, so every later `addToCart` returns `false` at once (signed in too). Not reachable today; nothing may `go()` over Auth / Phone. Fix: clear on route removal (review 08 #2)
- Session lost while the gate's Phone page is open → the sheet shows above Phone and «تسجيل الدخول» returns the open gate Future (nothing happens), Save then fails. Rare (accepted by A9) (review 08 #4)
- Session lost UI (snackbar at startup / sheet later) never seen on a real device — 08-06 step 4 closed without it (see 08-06 note). Recheck when a test account gets disabled in a later device check
- Android predictive back: `HikaPageTransitionsBuilder` replaces Flutter's default Android builder, so the system back gesture pops without the live predictive animation (back still works). Recheck on Android 14+ in E4 with the push slide (page transitions review #1). Still open after the 04-16 and 06-11 device runs (Android 11 phone)
- A lost guest stays on the cart / orders / account tab (placeholders today) — E7 / E10 build a guest state for these tabs or switch to home on loss (review 08 #5)
- Google sign-in on Android knows only the debug keystore SHA — add the release keystore and Play App Signing SHA-1 / SHA-256 to both Firebase Android apps and re-download `google-services.json` before store release (06-01)
- menu 09 review nit: no test for the item / meal removed (`ViewStatus.empty`) while the gate is open — today safe because the content unmounts (`context.mounted` false); add one test per page if the removed view ever keeps the content mounted
- cart 01 review nit 1: doc-field helpers are copied (`toDate`, `hasToDate`, `BadDoc`, `readInt`, `readBool`, `asDocMap`, `isPresent` in `functions/src/cart/promo.ts`, `menu-docs.ts`, `config-docs.ts`) → one shared `functions/src/cart/doc-fields.ts` when one of them is next touched
- cart 01 review nit 2-3: `preview-cart.test.ts` spies only on `getAll` (nothing proves «no `menu_items` scan») and has no handler test for a missing `config/app` (`config-app` log branch) → spy on `Query.prototype.get` + add that test
- cart 01 review nit 4: `seed:config --dev` replaces `config/app` and `config/loyalty` on `hika-dev` (hand edits there are lost) → `{ merge: true }` or a warning line
- cart 01 review nit 5: private codes can be probed through `previewCart` (3-20 characters, no rate limit; `expired` returns `endsAt`) → App Check / rate limit on `previewCart` in E11 (with auth 03 I7)
- cart 01 review nit 6: `previewCart` reads the whole `menu_categories` collection on every call (user choice (a), 6 docs today) → revisit if the category count grows
