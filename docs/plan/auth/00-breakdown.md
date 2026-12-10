# E3 — Auth · Breakdown v2 (Google / Apple only)

_Status: **approved v2** · 2026-12-09 (D1-D4 = recommended (a)) · replaces v1 (email + password, approved 2026-12-03; still in git history).
Flow decisions: `docs/progress.md` «NEW AUTH FLOW» · designs pulled 2026-12-09_

Goal: guests browse home + menu freely. Any account action opens one Auth screen (Google, plus Apple on iOS).
A new account adds a phone number once. Sessions survive restarts; splash routes by session **and** profile.

## Flow

```
First launch:   Splash → Welcome (M2-02-Welcome-F) → «يلا نطلب» → Home (guest)
Later launches: Splash → Home   (signed in without a profile → Phone screen)
Account action as guest (add to cart · favorite · checkout · orders · account · loyalty)
  → Auth screen (M2-07, subtitle by reason) → Google / Apple
      profile exists → back to origin
      no profile     → Phone screen (M2-08) → save → back to origin + snackbar «حسابك جاهز تبدأ نقاطك مع أول طلب»
      back on Phone  → sign out → guest at origin
```

## Design sources (`docs/brief/design/project/`)

| Area | Pages | Notes |
|---|---|---|
| Flow | `M2-00-Flow` | updated 2026-12-09 |
| Welcome | `M2-02-Welcome-F` + `-Font130` | `primary` bg, rings, staggered headline, white pill button pinned |
| Auth | `M2-07-Auth` (Android) · `-iOS` · `-Loading` `-Cancelled` `-Offline` `-Error` `-OtherProvider` · `-Checkout` `-Fav` `-Loyalty` `-Orders` · `-Font130` | dark, card, close X, terms line, «تسجيل الدخول آمن» |
| Phone | `M2-08-Phone` + `-Ready` `-Filled` `-Invalid` `-Taken` `-Loading` `-Offline` `-Error` `-Done` `-Font130` | dark like Auth (user, 2026-12-09), back = sign out |
| Session | `M2-01-Splash-Session`, `M8-33-Session` | unchanged |
| Obsolete | `M2-03*` `M2-04*` `M2-05*` `M2-06*` `M2-06W*` `M2-C-GuestSheet` | kept in `docs/brief/` until the user says delete |

## What stays from done work

| Done | Fate |
|---|---|
| 01 `auth_session` (merged) | stays: `AuthBloc`, splash waits for the session. Extended in 05 (profile) |
| 02 `auth_backend` (merged, deployed dev + prod) | `saveProfile` transaction, `phone_index`, rules, `errors.ts`, `maxInstances` stay. `createAccount` removed in 03. `completeProfile` changes in 03 |
| 03 `register` (`feat/auth-register`, 34 commits, **not merged**) | **keep:** `cloud_functions` + `FunctionsProvider` · `{fields}` error shape (server 13 + client `_fieldsFailure`) · `termsUrl` / `privacyUrl` + `openWebPage` · floating labels in all fields (17) · `HikaAppBar` optional title · phone rules (`normalizePhone`, `01` + 11). **remove:** signup page, `SignupBloc`, strength meter, `CreateAccount`, `SignInWithEmail`, email / password / name rules, data source + repository `createAccount` / `signIn`, signup ARB keys, `/register` + `/login` routes. 03-20 (uncommitted) dropped |

## Sub-features (in order)

| # | Sub-feature | Branch | Contents | Depends on | ~Tasks |
|---|---|---|---|---|---|
| 03 | `register` → **pivot cleanup** | `feat/auth-register` (D1) · plan: `03-register.md` «Pivot cleanup» | drop 03-20 · remove the email / password client code above (phone rules move to `domain/profile/phone_rules.dart`) · welcome «إنشاء حساب» + «تسجيل الدخول» buttons removed (guest button only until 04) · server: delete `createAccount` + `parseSignup` + email / password validators · `completeProfile` payload = `{phone}` only, name from the ID token `name` claim (optional, D2, 2-100 chars, bad → saved without a name), provider `google` / `apple` only · ops: delete `createAccount` in dev + prod, Email/Password provider OFF, Google provider ON (dev + prod) · PR | 01, 02 | 5 |
| 04 | `welcome` | `feat/auth-welcome` | Welcome per `M2-02-Welcome-F` (one button, staggered headline, rings) · `WelcomeBloc` unchanged · the other 2 buttons + their ARB keys already gone in 03 · scrolls at 360 / 130 % | — | 2 |
| 05 | `profile_session` | `feat/auth-profile-session` | `ProfileRemoteDataSource` reads `users/{uid}` (own `get`, rules already allow) · `AuthRepository.watchUid()` → `Stream<String?>`, `WatchSession` use case builds `AppUser? (uid, hasProfile)` (plan 05 A3) · `AuthBloc`: `AuthGuest` / `AuthNeedsPhone` / `AuthSignedIn` · splash: needs phone → home until 07 · profile read fails → D3 · server-only read (plan 05 D2) | 01, 03 | 3 |
| 06 | `google_auth` | `feat/auth-google` | `google_sign_in` (latest stable; v7 API: `initialize` + `authenticate`) · `SignInWithGoogle` use case · cancel → no error · failure mapping (cancel → `CancelledFailure`, offline, error) · page Bloc `SignInBloc` (`droppable`) · Auth page per `M2-07` (all states, 5 reasons, terms links reused from 03, Apple button hidden until 09) · route `/auth?reason=` · dev gallery «Auth» row (plan 06 D1) · ops: Android SHA-1 / SHA-256 per flavor in Firebase, iOS URL schemes (both `REVERSED_CLIENT_ID`s; device check waits for a Mac) · plan: `06-google_auth.md` | 05 | 7 |
| 07 | `phone_screen` | `feat/auth-phone` | `CompleteProfile` use case (phone rules first) → callable `completeProfile` · `PhoneBloc` (`droppable`; invalid / taken / offline / error) · page per `M2-08` (all states, back = `signOut`) · success → `AuthProfileCompleted` → back to origin + snackbar (`M2-08-Phone-Done`) · route `/phone` + splash needs phone → Phone route · `signOut` (use case + repo + data source) + `AuthProfileCompleted` event (moved from 05, plan 05 D1) · review 05 R2: with `signOut`, drop a profile read whose uid is no longer the latest (cancel on new uid) or time it out → `NetworkFailure` (D3) · plan: `07-phone_screen.md` (Auth pushes `/phone` on top, D1) | 05, 06 | 8 |
| 08 | `account_gate` | `feat/auth-gate` · plan: `08-account_gate.md` (6 tasks; R1 re-read dropped by plan 08 D2 → server + E7) | `requireAccount(context, reason)` → signed in: `true` · guest: push Auth → `true` / `false` when closed · return to origin after Auth + Phone · account tab for a guest opens Auth (tab does not switch) · session-lost handling per D4 · review 05 R1: client `hasProfile` is a UX gate only (D3 fails open) → re-read the profile before an account action when the last read failed; every server callable that needs a profile checks `users/{uid}` itself | 06, 07 | 3 |
| 09 | `apple_auth` | `feat/auth-apple` | **blocked until the Apple Developer account exists.** `sign_in_with_apple` · iOS only (`defaultTargetPlatform == iOS`) · nonce + `OAuthProvider('apple.com')` · first-sign-in name → Firebase `displayName` before `completeProfile` · Apple button shown · `-OtherProvider` state (`AccountExistsFailure` + `authOtherProvider` ARB, moved from 06 by plan 06 D2) · ops: Apple capability, Service ID, key in Firebase | 06 | 3 |

**Total ≈ 28 tasks.** 04 can run any time (no auth dependency). 05 → 06 → 07 → 08 is the main line.
v1 sub-features **dropped:** 04 `login`, 05 `password_reset`, 06 guest sheet (replaced by 08 without a sheet).

## Firestore schema (v2)

```
users/{uid}                 ← own get; write server-only (completeProfile)
  name        string?       // from the ID token, missing for some Apple users (D2)
  email       string        // from the ID token
  phone       string        // "01xxxxxxxxx"
  provider    "google" | "apple"
  createdAt   timestamp

phone_index/{phone}         ← server-only
  uid         string
```

## Decisions (user, 2026-12-09: all = (a))

- **D1 Branch.** (a) Keep `feat/auth-register`, clean it in 03, PR the net result — `develop...HEAD`
  shows only what stays, no cherry-pick conflicts · (b) new branch from `develop` + cherry-pick the keepers —
  cleaner history, but 03-10b / 03-17 / 03-18 commits mix kept and removed files → conflicts
- **D2 Name.** (a) One optional `name` taken by the server from the ID token (`name` claim): no field on the
  Phone screen, no client name rules; `firstName` / `lastName` from 03-15 / 03-16 go · (b) keep first / last
  by splitting the display name — guessy for Arabic names, nothing reads them yet
- **D3 Profile read fails at startup** (offline + no Firestore cache). (a) Treat as signed in, re-check next
  launch — an existing user is never pushed to the Phone screen by mistake; the server still refuses orders
  without a profile (E7) · (b) treat as needs phone — blocks existing users when offline
- **D4 Session lost** (`M8-33-Session`: account disabled / token revoked). (a) Keep it in 08 — sheet once,
  «تسجيل الدخول» opens Auth · (b) drop it: user silently becomes a guest

## Assumptions (say if any is wrong)

- A1 Guest tabs: home + menu open; cart, orders, account tabs and every account action go through `requireAccount`
- A2 One account per email (Firebase default). Google is a trusted email provider, so Google after Apple with the
  same email signs into the same user; Apple after Google → `account-exists-with-different-credential` →
  `-OtherProvider` state
- A3 Cancel in the Google / Apple sheet = back to default, no message (`-Cancelled`)
- A4 Auth screen closes with X or system back → origin, still guest. Phone screen back → `signOut` → origin
- A5 Phone rules = server rules (`01` + 11 digits after Arabic-Indic digits → ASCII, spaces removed); errors on submit only
- A6 No OTP; phone claim risk stays in the accepted risks (02 B6) — App Check + admin «free phone» in E10 / E11
- A7 Terms line: same `termsUrl` / `privacyUrl` config fields, links underlined (was task 03-21, now in 06)
- A8 iOS Google + Apple can be coded and unit-tested now; device checks wait for a Mac / the Apple account

## Packages

`google_sign_in` (06) · `sign_in_with_apple` (09) — latest stable at `flutter pub add` time.
Functions side: nothing new.

## Not in E3

Logout button, edit name / phone, delete account (E10 — `signOut` exists from 07) · email verification ·
App Check (E11) · first address after sign-in (`M2-07A/B/C`, E6)

## Review

Every sub-feature: `@code-reviewer` **opus** (auth = security) on `git diff develop...HEAD`; every rules /
functions change too. Manual run on device after 07 and after 08 (sign in → phone → restart → still signed
in · back on phone → guest · same phone on a 2nd Google account → taken · offline states).
