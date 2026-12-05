# auth-02-04 — `createAccount` callable

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Email sign-up must make an Auth user and the profile (`users` + `phone_index`) together
- Auth is outside Firestore transactions → if the profile step fails, the new Auth user must be removed again (plan decision 1)

## Assumptions
- `parseSignup` already enforces the password rule, so a weak password reaches `createUser` only if the rules differ (then it would come back as `internal`)
- The log for an unknown error has no uid (it can happen before the user exists) → error code only (B8)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Auth first, then `saveProfile`, delete on failure | Profile first, then Auth | `saveProfile` needs the uid, which only Auth gives | A crash between the two steps leaves an Auth user with no profile → app sends it to complete-profile (05) |
| Phone pre-check before `createUser` | Rely only on the transaction | Most "phone taken" cases make no Auth user at all (no create + delete) | One extra read; the transaction still checks again (race) |
| Map `auth/email-already-exists` → `already-exists {field: 'email'}` | Generic error | The app shows the right field message | Tells callers an email is registered (B6, accepted) |
| Failed `deleteUser` → log + keep the original error | Throw the delete error | The user cares why sign-up failed, not the cleanup | An orphan Auth user may remain (handled by 05) |
| `toHttpsError`: `HttpsError` passes, anything else → `internal` | Send raw error text | No internal details leak to the client | Debugging needs the logs |
| `handleCreateAccount(data)` separate from `onCall` | Logic inside `onCall` | Tests call the handler directly on the emulators | One thin wrapper in `index.ts` |
| Race test wraps the real `saveProfile` with `vi.mock` and seeds the phone just before it | Call `saveProfile` directly | Goes through the real callable path, then the real transaction | Test knows the module path |
| Added `clearAuth()` to `test-env.ts` (not in the Touch list) | Unique emails per test | Each test starts from an empty Auth emulator | One file outside the list |

## Thinking steps
1. List each failure and where it can happen: payload · phone · email · profile write · cleanup
2. Fail early on cheap checks (payload, phone) before making anything that needs undoing
3. Undo (compensate) only what this call made: the Auth user, and only after `createUser` succeeded
4. One outer `catch` turns every error into an `HttpsError`
5. Mutation check: no delete → 2 tests fail · no email map → 1 fails · no pre-check → **survived** (create + delete also leaves 0 users) → test now also checks `saveProfile` was never called → fails

## Files
- `functions/src/auth/create-account.ts` — `handleCreateAccount` + helpers
- `functions/src/index.ts` — exports `createAccount` (`onCall`, `europe-west1`)
- `functions/test/functions/test-env.ts` — `clearAuth()` via the Auth emulator REST endpoint
- `functions/test/functions/create-account.test.ts` — 6 tests

## Principles & patterns
- **Compensating action (mini saga)** — delete the Auth user when the profile fails — overkill when all steps share one transaction
- **Fail fast on cheap checks** — payload + phone before `createUser` — overkill if the check costs as much as the action
- **Error boundary** — one place maps errors to `HttpsError` — overkill for a function with a single error

## Tests
- `should create the Auth user and both docs when the payload is valid` — the happy path end to end
- `should fail with the bad fields and create no Auth user when the payload is invalid` — `details.fields` lists each bad field
- `should fail with email when the email is already used` — email map + no phone reserved
- `should fail with phone and create no Auth user when the phone is already used` — pre-check; `saveProfile` not called proves no Auth user was made
- `should delete the new Auth user when the phone is taken after the pre-check` — the race, compensation runs
- `should fail with internal and delete the Auth user when saving the profile fails unexpectedly` — unknown errors hidden + cleanup
- Not tested: `deleteUser` itself failing (only a log line; would need to stub the Admin SDK)
- Emulator check: `firebase emulators:exec --only functions` → `europe-west1-createAccount` initialized

## Quiz
1. Why can't `createUser` and `saveProfile` run in one transaction?
2. Without the pre-check the user count after a "phone taken" call is still 0 — why, and how does the test tell the cases apart?
3. Why is a failed `deleteUser` logged and not thrown?
4. What does the client see for an unexpected `Error('boom')`, and why not the message?
5. What state is left if the function crashes right after `createUser`, and which task handles it?

## Diff

````diff
diff --git a/functions/src/auth/create-account.ts b/functions/src/auth/create-account.ts
new file mode 100644
index 0000000..ea0647f
--- /dev/null
+++ b/functions/src/auth/create-account.ts
@@ -0,0 +1,76 @@
+import { getAuth } from 'firebase-admin/auth';
+import { getFirestore } from 'firebase-admin/firestore';
+import { logger } from 'firebase-functions';
+import { HttpsError } from 'firebase-functions/https';
+
+import { saveProfile } from './save-profile.js';
+import { parseSignup } from './validators.js';
+
+// Email sign-up (plan auth/02, decision 1): Auth first, then the profile.
+// Auth is not part of a Firestore transaction, so a failed profile write
+// deletes the new Auth user again. Logs hold the uid and error code only (B8).
+export async function handleCreateAccount(data: unknown): Promise<{ uid: string }> {
+  const parsed = parseSignup(data);
+  if (!parsed.ok) {
+    throw new HttpsError('invalid-argument', 'Invalid fields.', { fields: parsed.fields });
+  }
+  const { name, email, phone, password } = parsed.value;
+
+  try {
+    // Cheap check so a used phone does not create (and then delete) an Auth user.
+    // saveProfile checks again inside its transaction.
+    const phoneSnap = await getFirestore().doc(`phone_index/${phone}`).get();
+    if (phoneSnap.exists) {
+      throw new HttpsError('already-exists', 'Phone already in use.', { field: 'phone' });
+    }
+
+    const uid = await createAuthUser(email, password, name);
+    try {
+      await saveProfile(uid, { name, email, phone, provider: 'password' });
+    } catch (error) {
+      await deleteAuthUser(uid);
+      throw error;
+    }
+    return { uid };
+  } catch (error) {
+    throw toHttpsError(error);
+  }
+}
+
+async function createAuthUser(email: string, password: string, name: string): Promise<string> {
+  try {
+    const user = await getAuth().createUser({ email, password, displayName: name });
+    return user.uid;
+  } catch (error) {
+    if (errorCode(error) === 'auth/email-already-exists') {
+      throw new HttpsError('already-exists', 'Email already in use.', { field: 'email' });
+    }
+    throw error;
+  }
+}
+
+// A failed delete leaves an Auth user with no profile: the app sends that user
+// to complete-profile (plan auth/02, decision 1). The original error still goes out.
+async function deleteAuthUser(uid: string): Promise<void> {
+  try {
+    await getAuth().deleteUser(uid);
+  } catch (error) {
+    logger.error('createAccount: could not delete Auth user', { uid, code: errorCode(error) });
+  }
+}
+
+// HttpsError passes through; anything else becomes `internal` with no raw text.
+function toHttpsError(error: unknown): HttpsError {
+  if (error instanceof HttpsError) {
+    return error;
+  }
+  logger.error('createAccount failed', { code: errorCode(error) });
+  return new HttpsError('internal', 'Internal error.');
+}
+
+function errorCode(error: unknown): string | undefined {
+  if (typeof error === 'object' && error !== null && 'code' in error) {
+    return String(error.code);
+  }
+  return undefined;
+}
diff --git a/functions/src/index.ts b/functions/src/index.ts
index 3adf9fe..a5bf93a 100644
--- a/functions/src/index.ts
+++ b/functions/src/index.ts
@@ -1,4 +1,12 @@
 import { initializeApp } from 'firebase-admin/app';
+import { onCall } from 'firebase-functions/https';
+
+import { handleCreateAccount } from './auth/create-account.js';
 
 // Admin SDK for all functions. Functions are exported from here as epics add them.
 initializeApp();
+
+// Region = Firestore location (plan auth/02, B1).
+export const createAccount = onCall({ region: 'europe-west1' }, (request) =>
+  handleCreateAccount(request.data),
+);
diff --git a/functions/test/functions/create-account.test.ts b/functions/test/functions/create-account.test.ts
new file mode 100644
index 0000000..03f29fc
--- /dev/null
+++ b/functions/test/functions/create-account.test.ts
@@ -0,0 +1,109 @@
+import { getAuth } from 'firebase-admin/auth';
+import { getFirestore } from 'firebase-admin/firestore';
+import { beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';
+
+import { handleCreateAccount } from '../../src/auth/create-account.js';
+import * as saveProfileModule from '../../src/auth/save-profile.js';
+import { clearAuth, clearFirestore, initTestApp } from './test-env.js';
+
+// Real saveProfile by default; one test seeds the phone right before it runs.
+vi.mock('../../src/auth/save-profile.js', async (importOriginal) => {
+  const actual = await importOriginal<typeof saveProfileModule>();
+  return { ...actual, saveProfile: vi.fn(actual.saveProfile) };
+});
+
+const signup = {
+  name: 'احمد علي',
+  email: 'ahmed@example.com',
+  phone: '01012345678',
+  password: 'secret123',
+};
+
+async function authUserCount(): Promise<number> {
+  return (await getAuth().listUsers()).users.length;
+}
+
+beforeAll(() => {
+  initTestApp();
+});
+
+beforeEach(async () => {
+  vi.mocked(saveProfileModule.saveProfile).mockClear();
+  await Promise.all([clearFirestore(), clearAuth()]);
+});
+
+describe('handleCreateAccount', () => {
+  test('should create the Auth user and both docs when the payload is valid', async () => {
+    const { uid } = await handleCreateAccount(signup);
+
+    const user = await getAuth().getUser(uid);
+    expect(user.email).toBe('ahmed@example.com');
+    expect(user.displayName).toBe('احمد علي');
+    const db = getFirestore();
+    const profile = await db.doc(`users/${uid}`).get();
+    expect(profile.get('provider')).toBe('password');
+    expect(profile.get('phone')).toBe('01012345678');
+    expect((await db.doc('phone_index/01012345678').get()).data()).toEqual({ uid });
+  });
+
+  test('should fail with the bad fields and create no Auth user when the payload is invalid', async () => {
+    await expect(handleCreateAccount({ ...signup, name: 'a', password: 'short' })).rejects.toMatchObject({
+      code: 'invalid-argument',
+      details: { fields: ['name', 'password'] },
+    });
+
+    expect(await authUserCount()).toBe(0);
+  });
+
+  test('should fail with email when the email is already used', async () => {
+    await getAuth().createUser({ email: 'ahmed@example.com', password: 'other1234' });
+
+    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
+      code: 'already-exists',
+      details: { field: 'email' },
+    });
+
+    expect(await authUserCount()).toBe(1);
+    expect((await getFirestore().doc('phone_index/01012345678').get()).exists).toBe(false);
+  });
+
+  test('should fail with phone and create no Auth user when the phone is already used', async () => {
+    await getFirestore().doc('phone_index/01012345678').set({ uid: 'someone' });
+
+    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
+      code: 'already-exists',
+      details: { field: 'phone' },
+    });
+
+    // No Auth user was ever made: create + delete would also leave 0 users.
+    expect(saveProfileModule.saveProfile).not.toHaveBeenCalled();
+    expect(await authUserCount()).toBe(0);
+  });
+
+  test('should delete the new Auth user when the phone is taken after the pre-check', async () => {
+    const actual = await vi.importActual<typeof saveProfileModule>('../../src/auth/save-profile.js');
+    vi.mocked(saveProfileModule.saveProfile).mockImplementationOnce(async (uid, profile) => {
+      await getFirestore().doc(`phone_index/${profile.phone}`).set({ uid: 'someone' });
+      return actual.saveProfile(uid, profile);
+    });
+
+    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
+      code: 'already-exists',
+      details: { field: 'phone' },
+    });
+
+    expect(saveProfileModule.saveProfile).toHaveBeenCalledOnce();
+    expect(await authUserCount()).toBe(0);
+  });
+
+  test('should fail with internal and delete the Auth user when saving the profile fails unexpectedly', async () => {
+    vi.mocked(saveProfileModule.saveProfile).mockRejectedValueOnce(new Error('boom'));
+
+    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
+      code: 'internal',
+      message: 'Internal error.',
+    });
+
+    expect(await authUserCount()).toBe(0);
+  });
+});
diff --git a/functions/test/functions/test-env.ts b/functions/test/functions/test-env.ts
index ece1847..553d99e 100644
--- a/functions/test/functions/test-env.ts
+++ b/functions/test/functions/test-env.ts
@@ -24,3 +24,15 @@ export async function clearFirestore(): Promise<void> {
     throw new Error(`Could not clear Firestore: ${String(response.status)}`);
   }
 }
+
+export async function clearAuth(): Promise<void> {
+  const authHost = process.env.FIREBASE_AUTH_EMULATOR_HOST;
+  if (authHost === undefined) {
+    throw new Error('Auth emulator env missing — run via `npm run test:functions`.');
+  }
+  const url = `http://${authHost}/emulator/v1/projects/${String(projectId)}/accounts`;
+  const response = await fetch(url, { method: 'DELETE' });
+  if (!response.ok) {
+    throw new Error(`Could not clear Auth: ${String(response.status)}`);
+  }
+}
````
