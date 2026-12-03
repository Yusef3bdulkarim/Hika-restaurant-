# E3 — Auth · Breakdown

_Status: **draft** · 2026-12-03_
Based on `00-roadmap.md` (E3 row), `00-architecture.md` (Auth, Failure, global Blocs),
`00-project-overview.md` (Auth, global states), `HO-00-Decisions` (module 2 + security), `HO-00-States`,
`M2-00-Flow` (guest path).
Goal: guest browses freely; account actions open the guest sheet → register / login → back to where the
user was. Sessions survive restarts; splash routes by session.

## Design sources (pulled 2026-12-03 into `docs/brief/design/project/`)

| Area | Pages | Notes |
|---|---|---|
| Login | `M2-03-Login` + `-Filled` `-Loading` `-Wrong` `-Locked` `-Offline` `-Error` | Locked text is fixed «بعد 5 دقائق» |
| Signup | `M2-04-Signup` + `-Filled` `-Errors` `-Exists` `-Loading` `-Offline` `-Error` `-Success` | Name, email, phone (11 digits, starts `01`), password + strength meter (3 segments), terms line. Exists = email **or** phone. Offline keeps typed data |
| Forgot | `M2-05-Forgot` + `-Invalid` `-Loading` `-Offline` | Email prefilled from login |
| Link sent | `M2-06-Sent` + `-Ready` `-Limit` | Never says if the email exists · open mail app · resend countdown 60 s · limit «بعد ساعة» · spam hint |
| Reset (web) | `M2-06W-Reset` + `-Short` `-Success` `-Expired` | Web page, not in the app |
| Guest sheet | `M2-C-GuestSheet` | 5 variants: `checkout` · `fav` · `loyalty` · `orders` · `other` → «إنشاء حساب» / «تسجيل الدخول» / «ليس الآن» |
| Session | `M2-01-Splash-Session`, `M8-33-Session` | Session never expires on its own; sheet «تسجيل الدخول» / «لاحقا», cart kept |
| Flow | `M2-00-Flow` | Signup success → back to the screen that opened the sheet + snackbar «حسابك جاهز» |

Not designed (Claude builds from tokens): Google / Apple buttons + their states, complete-profile page.

## Decisions (approved by the user 2026-12-03, all = the recommended option)

1. **Login lock → callable `signIn`.** The app never calls `signInWithEmailAndPassword`. The function checks
   the password with the Auth REST API (`accounts:signInWithPassword`), counts wrong tries in
   `login_attempts/{sha256(email)}` (server-only), locks 5 min after 10, and returns a custom token →
   client `signInWithCustomToken`. Same answer for unknown email and wrong password (no enumeration).
   Trade-off: more backend code + one extra hop.
2. **Reset → Firebase email + our page on Hosting.** `sendPasswordResetEmail` (link valid 1 h by default);
   60 s resend = client countdown; 5 / h = Firebase quota (`too-many-requests` → `-Limit` state, not exact).
   `M2-06W` = static page on Firebase Hosting set as the custom action URL in the email template.
3. **Signup → callable `createAccount`.** One transaction: Auth user + `users/{uid}` + `phone_index/{phone}`.
   Phone and email uniqueness enforced on the server. Then the client signs in through `signIn`.
4. **Google / Apple → complete-profile page.** First social sign-in with no `users/{uid}` → page (name + phone)
   → callable `completeProfile` (same phone uniqueness). Every account has a phone.

## Sub-features (in order)

| # | Sub-feature | Branch | Contents | Depends on | ~Tasks |
|---|---|---|---|---|---|
| 01 | `auth_session` | `feat/auth-session` | Add `firebase_auth` + `cloud_functions`; `FunctionsProvider` (emulator opt-in like Firestore); `AuthFailure(reason)` + mapping for `FirebaseAuthException` / `FirebaseFunctionsException`; `AppUser` entity + `AuthRepository` (`watchSession`, `signOut`); `AuthBloc` global (`AuthUnknown` / `AuthGuest` / `AuthSignedIn`); splash reads the session (`M2-01-Splash-Session`: session → home, skips welcome); tests | E2 | 5 |
| 02 | `auth_backend` | `feat/auth-backend` | Functions (TypeScript): `createAccount`, `signIn` (lock), `completeProfile`; shared validators (name, email, phone `01` + 11, password ≥ 8); `users/{uid}` + `phone_index` + `login_attempts` schema; Rules (own user doc read, everything else server-only) + Rules tests; Vitest unit tests on the emulator; Auth REST key as a Functions secret; service account `signBlob` role for custom tokens (ops) | 01 | 5 |
| 03 | `register` | `feat/auth-register` | `RegisterUser` use case (→ `createAccount` → `signIn`); `SignupBloc` (`droppable` submit, field errors, strength meter from password length + digit); signup page per `M2-04` (all 8 states, offline keeps data); success → pop to origin + snackbar «حسابك جاهز»; welcome «إنشاء حساب» swaps the placeholder; ARB; tests | 01, 02 | 5 |
| 04 | `login` | `feat/auth-login` | `SignIn` use case; `LoginBloc` (`droppable`); login page per `M2-03` (wrong / locked / offline / error); forgot link; signup link; welcome «تسجيل الدخول» swaps the placeholder; back to origin on success; ARB; tests | 01, 02 | 4 |
| 05 | `password_reset` | `feat/auth-reset` | `SendResetLink` use case; forgot page `M2-05`; sent page `M2-06` (60 s countdown, open mail app via `UrlLauncherService`, limit state, back to login); web page `M2-06W` on Hosting (Firebase JS SDK: `verifyPasswordResetCode` / `confirmPasswordReset`, 4 states, RTL, tokens copied); `firebase.json` hosting + email template action URL (ops, dev + prod) | 04 | 5 |
| 06 | `guest_session` | `feat/auth-guest-session` | `showGuestSheet(variant)` per `M2-C-GuestSheet` (5 variants); `requireAccount(context, variant)` helper for later epics; session-lost sheet per `M8-33-Session` (signed-in → guest without a user sign-out, e.g. account disabled / token revoked); route helper "return to origin after auth"; ARB; tests | 03, 04 | 4 |
| 07 | `social_login` | `feat/auth-social` | Add `google_sign_in` + `sign_in_with_apple`; Google + Apple buttons on login and signup (from tokens, loading / cancelled / failed states); `SignInWithGoogle` / `SignInWithApple` use cases; complete-profile page (name + phone) → `completeProfile`; Android SHA-1/256 per flavor in Firebase (ops); Apple on Android = web flow (Service ID, ops) | 02, 04 | 5 |

**Total ≈ 33 tasks.** 01 → 02 are the base. 03 and 04 can swap order (login can be tested with an
emulator-seeded account). 05 needs the login page (email handoff). 06 needs both entry pages. 07 last:
it needs external console / Apple Developer setup the user must do.

## Explicitly NOT in E3

Logout button, edit profile, change password, delete account (E10 — `AuthBloc` already has sign-out for
them) · guest cart replaces account cart (E5, `CartBloc` does not exist yet) · favorites heart (E4) ·
first address after signup (`M2-07*`, E6) · deep links from the reset page into the app (E11) ·
email verification (not in the design, no OTP) · App Check (open question below) · iOS build
(Firebase iOS options missing — known issue).

## Packages (latest stable at `flutter pub add` time, all in `00-architecture.md`)

`firebase_auth`, `cloud_functions` (01) · `google_sign_in`, `sign_in_with_apple` (07).
Functions side: no new package expected (`firebase-admin`, `firebase-functions` already there; REST call
with built-in `fetch`).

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

login_attempts/{emailHash}  ← server-only
  count       number
  lockedUntil timestamp | null
  updatedAt   timestamp
```

Later epics add sub-collections to `users/{uid}` (addresses, favorites, notifications, wallet).

## Firestore rules (E3 addition)

```
match /users/{uid} {
  allow read: if request.auth != null && request.auth.uid == uid;
  allow write: if false;      // callables only
}
// phone_index, login_attempts: covered by the deny-all fallback
```

Rules tests: own doc readable, other user's doc denied, guest denied, any client write denied,
`phone_index` / `login_attempts` denied.

## Assumptions (say if any is wrong)

- A1 Name min 2 characters («الاسم قصير جدا» on 1 char in the design)
- A2 Strength meter: < 8 = weak (1 red segment); ≥ 8 = strong (3 segments); the design shows only these two
- A3 Lock counter resets after a successful login and after the 5 minutes pass
- A4 Login error copy is the same for unknown email and wrong password (`M2-03-Login-Wrong`)
- A5 Session lost = `AuthSignedIn` → no user while the app did not call sign-out; the sheet shows once
- A6 Signup / login opened from the guest sheet return to that screen; opened from welcome → home
- A7 Design copy will be cleaned per project text rules (no tashkeel, no punctuation) in the ARB

## Open questions (not blocking the first sub-feature)

- App Check on callables (blocks scripted brute force on `signIn` / `createAccount`) — now or E11?
- Terms + privacy links: real URLs, or a placeholder page until the content exists?
- Reset page domain: default `hika-xxx.web.app` now, custom domain later?

## Review

- Every sub-feature: `@code-reviewer` with **`opus`** (auth = security) on `git diff develop...HEAD`;
  every Rules change too.
- After 04 and after 07: manual run on device (register → restart → still signed in · wrong password ×10
  → locked · offline states · guest sheet → signup → back to origin).
