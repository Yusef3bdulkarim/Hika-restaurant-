# auth-02-02 — Rules for `users` + `phone_index`

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- `users/{uid}` was closed by the deny-all fallback → the app (03 / 07) could not read its own profile
- Open only what the app needs: a user reads their own profile, nothing else. All writes stay server-only (callables, Admin SDK)

## Assumptions
- The app only ever reads its profile by id (`doc('users/{uid}').get()` / snapshots), never by a query → `get` is enough
- Future sub-collections of `users/{uid}` (addresses, favorites…) get their own rules in their epics; until then deny-all covers them

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `allow get` (+ `list` denied) | `allow read` as written in the breakdown | Least privilege: no query on `users` at all, even one filtered to own id | A later "query own data" need must open `list` on purpose |
| `allow write: if false` on `users` | Let the client create its profile with field checks | Phone uniqueness needs `phone_index` in the same transaction → only the server can do it safely | Every profile change needs a callable (E10) |
| `phone_index` closed by the deny-all fallback, no own `match` | Explicit `match /phone_index/{phone}` with `if false` | Same effect, less rule code; a comment points to it | The intent lives in a comment + tests, not in a rule |
| Old deny-all tests moved from `users/alice` to `orders/alice` | Delete them | `users/alice` is now readable by alice → that test would be wrong; the deny-all cases are still worth keeping | — |
| Tests run with a temp `--config` on other ports when 8080 is busy | Kill the running emulator / run on it | The running emulator is the user's (manual checks); `clearFirestore` would wipe its data | One-off command, not a script |

## Thinking steps
1. List who touches each path: app reads own profile · callables write both · nobody else
2. Rules are not filters → a `list` on `users` already fails with `read` + uid check, unless the query pins the doc id
3. Pinning the id (`where('__name__', '==', 'alice')`) passes with `read` → split `read` into `get` and deny `list`
4. Check the old tests: one used `users/alice` as the "denied" example → move it to a still-closed path
5. Mutation check: `get → read`, drop the uid check, allow client writes → each breaks at least one test

## Files
- `firestore.rules` — new `match /users/{uid}` block; comment for `phone_index`
- `functions/test/rules/firestore.rules.test.ts` — `describe('users')` (9), `describe('phone_index')` (5), `seed()` helper, deny-all paths moved

## Principles & patterns
- **Least privilege** — `get` not `read`, writes closed — overkill only if the data were public (like `config`)
- **Deny by default** — new collections stay closed until a task opens them with tests
- **Mutation testing (manual)** — break the rule, see a test fail — overkill for trivial `if false` blocks with no logic

## Tests
- `should allow get on own profile when signed in` — the one thing the app needs
- `should deny get on another user profile when signed in` — catches a missing `uid` check
- `should deny get on a profile when unauthenticated` — guests have no profile access
- `should deny create / update / delete on own profile when signed in` — the client can never set its own phone or provider
- `should deny list on users collection when signed in` — no user listing
- `should deny a query on users when it is limited to own profile id` — the only test that separates `get` from `read`
- `should deny get on a sub-collection of own profile when signed in` — `{uid}` (not `{uid=**}`) does not leak to children
- `phone_index`: get / write as owner and as guest, list → all denied (phone numbers of other users must never leak)
- Not tested: field shapes on write (no client writes exist) · Storage (untouched)
- Results: 28 rules tests pass (firestore + storage), lint clean, `dart analyze` clean. `flutter test` not run: no Dart changes
- Note: `npm run test:rules` failed with "port 8080 taken" because an emulator was running; run it again after stopping that emulator

## Quiz
1. Why does `allow read: if request.auth.uid == uid` already block `collection('users').get()`, but not `where('__name__', '==', 'alice')`?
2. What would break (security-wise) if the client could create `users/{uid}` itself, even with field validation?
3. Does `match /users/{uid}` cover `users/alice/addresses/home`? What would change with `{uid=**}`?
4. Why is `withSecurityRulesDisabled` used to seed, and not the `alice` context?
5. When would an explicit `match /phone_index/{phone}` block be better than relying on the fallback?

## Diff

````diff
diff --git a/firestore.rules b/firestore.rules
--- a/firestore.rules
+++ b/firestore.rules
@@ -8,6 +8,14 @@ service cloud.firestore {
       allow write: if false;
     }
 
+    // Own profile only. Writes go through callables (Admin SDK). get, not read: no list / query.
+    match /users/{uid} {
+      allow get: if request.auth != null && request.auth.uid == uid;
+      allow list, write: if false;
+    }
+
+    // phone_index/{phone}: server only, closed by the deny-all below.
+
     match /{document=**} {
       allow read, write: if false;
     }
diff --git a/functions/test/rules/firestore.rules.test.ts b/functions/test/rules/firestore.rules.test.ts
index aa5fdaf..5ec0527 100644
--- a/functions/test/rules/firestore.rules.test.ts
+++ b/functions/test/rules/firestore.rules.test.ts
@@ -53,6 +53,115 @@ describe('firestore.rules (config)', () => {
   });
 });
 
+const aliceProfile = {
+  name: 'Alice',
+  email: 'alice@example.com',
+  phone: '01012345678',
+  provider: 'password',
+};
+
+async function seed(path: string, data: Record<string, unknown>): Promise<void> {
+  await testEnv.withSecurityRulesDisabled(async (context) => {
+    await context.firestore().doc(path).set(data);
+  });
+}
+
+describe('firestore.rules (users)', () => {
+  beforeEach(async () => {
+    await seed('users/alice', aliceProfile);
+  });
+
+  test('should allow get on own profile when signed in', async () => {
+    const db = testEnv.authenticatedContext('alice').firestore();
+
+    await assertSucceeds(db.doc('users/alice').get());
+  });
+
+  test('should deny get on another user profile when signed in', async () => {
+    const db = testEnv.authenticatedContext('bob').firestore();
+
+    await assertFails(db.doc('users/alice').get());
+  });
+
+  test('should deny get on a profile when unauthenticated', async () => {
+    const db = testEnv.unauthenticatedContext().firestore();
+
+    await assertFails(db.doc('users/alice').get());
+  });
+
+  test('should deny create on own profile when signed in', async () => {
+    const db = testEnv.authenticatedContext('bob').firestore();
+
+    await assertFails(db.doc('users/bob').set({ ...aliceProfile, name: 'Bob' }));
+  });
+
+  test('should deny update on own profile when signed in', async () => {
+    const db = testEnv.authenticatedContext('alice').firestore();
+
+    await assertFails(db.doc('users/alice').update({ phone: '01099999999' }));
+  });
+
+  test('should deny delete on own profile when signed in', async () => {
+    const db = testEnv.authenticatedContext('alice').firestore();
+
+    await assertFails(db.doc('users/alice').delete());
+  });
+
+  test('should deny list on users collection when signed in', async () => {
+    const db = testEnv.authenticatedContext('alice').firestore();
+
+    await assertFails(db.collection('users').get());
+  });
+
+  test('should deny a query on users when it is limited to own profile id', async () => {
+    const db = testEnv.authenticatedContext('alice').firestore();
+
+    await assertFails(db.collection('users').where('__name__', '==', 'alice').get());
+  });
+
+  test('should deny get on a sub-collection of own profile when signed in', async () => {
+    const db = testEnv.authenticatedContext('alice').firestore();
+
+    await assertFails(db.doc('users/alice/addresses/home').get());
+  });
+});
+
+describe('firestore.rules (phone_index)', () => {
+  beforeEach(async () => {
+    await seed(`phone_index/${aliceProfile.phone}`, { uid: 'alice' });
+  });
+
+  test('should deny get on own phone entry when signed in', async () => {
+    const db = testEnv.authenticatedContext('alice').firestore();
+
+    await assertFails(db.doc(`phone_index/${aliceProfile.phone}`).get());
+  });
+
+  test('should deny get on a phone entry when unauthenticated', async () => {
+    const db = testEnv.unauthenticatedContext().firestore();
+
+    await assertFails(db.doc(`phone_index/${aliceProfile.phone}`).get());
+  });
+
+  test('should deny write on own phone entry when signed in', async () => {
+    const db = testEnv.authenticatedContext('alice').firestore();
+
+    await assertFails(db.doc(`phone_index/${aliceProfile.phone}`).set({ uid: 'alice' }));
+  });
+
+  test('should deny write on a phone entry when unauthenticated', async () => {
+    const db = testEnv.unauthenticatedContext().firestore();
+
+    await assertFails(db.doc('phone_index/01099999999').set({ uid: 'mallory' }));
+  });
+
+  test('should deny list on phone_index when signed in', async () => {
+    const db = testEnv.authenticatedContext('alice').firestore();
+
+    await assertFails(db.collection('phone_index').get());
+  });
+});
+
 describe('firestore.rules (deny-all)', () => {
   test('should deny read when user is unauthenticated', async () => {
     const db = testEnv.unauthenticatedContext().firestore();
@@ -63,19 +172,19 @@ describe('firestore.rules (deny-all)', () => {
   test('should deny read when user is authenticated', async () => {
     const db = testEnv.authenticatedContext('alice').firestore();
 
-    await assertFails(db.doc('users/alice').get());
+    await assertFails(db.doc('orders/alice').get());
   });
 
   test('should deny write when user is authenticated', async () => {
     const db = testEnv.authenticatedContext('alice').firestore();
 
-    await assertFails(db.doc('users/alice').set({ name: 'Alice' }));
+    await assertFails(db.doc('orders/alice').set({ name: 'Alice' }));
   });
 
   test('should deny write when user is unauthenticated', async () => {
     const db = testEnv.unauthenticatedContext().firestore();
 
-    await assertFails(db.doc('users/alice').set({ name: 'Alice' }));
+    await assertFails(db.doc('orders/alice').set({ name: 'Alice' }));
   });
 
   test('should deny list when user is authenticated', async () => {
````
