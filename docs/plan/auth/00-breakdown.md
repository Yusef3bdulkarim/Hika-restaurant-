# E3 — Auth · Breakdown

_Status: **approved** · 2026-12-03 (review round: decision 1 changed, Functions moved to 03, iOS in scope) · 2026-12-05 (01 planning): `AuthFailure` → 04, `signOut` → 06, iOS = Firebase only · 2026-12-05 (02 planning): 02 = 6 tasks (`saveProfile` + ops split out) · 2026-12-05 (03 planning): 03 = 11 tasks, A2 replaced, terms answered_
Based on `00-roadmap.md` (E3 row), `00-architecture.md` (Auth, Failure, global Blocs),
`00-project-overview.md` (Auth, global states), `HO-00-Decisions` (module 2 + security), `HO-00-States`,
`M2-00-Flow` (guest path).
Goal: guest browses freely; account actions open the guest sheet → register / login → back to where the
user was. Sessions survive restarts; splash routes by session.

## Design sources (pulled 2026-12-03 into `docs/brief/design/project/`)

| Area | Pages | Notes |
|---|---|---|
| Login | `M2-03-Login` + `-Filled` `-Loading` `-Wrong` `-Locked` `-Offline` `-Error` | Locked text «بعد 5 دقائق» becomes a generic «later» line (Firebase decides the lock time, decision 1) |
| Signup | `M2-04-Signup` + `-Filled` `-Errors` `-Exists` `-Loading` `-Offline` `-Error` `-Success` | Name, email, phone (11 digits, starts `01`), password + strength meter (3 segments), terms line. Exists = email **or** phone. Offline keeps typed data |
| Forgot | `M2-05-Forgot` + `-Invalid` `-Loading` `-Offline` | Email prefilled from login |
| Link sent | `M2-06-Sent` + `-Ready` `-Limit` | Never says if the email exists · open mail app · resend countdown 60 s · limit «بعد ساعة» · spam hint |
| Reset (web) | `M2-06W-Reset` + `-Short` `-Success` `-Expired` | Web page, not in the app |
| Guest sheet | `M2-C-GuestSheet` | 5 variants: `checkout` · `fav` · `loyalty` · `orders` · `other` → «إنشاء حساب» / «تسجيل الدخول» / «ليس الآن» |
| Session | `M2-01-Splash-Session`, `M8-33-Session` | Session never expires on its own; sheet «تسجيل الدخول» / «لاحقا», cart kept |
| Flow | `M2-00-Flow` | Signup success → back to the screen that opened the sheet + snackbar «حسابك جاهز» |

Not designed (Claude builds from tokens): Google / Apple buttons + their states, complete-profile page.

## Decisions (approved by the user 2026-12-03, all = the recommended option)

1. **Login lock → Firebase built-in throttling** (changed in review, was callable `signIn`). The client calls
   `signInWithEmailAndPassword`; `too-many-requests` → `M2-03-Login-Locked`. Why: a custom lock in a callable
   is bypassed by calling the public Auth REST endpoint (`accounts:signInWithPassword`) directly with the
   API key shipped in the app, so it is UX only, not security. Firebase throttling covers every path.
   Trade-off: lock count and duration are Firebase's, not 10 / 5 min → locked copy is generic.
   Email enumeration protection ON in Firebase Auth (ops) → unknown email and wrong password both return
   `invalid-credential` (A4).
2. **Reset → Firebase email + our page on Hosting.** `sendPasswordResetEmail` (link valid 1 h by default);
   60 s resend = client countdown; 5 / h = Firebase quota (`too-many-requests` → `-Limit` state, not exact).
   `M2-06W` = static page on Firebase Hosting set as the custom action URL in the email template.
3. **Signup → callable `createAccount`.** One transaction: Auth user + `users/{uid}` + `phone_index/{phone}`.
   Phone and email uniqueness enforced on the server. Then the client calls `signInWithEmailAndPassword`
   (no custom token after decision 1).
4. **Google / Apple → complete-profile page.** First social sign-in with no `users/{uid}` → page (name + phone)
   → callable `completeProfile` (same phone uniqueness). Every account has a phone.

## Sub-features (in order)

| # | Sub-feature | Branch | Contents | Depends on | ~Tasks |
|---|---|---|---|---|---|
| 01 | `auth_session` | `feat/auth-session` | iOS Firebase options only (iOS apps in both projects, `flutterfire configure` per flavor, bundle IDs; schemes wait for a Mac; closes the `UnsupportedError` known issue); add `firebase_auth`; `FirebaseAuth` provider (emulator opt-in like Firestore); `AppUser` entity + `AuthRepository` (`watchSession`); `AuthBloc` global (`AuthUnknown` / `AuthGuest` / `AuthSignedIn`); splash reads the session (`M2-01-Splash-Session`: session → home, skips welcome); tests | E2 | 6 |
| 02 | `auth_backend` | `feat/auth-backend` | Functions (TypeScript): `createAccount`, `completeProfile`; shared validators (name, email, phone `01` + 11, password ≥ 8); `users/{uid}` + `phone_index` schema; Rules (own user doc read, everything else server-only) + Rules tests; Vitest unit tests on the emulator; email enumeration protection ON, dev + prod (ops) | 01 | 6 |
| 03 | `register` | `feat/auth-register` | Add `cloud_functions` + `FunctionsProvider` (emulator opt-in) + `FirebaseFunctionsException` mapping (first use, moved from 01); `CreateAccount` + `SignInWithEmail` use cases (retry after a failed sign-in only signs in, 03 decision 1); `SignupBloc` (`droppable` submit, field errors, 3-level strength meter); signup page per `M2-04` (all 8 states, offline keeps data); success → home + snackbar «حسابك جاهز» (origin in 06); terms / privacy links from config; welcome «إنشاء حساب» swaps the placeholder; ARB; tests | 01, 02 | 11 |
| 04 | `login` | `feat/auth-login` | `AuthFailure(reason)` + `FirebaseAuthException` mapping (first use, moved from 01); `SignIn` use case (`signInWithEmailAndPassword`; `invalid-credential` → wrong, `too-many-requests` → locked); `LoginBloc` (`droppable`); login page per `M2-03` (wrong / locked / offline / error); forgot link; signup link; welcome «تسجيل الدخول» swaps the placeholder; back to origin on success; ARB; tests | 01, 02 | 4 |
| 05 | `password_reset` | `feat/auth-reset` | `SendResetLink` use case; forgot page `M2-05`; sent page `M2-06` (60 s countdown, open mail app via `UrlLauncherService`, limit state, back to login); web page `M2-06W` on Hosting (Firebase JS SDK: `verifyPasswordResetCode` / `confirmPasswordReset`, 4 states, RTL, tokens copied); `firebase.json` hosting + email template action URL (ops, dev + prod) | 04 | 5 |
| 06 | `guest_session` | `feat/auth-guest-session` | `signOut` in `AuthRepository` + `AuthBloc` (first use, moved from 01: A5 needs user sign-out vs session lost); `showGuestSheet(variant)` per `M2-C-GuestSheet` (5 variants); `requireAccount(context, variant)` helper for later epics; session-lost sheet per `M8-33-Session` (signed-in → guest without a user sign-out, e.g. account disabled / token revoked); route helper "return to origin after auth"; ARB; tests | 03, 04 | 4 |
| 07 | `social_login` | `feat/auth-social` | Add `google_sign_in` + `sign_in_with_apple`; Google + Apple buttons on login and signup (from tokens, loading / cancelled / failed states); `SignInWithGoogle` / `SignInWithApple` use cases; complete-profile page (name + phone) → `completeProfile`; Android SHA-1/256 per flavor in Firebase (ops); Apple on Android = web flow (Service ID, ops); Apple parts that need the Apple Developer account wait until it exists | 02, 04 | 5 |

**Total ≈ 34 tasks.** 01 → 02 are the base. 03 and 04 can swap order (login can be tested with an
emulator-seeded account). 05 needs the login page (email handoff). 06 needs both entry pages. 07 last:
it needs external console / Apple Developer setup the user must do.

## Explicitly NOT in E3

Logout button, edit profile, change password, delete account (E10 — `AuthBloc` already has sign-out for
them) · guest cart replaces account cart (E5, `CartBloc` does not exist yet) · favorites heart (E4) ·
first address after signup (`M2-07*`, E6) · deep links from the reset page into the app (E11) ·
email verification (not in the design, no OTP) · App Check (open question below) · iOS signing,
TestFlight and App Store (need the Apple Developer account).

## Packages (latest stable at `flutter pub add` time, all in `00-architecture.md`)

`firebase_auth`, `cloud_functions` (01) · `google_sign_in`, `sign_in_with_apple` (07).
Functions side: no new package expected (`firebase-admin`, `firebase-functions` already there).

## Firestore schema (E3 slice)

```
users/{uid}                 ← own read; write server-only (callables)
  name        string
  email       string
  phone       string        // "01xxxxxxxxx"
  provider    "password" | "google" | "apple"
  createdAt   timestamp

phone_index/{phone}         ← server-only (no client read or write)
  uid         string
```

Later epics add sub-collections to `users/{uid}` (addresses, favorites, notifications, wallet).

## Firestore rules (E3 addition)

```
match /users/{uid} {
  allow read: if request.auth != null && request.auth.uid == uid;
  allow write: if false;      // callables only
}
// phone_index: covered by the deny-all fallback
```

Rules tests: own doc readable, other user's doc denied, guest denied, any client write denied,
`phone_index` denied.

## Assumptions (say if any is wrong)

- A1 Name min 2 characters («الاسم قصير جدا» on 1 char in the design)
- A2 (replaced 2026-12-05 by 03 decision 2: 3 levels — < 8 weak · ≥ 8 no digit medium · ≥ 8 + digit strong)
- A3 (dropped: no own lock counter after decision 1)
- A4 Login error copy is the same for unknown email and wrong password (`M2-03-Login-Wrong`)
- A5 Session lost = `AuthSignedIn` → no user while the app did not call sign-out; the sheet shows once
- A6 Signup / login opened from the guest sheet return to that screen; opened from welcome → home
- A7 Design copy will be cleaned per project text rules (no tashkeel, no punctuation) in the ARB

## Open questions (not blocking the first sub-feature)

- App Check on callables (blocks scripted brute force on `signIn` / `createAccount`) — now or E11?
  Review of 02 (2026-12-05): firm E11 item — `createAccount` also answers «phone exists» with no sign-in
  and lets anyone claim a phone (no OTP). E10 admin needs a way to free a claimed phone
- ✓ Terms + privacy links (answered 2026-12-05, 03 decision 3): nullable `termsUrl` / `privacyUrl` in
  `config/app`; no URL → plain text
- Reset page domain: default `hika-xxx.web.app` now, custom domain later?

## Review

- Every sub-feature: `@code-reviewer` with **`opus`** (auth = security) on `git diff develop...HEAD`;
  every Rules change too.
- After 04 and after 07: manual run on device (register → restart → still signed in · wrong password many times
  → locked · offline states · guest sheet → signup → back to origin).
