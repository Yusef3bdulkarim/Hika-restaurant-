# Auth / 02 — Auth backend

- **Goal:** the server side of sign-up: callables `createAccount` and `completeProfile` that create
  `users/{uid}` with a unique phone, Rules for `users` and `phone_index`, all tested on the emulator,
  deployed to dev and prod.
- **Branch:** `feat/auth-backend` (from `develop`, after PR #19 `feat/auth-session` is merged)
- **API (new, both `onCall`, region `europe-west1`):**
  - `createAccount({ name, email, phone, password })` → `{ uid }` · no auth needed
  - `completeProfile({ name, phone })` → `{ uid }` · needs a signed-in user with no `users/{uid}`
- **Out of scope:**
  - Any Flutter code (`cloud_functions`, `FunctionsProvider`, mapping → 03) · social sign-in on the client (07)
  - Edit profile / change phone / delete account (E10; they will need `phone_index` too, so a callable)
  - App Check (open question in the breakdown, suggested for E11) · reset page on Hosting (05)
- **Decision points for the user:** settled 2026-12-05 (below)

## Decisions (user, 2026-12-05, all = the recommended option)

1. **`createAccount` order = Auth first + compensate.** Auth is not part of a Firestore transaction, so a
   true "one transaction" does not exist. Steps: validate → phone pre-check → `createUser` (Auth rejects a
   used email) → transaction writes `phone_index` + `users` (rejects a phone taken in between) → if the
   transaction fails, delete the Auth user and rethrow.
   Alternative: reserve the phone first with a pre-made uid → more code, a reservation can stay stuck if
   the function dies. Trade-off of the pick: if the function dies between `createUser` and the
   transaction, an Auth user with no profile stays. That case is the same as a first Google sign-in, so
   `completeProfile` (05) accepts `password` users too and the app (07) shows the complete-profile page.
2. **Dev project → Blaze** (with a budget alert) so dev runs the same deployed functions as prod. Task 06
   deploys Rules + Functions to dev, then prod.
3. **Hand-written validators** in `functions/src/auth/validators.ts` — 4 fields, no new package (zod would
   be one package for 4 checks).
4. **Errors = `HttpsError` + `details`** (the standard callable contract):
   - `invalid-argument` + `{ fields: ['name' | 'email' | 'phone' | 'password', ...] }` → 03 maps to
     `ValidationFailure(fieldKeys)`
   - `already-exists` + `{ field: 'email' | 'phone' | 'profile' }` → `-Exists` state in `M2-04`
   - `unauthenticated` (completeProfile with no user) · `internal` for anything else (no raw error text out)

## Assumptions (say if any is wrong)

- B1 Region `europe-west1` = Firestore location in both projects (checked 2026-12-05) → lowest latency
  between function and database
- B2 Name: trimmed, 2-50 characters (A1 says min 2; max 50 is a guess)
- B3 Email: trimmed + lower-cased, simple shape check, max 254. Auth decides the rest
- B4 Phone: exactly `01` + 9 ASCII digits (11). The app turns Arabic-Indic digits into ASCII before the call (03)
- B5 Password: 8-128 characters, not trimmed. Never logged, never stored by us (Auth keeps the hash)
- B6 `createAccount` saying "email exists" leaks that an email is registered. The design needs it
  (`M2-04-Signup-Exists`). Enumeration protection still covers login and reset. App Check (later) slows scripts
  - Same for the phone (review F4, accepted 2026-12-05): the pre-check answers «phone exists» with no
    sign-in, and with no OTP anyone can claim any `01…` number and block its owner. The design needs the
    phone-exists state. Mitigation: App Check on both callables = firm E11 item · E10 admin gets a way to
    free a claimed phone
  - No per-IP limit on sign-up through the callable (re-review R1): Admin `createUser` skips Auth's
    per-IP sign-up quota, so a script can call `createAccount` in a loop. Now: `maxInstances: 10` on every
    function (`setGlobalOptions`, task 09) caps the scaling cost. Later: App Check (E11)
  - Email squatting before verification (re-review R4): anyone can sign up a victim's email with their own
    phone, and the victim then sees «email exists». Fix: email verification + E10 admin «free phone»
- B7 `completeProfile` takes email + provider from the ID token (`token.email`,
  `token.firebase.sign_in_provider`: `password` / `google.com` / `apple.com`), never from the payload.
  No email in the token → `failed-precondition`
- B8 Logs hold the uid only — no name, email, phone or password
- B9 Handlers are plain async functions (`handleCreateAccount(data)`), `index.ts` only wraps them in
  `onCall`. Tests call the handlers against the Auth + Firestore emulators (`emulators:exec` sets the
  emulator hosts). No `firebase-functions-test` package

## Firestore (from the breakdown, unchanged)

```
users/{uid}         name · email · phone · provider ("password" | "google" | "apple") · createdAt (server time)
phone_index/{phone} uid
```

---

## 01 — Validators

- **Layer:** backend (pure TS)
- **Goal:** one function turns an unknown payload into clean values or a list of bad field keys.
- **Touch:**
  - create `functions/src/auth/validators.ts`: `parseSignup(data: unknown)` and `parseProfile(data: unknown)`
    → `{ ok: true, value } | { ok: false, fields: string[] }` (B2-B5; wrong type or missing = bad field)
  - create `functions/test/unit/validators.test.ts`
  - `functions/package.json`: script `test:unit` = `node scripts/vitest.mjs run test/unit` (no emulator)
- **Do NOT touch:** `src/index.ts`, Rules, `test/rules/`
- **Done when:** tests per field: valid, missing, wrong type, too short / too long, phone not `01`, phone
  10 / 12 digits, phone with Arabic-Indic digits rejected, email trimmed + lower-cased, password not
  trimmed, several bad fields reported together, non-object payload → all fields · `npm run build`,
  `npm run lint`, `npm run test:unit` clean
- **Model:** Sonnet
- **Owner:** Claude (stage 1)
- **Status:** done

## 02 — Rules for `users` + `phone_index`

- **Layer:** backend (Rules)
- **Goal:** a user reads only their own `users/{uid}`; no client writes there; `phone_index` closed.
- **Touch:** `firestore.rules` (the block from the breakdown; `phone_index` stays under deny-all) ·
  `functions/test/rules/firestore.rules.test.ts` (new `describe('users')`, `describe('phone_index')`)
- **Do NOT touch:** the `config` rules and their tests, `storage.rules`
- **Done when:** tests: own doc read ✓ · other user's doc ✗ · guest ✗ · own doc create / update / delete ✗ ·
  list `users` ✗ · `phone_index` read / write as owner and as guest ✗ · config tests still pass ·
  `npm run test:rules` clean
- **Model:** Opus (security)
- **Owner:** Claude (stage 1)
- **Status:** done

## 03 — `saveProfile` transaction

- **Layer:** backend
- **Goal:** one shared step for both callables: write `phone_index/{phone}` + `users/{uid}` atomically.
- **Touch:**
  - create `functions/src/auth/save-profile.ts`: `saveProfile(uid, { name, email, phone, provider })` —
    in a transaction: phone taken by another uid → `already-exists {field: 'phone'}`; `users/{uid}`
    exists → `already-exists {field: 'profile'}`; else set both (`createdAt` = server timestamp)
  - create `functions/test/functions/save-profile.test.ts` + a small setup (`initializeApp` with the
    emulator project, clear Firestore between tests)
  - `functions/package.json`: script `test:functions` =
    `firebase emulators:exec --only auth,firestore "node scripts/vitest.mjs run test/functions"`
- **Do NOT touch:** `src/index.ts`, Rules
- **Done when:** tests: both docs written with the right fields · phone of another user → `already-exists`
  phone and nothing written · profile exists → `already-exists` profile · same uid + same phone again →
  `already-exists` profile (not phone) · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done

## 04 — `createAccount` callable

- **Layer:** backend
- **Goal:** sign-up on the server per decision 1.
- **Touch:**
  - create `functions/src/auth/create-account.ts`: `handleCreateAccount(data)` — `parseSignup` →
    `invalid-argument {fields}` · phone pre-check → `already-exists phone` (no Auth user made) ·
    `getAuth().createUser({ email, password, displayName: name })`; `auth/email-already-exists` →
    `already-exists email` · `saveProfile(uid, …, provider 'password')`; on error `deleteUser(uid)` then
    rethrow · unknown errors → `internal` (log uid + error code only, B8) · returns `{ uid }`
  - `functions/src/index.ts`: export `createAccount = onCall({ region: 'europe-west1' }, …)`
  - create `functions/test/functions/create-account.test.ts`
- **Do NOT touch:** Rules, validators (unless a test finds a bug — then say so in the Handoff)
- **Done when:** tests: success → Auth user + both docs · bad payload → `invalid-argument` with the fields,
  no Auth user · email used → `already-exists email` · phone used → `already-exists phone`, no Auth user ·
  phone taken between pre-check and transaction (seed `phone_index` after the pre-check via a stubbed
  step or by calling `saveProfile` directly) → Auth user deleted · build, lint, `test:functions` clean ·
  `firebase emulators:start --only functions` lists `createAccount`
- **Model:** Opus
- **Owner:** Claude
- **Status:** done

## 05 — `completeProfile` callable

- **Layer:** backend
- **Goal:** a signed-in user with no profile (Google / Apple, or a `createAccount` that died midway) adds
  name + phone.
- **Touch:**
  - create `functions/src/auth/complete-profile.ts`: `handleCompleteProfile(data, auth)` — no auth →
    `unauthenticated` · `parseProfile` → `invalid-argument` · provider map (`password` / `google.com` /
    `apple.com`, anything else → `failed-precondition`) · no email in token → `failed-precondition` ·
    `saveProfile` · returns `{ uid }`
  - `functions/src/index.ts`: export `completeProfile`
  - create `functions/test/functions/complete-profile.test.ts`
- **Do NOT touch:** `create-account.ts`, Rules
- **Done when:** tests: success per provider (stored `google` / `apple` / `password`) · no auth ·
  bad payload · unknown provider · no email · phone used · profile exists · email in payload ignored ·
  build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done

## 05b — Shared `errors.ts` (user, 2026-12-05)

- **Layer:** backend
- **Goal:** one copy of «HttpsError passes, anything else → `internal`, log the code only» (now in 2 files).
- **Touch:**
  - create `functions/src/auth/errors.ts`: `errorCode(error)` · `toHttpsError(error, context)` where
    `context = { fn: string; uid?: string }` → logs `` `${fn} failed` `` with `{ uid, code }`
  - `create-account.ts`, `complete-profile.ts`: use it, drop the local copies (no behavior change)
  - create `functions/test/unit/errors.test.ts`
- **Do NOT touch:** other `src` files, existing tests
- **Done when:** unit tests: `HttpsError` passes as is · other error → `internal` with no raw text ·
  logs fn + uid + code · `errorCode` for object with code / no code / non-object · build, lint,
  `test:unit`, `test:functions` clean (existing 21 still pass)
- **Model:** Opus
- **Owner:** Claude
- **Status:** done

## 06 — Ops + deploy

- **Layer:** ops
- **Goal:** dev and prod run the new Rules and callables; enumeration protection on.
- **Steps (user in console, Claude gives exact steps / commands):**
  - dev `hika-dev-3fb2e` → Blaze + budget alert
  - both projects: Email/Password provider enabled · **email enumeration protection ON**
  - both projects: **password policy** min 8, max 128, mode **enforce** (review F3: the client SDK can
    create a password user directly and then call `completeProfile`, skipping B5). Keep «sign-up» enabled
    — turning it off also blocks the first Google / Apple sign-in
  - after `@code-reviewer` (opus) passes: `firebase deploy --only firestore:rules,functions -P dev` ·
    smoke check: call `createAccount` once on dev with `curl` (the app has no signup yet, 03) using a test
    account, then delete it · then the same deploy with `-P prod`
- **Do NOT touch:** code (no file changes; only `docs/progress.md`)
- **Done when:** both functions listed in the console in `europe-west1` for dev + prod · Rules live in both ·
  enumeration protection ON + password policy enforced in both · test account removed from dev
- **Model:** Sonnet
- **Owner:** Shared
- **Status:** done (2026-12-05)

---

## Review fix round (`@code-reviewer` opus, 2026-12-05: PASS WITH NITS)

Findings F1-F7 are in `docs/progress.md`. User approved: code fixes in 07 + 08 · F3 → task 06 (password
policy) · F4 → B6 (accepted risk) + breakdown notes for E10 / E11.

## 07 — `createAccount` keeps a saved profile + uid in logs (F1, F6, F7)

- **Layer:** backend
- **Goal:** a profile that was saved but reported as failed (lost commit response, or a retry that then sees
  `already-exists profile`) must not delete its Auth user. Failure logs after `createUser` carry the uid.
- **Touch:**
  - `functions/src/auth/create-account.ts`: in the inner catch, read `users/{uid}` first — it exists →
    return `{ uid }` (no delete; only this call can write that uid, it was created a moment ago); else
    `deleteAuthUser(uid)` and throw `toHttpsError(error, { fn: 'createAccount', uid })`. If that read itself
    fails → delete + rethrow as today (unknown state, the original error wins)
  - `functions/test/functions/create-account.test.ts`
- **Do NOT touch:** `save-profile.ts`, `errors.ts`, validators, other tests
- **Done when:** new tests:
  - should return the uid and keep the Auth user when `saveProfile` writes and then throws (mock wraps the
    real `saveProfile`, then rejects)
  - should rethrow the original error when deleting the Auth user fails (`vi.spyOn(getAuth(), 'deleteUser')`
    rejects) · log holds `{ uid, code }` only
  - should log the uid when saving the profile fails after the Auth user exists (F6)
  - success test also checks the stored `name` and `email` · email with capitals + spaces is stored
    trimmed + lower-cased in Auth and in `users`
  - mutation: no `users/{uid}` read → the write-then-throw test fails · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude (stage 1)
- **Status:** done

## 08 — Auth field errors + safe names (F2, F5, F7)

- **Layer:** backend
- **Goal:** Auth's own rejections come back as field errors, not `internal`. Names cannot carry invisible
  or direction-control characters.
- **Touch:**
  - `functions/src/auth/create-account.ts` (`createAuthUser`): `auth/invalid-email` →
    `invalid-argument {fields: ['email']}` · `auth/invalid-password` →
    `invalid-argument {fields: ['password']}`. Map only codes that exist in the `firebase-admin` Auth error
    list — check `auth/password-does-not-meet-requirements` there first; if the Admin SDK never returns it,
    leave it out and say so in the Handoff
  - `functions/src/auth/validators.ts` (`parseName`): `normalize('NFC')` then trim · reject any
    `\p{Cc}` / `\p{Cf}` character (control, bidi override, zero-width). No inner-space collapse (not asked)
  - `functions/test/functions/create-account.test.ts` (Auth codes via `vi.spyOn(getAuth(), 'createUser')`) ·
    `functions/test/unit/validators.test.ts` · `functions/test/functions/complete-profile.test.ts`
- **Do NOT touch:** `save-profile.ts`, `errors.ts`, Rules
- **Done when:** tests:
  - should fail with email / password fields when Auth rejects the email / password · no Auth user left
  - name with `U+202E`, `U+0000`, `U+200B` → bad `name` · decomposed letters stored NFC-composed ·
    Arabic name with a normal space still valid
  - `completeProfile`: should fail with failed-precondition when the token email is empty (`''`)
  - mutations: no `Cf` check, no Auth email map → each fails a test · build, lint, `test:unit`,
    `test:functions` clean
- **Model:** Opus
- **Owner:** Claude (stage 1)
- **Status:** done

## 09 — Instance cap on the callables (re-review R1, user 2026-12-05)

- **Layer:** backend
- **Goal:** a script calling `createAccount` in a loop cannot scale instances (and cost) without limit.
  Admin `createUser` skips Auth's per-IP sign-up quota, and the 5 USD budget only alerts
- **Touch:**
  - `functions/src/index.ts`: `maxInstances: 10` on both callables (one shared options object, or
    `setGlobalOptions` — pick in the task, say why in the Handoff)
  - one test that reads the cap from the exported functions (check first how `firebase-functions` exposes
    it on the `onCall` result; do not invent a property)
  - this plan, B6: add «no per-IP limit on sign-up through the callable → `maxInstances` now, App Check E11»
    + R4 email squatting (victim email + attacker phone; fix = email verification + E10 «free phone»)
- **Do NOT touch:** handlers, validators, Rules
- **Done when:** test passes · build, lint, `test:unit`, `test:functions` clean · redeploy dev
  (`firebase deploy --only functions -P dev`) and `functions:list` still shows both · then 06 prod deploy
- **Model:** Sonnet
- **Owner:** Claude (stage 1)
- **Status:** done

---

**Order:** 01 → 02 → 03 → 04 → 05 → 05b → `@code-reviewer` opus → 07 → 08 → 06 (dev) → 09 → 06 (prod) → PR to `develop`.
8 tasks + 05b (breakdown said 4: `saveProfile` split out to keep tasks < ~150 lines, ops got its own task,
07 / 08 from the review).
