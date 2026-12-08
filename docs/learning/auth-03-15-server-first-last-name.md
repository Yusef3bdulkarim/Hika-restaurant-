# auth-03-15 — Server: `firstName` + `lastName`

## Problem
- Fix round F3: the name splits into first + last (two fields side by side) → the server must accept, validate and store both parts instead of one `name`
- Decisions 2-3: `completeProfile` gets both too (every `users/{uid}` has the same shape) · each part follows today's name rule (trimmed, 2-50, no hidden chars, NFC)

## Assumptions
- Auth `displayName` = first + one space + last (plan) — the Auth profile has one name field only
- An old payload with `name` only is **not** accepted as a fallback → both parts reported as bad. No released client depends on `name` (functions are deployed once, in task 19)
- `firestore.rules` needs no change: it never reads the name field (clients cannot write `users/{uid}` at all)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Two separate keys `firstName`, `lastName` in `FieldKey` | One `name` key that reports either part | The client shows the error under the right field | Client mapping must learn two keys (task 16) |
| Same `parseName` for each part | A different rule per part | Decision 3: same rule; one function, no duplicate logic | none |
| No `name` fallback | Split an old `name` on the first space | No old client exists in production; a fallback would be dead code | An old dev build sending `name` gets `invalid-argument` until 16 + 19 |
| Join for `displayName` only, store parts separately | Store the joined name too | Firestore keeps the real data; joined text is derived, so it is not stored twice | `displayName` can drift if the profile is edited later (no edit flow yet) |
| `describe.each([firstName, lastName])` in unit tests | Copy the 9 name tests twice | One test body, both keys proven | Test names read with `%s` |
| Fixed report order firstName, lastName, email, phone, password | Any order | Same order as the form → stable list for client and tests | none |

## Thinking steps
1. Where is `name` used? `FieldKey` → parsers → `ProfileData` → handlers → tests (unit, emulator, rules seed)
2. Change the contract first (`validators.ts`), then let the compiler show every caller
3. Each part = the old rule → reuse `parseName`, just call it twice
4. `displayName` needs one string → join at the only place it is built (`createAccount`)
5. Emulator tests: fixtures to two parts, assert both stored **and** `name` absent (catches a leftover field), and one invalid test per handler covers one part each
6. Mutation check: displayName = firstName only → create-account test fails · `lastName: firstName` in completeProfile → 3 tests fail

## Files
- `functions/src/auth/validators.ts` — `FieldKey`, `ProfileInput`, `parseSignup` / `parseProfile` read both parts
- `functions/src/auth/save-profile.ts` — `ProfileData` → `firstName` + `lastName`
- `functions/src/auth/create-account.ts` — both parts saved, `displayName` joined, param renamed `displayName`
- `functions/src/auth/complete-profile.ts` — passes both parts
- `functions/test/unit/validators.test.ts` — name block per part, `name` ignored, field lists updated, hidden chars as `\u` escapes
- `functions/test/functions/*.test.ts` — fixtures + stored-doc + invalid-list assertions
- `functions/test/rules/firestore.rules.test.ts` — seed profile shape only

## Principles & patterns
- **Contract-first change** — types change first, the compiler lists every caller — overkill for one-file changes
- **Data-driven tests** (`describe.each`) — one rule, many keys — overkill when the cases differ in meaning
- **Store facts, derive views** — parts stored, joined name built on demand — overkill if the joined value were expensive to build
- **Explicit `\u` escapes for invisible chars** — the test shows what it tests; literal hidden chars are invisible in review — overkill for normal letters

## Tests
- `should create the Auth user and both docs when the payload is valid` — both parts stored, `name` absent, `displayName` = «احمد علي» (proves the join)
- `should fail with the bad fields … when the payload is invalid` (create-account) — `lastName` reported by the real handler
- `should fail with the bad fields when the payload is invalid` (complete-profile) — `firstName` reported
- `should save both docs with provider %s …` — `completeProfile` stores both parts (decision 2)
- `should ignore name when the payload sends it instead of the two parts` — no silent fallback
- Rules tests: only the seed shape changed, no rule behavior changed
- Not tested: a space in the middle of a part (`عبد الله`) is covered by the trim test value; no new rule for it
- Results: lint + build clean · 69 unit · 33 functions · 28 rules pass · Flutter: analyze clean, 859 pass (untouched)

## Known issue
- The Flutter client still sends `name` (`auth_remote_data_source.dart:27`) → signup against these functions fails until task 16. Safe now: dev functions are deployed only in task 19

## Quiz
1. Why assert `profile.get('name')` is `undefined` and not only that the two parts are there?
2. Why is `displayName` built in `createAccount` and not stored in `users/{uid}`?
3. What would break if `parseSignup` silently split an old `name` on the first space?
4. Why does the plan put the server task (15) before the client task (16), and why is that safe here?
5. When would `describe.each` make a test file harder to read instead of easier?

## Diff

````diff
diff --git a/functions/src/auth/complete-profile.ts b/functions/src/auth/complete-profile.ts
index 8a61573..388d5f7 100644
--- a/functions/src/auth/complete-profile.ts
+++ b/functions/src/auth/complete-profile.ts
@@ -22,7 +22,7 @@ const PROVIDERS: Readonly<Partial<Record<string, Provider>>> = {
   'apple.com': 'apple',
 };
 
-// A signed-in user with no profile adds name + phone. Email and provider come
+// A signed-in user with no profile adds first name, last name + phone. Email and provider come
 // from the ID token, never from the payload (B7). Logs hold the uid only (B8).
 export async function handleCompleteProfile(
   data: unknown,
@@ -46,7 +46,8 @@ export async function handleCompleteProfile(
 
   const { uid } = auth;
   try {
-    await saveProfile(uid, { name: parsed.value.name, email, phone: parsed.value.phone, provider });
+    const { firstName, lastName, phone } = parsed.value;
+    await saveProfile(uid, { firstName, lastName, email, phone, provider });
     return { uid };
   } catch (error) {
     throw toHttpsError(error, { fn: 'completeProfile', uid });
diff --git a/functions/src/auth/create-account.ts b/functions/src/auth/create-account.ts
index fe77d88..ed8a0b2 100644
--- a/functions/src/auth/create-account.ts
+++ b/functions/src/auth/create-account.ts
@@ -15,7 +15,7 @@ export async function handleCreateAccount(data: unknown): Promise<{ uid: string
   if (!parsed.ok) {
     throw new HttpsError('invalid-argument', 'Invalid fields.', { fields: parsed.fields });
   }
-  const { name, email, phone, password } = parsed.value;
+  const { firstName, lastName, email, phone, password } = parsed.value;
 
   try {
     // Checked before createUser so one call reports every taken field and a used
@@ -26,9 +26,9 @@ export async function handleCreateAccount(data: unknown): Promise<{ uid: string
       throw new HttpsError('already-exists', 'Fields already in use.', { fields: taken });
     }
 
-    const uid = await createAuthUser(email, password, name);
+    const uid = await createAuthUser(email, password, `${firstName} ${lastName}`);
     try {
-      await saveProfile(uid, { name, email, phone, provider: 'password' });
+      await saveProfile(uid, { firstName, lastName, email, phone, provider: 'password' });
     } catch (error) {
       // The write can succeed and still look failed (lost response, or a retry
       // that sees `already-exists profile`). Only this call writes this new uid,
@@ -45,9 +45,13 @@ export async function handleCreateAccount(data: unknown): Promise<{ uid: string
   }
 }
 
-async function createAuthUser(email: string, password: string, name: string): Promise<string> {
+async function createAuthUser(
+  email: string,
+  password: string,
+  displayName: string,
+): Promise<string> {
   try {
-    const user = await getAuth().createUser({ email, password, displayName: name });
+    const user = await getAuth().createUser({ email, password, displayName });
     return user.uid;
   } catch (error) {
     const code = errorCode(error);
diff --git a/functions/src/auth/save-profile.ts b/functions/src/auth/save-profile.ts
index 8e1842c..bdf3f05 100644
--- a/functions/src/auth/save-profile.ts
+++ b/functions/src/auth/save-profile.ts
@@ -6,7 +6,8 @@ import { HttpsError } from 'firebase-functions/https';
 export type Provider = 'password' | 'google' | 'apple';
 
 export interface ProfileData {
-  name: string;
+  firstName: string;
+  lastName: string;
   email: string;
   phone: string;
   provider: Provider;
diff --git a/functions/src/auth/validators.ts b/functions/src/auth/validators.ts
index 76feac2..3738dc1 100644
--- a/functions/src/auth/validators.ts
+++ b/functions/src/auth/validators.ts
@@ -2,14 +2,15 @@
 // A wrong type or a missing value counts as a bad field.
 // Lengths are UTF-16 units (String.length): one Arabic letter = 1.
 
-export type FieldKey = 'name' | 'email' | 'phone' | 'password';
+export type FieldKey = 'firstName' | 'lastName' | 'email' | 'phone' | 'password';
 
 export type ParseResult<T> =
   | { ok: true; value: T }
   | { ok: false; fields: FieldKey[] };
 
 export interface ProfileInput {
-  name: string;
+  firstName: string;
+  lastName: string;
   phone: string;
 }
 
@@ -31,36 +32,46 @@ const HIDDEN_CHAR_PATTERN = /[\p{Cc}\p{Cf}]/u;
 
 export function parseSignup(data: unknown): ParseResult<SignupInput> {
   const payload = asRecord(data);
-  const name = parseName(payload.name);
+  const firstName = parseName(payload.firstName);
+  const lastName = parseName(payload.lastName);
   const email = parseEmail(payload.email);
   const phone = parsePhone(payload.phone);
   const password = parsePassword(payload.password);
 
   const fields: FieldKey[] = [];
-  if (name === null) fields.push('name');
+  if (firstName === null) fields.push('firstName');
+  if (lastName === null) fields.push('lastName');
   if (email === null) fields.push('email');
   if (phone === null) fields.push('phone');
   if (password === null) fields.push('password');
 
-  if (name === null || email === null || phone === null || password === null) {
+  if (
+    firstName === null ||
+    lastName === null ||
+    email === null ||
+    phone === null ||
+    password === null
+  ) {
     return { ok: false, fields };
   }
-  return { ok: true, value: { name, email, phone, password } };
+  return { ok: true, value: { firstName, lastName, email, phone, password } };
 }
 
 export function parseProfile(data: unknown): ParseResult<ProfileInput> {
   const payload = asRecord(data);
-  const name = parseName(payload.name);
+  const firstName = parseName(payload.firstName);
+  const lastName = parseName(payload.lastName);
   const phone = parsePhone(payload.phone);
 
   const fields: FieldKey[] = [];
-  if (name === null) fields.push('name');
+  if (firstName === null) fields.push('firstName');
+  if (lastName === null) fields.push('lastName');
   if (phone === null) fields.push('phone');
 
-  if (name === null || phone === null) {
+  if (firstName === null || lastName === null || phone === null) {
     return { ok: false, fields };
   }
-  return { ok: true, value: { name, phone } };
+  return { ok: true, value: { firstName, lastName, phone } };
 }
 
 function asRecord(data: unknown): Record<string, unknown> {
@@ -70,7 +81,8 @@ function asRecord(data: unknown): Record<string, unknown> {
   return data as Record<string, unknown>;
 }
 
-// NFC first: one name is always stored the same way, and the length counts composed letters.
+// One name part (first or last). NFC first: a name is always stored the same way,
+// and the length counts composed letters.
 function parseName(value: unknown): string | null {
   if (typeof value !== 'string') return null;
   const name = value.normalize('NFC').trim();
diff --git a/functions/test/functions/complete-profile.test.ts b/functions/test/functions/complete-profile.test.ts
index cd7d640..5b3666d 100644
--- a/functions/test/functions/complete-profile.test.ts
+++ b/functions/test/functions/complete-profile.test.ts
@@ -11,7 +11,7 @@ vi.mock('../../src/auth/save-profile.js', async (importOriginal) => {
   return { ...actual, saveProfile: vi.fn(actual.saveProfile) };
 });
 
-const profile = { name: 'احمد علي', phone: '01012345678' };
+const profile = { firstName: 'احمد', lastName: 'علي', phone: '01012345678' };
 
 function callerAuth(signInProvider: string, email?: string): CallerAuth {
   return { uid: 'user-1', token: { email, firebase: { sign_in_provider: signInProvider } } };
@@ -41,7 +41,9 @@ describe('handleCompleteProfile', () => {
     expect(result).toEqual({ uid: 'user-1' });
     const db = getFirestore();
     const user = await db.doc('users/user-1').get();
-    expect(user.get('name')).toBe('احمد علي');
+    expect(user.get('firstName')).toBe('احمد');
+    expect(user.get('lastName')).toBe('علي');
+    expect(user.get('name')).toBeUndefined();
     expect(user.get('email')).toBe('ahmed@example.com');
     expect(user.get('phone')).toBe('01012345678');
     expect(user.get('provider')).toBe(stored);
@@ -58,10 +60,10 @@ describe('handleCompleteProfile', () => {
 
   test('should fail with the bad fields when the payload is invalid', async () => {
     await expect(
-      handleCompleteProfile({ name: 'a', phone: '123' }, callerAuth('google.com', 'ahmed@example.com')),
+      handleCompleteProfile({ firstName: 'a', lastName: 'علي', phone: '123' }, callerAuth('google.com', 'ahmed@example.com')),
     ).rejects.toMatchObject({
       code: 'invalid-argument',
-      details: { fields: ['name', 'phone'] },
+      details: { fields: ['firstName', 'phone'] },
     });
 
     expect(await docCount('users')).toBe(0);
diff --git a/functions/test/functions/create-account.test.ts b/functions/test/functions/create-account.test.ts
index ebce9f3..1ee51c2 100644
--- a/functions/test/functions/create-account.test.ts
+++ b/functions/test/functions/create-account.test.ts
@@ -14,7 +14,8 @@ vi.mock('../../src/auth/save-profile.js', async (importOriginal) => {
 });
 
 const signup = {
-  name: 'احمد علي',
+  firstName: 'احمد',
+  lastName: 'علي',
   email: 'ahmed@example.com',
   phone: '01012345678',
   password: 'secret123',
@@ -52,7 +53,9 @@ describe('handleCreateAccount', () => {
     expect(user.displayName).toBe('احمد علي');
     const db = getFirestore();
     const profile = await db.doc(`users/${uid}`).get();
-    expect(profile.get('name')).toBe('احمد علي');
+    expect(profile.get('firstName')).toBe('احمد');
+    expect(profile.get('lastName')).toBe('علي');
+    expect(profile.get('name')).toBeUndefined();
     expect(profile.get('email')).toBe('ahmed@example.com');
     expect(profile.get('provider')).toBe('password');
     expect(profile.get('phone')).toBe('01012345678');
@@ -60,9 +63,9 @@ describe('handleCreateAccount', () => {
   });
 
   test('should fail with the bad fields and create no Auth user when the payload is invalid', async () => {
-    await expect(handleCreateAccount({ ...signup, name: 'a', password: 'short' })).rejects.toMatchObject({
+    await expect(handleCreateAccount({ ...signup, lastName: 'a', password: 'short' })).rejects.toMatchObject({
       code: 'invalid-argument',
-      details: { fields: ['name', 'password'] },
+      details: { fields: ['lastName', 'password'] },
     });
 
     expect(await authUserCount()).toBe(0);
diff --git a/functions/test/functions/save-profile.test.ts b/functions/test/functions/save-profile.test.ts
index 0415630..4a12e0c 100644
--- a/functions/test/functions/save-profile.test.ts
+++ b/functions/test/functions/save-profile.test.ts
@@ -5,7 +5,8 @@ import { saveProfile, type ProfileData } from '../../src/auth/save-profile.js';
 import { clearFirestore, initTestApp } from './test-env.js';
 
 const profile: ProfileData = {
-  name: 'احمد علي',
+  firstName: 'احمد',
+  lastName: 'علي',
   email: 'ahmed@example.com',
   phone: '01012345678',
   provider: 'password',
diff --git a/functions/test/rules/firestore.rules.test.ts b/functions/test/rules/firestore.rules.test.ts
index 5ec0527..b7a3a2e 100644
--- a/functions/test/rules/firestore.rules.test.ts
+++ b/functions/test/rules/firestore.rules.test.ts
@@ -54,7 +54,8 @@ describe('firestore.rules (config)', () => {
 });
 
 const aliceProfile = {
-  name: 'Alice',
+  firstName: 'Alice',
+  lastName: 'Smith',
   email: 'alice@example.com',
   phone: '01012345678',
   provider: 'password',
@@ -92,7 +93,7 @@ describe('firestore.rules (users)', () => {
   test('should deny create on own profile when signed in', async () => {
     const db = testEnv.authenticatedContext('bob').firestore();
 
-    await assertFails(db.doc('users/bob').set({ ...aliceProfile, name: 'Bob' }));
+    await assertFails(db.doc('users/bob').set({ ...aliceProfile, firstName: 'Bob' }));
   });
 
   test('should deny update on own profile when signed in', async () => {
diff --git a/functions/test/unit/validators.test.ts b/functions/test/unit/validators.test.ts
index 4a1eb74..26f4050 100644
--- a/functions/test/unit/validators.test.ts
+++ b/functions/test/unit/validators.test.ts
@@ -3,14 +3,16 @@ import { describe, expect, test } from 'vitest';
 import { parseProfile, parseSignup } from '../../src/auth/validators.js';
 
 const validSignup = {
-  name: 'احمد علي',
+  firstName: 'احمد',
+  lastName: 'علي',
   email: 'ahmed@example.com',
   phone: '01012345678',
   password: 'secret123',
 };
 
 const validProfile = {
-  name: 'احمد علي',
+  firstName: 'احمد',
+  lastName: 'علي',
   phone: '01012345678',
 };
 
@@ -21,63 +23,72 @@ describe('parseSignup', () => {
     expect(result).toEqual({ ok: true, value: validSignup });
   });
 
-  describe('name', () => {
-    test('should report name when it is missing', () => {
-      const result = parseSignup({ ...validSignup, name: undefined });
+  // Both name parts follow the same rule, each reported under its own key.
+  describe.each(['firstName', 'lastName'] as const)('%s', (key) => {
+    test(`should report ${key} when it is missing`, () => {
+      const result = parseSignup({ ...validSignup, [key]: undefined });
 
-      expect(result).toEqual({ ok: false, fields: ['name'] });
+      expect(result).toEqual({ ok: false, fields: [key] });
     });
 
-    test('should report name when it is not a string', () => {
-      const result = parseSignup({ ...validSignup, name: 42 });
+    test(`should report ${key} when it is not a string`, () => {
+      const result = parseSignup({ ...validSignup, [key]: 42 });
 
-      expect(result).toEqual({ ok: false, fields: ['name'] });
+      expect(result).toEqual({ ok: false, fields: [key] });
     });
 
-    test('should report name when it is shorter than 2 characters after trim', () => {
-      const result = parseSignup({ ...validSignup, name: '  ا  ' });
+    test(`should report ${key} when it is shorter than 2 characters after trim`, () => {
+      const result = parseSignup({ ...validSignup, [key]: '  ا  ' });
 
-      expect(result).toEqual({ ok: false, fields: ['name'] });
+      expect(result).toEqual({ ok: false, fields: [key] });
     });
 
-    test('should report name when it is longer than 50 characters', () => {
-      const result = parseSignup({ ...validSignup, name: 'ا'.repeat(51) });
+    test(`should report ${key} when it is longer than 50 characters`, () => {
+      const result = parseSignup({ ...validSignup, [key]: 'ا'.repeat(51) });
 
-      expect(result).toEqual({ ok: false, fields: ['name'] });
+      expect(result).toEqual({ ok: false, fields: [key] });
     });
 
-    test('should accept name when it is exactly 2 or 50 characters', () => {
-      const short = parseSignup({ ...validSignup, name: 'اب' });
-      const long = parseSignup({ ...validSignup, name: 'ا'.repeat(50) });
+    test(`should accept ${key} when it is exactly 2 or 50 characters`, () => {
+      const short = parseSignup({ ...validSignup, [key]: 'اب' });
+      const long = parseSignup({ ...validSignup, [key]: 'ا'.repeat(50) });
 
       expect(short.ok).toBe(true);
       expect(long.ok).toBe(true);
     });
 
-    test('should return the trimmed name when it has outer spaces', () => {
-      const result = parseSignup({ ...validSignup, name: '  احمد علي  ' });
+    test(`should return the trimmed ${key} when it has outer spaces`, () => {
+      const result = parseSignup({ ...validSignup, [key]: '  عبد الله  ' });
 
-      expect(result).toEqual({ ok: true, value: { ...validSignup, name: 'احمد علي' } });
+      expect(result).toEqual({ ok: true, value: { ...validSignup, [key]: 'عبد الله' } });
     });
 
     test.each([
-      ['U+202E right-to-left override', 'احمد‮علي'],
+      ['U+202E right-to-left override', 'احمد\u202Eعلي'],
       ['U+0000 null', 'احمد\u0000علي'],
-      ['U+200B zero-width space', 'احمد​علي'],
-    ])('should report name when it has %s', (_, name) => {
-      const result = parseSignup({ ...validSignup, name });
+      ['U+200B zero-width space', 'احمد\u200Bعلي'],
+    ])(`should report ${key} when it has %s`, (_, name) => {
+      const result = parseSignup({ ...validSignup, [key]: name });
 
-      expect(result).toEqual({ ok: false, fields: ['name'] });
+      expect(result).toEqual({ ok: false, fields: [key] });
     });
 
-    test('should return the NFC-composed name when letters are decomposed', () => {
+    test(`should return the NFC-composed ${key} when letters are decomposed`, () => {
       // Alef + combining hamza above → precomposed «أ» (U+0623).
-      const result = parseSignup({ ...validSignup, name: 'أحمد علي' });
+      const result = parseSignup({ ...validSignup, [key]: 'ا\u0654حمد' });
 
-      expect(result).toEqual({ ok: true, value: { ...validSignup, name: 'أحمد علي' } });
+      expect(result).toEqual({ ok: true, value: { ...validSignup, [key]: '\u0623حمد' } });
     });
   });
 
+  test('should ignore name when the payload sends it instead of the two parts', () => {
+    const { email, phone, password } = validSignup;
+
+    const result = parseSignup({ name: 'احمد علي', email, phone, password });
+
+    expect(result).toEqual({ ok: false, fields: ['firstName', 'lastName'] });
+  });
+
   describe('email', () => {
     test('should report email when it is missing', () => {
       const result = parseSignup({ ...validSignup, email: undefined });
@@ -210,9 +221,18 @@ describe('parseSignup', () => {
   });
 
   test('should report every bad field in order when several fields are bad', () => {
-    const result = parseSignup({ name: 'ا', email: 'bad', phone: '123', password: 'short' });
+    const result = parseSignup({
+      firstName: 'ا',
+      lastName: 'ا',
+      email: 'bad',
+      phone: '123',
+      password: 'short',
+    });
 
-    expect(result).toEqual({ ok: false, fields: ['name', 'email', 'phone', 'password'] });
+    expect(result).toEqual({
+      ok: false,
+      fields: ['firstName', 'lastName', 'email', 'phone', 'password'],
+    });
   });
 
   test('should report only the bad fields when some fields are valid', () => {
@@ -226,7 +246,10 @@ describe('parseSignup', () => {
     (payload) => {
       const result = parseSignup(payload);
 
-      expect(result).toEqual({ ok: false, fields: ['name', 'email', 'phone', 'password'] });
+      expect(result).toEqual({
+        ok: false,
+        fields: ['firstName', 'lastName', 'email', 'phone', 'password'],
+      });
     },
   );
 });
@@ -238,23 +261,26 @@ describe('parseProfile', () => {
     expect(result).toEqual({ ok: true, value: validProfile });
   });
 
-  test('should return only name and phone when the payload has extra fields', () => {
+  test('should return only the name parts and phone when the payload has extra fields', () => {
     const result = parseProfile({ ...validProfile, email: 'other@example.com' });
 
     expect(result).toEqual({ ok: true, value: validProfile });
   });
 
-  test('should return the trimmed name when it has outer spaces', () => {
-    const result = parseProfile({ ...validProfile, name: ' احمد علي ' });
+  test('should return the trimmed name parts when they have outer spaces', () => {
+    const result = parseProfile({ ...validProfile, firstName: ' احمد ', lastName: ' علي ' });
 
     expect(result).toEqual({ ok: true, value: validProfile });
   });
 
-  test('should report name when it is too short', () => {
-    const result = parseProfile({ ...validProfile, name: 'ا' });
+  test.each(['firstName', 'lastName'] as const)(
+    'should report %s when it is too short',
+    (key) => {
+      const result = parseProfile({ ...validProfile, [key]: 'ا' });
 
-    expect(result).toEqual({ ok: false, fields: ['name'] });
-  });
+      expect(result).toEqual({ ok: false, fields: [key] });
+    },
+  );
 
   test('should report phone when it is not a valid Egyptian mobile', () => {
     const result = parseProfile({ ...validProfile, phone: '0101234567' });
@@ -263,11 +289,11 @@ describe('parseProfile', () => {
   });
 
   test.each([null, undefined, 'text', 42, ['احمد']])(
-    'should report name and phone when the payload is %j',
+    'should report the name parts and phone when the payload is %j',
     (payload) => {
       const result = parseProfile(payload);
 
-      expect(result).toEqual({ ok: false, fields: ['name', 'phone'] });
+      expect(result).toEqual({ ok: false, fields: ['firstName', 'lastName', 'phone'] });
     },
   );
 });
````
