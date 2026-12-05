# auth-02-03 — `saveProfile` transaction

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Both callables (`createAccount` 04, `completeProfile` 05) must write `users/{uid}` + `phone_index/{phone}` together
- Two users must never end up with the same phone, even if they sign up at the same moment → one shared, atomic step

## Assumptions
- `phone` reaches `saveProfile` already validated (`parseSignup` / `parseProfile`) → safe as a document id (no `/`)
- `uid` comes from Auth (never from the payload) → safe as a document id
- `provider` is already mapped to `password` / `google` / `apple` by the caller (05 does the `google.com` → `google` map)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `runTransaction` with read-then-write | `batch` + `create()` (fails if the doc exists) | A transaction reads both docs first → can tell `phone` from `profile` and give the right `field` | Slightly more code than a batch |
| Check `profile` before `phone` | Phone first | Same user + same phone twice (retry after a lost response) must say `profile`, not "phone taken" by himself | — |
| Phone taken = doc exists (no uid compare) | Allow if `phone_index.uid == uid` | Index + user are written together, so "index has my uid but I have no profile" cannot happen | If data is ever fixed by hand, that state would say `phone` |
| Throw `HttpsError` inside the transaction | Return a result type, map in the callable | Callables already speak `HttpsError` (decision 4); a non-Firestore error stops the transaction with no retry | `saveProfile` knows the callable error format |
| `getAll(userRef, phoneRef)` | Two `tx.get` calls | One round trip, both reads before any write (required in transactions) | — |
| Tests use the Admin SDK on the emulator + REST `DELETE` to clear | `firebase-functions-test` / `@firebase/rules-unit-testing` | Same SDK as production code, no new package (B9) | Needs `emulators:exec` (no plain `vitest`) |
| Stopped the running dev emulator to free port 8080 (user OK) | Temp `--config` on other ports (as in 02-02) | User chose it | Dev emulator data gone → `npm run seed:config` after restart |

## Thinking steps
1. Why a transaction: two separate writes can interleave → two users with one phone
2. Transaction rule: all reads before writes; if another write touches the read docs, Firestore retries the callback → the checks run again on fresh data
3. Order the checks so each test case gets one clear `field`
4. `createdAt` = `FieldValue.serverTimestamp()` → server clock, not the function's
5. Mutation check: checks swapped → "same uid same phone" fails · phone check removed → "another user has the phone" fails

## Files
- `functions/src/auth/save-profile.ts` — `saveProfile(uid, profile)` + `Provider` / `ProfileData` types
- `functions/test/functions/test-env.ts` — default Admin app on the emulator + `clearFirestore()`
- `functions/test/functions/save-profile.test.ts` — 4 tests
- `functions/package.json` — script `test:functions` (auth + firestore emulators)

## Principles & patterns
- **Atomic uniqueness via an index collection** — `phone_index/{phone}` as the lock — overkill if a unique field could be enforced by the database itself (SQL `UNIQUE`)
- **Shared step, not shared callable** — both callables call one function — overkill for one caller
- **Fail with a typed reason** (`details.field`) — the app shows the right message — overkill for errors the user cannot act on

## Tests
- `should write the user and the phone index when the phone and profile are new` — fields exact + `createdAt` is a `Timestamp`
- `should fail with phone and write nothing when another user has the phone` — the core rule; checks no partial write
- `should fail with profile and write nothing when the user already has a profile` — new phone not reserved by a failed call
- `should fail with profile not phone when the same user sends the same phone again` — locks the check order
- Not tested: real concurrent calls (emulator timing is not deterministic); Firestore's retry behaviour is the SDK's job

## Quiz
1. Why can't a `batch` alone report whether the phone or the profile was the problem?
2. What does Firestore do if another write changes `phone_index/{phone}` while our transaction callback runs?
3. Why is the profile checked before the phone?
4. Why is it safe to use `phone` as a document id here, and what would break if it were not validated?
5. Why does the test clear Firestore over REST instead of deleting docs with the SDK?

## Diff

````diff
diff --git a/functions/package.json b/functions/package.json
index 3380937..d8609f1 100644
--- a/functions/package.json
+++ b/functions/package.json
@@ -11,6 +11,7 @@
     "lint": "eslint .",
     "test:unit": "node scripts/vitest.mjs run test/unit",
     "test:rules": "firebase emulators:exec --only firestore,storage \"node scripts/vitest.mjs run test/rules\"",
+    "test:functions": "firebase emulators:exec --only auth,firestore \"node scripts/vitest.mjs run test/functions\"",
     "seed:config": "node seed/seed-config.ts"
   },
   "dependencies": {
diff --git a/functions/src/auth/save-profile.ts b/functions/src/auth/save-profile.ts
new file mode 100644
index 0000000..0038f20
--- /dev/null
+++ b/functions/src/auth/save-profile.ts
@@ -0,0 +1,36 @@
+import { FieldValue, getFirestore } from 'firebase-admin/firestore';
+import { HttpsError } from 'firebase-functions/https';
+
+// Stored provider names (plan auth/02). The callables map the token's
+// sign_in_provider (`google.com`, `apple.com`) to these.
+export type Provider = 'password' | 'google' | 'apple';
+
+export interface ProfileData {
+  name: string;
+  email: string;
+  phone: string;
+  provider: Provider;
+}
+
+// Writes `phone_index/{phone}` + `users/{uid}` in one transaction, so a phone
+// can never belong to two users. `phone` must already be validated
+// (parseSignup / parseProfile): it is used as a document id.
+// The profile is checked first: the same user sending the same phone again
+// gets `profile`, not `phone`.
+export async function saveProfile(uid: string, profile: ProfileData): Promise<void> {
+  const db = getFirestore();
+  const userRef = db.doc(`users/${uid}`);
+  const phoneRef = db.doc(`phone_index/${profile.phone}`);
+
+  await db.runTransaction(async (tx) => {
+    const [userSnap, phoneSnap] = await tx.getAll(userRef, phoneRef);
+    if (userSnap.exists) {
+      throw new HttpsError('already-exists', 'Profile already exists.', { field: 'profile' });
+    }
+    if (phoneSnap.exists) {
+      throw new HttpsError('already-exists', 'Phone already in use.', { field: 'phone' });
+    }
+    tx.set(phoneRef, { uid });
+    tx.set(userRef, { ...profile, createdAt: FieldValue.serverTimestamp() });
+  });
+}
diff --git a/functions/test/functions/save-profile.test.ts b/functions/test/functions/save-profile.test.ts
new file mode 100644
index 0000000..5502c1a
--- /dev/null
+++ b/functions/test/functions/save-profile.test.ts
@@ -0,0 +1,69 @@
+import { getFirestore, Timestamp } from 'firebase-admin/firestore';
+import { beforeAll, beforeEach, describe, expect, test } from 'vitest';
+
+import { saveProfile, type ProfileData } from '../../src/auth/save-profile.js';
+import { clearFirestore, initTestApp } from './test-env.js';
+
+const profile: ProfileData = {
+  name: 'احمد علي',
+  email: 'ahmed@example.com',
+  phone: '01012345678',
+  provider: 'password',
+};
+
+beforeAll(() => {
+  initTestApp();
+});
+
+beforeEach(async () => {
+  await clearFirestore();
+});
+
+describe('saveProfile', () => {
+  test('should write the user and the phone index when the phone and profile are new', async () => {
+    await saveProfile('alice', profile);
+
+    const db = getFirestore();
+    const user = await db.doc('users/alice').get();
+    const phone = await db.doc('phone_index/01012345678').get();
+    const { createdAt, ...fields } = user.data() ?? {};
+    expect(fields).toEqual(profile);
+    expect(createdAt).toBeInstanceOf(Timestamp);
+    expect(phone.data()).toEqual({ uid: 'alice' });
+  });
+
+  test('should fail with phone and write nothing when another user has the phone', async () => {
+    await saveProfile('alice', profile);
+
+    await expect(saveProfile('bob', { ...profile, email: 'bob@example.com' })).rejects.toMatchObject({
+      code: 'already-exists',
+      details: { field: 'phone' },
+    });
+
+    const db = getFirestore();
+    expect((await db.doc('users/bob').get()).exists).toBe(false);
+    expect((await db.doc('phone_index/01012345678').get()).data()).toEqual({ uid: 'alice' });
+  });
+
+  test('should fail with profile and write nothing when the user already has a profile', async () => {
+    await saveProfile('alice', profile);
+
+    await expect(saveProfile('alice', { ...profile, phone: '01198765432' })).rejects.toMatchObject({
+      code: 'already-exists',
+      details: { field: 'profile' },
+    });
+
+    const db = getFirestore();
+    expect((await db.doc('phone_index/01198765432').get()).exists).toBe(false);
+    expect((await db.doc('users/alice').get()).get('phone')).toBe('01012345678');
+  });
+
+  test('should fail with profile not phone when the same user sends the same phone again', async () => {
+    await saveProfile('alice', profile);
+
+    await expect(saveProfile('alice', profile)).rejects.toMatchObject({
+      code: 'already-exists',
+      details: { field: 'profile' },
+    });
+  });
+});
diff --git a/functions/test/functions/test-env.ts b/functions/test/functions/test-env.ts
new file mode 100644
index 0000000..ece1847
--- /dev/null
+++ b/functions/test/functions/test-env.ts
@@ -0,0 +1,26 @@
+import { getApps, initializeApp } from 'firebase-admin/app';
+
+// Both set by `firebase emulators:exec` (npm run test:functions).
+const projectId = process.env.GCLOUD_PROJECT;
+const firestoreHost = process.env.FIRESTORE_EMULATOR_HOST;
+
+// The default Admin app, as `src/index.ts` makes it in production.
+// The Admin SDK talks to the emulators because of the *_EMULATOR_HOST variables.
+export function initTestApp(): void {
+  if (projectId === undefined || firestoreHost === undefined) {
+    throw new Error('Emulator env missing — run via `npm run test:functions`.');
+  }
+  if (getApps().length === 0) {
+    initializeApp({ projectId });
+  }
+}
+
+export async function clearFirestore(): Promise<void> {
+  const url =
+    `http://${String(firestoreHost)}/emulator/v1/projects/${String(projectId)}` +
+    '/databases/(default)/documents';
+  const response = await fetch(url, { method: 'DELETE' });
+  if (!response.ok) {
+    throw new Error(`Could not clear Firestore: ${String(response.status)}`);
+  }
+}
````
