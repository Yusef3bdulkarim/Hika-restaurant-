# auth-03-13 — Server: report every taken field

## Problem
- Email and phone both taken → the server stopped at the first one (phone) → the user fixed it, tried again, then hit the email error. One call must report every taken field
- Decision 1 of the fix round: `already-exists` uses `details.fields: [..]` (a list) in every callable, same shape as `invalid-argument`

## Assumptions
- `getUserByEmail` → `auth/invalid-email` = "not taken" (plan said any other error → `internal`). Auth can be stricter than `parseSignup`; `createUser` then reports `invalid-argument {fields: ['email']}` as before, instead of a confusing new `internal`
- Message for the pre-check is `Fields already in use.` (the client reads `details.fields`, not the message)
- `test/unit/errors.test.ts:29` keeps `{field: 'phone'}`: it only checks that `HttpsError` passes through untouched, shape does not matter, and it is not in the task's Touch list

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Check email with `getUserByEmail` **before** `createUser` | Let `createUser` fail on email, then check phone | Both checks run before any write → one answer with both fields, no Auth user created and deleted | One extra Auth read per signup |
| `Promise.all` for email + phone | Run them one after the other | Independent reads → lower latency | If one fails the whole call fails (→ `internal`), which is what we want anyway |
| Fixed order `email`, `phone` | Order of whichever check finishes first | Deterministic list → simple client mapping and stable tests | none |
| Keep the race checks (`createUser` email exists, `saveProfile` transaction) | Trust the pre-check only | Pre-check is not atomic: two signups can pass it at the same time | Two code paths report the same error, both now use `fields` |
| Rethrow unknown lookup errors → `internal` | Treat any error as "free" | A silent "free" on an Auth outage would hide real failures | The user sees a generic error during outages |

## Thinking steps
1. Why only one field? Phone checked first and threw; email only checked inside `createUser`
2. To see both, both must be read before any write → move the email check out of `createUser`
3. Reads are independent → run in parallel, then build the list in a fixed order
4. Pre-check ≠ guarantee (time-of-check vs time-of-use) → keep the atomic checks later, just change their shape
5. Edge case: Auth says `invalid-email` on lookup → that is not "taken" → let `createUser` report it as before
6. Same shape in `saveProfile` so `completeProfile` gets it for free

## Files
- `functions/src/auth/create-account.ts` — `takenFields` + `isEmailTaken` pre-check, race path → `fields`
- `functions/src/auth/save-profile.ts` — transaction errors → `{fields: ['phone']}` / `{fields: ['profile']}`
- `functions/test/functions/create-account.test.ts` — 3 updated + 4 new
- `functions/test/functions/save-profile.test.ts` — 3 updated to `fields`
- `functions/test/functions/complete-profile.test.ts` — 2 updated to `fields`

## Principles & patterns
- **Check-then-act + atomic re-check** — fast pre-check for a good UX, the real guarantee stays in `createUser` / the transaction — overkill when the write itself can return every conflict at once
- **Fail closed** — unknown lookup error → `internal`, never "free" — overkill for reads with no security or data effect
- **One error contract** — `details.fields` list everywhere → the client has one parser — overkill if only one callable existed
- **Parallel independent I/O** (`Promise.all`) — overkill when the second read depends on the first

## Tests
- `should fail with email then phone and create no Auth user when both are already used` — the main bug: both fields, fixed order, `createUser` and `saveProfile` never called
- `should fail with email and never call createUser when only the email is already used` — proves the email check moved before `createUser` (spy)
- `should fail with phone and create no Auth user when only the phone is already used` — phone only still works
- `should fail with internal and create no Auth user when the email lookup fails` — fail closed + logged code
- `should fail with email when the email is taken after the pre-check` — race path: lookup says free, `createUser` says exists → `['email']`
- `should fail with email as invalid when the email lookup rejects the email` — the `invalid-email` assumption
- Race in `saveProfile` (phone taken after pre-check) — existing test, now `fields`
- Mutations 3/3 killed: swapped order · email check removed · `invalid-email` rethrown
- Not tested: phone read failure alone → same `Promise.all` path as the email lookup failure

## Quiz
1. Why is the pre-check not enough on its own, and which two places still protect against a race?
2. What would the user see if `isEmailTaken` returned `false` for every error, during an Auth outage?
3. Why does `auth/invalid-email` on lookup return `false` instead of throwing?
4. Why must the order of `fields` be fixed, and what would break on the client if it were not?
5. When would `Promise.all` be the wrong choice here?

## Diff

````diff
diff --git a/functions/src/auth/create-account.ts b/functions/src/auth/create-account.ts
index 5f410e1..fe77d88 100644
--- a/functions/src/auth/create-account.ts
+++ b/functions/src/auth/create-account.ts
@@ -18,11 +18,12 @@ export async function handleCreateAccount(data: unknown): Promise<{ uid: string
   const { name, email, phone, password } = parsed.value;
 
   try {
-    // Cheap check so a used phone does not create (and then delete) an Auth user.
-    // saveProfile checks again inside its transaction.
-    const phoneSnap = await getFirestore().doc(`phone_index/${phone}`).get();
-    if (phoneSnap.exists) {
-      throw new HttpsError('already-exists', 'Phone already in use.', { field: 'phone' });
+    // Checked before createUser so one call reports every taken field and a used
+    // phone never creates (and then deletes) an Auth user. Not atomic with the
+    // writes: createUser and saveProfile check again (race paths).
+    const taken = await takenFields(email, phone);
+    if (taken.length > 0) {
+      throw new HttpsError('already-exists', 'Fields already in use.', { fields: taken });
     }
 
     const uid = await createAuthUser(email, password, name);
@@ -51,7 +52,7 @@ async function createAuthUser(email: string, password: string, name: string): Pr
   } catch (error) {
     const code = errorCode(error);
     if (code === 'auth/email-already-exists') {
-      throw new HttpsError('already-exists', 'Email already in use.', { field: 'email' });
+      throw new HttpsError('already-exists', 'Email already in use.', { fields: ['email'] });
     }
     // Auth can reject what parseSignup let through (stricter email rules, a password policy).
     const field = code === undefined ? undefined : AUTH_FIELD_ERRORS[code];
@@ -62,6 +63,37 @@ async function createAuthUser(email: string, password: string, name: string): Pr
   }
 }
 
+// Fixed order (email, phone) so the client always gets the same list.
+async function takenFields(email: string, phone: string): Promise<FieldKey[]> {
+  const [emailTaken, phoneSnap] = await Promise.all([
+    isEmailTaken(email),
+    getFirestore().doc(`phone_index/${phone}`).get(),
+  ]);
+  const fields: FieldKey[] = [];
+  if (emailTaken) {
+    fields.push('email');
+  }
+  if (phoneSnap.exists) {
+    fields.push('phone');
+  }
+  return fields;
+}
+
+// `auth/invalid-email` = Auth is stricter than parseSignup: not taken here,
+// createUser then reports it as `invalid-argument email`. Any other error is rethrown.
+async function isEmailTaken(email: string): Promise<boolean> {
+  try {
+    await getAuth().getUserByEmail(email);
+    return true;
+  } catch (error) {
+    const code = errorCode(error);
+    if (code === 'auth/user-not-found' || code === 'auth/invalid-email') {
+      return false;
+    }
+    throw error;
+  }
+}
+
 const AUTH_FIELD_ERRORS: Partial<Record<string, FieldKey>> = {
   'auth/invalid-email': 'email',
   'auth/invalid-password': 'password',
diff --git a/functions/src/auth/save-profile.ts b/functions/src/auth/save-profile.ts
index 0038f20..8e1842c 100644
--- a/functions/src/auth/save-profile.ts
+++ b/functions/src/auth/save-profile.ts
@@ -25,10 +25,10 @@ export async function saveProfile(uid: string, profile: ProfileData): Promise<vo
   await db.runTransaction(async (tx) => {
     const [userSnap, phoneSnap] = await tx.getAll(userRef, phoneRef);
     if (userSnap.exists) {
-      throw new HttpsError('already-exists', 'Profile already exists.', { field: 'profile' });
+      throw new HttpsError('already-exists', 'Profile already exists.', { fields: ['profile'] });
     }
     if (phoneSnap.exists) {
-      throw new HttpsError('already-exists', 'Phone already in use.', { field: 'phone' });
+      throw new HttpsError('already-exists', 'Phone already in use.', { fields: ['phone'] });
     }
     tx.set(phoneRef, { uid });
     tx.set(userRef, { ...profile, createdAt: FieldValue.serverTimestamp() });
diff --git a/functions/test/functions/complete-profile.test.ts b/functions/test/functions/complete-profile.test.ts
index 3936fb2..cd7d640 100644
--- a/functions/test/functions/complete-profile.test.ts
+++ b/functions/test/functions/complete-profile.test.ts
@@ -96,7 +96,7 @@ describe('handleCompleteProfile', () => {
 
     await expect(
       handleCompleteProfile(profile, callerAuth('google.com', 'ahmed@example.com')),
-    ).rejects.toMatchObject({ code: 'already-exists', details: { field: 'phone' } });
+    ).rejects.toMatchObject({ code: 'already-exists', details: { fields: ['phone'] } });
 
     expect(await docCount('users')).toBe(0);
   });
@@ -107,7 +107,7 @@ describe('handleCompleteProfile', () => {
 
     await expect(
       handleCompleteProfile({ ...profile, phone: '01099999999' }, auth),
-    ).rejects.toMatchObject({ code: 'already-exists', details: { field: 'profile' } });
+    ).rejects.toMatchObject({ code: 'already-exists', details: { fields: ['profile'] } });
 
     expect(await docCount('phone_index')).toBe(1);
   });
diff --git a/functions/test/functions/create-account.test.ts b/functions/test/functions/create-account.test.ts
index f071cc7..ebce9f3 100644
--- a/functions/test/functions/create-account.test.ts
+++ b/functions/test/functions/create-account.test.ts
@@ -68,18 +68,72 @@ describe('handleCreateAccount', () => {
     expect(await authUserCount()).toBe(0);
   });
 
-  test('should fail with email when the email is already used', async () => {
+  test('should fail with email and never call createUser when only the email is already used', async () => {
     await getAuth().createUser({ email: 'ahmed@example.com', password: 'other1234' });
+    const createSpy = vi.spyOn(getAuth(), 'createUser');
 
     await expect(handleCreateAccount(signup)).rejects.toMatchObject({
       code: 'already-exists',
-      details: { field: 'email' },
+      details: { fields: ['email'] },
     });
 
+    expect(createSpy).not.toHaveBeenCalled();
     expect(await authUserCount()).toBe(1);
     expect((await getFirestore().doc('phone_index/01012345678').get()).exists).toBe(false);
   });
 
+  test('should fail with email then phone and create no Auth user when both are already used', async () => {
+    await getAuth().createUser({ email: 'ahmed@example.com', password: 'other1234' });
+    await getFirestore().doc('phone_index/01012345678').set({ uid: 'someone' });
+    const createSpy = vi.spyOn(getAuth(), 'createUser');
+
+    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
+      code: 'already-exists',
+      details: { fields: ['email', 'phone'] },
+    });
+
+    expect(createSpy).not.toHaveBeenCalled();
+    expect(saveProfileModule.saveProfile).not.toHaveBeenCalled();
+    expect(await authUserCount()).toBe(1);
+  });
+
+  test('should fail with internal and create no Auth user when the email lookup fails', async () => {
+    const logSpy = vi.spyOn(logger, 'error').mockImplementation(() => undefined);
+    vi.spyOn(getAuth(), 'getUserByEmail').mockRejectedValueOnce(codedError('auth/internal-error'));
+
+    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
+      code: 'internal',
+      message: 'Internal error.',
+    });
+
+    expect(await authUserCount()).toBe(0);
+    expect(logSpy).toHaveBeenCalledWith('createAccount failed', { uid: undefined, code: 'auth/internal-error' });
+  });
+
+  test('should fail with email when the email is taken after the pre-check', async () => {
+    await getAuth().createUser({ email: 'ahmed@example.com', password: 'other1234' });
+    vi.spyOn(getAuth(), 'getUserByEmail').mockRejectedValueOnce(codedError('auth/user-not-found'));
+
+    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
+      code: 'already-exists',
+      details: { fields: ['email'] },
+    });
+
+    expect(await authUserCount()).toBe(1);
+  });
+
+  test('should fail with email as invalid when the email lookup rejects the email', async () => {
+    vi.spyOn(getAuth(), 'getUserByEmail').mockRejectedValueOnce(codedError('auth/invalid-email'));
+    vi.spyOn(getAuth(), 'createUser').mockRejectedValueOnce(codedError('auth/invalid-email'));
+
+    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
+      code: 'invalid-argument',
+      details: { fields: ['email'] },
+    });
+
+    expect(await authUserCount()).toBe(0);
+  });
+
   test('should fail with email and create no Auth user when Auth rejects the email', async () => {
     vi.spyOn(getAuth(), 'createUser').mockRejectedValueOnce(codedError('auth/invalid-email'));
 
@@ -105,12 +159,12 @@ describe('handleCreateAccount', () => {
     },
   );
 
-  test('should fail with phone and create no Auth user when the phone is already used', async () => {
+  test('should fail with phone and create no Auth user when only the phone is already used', async () => {
     await getFirestore().doc('phone_index/01012345678').set({ uid: 'someone' });
 
     await expect(handleCreateAccount(signup)).rejects.toMatchObject({
       code: 'already-exists',
-      details: { field: 'phone' },
+      details: { fields: ['phone'] },
     });
 
     // No Auth user was ever made: create + delete would also leave 0 users.
@@ -127,7 +181,7 @@ describe('handleCreateAccount', () => {
 
     await expect(handleCreateAccount(signup)).rejects.toMatchObject({
       code: 'already-exists',
-      details: { field: 'phone' },
+      details: { fields: ['phone'] },
     });
 
     expect(saveProfileModule.saveProfile).toHaveBeenCalledOnce();
diff --git a/functions/test/functions/save-profile.test.ts b/functions/test/functions/save-profile.test.ts
index 5502c1a..0415630 100644
--- a/functions/test/functions/save-profile.test.ts
+++ b/functions/test/functions/save-profile.test.ts
@@ -37,7 +37,7 @@ describe('saveProfile', () => {
 
     await expect(saveProfile('bob', { ...profile, email: 'bob@example.com' })).rejects.toMatchObject({
       code: 'already-exists',
-      details: { field: 'phone' },
+      details: { fields: ['phone'] },
     });
 
     const db = getFirestore();
@@ -50,7 +50,7 @@ describe('saveProfile', () => {
 
     await expect(saveProfile('alice', { ...profile, phone: '01198765432' })).rejects.toMatchObject({
       code: 'already-exists',
-      details: { field: 'profile' },
+      details: { fields: ['profile'] },
     });
 
     const db = getFirestore();
@@ -63,7 +63,7 @@ describe('saveProfile', () => {
 
     await expect(saveProfile('alice', profile)).rejects.toMatchObject({
       code: 'already-exists',
-      details: { field: 'profile' },
+      details: { fields: ['profile'] },
     });
   });
 });
````
