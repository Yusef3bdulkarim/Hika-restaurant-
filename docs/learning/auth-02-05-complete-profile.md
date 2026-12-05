# auth-02-05 — `completeProfile` callable

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- A signed-in user with no `users/{uid}` (Google / Apple sign-in, or a `createAccount` that died after `createUser`) must add name + phone
- The server must trust only the ID token for who the user is (email + provider), never the payload (B7)

## Assumptions
- A token email of `''` counts as no email (same as missing) → `failed-precondition`
- `password` users are allowed (plan decision 1: the orphan from 04 recovers here)
- The Firestore emulator is enough to test the handler: `request.auth` is passed in as a plain object, so no real ID token is needed

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `handleCompleteProfile(data, auth)` takes `auth` as a param | Read `request` inside `onCall` | Tests call the handler with any auth shape, no token minting | `index.ts` passes `request.auth` (one line) |
| `CallerAuth` = small interface with only the fields read | Use `AuthData` from firebase-functions | Tests build a plain object; `AuthData` still fits it | Must stay in step if more token fields are read |
| Provider map as a lookup object, unknown → `failed-precondition` | `switch` / `if` chain | One place lists the allowed providers | Typed `Partial<Record>` so the `undefined` check is not flagged by lint |
| Check order: auth → payload → provider → email → save | Provider / email before payload | Cheap, client-fixable errors first; matches `createAccount` | none worth noting |
| Unknown errors → `internal` with fixed text, log uid + code (B8) | Send raw error text | No internal details leak | Debugging needs the logs |
| `toHttpsError` copied (not shared) | Move to `functions/src/auth/errors.ts` | Plan says do not touch `create-account.ts` | Same ~10 lines in 2 files → open question for the user |
| Test uses `vi.mock` wrapping the real `saveProfile` | Stub the Admin SDK | Real transaction in every test, failure only where needed | Test knows the module path |

## Thinking steps
1. Who can call? No `auth` → stop (`unauthenticated`)
2. Is the input valid? Reuse `parseProfile` (same rules as sign-up, `{fields}` for the app)
3. Where do email + provider come from? The token only — a payload `email` is ignored by `parseProfile` and never read
4. Which providers are allowed? Map token name → stored name; anything else (e.g. `anonymous`, `phone`) is rejected
5. Write with `saveProfile` (its transaction already rejects a used phone or an existing profile)
6. Mutation check (5 mutants, all killed): no auth check · no provider check (default `google`) · payload email used · no email check · raw error text in `internal`

## Files
- `functions/src/auth/complete-profile.ts` — `handleCompleteProfile`, `CallerAuth`, provider map, `toHttpsError`
- `functions/src/index.ts` — exports `completeProfile` (`onCall`, `europe-west1`)
- `functions/test/functions/complete-profile.test.ts` — 11 tests on the Auth + Firestore emulators

## Principles & patterns
- **Trust the token, not the payload** — email + provider from `request.auth.token` — overkill only for data the user may freely choose (name, phone)
- **Allowlist** — only 3 providers map to a stored value — overkill if every provider is equally fine
- **Reuse over copy** — `parseProfile` + `saveProfile` shared with `createAccount` — the one copy left (`toHttpsError`) is flagged
- **Thin adapter** — `onCall` only forwards `data` + `auth` — overkill for a one-off script

## Tests
- `should save both docs with provider %s → %s when the payload is valid` (×3) — each token provider maps to the right stored value
- `should fail with unauthenticated when there is no signed-in user` — and nothing is written
- `should fail with the bad fields when the payload is invalid` — `details.fields` lists name + phone
- `should fail with failed-precondition when the sign-in provider is unknown` — `anonymous` is rejected
- `should fail with failed-precondition when the token has no email` — e.g. Apple with a hidden email missing
- `should fail with phone when the phone belongs to another user` — `saveProfile` error passes through as is
- `should fail with profile when the user already has a profile` — a second call cannot overwrite, phone not reserved twice
- `should store the token email when the payload also sends an email` — the B7 rule
- `should fail with internal when saving the profile fails unexpectedly` — fixed message, no raw text
- Not tested: the log line itself (would need a logger spy; content is uid + code only)
- Emulator check: `firebase emulators:exec --only functions` → `europe-west1-completeProfile` initialized

## Quiz
1. Why does the handler read the email from `auth.token` and never from `data`? What could an attacker do otherwise?
2. Which user reaches `completeProfile` with provider `password`, and why is that allowed?
3. Why is an unknown provider `failed-precondition` and not `invalid-argument`?
4. The phone-taken and profile-exists checks are not in this file — where are they, and why is that safe?
5. What would you gain and risk by moving `toHttpsError` into a shared `errors.ts` now?

## Diff

````diff
diff --git a/functions/src/auth/complete-profile.ts b/functions/src/auth/complete-profile.ts
new file mode 100644
index 0000000..0396c15
--- /dev/null
+++ b/functions/src/auth/complete-profile.ts
@@ -0,0 +1,65 @@
+import { logger } from 'firebase-functions';
+import { HttpsError } from 'firebase-functions/https';
+
+import { type Provider, saveProfile } from './save-profile.js';
+import { parseProfile } from './validators.js';
+
+// The parts of the callable's `request.auth` this handler reads.
+// `AuthData` from firebase-functions fits it; tests pass a plain object.
+export interface CallerAuth {
+  uid: string;
+  token: {
+    email?: string;
+    firebase: { sign_in_provider: string };
+  };
+}
+
+// Token sign_in_provider → stored provider (plan auth/02).
+// `password` = a createAccount that died before the profile (decision 1).
+const PROVIDERS: Readonly<Partial<Record<string, Provider>>> = {
+  password: 'password',
+  'google.com': 'google',
+  'apple.com': 'apple',
+};
+
+// A signed-in user with no profile adds name + phone. Email and provider come
+// from the ID token, never from the payload (B7). Logs hold the uid only (B8).
+export async function handleCompleteProfile(
+  data: unknown,
+  auth: CallerAuth | undefined,
+): Promise<{ uid: string }> {
+  if (auth === undefined) {
+    throw new HttpsError('unauthenticated', 'Sign in first.');
+  }
+  const parsed = parseProfile(data);
+  if (!parsed.ok) {
+    throw new HttpsError('invalid-argument', 'Invalid fields.', { fields: parsed.fields });
+  }
+  const provider = PROVIDERS[auth.token.firebase.sign_in_provider];
+  if (provider === undefined) {
+    throw new HttpsError('failed-precondition', 'Unsupported sign-in provider.');
+  }
+  const email = auth.token.email;
+  if (email === undefined || email === '') {
+    throw new HttpsError('failed-precondition', 'Account has no email.');
+  }
+
+  const { uid } = auth;
+  try {
+    await saveProfile(uid, { name: parsed.value.name, email, phone: parsed.value.phone, provider });
+    return { uid };
+  } catch (error) {
+    throw toHttpsError(error, uid);
+  }
+}
+
+// HttpsError passes through; anything else becomes `internal` with no raw text.
+function toHttpsError(error: unknown, uid: string): HttpsError {
+  if (error instanceof HttpsError) {
+    return error;
+  }
+  const code =
+    typeof error === 'object' && error !== null && 'code' in error ? String(error.code) : undefined;
+  logger.error('completeProfile failed', { uid, code });
+  return new HttpsError('internal', 'Internal error.');
+}
diff --git a/functions/src/index.ts b/functions/src/index.ts
index a5bf93a..65ad54e 100644
--- a/functions/src/index.ts
+++ b/functions/src/index.ts
@@ -1,6 +1,7 @@
 import { initializeApp } from 'firebase-admin/app';
 import { onCall } from 'firebase-functions/https';
 
+import { handleCompleteProfile } from './auth/complete-profile.js';
 import { handleCreateAccount } from './auth/create-account.js';
 
 // Admin SDK for all functions. Functions are exported from here as epics add them.
@@ -10,3 +11,7 @@ initializeApp();
 export const createAccount = onCall({ region: 'europe-west1' }, (request) =>
   handleCreateAccount(request.data),
 );
+
+export const completeProfile = onCall({ region: 'europe-west1' }, (request) =>
+  handleCompleteProfile(request.data, request.auth),
+);
diff --git a/functions/test/functions/complete-profile.test.ts b/functions/test/functions/complete-profile.test.ts
new file mode 100644
index 0000000..cc45f4b
--- /dev/null
+++ b/functions/test/functions/complete-profile.test.ts
@@ -0,0 +1,124 @@
+import { getFirestore } from 'firebase-admin/firestore';
+import { beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';
+
+import { type CallerAuth, handleCompleteProfile } from '../../src/auth/complete-profile.js';
+import * as saveProfileModule from '../../src/auth/save-profile.js';
+import { clearFirestore, initTestApp } from './test-env.js';
+
+// Real saveProfile by default; one test makes it fail with a non-HttpsError.
+vi.mock('../../src/auth/save-profile.js', async (importOriginal) => {
+  const actual = await importOriginal<typeof saveProfileModule>();
+  return { ...actual, saveProfile: vi.fn(actual.saveProfile) };
+});
+
+const profile = { name: 'احمد علي', phone: '01012345678' };
+
+function callerAuth(signInProvider: string, email?: string): CallerAuth {
+  return { uid: 'user-1', token: { email, firebase: { sign_in_provider: signInProvider } } };
+}
+
+async function docCount(collection: string): Promise<number> {
+  return (await getFirestore().collection(collection).get()).size;
+}
+
+beforeAll(() => {
+  initTestApp();
+});
+
+beforeEach(async () => {
+  vi.mocked(saveProfileModule.saveProfile).mockClear();
+  await clearFirestore();
+});
+
+describe('handleCompleteProfile', () => {
+  test.each([
+    ['google.com', 'google'],
+    ['apple.com', 'apple'],
+    ['password', 'password'],
+  ])('should save both docs with provider %s → %s when the payload is valid', async (signIn, stored) => {
+    const result = await handleCompleteProfile(profile, callerAuth(signIn, 'ahmed@example.com'));
+
+    expect(result).toEqual({ uid: 'user-1' });
+    const db = getFirestore();
+    const user = await db.doc('users/user-1').get();
+    expect(user.get('name')).toBe('احمد علي');
+    expect(user.get('email')).toBe('ahmed@example.com');
+    expect(user.get('phone')).toBe('01012345678');
+    expect(user.get('provider')).toBe(stored);
+    expect((await db.doc('phone_index/01012345678').get()).data()).toEqual({ uid: 'user-1' });
+  });
+
+  test('should fail with unauthenticated when there is no signed-in user', async () => {
+    await expect(handleCompleteProfile(profile, undefined)).rejects.toMatchObject({
+      code: 'unauthenticated',
+    });
+
+    expect(await docCount('users')).toBe(0);
+  });
+
+  test('should fail with the bad fields when the payload is invalid', async () => {
+    await expect(
+      handleCompleteProfile({ name: 'a', phone: '123' }, callerAuth('google.com', 'ahmed@example.com')),
+    ).rejects.toMatchObject({
+      code: 'invalid-argument',
+      details: { fields: ['name', 'phone'] },
+    });
+
+    expect(await docCount('users')).toBe(0);
+  });
+
+  test('should fail with failed-precondition when the sign-in provider is unknown', async () => {
+    await expect(
+      handleCompleteProfile(profile, callerAuth('anonymous', 'ahmed@example.com')),
+    ).rejects.toMatchObject({ code: 'failed-precondition' });
+
+    expect(await docCount('users')).toBe(0);
+  });
+
+  test('should fail with failed-precondition when the token has no email', async () => {
+    await expect(handleCompleteProfile(profile, callerAuth('apple.com'))).rejects.toMatchObject({
+      code: 'failed-precondition',
+    });
+
+    expect(await docCount('users')).toBe(0);
+  });
+
+  test('should fail with phone when the phone belongs to another user', async () => {
+    await getFirestore().doc('phone_index/01012345678').set({ uid: 'someone' });
+
+    await expect(
+      handleCompleteProfile(profile, callerAuth('google.com', 'ahmed@example.com')),
+    ).rejects.toMatchObject({ code: 'already-exists', details: { field: 'phone' } });
+
+    expect(await docCount('users')).toBe(0);
+  });
+
+  test('should fail with profile when the user already has a profile', async () => {
+    const auth = callerAuth('google.com', 'ahmed@example.com');
+    await handleCompleteProfile(profile, auth);
+
+    await expect(
+      handleCompleteProfile({ ...profile, phone: '01099999999' }, auth),
+    ).rejects.toMatchObject({ code: 'already-exists', details: { field: 'profile' } });
+
+    expect(await docCount('phone_index')).toBe(1);
+  });
+
+  test('should store the token email when the payload also sends an email', async () => {
+    await handleCompleteProfile(
+      { ...profile, email: 'attacker@example.com' },
+      callerAuth('google.com', 'ahmed@example.com'),
+    );
+
+    const user = await getFirestore().doc('users/user-1').get();
+    expect(user.get('email')).toBe('ahmed@example.com');
+  });
+
+  test('should fail with internal when saving the profile fails unexpectedly', async () => {
+    vi.mocked(saveProfileModule.saveProfile).mockRejectedValueOnce(new Error('boom'));
+
+    await expect(
+      handleCompleteProfile(profile, callerAuth('google.com', 'ahmed@example.com')),
+    ).rejects.toMatchObject({ code: 'internal', message: 'Internal error.' });
+  });
+});
````
