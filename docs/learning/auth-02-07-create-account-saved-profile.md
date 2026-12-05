# auth-02-07 — `createAccount` keeps a saved profile + uid in logs

## Problem
- F1: the profile commit can succeed but look failed (lost response, or a retry that sees `already-exists profile`) → `createAccount` deleted the Auth user → `users` + `phone_index` orphaned, phone locked
- F6: the inner-catch log had no uid · F7: test gaps (delete failure, stored name / email, email normalize)

## Assumptions
- Only this call can write `users/{uid}` for a uid it created a moment ago → a stored profile means the sign-up worked
- A failed read of `users/{uid}` = unknown state → keep today's behavior (delete + original error)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Re-read `users/{uid}` in the inner catch | Retry `saveProfile` · never delete · idempotency key from the client | One cheap read answers "did the write land?" exactly | 1 extra read, only on the failure path |
| Read fails → `false` (delete) + log `{uid, code}` | Throw the read error · keep the user | Original error is the real cause; same as before the fix | Rare case can still orphan docs (logged with uid) |
| Inner catch throws `toHttpsError(error, { fn, uid })` | Rethrow raw, let outer catch log | Outer catch has no uid; `HttpsError` passes through the outer one, so 1 log line | Same helper called in 2 places |
| Write-then-throw test wraps the real `saveProfile` | Seed the doc by hand then reject | Proves the real transaction wrote both docs, then the "lost response" | Uses `vi.importActual` |
| `afterEach(vi.restoreAllMocks)` | Restore each spy by hand | `logger` / `deleteUser` spies cannot leak into the next test | Comment needed: the module `vi.fn` stays |

## Thinking steps
1. Where can "success looks like failure" happen → only after `createUser`, inside the profile write
2. What tells the truth → the doc itself, not the error
3. What if the check fails too → fall back to the old path, never hide the original error
4. Log uid at the place it exists (inner catch), not the outer one
5. Mutations: remove the read → write-then-throw test fails · remove `uid` → log test fails

## Files
- `functions/src/auth/create-account.ts` — `profileExists(uid)` + inner catch uses it, uid in the error log
- `functions/test/functions/create-account.test.ts` — `codedError` helper, `afterEach` restore, 4 new tests, success test checks name + email

## Principles & patterns
- **Check state, not the error** — the error says "maybe failed", the doc says what happened — overkill when the write is idempotent and can simply be retried
- **Compensating action (saga-lite)** — Auth + Firestore have no shared transaction, so undo = delete the Auth user — overkill if both lived in one transaction
- **Original error wins** — cleanup failures are logged, never thrown over the cause
- **Mutation testing by hand** — break the line, see a test fail, restore — overkill for trivial getters

## Tests
- `should store the email trimmed and lower-cased when it has capitals and spaces` — normalize reaches Auth and `users`, end to end
- `should return the uid and keep the Auth user when the profile is saved but the save still throws` — F1 itself; killed the "no read" mutation
- `should log the uid when saving the profile fails after the Auth user exists` — F6; killed the "no uid" mutation
- `should rethrow the original error when deleting the Auth user fails` — client gets `internal`, Auth user stays, log holds `{uid, code}` only
- Not tested: `profileExists` read failing — the emulator cannot make one `doc().get()` fail without mocking `getFirestore` for the whole call; the path is 3 lines, same as `deleteAuthUser`

## Quiz
1. Why is it safe to treat an existing `users/{uid}` as success here, but not in `completeProfile`?
2. If the re-read fails, why delete instead of keeping the Auth user?
3. Why does the inner catch log once and not twice when its `HttpsError` reaches the outer catch?
4. What would `vi.restoreAllMocks()` do to the `saveProfile` `vi.fn` from `vi.mock`, and why does the test file still call `mockClear()`?
5. Name one way to make the "read fails" path testable, and its cost

## Diff

````diff
diff --git a/functions/src/auth/create-account.ts b/functions/src/auth/create-account.ts
index 07871b3..414c673 100644
--- a/functions/src/auth/create-account.ts
+++ b/functions/src/auth/create-account.ts
@@ -29,8 +29,14 @@ export async function handleCreateAccount(data: unknown): Promise<{ uid: string
     try {
       await saveProfile(uid, { name, email, phone, provider: 'password' });
     } catch (error) {
+      // The write can succeed and still look failed (lost response, or a retry
+      // that sees `already-exists profile`). Only this call writes this new uid,
+      // so a stored profile means the sign-up worked: keep the Auth user.
+      if (await profileExists(uid)) {
+        return { uid };
+      }
       await deleteAuthUser(uid);
-      throw error;
+      throw toHttpsError(error, { fn: 'createAccount', uid });
     }
     return { uid };
   } catch (error) {
@@ -50,6 +56,16 @@ async function createAuthUser(email: string, password: string, name: string): Pr
   }
 }
 
+// A failed read leaves the state unknown: the caller deletes and the original error wins.
+async function profileExists(uid: string): Promise<boolean> {
+  try {
+    return (await getFirestore().doc(`users/${uid}`).get()).exists;
+  } catch (error) {
+    logger.error('createAccount: could not read profile', { uid, code: errorCode(error) });
+    return false;
+  }
+}
+
 // A failed delete leaves an Auth user with no profile: the app sends that user
 // to complete-profile (plan auth/02, decision 1). The original error still goes out.
 async function deleteAuthUser(uid: string): Promise<void> {
diff --git a/functions/test/functions/create-account.test.ts b/functions/test/functions/create-account.test.ts
index 03f29fc..5153826 100644
--- a/functions/test/functions/create-account.test.ts
+++ b/functions/test/functions/create-account.test.ts
@@ -1,6 +1,7 @@
 import { getAuth } from 'firebase-admin/auth';
 import { getFirestore } from 'firebase-admin/firestore';
-import { beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';
+import { logger } from 'firebase-functions';
+import { afterEach, beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';
 
 import { handleCreateAccount } from '../../src/auth/create-account.js';
 import * as saveProfileModule from '../../src/auth/save-profile.js';
@@ -32,6 +33,16 @@ beforeEach(async () => {
   await Promise.all([clearFirestore(), clearAuth()]);
 });
 
+// Only vi.spyOn mocks are restored: the saveProfile vi.fn stays in place.
+afterEach(() => {
+  vi.restoreAllMocks();
+});
+
+// An error with a code, as the Admin SDK throws.
+function codedError(code: string): Error {
+  return Object.assign(new Error('raw text'), { code });
+}
+
 describe('handleCreateAccount', () => {
   test('should create the Auth user and both docs when the payload is valid', async () => {
     const { uid } = await handleCreateAccount(signup);
@@ -41,6 +52,8 @@ describe('handleCreateAccount', () => {
     expect(user.displayName).toBe('احمد علي');
     const db = getFirestore();
     const profile = await db.doc(`users/${uid}`).get();
+    expect(profile.get('name')).toBe('احمد علي');
+    expect(profile.get('email')).toBe('ahmed@example.com');
     expect(profile.get('provider')).toBe('password');
     expect(profile.get('phone')).toBe('01012345678');
     expect((await db.doc('phone_index/01012345678').get()).data()).toEqual({ uid });
@@ -106,4 +119,55 @@ describe('handleCreateAccount', () => {
 
     expect(await authUserCount()).toBe(0);
   });
+
+  test('should store the email trimmed and lower-cased when it has capitals and spaces', async () => {
+    const { uid } = await handleCreateAccount({ ...signup, email: '  Ahmed@Example.COM ' });
+
+    expect((await getAuth().getUser(uid)).email).toBe('ahmed@example.com');
+    expect((await getFirestore().doc(`users/${uid}`).get()).get('email')).toBe('ahmed@example.com');
+  });
+
+  test('should return the uid and keep the Auth user when the profile is saved but the save still throws', async () => {
+    const actual = await vi.importActual<typeof saveProfileModule>('../../src/auth/save-profile.js');
+    vi.mocked(saveProfileModule.saveProfile).mockImplementationOnce(async (uid, profile) => {
+      await actual.saveProfile(uid, profile);
+      throw new Error('lost response');
+    });
+
+    const { uid } = await handleCreateAccount(signup);
+
+    expect((await getAuth().getUser(uid)).email).toBe('ahmed@example.com');
+    expect((await getFirestore().doc(`users/${uid}`).get()).exists).toBe(true);
+  });
+
+  test('should log the uid when saving the profile fails after the Auth user exists', async () => {
+    const logSpy = vi.spyOn(logger, 'error').mockImplementation(() => undefined);
+    let savedUid = '';
+    vi.mocked(saveProfileModule.saveProfile).mockImplementationOnce((uid) => {
+      savedUid = uid;
+      return Promise.reject(codedError('aborted'));
+    });
+
+    await expect(handleCreateAccount(signup)).rejects.toMatchObject({ code: 'internal' });
+
+    expect(logSpy).toHaveBeenCalledWith('createAccount failed', { uid: savedUid, code: 'aborted' });
+  });
+
+  test('should rethrow the original error when deleting the Auth user fails', async () => {
+    const logSpy = vi.spyOn(logger, 'error').mockImplementation(() => undefined);
+    vi.spyOn(getAuth(), 'deleteUser').mockRejectedValueOnce(codedError('auth/internal-error'));
+    vi.mocked(saveProfileModule.saveProfile).mockRejectedValueOnce(codedError('aborted'));
+
+    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
+      code: 'internal',
+      message: 'Internal error.',
+    });
+
+    const { users } = await getAuth().listUsers();
+    expect(users).toHaveLength(1);
+    expect(logSpy).toHaveBeenCalledWith('createAccount: could not delete Auth user', {
+      uid: users[0].uid,
+      code: 'auth/internal-error',
+    });
+  });
 });
````
