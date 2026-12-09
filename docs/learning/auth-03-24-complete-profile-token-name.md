# auth-03-24 — Server: delete `createAccount`, `completeProfile` = phone + token name

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- After the Google / Apple pivot, the server still had the email sign-up callable `createAccount`, the
  `password` provider and a profile with `firstName` + `lastName` from the payload
- Last code step of the pivot cleanup: the only auth callable is `completeProfile({phone})`. Name, email and
  provider come from the ID token, never from the payload

## Assumptions
- The name is optional (plan decision 3): a missing or bad `name` claim saves the profile **without** `name`,
  no error. The user cannot fix a token claim, so an error would block sign-up for nothing
- Missing name = no `name` key in `users/{uid}`, not `null` (P3). A Dart reader uses `as String?`
- `PROVIDERS` refuses `password` now: an Auth user made by the old `createAccount` that never got a profile
  cannot finish it. Dev test users from email sign-up are deleted in 25 (P6)
- `errors.ts` keeps `errorCode` exported though only `toHttpsError` uses it now (plan: do not touch `errors.ts`)
- Review fix: the rewritten `validators.test.ts` had literal invisible chars again (U+202E, U+200B, combining
  U+0654). Turned back into `\u` escapes, as decided in 03-15
- `errors.test.ts` still uses `fn: 'createAccount'` as a plain log label (not in the Touch list, harmless) → kept
- One `save-profile` test was added beyond the plan list: the no-name guard sits in `saveProfile`, so it is
  tested there

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Name from the ID token `name` claim | Name field on the Phone screen | Google always gives it, one less field to fill | Apple may give none (09 sets `displayName` first) |
| Bad claim → saved without `name` | Fail with `invalid-argument name` | The user cannot edit a token claim, the name is optional | A weird provider name is dropped silently (no log) |
| Name max 100 (was 50 per part) | Keep 50 | A full display name is 2+ parts, 50 was per part | Longer strings allowed in `users/{uid}` |
| No `name` key when missing | Write `name: null` | One shape to read (`as String?`), Firestore never stores `undefined` | Readers must treat a missing key as «no name» |
| The `name` guard lives in `saveProfile` | Guard in `completeProfile` | The writer owns the doc shape, any future caller gets it right | `saveProfile` knows one field rule |
| `parseProfile` reads `phone` only, other keys ignored | Reject unknown keys | Old clients sending `firstName` / `email` still work, and the token wins anyway | Typos in extra keys are not reported |
| Delete `createAccount` + its 255-line test | Keep for a later email login | No email login in the new flow, git keeps it | Bringing it back means reading `git log` |

## Thinking steps
1. Callers first: nothing in the app calls `createAccount` after 23, so the export + file + test can go
2. `parseSignup` loses its only caller → delete it with the email / password parsers + constants
3. `FieldKey` shrinks to what the server can still report: `'phone'`
4. `parseName` (per part) becomes `parseTokenName` (one display name): same rules, max 100, exported
5. `saveProfile`: `Provider` without `password`, `name?` + the no-`null` guard (Firestore rejects `undefined`)
6. `completeProfile`: read `auth.token.name`, parse it, pass `undefined` when unusable
7. Build, then check `lib/` (built JS) has no stale `create-account.js` (known issue R2, removed by hand)
8. Mutation check on the 3 rules the plan names

## Files
- `functions/src/auth/validators.ts` — `parseProfile` (phone only) + exported `parseTokenName`
- `functions/src/auth/save-profile.ts` — `Provider` = google | apple · `name?` · no `name` key when missing
- `functions/src/auth/complete-profile.ts` — token `name` claim → `parseTokenName` → `saveProfile` · no `password`
- `functions/src/index.ts` — `createAccount` export gone
- `functions/test/unit/validators.test.ts` — rewritten: `parseProfile` 13 · `parseTokenName` 11
- `functions/test/functions/complete-profile.test.ts` — token name cases + `password` refused
- `functions/test/functions/save-profile.test.ts` — fixture → `name`, `google` + no-name test
- `functions/test/rules/firestore.rules.test.ts` — seed → `name`, `google`
- `functions/test/unit/index.test.ts` — exports = `completeProfile` only
- 2 deleted files: see `## Diff`

## Principles & patterns
- **Never trust the payload for identity** — name, email, provider read from the verified ID token — overkill
  for data only the user knows (the phone)
- **Optional data degrades, required data fails** — bad name → saved without it, bad phone → `invalid-argument`
  — overkill to soften a field the app needs to work
- **Absent, not null** — no `name` key when missing — overkill when every reader already handles `null`
- **Ignore unknown keys** — `parseProfile` reads `phone` only — overkill when an extra key means a client bug
  you must see (then reject)
- **Mutation testing** — break the rule on purpose, a test must fail — overkill for plain deletions

## Tests
- `parseProfile` 13 — valid · extra fields dropped · old `firstName` / `lastName` ignored · missing · number ·
  5 bad patterns (`02…`, 10, 12 digits, Arabic-Indic, spaces) · 5 bad payloads (`null`, `undefined`, text, number, array)
- `parseTokenName` 11 — trim · NFC (decomposed `أ` → `أ`) · 2 + 100 ok · 1 after trim · 101 ·
  3 hidden chars (U+202E, U+0000, U+200B) · 4 non-strings
- `completeProfile` — google / apple store the token name, no `firstName` / `lastName` · no claim → no `name` key ·
  bad claim (`ا`, `42`) → saved, no key · payload `name` ignored · `password` + `anonymous` → `failed-precondition`
  · bad phone → `{fields: ['phone']}`
- `saveProfile` + 1 — no name → no `name` key (proves the guard at the writer)
- `index` — exports = `['completeProfile']` (a forgotten export would deploy a dead function)
- Mutations 3/3 killed: max 100 → 50 (1 fails) · `name: null` written (4 fail) · `password` back in `PROVIDERS` (1 fails)
- Not tested: the deleted callable is gone (build + the `index` exports test prove it)
- Suites: lint + build clean · unit 36 · functions 21 · rules 28 pass · Flutter untouched (analyze clean, 740 pass)

## Quiz
1. Why does a bad `name` claim save the profile without a name, but a bad phone fails the call?
2. Why write no `name` key instead of `name: null`, and what breaks if `saveProfile` spreads `{name: undefined}`?
3. A client sends `{phone, name: 'x', email: 'y'}`. What gets stored, and which code makes that safe?
4. Why is `password` removed from `PROVIDERS`, and what happens to a half-made email user now?
5. Why write hidden chars in tests as `\u` escapes instead of pasting the real character?

## Diff
<!-- Code + tests only (no docs). Deleted files = one line each. -->

```text
deleted: functions/src/auth/create-account.ts (125 lines)
deleted: functions/test/functions/create-account.test.ts (255 lines)
```

````diff
diff --git a/functions/src/auth/complete-profile.ts b/functions/src/auth/complete-profile.ts
index 388d5f7..8da951f 100644
--- a/functions/src/auth/complete-profile.ts
+++ b/functions/src/auth/complete-profile.ts
@@ -2,7 +2,7 @@ import { HttpsError } from 'firebase-functions/https';
 
 import { toHttpsError } from './errors.js';
 import { type Provider, saveProfile } from './save-profile.js';
-import { parseProfile } from './validators.js';
+import { parseProfile, parseTokenName } from './validators.js';
 
 // The parts of the callable's `request.auth` this handler reads.
 // `AuthData` from firebase-functions fits it; tests pass a plain object.
@@ -10,20 +10,20 @@ export interface CallerAuth {
   uid: string;
   token: {
     email?: string;
+    name?: unknown;
     firebase: { sign_in_provider: string };
   };
 }
 
-// Token sign_in_provider → stored provider (plan auth/02).
-// `password` = a createAccount that died before the profile (decision 1).
+// Token sign_in_provider → stored provider (plan auth/02). Anything else
+// (email / password, anonymous) is refused (plan auth/03-24).
 const PROVIDERS: Readonly<Partial<Record<string, Provider>>> = {
-  password: 'password',
   'google.com': 'google',
   'apple.com': 'apple',
 };
 
-// A signed-in user with no profile adds first name, last name + phone. Email and provider come
-// from the ID token, never from the payload (B7). Logs hold the uid only (B8).
+// A signed-in user with no profile adds a phone. Name, email and provider come from the
+// ID token, never from the payload (B7). Logs hold the uid only (B8).
 export async function handleCompleteProfile(
   data: unknown,
   auth: CallerAuth | undefined,
@@ -46,8 +46,8 @@ export async function handleCompleteProfile(
 
   const { uid } = auth;
   try {
-    const { firstName, lastName, phone } = parsed.value;
-    await saveProfile(uid, { firstName, lastName, email, phone, provider });
+    const name = parseTokenName(auth.token.name) ?? undefined;
+    await saveProfile(uid, { name, email, phone: parsed.value.phone, provider });
     return { uid };
   } catch (error) {
     throw toHttpsError(error, { fn: 'completeProfile', uid });
diff --git a/functions/src/auth/save-profile.ts b/functions/src/auth/save-profile.ts
index bdf3f05..8aa5c33 100644
--- a/functions/src/auth/save-profile.ts
+++ b/functions/src/auth/save-profile.ts
@@ -1,13 +1,13 @@
 import { FieldValue, getFirestore } from 'firebase-admin/firestore';
 import { HttpsError } from 'firebase-functions/https';
 
-// Stored provider names (plan auth/02). The callables map the token's
+// Stored provider names (plan auth/02). completeProfile maps the token's
 // sign_in_provider (`google.com`, `apple.com`) to these.
-export type Provider = 'password' | 'google' | 'apple';
+export type Provider = 'google' | 'apple';
 
 export interface ProfileData {
-  firstName: string;
-  lastName: string;
+  // Optional: Apple may give no name (plan auth/03-24).
+  name?: string;
   email: string;
   phone: string;
   provider: Provider;
@@ -15,7 +15,7 @@ export interface ProfileData {
 
 // Writes `phone_index/{phone}` + `users/{uid}` in one transaction, so a phone
 // can never belong to two users. `phone` must already be validated
-// (parseSignup / parseProfile): it is used as a document id.
+// (parseProfile): it is used as a document id.
 // The profile is checked first: the same user sending the same phone again
 // gets `profile`, not `phone`.
 export async function saveProfile(uid: string, profile: ProfileData): Promise<void> {
@@ -31,7 +31,10 @@ export async function saveProfile(uid: string, profile: ProfileData): Promise<vo
     if (phoneSnap.exists) {
       throw new HttpsError('already-exists', 'Phone already in use.', { fields: ['phone'] });
     }
+    // No name → no `name` key at all, never `null` (plan auth/03, P3).
+    const { name, ...fields } = profile;
+    const userDoc = name === undefined ? fields : { ...fields, name };
     tx.set(phoneRef, { uid });
-    tx.set(userRef, { ...profile, createdAt: FieldValue.serverTimestamp() });
+    tx.set(userRef, { ...userDoc, createdAt: FieldValue.serverTimestamp() });
   });
 }
diff --git a/functions/src/auth/validators.ts b/functions/src/auth/validators.ts
index 3738dc1..a17f369 100644
--- a/functions/src/auth/validators.ts
+++ b/functions/src/auth/validators.ts
@@ -1,109 +1,51 @@
-// Payload checks for the auth callables (plan auth/02, B2-B5).
+// Payload and token checks for the auth callables (plan auth/02, auth/03-24).
 // A wrong type or a missing value counts as a bad field.
 // Lengths are UTF-16 units (String.length): one Arabic letter = 1.
 
-export type FieldKey = 'firstName' | 'lastName' | 'email' | 'phone' | 'password';
+export type FieldKey = 'phone';
 
 export type ParseResult<T> =
   | { ok: true; value: T }
   | { ok: false; fields: FieldKey[] };
 
 export interface ProfileInput {
-  firstName: string;
-  lastName: string;
   phone: string;
 }
 
-export interface SignupInput extends ProfileInput {
-  email: string;
-  password: string;
-}
-
 const NAME_MIN = 2;
-const NAME_MAX = 50;
-const EMAIL_MAX = 254;
-const PASSWORD_MIN = 8;
-const PASSWORD_MAX = 128;
+const NAME_MAX = 100;
 // ASCII digits only: the app turns Arabic-Indic digits into ASCII before the call.
 const PHONE_PATTERN = /^01[0-9]{9}$/;
-const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
 // Control and format characters (bidi overrides, zero-width): invisible in the app.
 const HIDDEN_CHAR_PATTERN = /[\p{Cc}\p{Cf}]/u;
 
-export function parseSignup(data: unknown): ParseResult<SignupInput> {
-  const payload = asRecord(data);
-  const firstName = parseName(payload.firstName);
-  const lastName = parseName(payload.lastName);
-  const email = parseEmail(payload.email);
-  const phone = parsePhone(payload.phone);
-  const password = parsePassword(payload.password);
-
-  const fields: FieldKey[] = [];
-  if (firstName === null) fields.push('firstName');
-  if (lastName === null) fields.push('lastName');
-  if (email === null) fields.push('email');
-  if (phone === null) fields.push('phone');
-  if (password === null) fields.push('password');
-
-  if (
-    firstName === null ||
-    lastName === null ||
-    email === null ||
-    phone === null ||
-    password === null
-  ) {
-    return { ok: false, fields };
-  }
-  return { ok: true, value: { firstName, lastName, email, phone, password } };
-}
-
+// Reads `phone` only: name, email and provider come from the ID token, never from the payload.
 export function parseProfile(data: unknown): ParseResult<ProfileInput> {
-  const payload = asRecord(data);
-  const firstName = parseName(payload.firstName);
-  const lastName = parseName(payload.lastName);
-  const phone = parsePhone(payload.phone);
-
-  const fields: FieldKey[] = [];
-  if (firstName === null) fields.push('firstName');
-  if (lastName === null) fields.push('lastName');
-  if (phone === null) fields.push('phone');
-
-  if (firstName === null || lastName === null || phone === null) {
-    return { ok: false, fields };
+  const phone = parsePhone(asRecord(data).phone);
+  if (phone === null) {
+    return { ok: false, fields: ['phone'] };
   }
-  return { ok: true, value: { firstName, lastName, phone } };
+  return { ok: true, value: { phone } };
 }
 
-function asRecord(data: unknown): Record<string, unknown> {
-  if (typeof data !== 'object' || data === null || Array.isArray(data)) {
-    return {};
-  }
-  return data as Record<string, unknown>;
-}
-
-// One name part (first or last). NFC first: a name is always stored the same way,
-// and the length counts composed letters.
-function parseName(value: unknown): string | null {
+// The ID token `name` claim (the provider's display name). NFC first: a name is always
+// stored the same way, and the length counts composed letters. null = no usable name;
+// the name is optional, so the caller saves the profile without it (no error).
+export function parseTokenName(value: unknown): string | null {
   if (typeof value !== 'string') return null;
   const name = value.normalize('NFC').trim();
   if (HIDDEN_CHAR_PATTERN.test(name)) return null;
   return name.length >= NAME_MIN && name.length <= NAME_MAX ? name : null;
 }
 
-function parseEmail(value: unknown): string | null {
-  if (typeof value !== 'string') return null;
-  const email = value.trim().toLowerCase();
-  if (email.length > EMAIL_MAX) return null;
-  return EMAIL_PATTERN.test(email) ? email : null;
+function asRecord(data: unknown): Record<string, unknown> {
+  if (typeof data !== 'object' || data === null || Array.isArray(data)) {
+    return {};
+  }
+  return data as Record<string, unknown>;
 }
 
 function parsePhone(value: unknown): string | null {
   if (typeof value !== 'string') return null;
   return PHONE_PATTERN.test(value) ? value : null;
 }
-
-// Not trimmed: spaces are part of the password.
-function parsePassword(value: unknown): string | null {
-  if (typeof value !== 'string') return null;
-  return value.length >= PASSWORD_MIN && value.length <= PASSWORD_MAX ? value : null;
-}
diff --git a/functions/src/index.ts b/functions/src/index.ts
index dff4c37..ad3ca88 100644
--- a/functions/src/index.ts
+++ b/functions/src/index.ts
@@ -3,7 +3,6 @@ import { setGlobalOptions } from 'firebase-functions';
 import { onCall } from 'firebase-functions/https';
 
 import { handleCompleteProfile } from './auth/complete-profile.js';
-import { handleCreateAccount } from './auth/create-account.js';
 
 // Admin SDK for all functions. Functions are exported from here as epics add them.
 initializeApp();
@@ -13,8 +12,6 @@ initializeApp();
 // Must run before any function is defined: options are read when the function is created.
 setGlobalOptions({ region: 'europe-west1', maxInstances: 10 });
 
-export const createAccount = onCall((request) => handleCreateAccount(request.data));
-
 export const completeProfile = onCall((request) =>
   handleCompleteProfile(request.data, request.auth),
 );
diff --git a/functions/test/functions/complete-profile.test.ts b/functions/test/functions/complete-profile.test.ts
index 5b3666d..3c7f3cf 100644
--- a/functions/test/functions/complete-profile.test.ts
+++ b/functions/test/functions/complete-profile.test.ts
@@ -11,10 +11,17 @@ vi.mock('../../src/auth/save-profile.js', async (importOriginal) => {
   return { ...actual, saveProfile: vi.fn(actual.saveProfile) };
 });
 
-const profile = { firstName: 'احمد', lastName: 'علي', phone: '01012345678' };
+const profile = { phone: '01012345678' };
 
-function callerAuth(signInProvider: string, email?: string): CallerAuth {
-  return { uid: 'user-1', token: { email, firebase: { sign_in_provider: signInProvider } } };
+function callerAuth(
+  signInProvider: string,
+  { email = 'ahmed@example.com', name }: { email?: string; name?: unknown } = {},
+): CallerAuth {
+  return { uid: 'user-1', token: { email, name, firebase: { sign_in_provider: signInProvider } } };
+}
+
+async function storedUser(): Promise<Record<string, unknown> | undefined> {
+  return (await getFirestore().doc('users/user-1').get()).data();
 }
 
 async function docCount(collection: string): Promise<number> {
@@ -34,20 +41,49 @@ describe('handleCompleteProfile', () => {
   test.each([
     ['google.com', 'google'],
     ['apple.com', 'apple'],
-    ['password', 'password'],
   ])('should save both docs with provider %s → %s when the payload is valid', async (signIn, stored) => {
-    const result = await handleCompleteProfile(profile, callerAuth(signIn, 'ahmed@example.com'));
+    const result = await handleCompleteProfile(profile, callerAuth(signIn, { name: 'احمد علي' }));
 
     expect(result).toEqual({ uid: 'user-1' });
-    const db = getFirestore();
-    const user = await db.doc('users/user-1').get();
-    expect(user.get('firstName')).toBe('احمد');
-    expect(user.get('lastName')).toBe('علي');
-    expect(user.get('name')).toBeUndefined();
-    expect(user.get('email')).toBe('ahmed@example.com');
-    expect(user.get('phone')).toBe('01012345678');
-    expect(user.get('provider')).toBe(stored);
-    expect((await db.doc('phone_index/01012345678').get()).data()).toEqual({ uid: 'user-1' });
+    const user = await storedUser();
+    expect(user).toMatchObject({
+      name: 'احمد علي',
+      email: 'ahmed@example.com',
+      phone: '01012345678',
+      provider: stored,
+    });
+    expect(user).not.toHaveProperty('firstName');
+    expect(user).not.toHaveProperty('lastName');
+    const phoneIndex = await getFirestore().doc('phone_index/01012345678').get();
+    expect(phoneIndex.data()).toEqual({ uid: 'user-1' });
+  });
+
+  test('should save the profile with no name key when the token has no name claim', async () => {
+    await handleCompleteProfile(profile, callerAuth('apple.com'));
+
+    const user = await storedUser();
+    expect(user).toMatchObject({ phone: '01012345678', provider: 'apple' });
+    expect(user).not.toHaveProperty('name');
+  });
+
+  test.each([
+    ['too short', 'ا'],
+    ['not a string', 42],
+  ])('should save the profile with no name key when the name claim is %s', async (_, name) => {
+    await handleCompleteProfile(profile, callerAuth('google.com', { name }));
+
+    const user = await storedUser();
+    expect(user).toMatchObject({ phone: '01012345678' });
+    expect(user).not.toHaveProperty('name');
+  });
+
+  test('should store the token name when the payload also sends a name', async () => {
+    await handleCompleteProfile(
+      { ...profile, name: 'attacker' },
+      callerAuth('google.com', { name: 'احمد علي' }),
+    );
+
+    expect(await storedUser()).toMatchObject({ name: 'احمد علي' });
   });
 
   test('should fail with unauthenticated when there is no signed-in user', async () => {
@@ -58,27 +94,32 @@ describe('handleCompleteProfile', () => {
     expect(await docCount('users')).toBe(0);
   });
 
-  test('should fail with the bad fields when the payload is invalid', async () => {
+  test('should fail with phone when the phone is invalid', async () => {
     await expect(
-      handleCompleteProfile({ firstName: 'a', lastName: 'علي', phone: '123' }, callerAuth('google.com', 'ahmed@example.com')),
+      handleCompleteProfile({ phone: '123' }, callerAuth('google.com')),
     ).rejects.toMatchObject({
       code: 'invalid-argument',
-      details: { fields: ['firstName', 'phone'] },
+      details: { fields: ['phone'] },
     });
 
     expect(await docCount('users')).toBe(0);
   });
 
-  test('should fail with failed-precondition when the sign-in provider is unknown', async () => {
-    await expect(
-      handleCompleteProfile(profile, callerAuth('anonymous', 'ahmed@example.com')),
-    ).rejects.toMatchObject({ code: 'failed-precondition' });
+  test.each(['password', 'anonymous'])(
+    'should fail with failed-precondition when the sign-in provider is %s',
+    async (signIn) => {
+      await expect(handleCompleteProfile(profile, callerAuth(signIn))).rejects.toMatchObject({
+        code: 'failed-precondition',
+      });
 
-    expect(await docCount('users')).toBe(0);
-  });
+      expect(await docCount('users')).toBe(0);
+    },
+  );
 
   test('should fail with failed-precondition when the token has no email', async () => {
-    await expect(handleCompleteProfile(profile, callerAuth('apple.com'))).rejects.toMatchObject({
+    const auth: CallerAuth = { uid: 'user-1', token: { firebase: { sign_in_provider: 'apple.com' } } };
+
+    await expect(handleCompleteProfile(profile, auth)).rejects.toMatchObject({
       code: 'failed-precondition',
     });
 
@@ -86,9 +127,9 @@ describe('handleCompleteProfile', () => {
   });
 
   test('should fail with failed-precondition when the token email is empty', async () => {
-    await expect(handleCompleteProfile(profile, callerAuth('apple.com', ''))).rejects.toMatchObject({
-      code: 'failed-precondition',
-    });
+    await expect(
+      handleCompleteProfile(profile, callerAuth('apple.com', { email: '' })),
+    ).rejects.toMatchObject({ code: 'failed-precondition' });
 
     expect(await docCount('users')).toBe(0);
   });
@@ -96,20 +137,22 @@ describe('handleCompleteProfile', () => {
   test('should fail with phone when the phone belongs to another user', async () => {
     await getFirestore().doc('phone_index/01012345678').set({ uid: 'someone' });
 
-    await expect(
-      handleCompleteProfile(profile, callerAuth('google.com', 'ahmed@example.com')),
-    ).rejects.toMatchObject({ code: 'already-exists', details: { fields: ['phone'] } });
+    await expect(handleCompleteProfile(profile, callerAuth('google.com'))).rejects.toMatchObject({
+      code: 'already-exists',
+      details: { fields: ['phone'] },
+    });
 
     expect(await docCount('users')).toBe(0);
   });
 
   test('should fail with profile when the user already has a profile', async () => {
-    const auth = callerAuth('google.com', 'ahmed@example.com');
+    const auth = callerAuth('google.com');
     await handleCompleteProfile(profile, auth);
 
-    await expect(
-      handleCompleteProfile({ ...profile, phone: '01099999999' }, auth),
-    ).rejects.toMatchObject({ code: 'already-exists', details: { fields: ['profile'] } });
+    await expect(handleCompleteProfile({ phone: '01099999999' }, auth)).rejects.toMatchObject({
+      code: 'already-exists',
+      details: { fields: ['profile'] },
+    });
 
     expect(await docCount('phone_index')).toBe(1);
   });
@@ -117,18 +160,18 @@ describe('handleCompleteProfile', () => {
   test('should store the token email when the payload also sends an email', async () => {
     await handleCompleteProfile(
       { ...profile, email: 'attacker@example.com' },
-      callerAuth('google.com', 'ahmed@example.com'),
+      callerAuth('google.com'),
     );
 
-    const user = await getFirestore().doc('users/user-1').get();
-    expect(user.get('email')).toBe('ahmed@example.com');
+    expect(await storedUser()).toMatchObject({ email: 'ahmed@example.com' });
   });
 
   test('should fail with internal when saving the profile fails unexpectedly', async () => {
     vi.mocked(saveProfileModule.saveProfile).mockRejectedValueOnce(new Error('boom'));
 
-    await expect(
-      handleCompleteProfile(profile, callerAuth('google.com', 'ahmed@example.com')),
-    ).rejects.toMatchObject({ code: 'internal', message: 'Internal error.' });
+    await expect(handleCompleteProfile(profile, callerAuth('google.com'))).rejects.toMatchObject({
+      code: 'internal',
+      message: 'Internal error.',
+    });
   });
 });
diff --git a/functions/test/functions/save-profile.test.ts b/functions/test/functions/save-profile.test.ts
index 4a12e0c..8b664b3 100644
--- a/functions/test/functions/save-profile.test.ts
+++ b/functions/test/functions/save-profile.test.ts
@@ -5,11 +5,10 @@ import { saveProfile, type ProfileData } from '../../src/auth/save-profile.js';
 import { clearFirestore, initTestApp } from './test-env.js';
 
 const profile: ProfileData = {
-  firstName: 'احمد',
-  lastName: 'علي',
+  name: 'احمد علي',
   email: 'ahmed@example.com',
   phone: '01012345678',
-  provider: 'password',
+  provider: 'google',
 };
 
 beforeAll(() => {
@@ -33,6 +32,14 @@ describe('saveProfile', () => {
     expect(phone.data()).toEqual({ uid: 'alice' });
   });
 
+  test('should write no name key when the profile has no name', async () => {
+    await saveProfile('alice', { ...profile, name: undefined });
+
+    const user = await getFirestore().doc('users/alice').get();
+    expect(user.data()).not.toHaveProperty('name');
+    expect(user.get('phone')).toBe('01012345678');
+  });
+
   test('should fail with phone and write nothing when another user has the phone', async () => {
     await saveProfile('alice', profile);
 
diff --git a/functions/test/rules/firestore.rules.test.ts b/functions/test/rules/firestore.rules.test.ts
index b7a3a2e..ed68f46 100644
--- a/functions/test/rules/firestore.rules.test.ts
+++ b/functions/test/rules/firestore.rules.test.ts
@@ -54,11 +54,10 @@ describe('firestore.rules (config)', () => {
 });
 
 const aliceProfile = {
-  firstName: 'Alice',
-  lastName: 'Smith',
+  name: 'Alice Smith',
   email: 'alice@example.com',
   phone: '01012345678',
-  provider: 'password',
+  provider: 'google',
 };
 
 async function seed(path: string, data: Record<string, unknown>): Promise<void> {
@@ -93,7 +92,7 @@ describe('firestore.rules (users)', () => {
   test('should deny create on own profile when signed in', async () => {
     const db = testEnv.authenticatedContext('bob').firestore();
 
-    await assertFails(db.doc('users/bob').set({ ...aliceProfile, firstName: 'Bob' }));
+    await assertFails(db.doc('users/bob').set({ ...aliceProfile, name: 'Bob' }));
   });
 
   test('should deny update on own profile when signed in', async () => {
diff --git a/functions/test/unit/index.test.ts b/functions/test/unit/index.test.ts
index 9e428f9..b7597c2 100644
--- a/functions/test/unit/index.test.ts
+++ b/functions/test/unit/index.test.ts
@@ -1,18 +1,17 @@
 import { describe, expect, test } from 'vitest';
 
-import { completeProfile, createAccount } from '../../src/index.js';
-
-const callables = [
-  ['createAccount', createAccount],
-  ['completeProfile', completeProfile],
-] as const;
+import * as functions from '../../src/index.js';
 
 describe('exported callables', () => {
-  test.each(callables)('should cap %s at 10 instances when deployed', (_, fn) => {
-    expect(fn.__endpoint.maxInstances).toBe(10);
+  test('should export only completeProfile when deployed', () => {
+    expect(Object.keys(functions)).toEqual(['completeProfile']);
+  });
+
+  test('should cap completeProfile at 10 instances when deployed', () => {
+    expect(functions.completeProfile.__endpoint.maxInstances).toBe(10);
   });
 
-  test.each(callables)('should deploy %s to europe-west1 when deployed', (_, fn) => {
-    expect(fn.__endpoint.region).toEqual(['europe-west1']);
+  test('should deploy completeProfile to europe-west1 when deployed', () => {
+    expect(functions.completeProfile.__endpoint.region).toEqual(['europe-west1']);
   });
 });
diff --git a/functions/test/unit/validators.test.ts b/functions/test/unit/validators.test.ts
index 26f4050..289f696 100644
--- a/functions/test/unit/validators.test.ts
+++ b/functions/test/unit/validators.test.ts
@@ -1,299 +1,97 @@
 import { describe, expect, test } from 'vitest';
 
-import { parseProfile, parseSignup } from '../../src/auth/validators.js';
+import { parseProfile, parseTokenName } from '../../src/auth/validators.js';
 
-const validSignup = {
-  firstName: 'احمد',
-  lastName: 'علي',
-  email: 'ahmed@example.com',
-  phone: '01012345678',
-  password: 'secret123',
-};
+const validProfile = { phone: '01012345678' };
 
-const validProfile = {
-  firstName: 'احمد',
-  lastName: 'علي',
-  phone: '01012345678',
-};
-
-describe('parseSignup', () => {
-  test('should return the values when every field is valid', () => {
-    const result = parseSignup(validSignup);
-
-    expect(result).toEqual({ ok: true, value: validSignup });
-  });
-
-  // Both name parts follow the same rule, each reported under its own key.
-  describe.each(['firstName', 'lastName'] as const)('%s', (key) => {
-    test(`should report ${key} when it is missing`, () => {
-      const result = parseSignup({ ...validSignup, [key]: undefined });
-
-      expect(result).toEqual({ ok: false, fields: [key] });
-    });
-
-    test(`should report ${key} when it is not a string`, () => {
-      const result = parseSignup({ ...validSignup, [key]: 42 });
-
-      expect(result).toEqual({ ok: false, fields: [key] });
-    });
-
-    test(`should report ${key} when it is shorter than 2 characters after trim`, () => {
-      const result = parseSignup({ ...validSignup, [key]: '  ا  ' });
-
-      expect(result).toEqual({ ok: false, fields: [key] });
-    });
-
-    test(`should report ${key} when it is longer than 50 characters`, () => {
-      const result = parseSignup({ ...validSignup, [key]: 'ا'.repeat(51) });
-
-      expect(result).toEqual({ ok: false, fields: [key] });
-    });
-
-    test(`should accept ${key} when it is exactly 2 or 50 characters`, () => {
-      const short = parseSignup({ ...validSignup, [key]: 'اب' });
-      const long = parseSignup({ ...validSignup, [key]: 'ا'.repeat(50) });
-
-      expect(short.ok).toBe(true);
-      expect(long.ok).toBe(true);
-    });
-
-    test(`should return the trimmed ${key} when it has outer spaces`, () => {
-      const result = parseSignup({ ...validSignup, [key]: '  عبد الله  ' });
-
-      expect(result).toEqual({ ok: true, value: { ...validSignup, [key]: 'عبد الله' } });
-    });
-
-    test.each([
-      ['U+202E right-to-left override', 'احمد\u202Eعلي'],
-      ['U+0000 null', 'احمد\u0000علي'],
-      ['U+200B zero-width space', 'احمد\u200Bعلي'],
-    ])(`should report ${key} when it has %s`, (_, name) => {
-      const result = parseSignup({ ...validSignup, [key]: name });
-
-      expect(result).toEqual({ ok: false, fields: [key] });
-    });
-
-    test(`should return the NFC-composed ${key} when letters are decomposed`, () => {
-      // Alef + combining hamza above → precomposed «أ» (U+0623).
-      const result = parseSignup({ ...validSignup, [key]: 'ا\u0654حمد' });
-
-      expect(result).toEqual({ ok: true, value: { ...validSignup, [key]: '\u0623حمد' } });
-    });
-  });
-
-  test('should ignore name when the payload sends it instead of the two parts', () => {
-    const { email, phone, password } = validSignup;
-
-    const result = parseSignup({ name: 'احمد علي', email, phone, password });
+describe('parseProfile', () => {
+  test('should return the phone when it is valid', () => {
+    const result = parseProfile(validProfile);
 
-    expect(result).toEqual({ ok: false, fields: ['firstName', 'lastName'] });
+    expect(result).toEqual({ ok: true, value: validProfile });
   });
 
-  describe('email', () => {
-    test('should report email when it is missing', () => {
-      const result = parseSignup({ ...validSignup, email: undefined });
-
-      expect(result).toEqual({ ok: false, fields: ['email'] });
-    });
-
-    test('should report email when it is not a string', () => {
-      const result = parseSignup({ ...validSignup, email: true });
-
-      expect(result).toEqual({ ok: false, fields: ['email'] });
-    });
-
-    test('should report email when it has no @', () => {
-      const result = parseSignup({ ...validSignup, email: 'ahmed.example.com' });
-
-      expect(result).toEqual({ ok: false, fields: ['email'] });
-    });
-
-    test('should report email when its domain has no dot', () => {
-      const result = parseSignup({ ...validSignup, email: 'ahmed@example' });
-
-      expect(result).toEqual({ ok: false, fields: ['email'] });
-    });
-
-    test('should report email when it is longer than 254 characters', () => {
-      const email = `${'a'.repeat(243)}@example.com`;
-
-      const result = parseSignup({ ...validSignup, email });
+  test('should return only the phone when the payload has extra fields', () => {
+    const result = parseProfile({ ...validProfile, name: 'احمد', email: 'other@example.com' });
 
-      expect(email).toHaveLength(255);
-      expect(result).toEqual({ ok: false, fields: ['email'] });
-    });
-
-    test('should return the email trimmed and lower-cased', () => {
-      const result = parseSignup({ ...validSignup, email: '  Ahmed@Example.COM ' });
-
-      expect(result).toEqual({
-        ok: true,
-        value: { ...validSignup, email: 'ahmed@example.com' },
-      });
-    });
+    expect(result).toEqual({ ok: true, value: validProfile });
   });
 
-  describe('phone', () => {
-    test('should report phone when it is missing', () => {
-      const result = parseSignup({ ...validSignup, phone: undefined });
-
-      expect(result).toEqual({ ok: false, fields: ['phone'] });
-    });
-
-    test('should report phone when it is a number not a string', () => {
-      const result = parseSignup({ ...validSignup, phone: 1012345678 });
-
-      expect(result).toEqual({ ok: false, fields: ['phone'] });
-    });
-
-    test('should report phone when it does not start with 01', () => {
-      const result = parseSignup({ ...validSignup, phone: '02012345678' });
-
-      expect(result).toEqual({ ok: false, fields: ['phone'] });
-    });
+  test('should ignore firstName and lastName when the payload still sends them', () => {
+    const result = parseProfile({ firstName: 'احمد', lastName: 'علي' });
 
-    test('should report phone when it has 10 digits', () => {
-      const result = parseSignup({ ...validSignup, phone: '0101234567' });
-
-      expect(result).toEqual({ ok: false, fields: ['phone'] });
-    });
-
-    test('should report phone when it has 12 digits', () => {
-      const result = parseSignup({ ...validSignup, phone: '010123456789' });
-
-      expect(result).toEqual({ ok: false, fields: ['phone'] });
-    });
-
-    test('should report phone when it uses Arabic-Indic digits', () => {
-      const result = parseSignup({ ...validSignup, phone: '٠١٠١٢٣٤٥٦٧٨' });
-
-      expect(result).toEqual({ ok: false, fields: ['phone'] });
-    });
-
-    test('should report phone when it has spaces', () => {
-      const result = parseSignup({ ...validSignup, phone: ' 01012345678' });
-
-      expect(result).toEqual({ ok: false, fields: ['phone'] });
-    });
+    expect(result).toEqual({ ok: false, fields: ['phone'] });
   });
 
-  describe('password', () => {
-    test('should report password when it is missing', () => {
-      const result = parseSignup({ ...validSignup, password: undefined });
-
-      expect(result).toEqual({ ok: false, fields: ['password'] });
-    });
-
-    test('should report password when it is not a string', () => {
-      const result = parseSignup({ ...validSignup, password: 12345678 });
-
-      expect(result).toEqual({ ok: false, fields: ['password'] });
-    });
-
-    test('should report password when it is shorter than 8 characters', () => {
-      const result = parseSignup({ ...validSignup, password: '1234567' });
-
-      expect(result).toEqual({ ok: false, fields: ['password'] });
-    });
-
-    test('should report password when it is longer than 128 characters', () => {
-      const result = parseSignup({ ...validSignup, password: 'a'.repeat(129) });
-
-      expect(result).toEqual({ ok: false, fields: ['password'] });
-    });
-
-    test('should accept password when it is exactly 8 or 128 characters', () => {
-      const short = parseSignup({ ...validSignup, password: 'a'.repeat(8) });
-      const long = parseSignup({ ...validSignup, password: 'a'.repeat(128) });
-
-      expect(short.ok).toBe(true);
-      expect(long.ok).toBe(true);
-    });
-
-    test('should keep outer spaces when the password has them', () => {
-      const result = parseSignup({ ...validSignup, password: '  secret123  ' });
+  test('should report phone when it is missing', () => {
+    const result = parseProfile({});
 
-      expect(result).toEqual({
-        ok: true,
-        value: { ...validSignup, password: '  secret123  ' },
-      });
-    });
+    expect(result).toEqual({ ok: false, fields: ['phone'] });
   });
 
-  test('should report every bad field in order when several fields are bad', () => {
-    const result = parseSignup({
-      firstName: 'ا',
-      lastName: 'ا',
-      email: 'bad',
-      phone: '123',
-      password: 'short',
-    });
+  test('should report phone when it is a number not a string', () => {
+    const result = parseProfile({ phone: 1012345678 });
 
-    expect(result).toEqual({
-      ok: false,
-      fields: ['firstName', 'lastName', 'email', 'phone', 'password'],
-    });
+    expect(result).toEqual({ ok: false, fields: ['phone'] });
   });
 
-  test('should report only the bad fields when some fields are valid', () => {
-    const result = parseSignup({ ...validSignup, email: 'bad', password: 'short' });
+  test.each([
+    ['does not start with 01', '02012345678'],
+    ['has 10 digits', '0101234567'],
+    ['has 12 digits', '010123456789'],
+    ['uses Arabic-Indic digits', '٠١٠١٢٣٤٥٦٧٨'],
+    ['has spaces', ' 01012345678'],
+  ])('should report phone when it %s', (_, phone) => {
+    const result = parseProfile({ phone });
 
-    expect(result).toEqual({ ok: false, fields: ['email', 'password'] });
+    expect(result).toEqual({ ok: false, fields: ['phone'] });
   });
 
-  test.each([null, undefined, 'text', 42, ['احمد']])(
-    'should report every field when the payload is %j',
+  test.each([null, undefined, 'text', 42, ['01012345678']])(
+    'should report phone when the payload is %j',
     (payload) => {
-      const result = parseSignup(payload);
+      const result = parseProfile(payload);
 
-      expect(result).toEqual({
-        ok: false,
-        fields: ['firstName', 'lastName', 'email', 'phone', 'password'],
-      });
+      expect(result).toEqual({ ok: false, fields: ['phone'] });
     },
   );
 });
 
-describe('parseProfile', () => {
-  test('should return the values when every field is valid', () => {
-    const result = parseProfile(validProfile);
-
-    expect(result).toEqual({ ok: true, value: validProfile });
+describe('parseTokenName', () => {
+  test('should return the name trimmed when it has outer spaces', () => {
+    expect(parseTokenName('  احمد علي  ')).toBe('احمد علي');
   });
 
-  test('should return only the name parts and phone when the payload has extra fields', () => {
-    const result = parseProfile({ ...validProfile, email: 'other@example.com' });
-
-    expect(result).toEqual({ ok: true, value: validProfile });
+  test('should return the NFC-composed name when letters are decomposed', () => {
+    // Alef + combining hamza above → precomposed «أ» (U+0623).
+    expect(parseTokenName('ا\u0654حمد')).toBe('\u0623حمد');
   });
 
-  test('should return the trimmed name parts when they have outer spaces', () => {
-    const result = parseProfile({ ...validProfile, firstName: ' احمد ', lastName: ' علي ' });
-
-    expect(result).toEqual({ ok: true, value: validProfile });
+  test('should accept the name when it is exactly 2 or 100 characters', () => {
+    expect(parseTokenName('اب')).toBe('اب');
+    expect(parseTokenName('ا'.repeat(100))).toBe('ا'.repeat(100));
   });
 
-  test.each(['firstName', 'lastName'] as const)(
-    'should report %s when it is too short',
-    (key) => {
-      const result = parseProfile({ ...validProfile, [key]: 'ا' });
-
-      expect(result).toEqual({ ok: false, fields: [key] });
-    },
-  );
-
-  test('should report phone when it is not a valid Egyptian mobile', () => {
-    const result = parseProfile({ ...validProfile, phone: '0101234567' });
+  test('should return null when the name is shorter than 2 characters after trim', () => {
+    expect(parseTokenName('  ا  ')).toBeNull();
+  });
 
-    expect(result).toEqual({ ok: false, fields: ['phone'] });
+  test('should return null when the name is longer than 100 characters', () => {
+    expect(parseTokenName('ا'.repeat(101))).toBeNull();
   });
 
-  test.each([null, undefined, 'text', 42, ['احمد']])(
-    'should report the name parts and phone when the payload is %j',
-    (payload) => {
-      const result = parseProfile(payload);
+  test.each([
+    ['U+202E right-to-left override', 'احمد\u202Eعلي'],
+    ['U+0000 null', 'احمد\u0000علي'],
+    ['U+200B zero-width space', 'احمد\u200Bعلي'],
+  ])('should return null when the name has %s', (_, name) => {
+    expect(parseTokenName(name)).toBeNull();
+  });
 
-      expect(result).toEqual({ ok: false, fields: ['firstName', 'lastName', 'phone'] });
+  test.each([undefined, null, 42, ['احمد']])(
+    'should return null when the claim is %j',
+    (value) => {
+      expect(parseTokenName(value)).toBeNull();
     },
   );
 });
````
