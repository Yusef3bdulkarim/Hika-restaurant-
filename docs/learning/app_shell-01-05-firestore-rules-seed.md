# app_shell-01-05 — Firestore rules + seed data

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- `config/{docId}` collection was blocked by the deny-all baseline — the app can't read `AppConfig`
- No seed data for local emulator testing

## Assumptions
- `config` collection is fully public read (no auth needed) — the app reads it before sign-in (splash gate)
- Write is always denied — config is managed via Firebase Console or admin scripts, never from the client
- Seed script connects to the emulator on `localhost:8080` — matches `firebase.json` emulator config
- Node 24 runs `.ts` files directly (type stripping enabled by default since Node 23.6)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `allow read: if true` on the whole `config` collection, not just `config/app` | Restrict to `config/app` only | Other config docs may come later (e.g. feature flags); collection-level read is still harmless since write is denied | Slightly broader than needed today, but avoids a rules change per new config doc |
| Seed script as a standalone TS file run with `node` | Firebase CLI `--import` / `--export` for emulator data dumps | A script is explicit and version-controlled; import/export dumps are opaque binary | Must run manually while emulator is up |
| `firebase-admin` for seeding | `@firebase/firestore` (client SDK) | Admin SDK bypasses rules, so seed always works regardless of rule state | Different SDK than the client — but seed is an admin operation |

## Thinking steps
1. The deny-all baseline blocks everything — need to carve out `config/{docId}` above the wildcard
2. Order matters in Firestore rules: specific match before the wildcard so it takes priority
3. Five tests: read (unauth + auth), write (unauth + auth), list (unauth) — covers the read/write/list surface
4. Seed script uses Admin SDK to bypass rules and write directly to `config/app` on the emulator
5. Added `seed` to `tsconfig.json` include so the script gets type-checked

## Files
- `firestore.rules` — added `config/{docId}` read rule before the deny-all wildcard
- `functions/test/rules/firestore.rules.test.ts` — 5 new tests for config collection access
- `functions/seed/seed-config.ts` — writes the 5 AppConfig fields to `config/app` on the emulator
- `functions/package.json` — added `seed:config` npm script
- `functions/tsconfig.json` — added `seed` to the include list for type-checking

## Principles & patterns
- **Defense in depth (deny-all baseline + explicit allowlist)** — each epic opens only its paths, so a missing rule = denied — overkill for a personal project, but it catches mistakes early
- **Rule ordering** — Firestore evaluates rules top-down within the same nesting; the specific `config/{docId}` match overrides the wildcard — would be overkill if you only had one collection

## Tests
- `should allow read on config/app when unauthenticated` — proves the app can read config without signing in (splash gate scenario)
- `should allow read on config/app when authenticated` — proves config is still readable after sign-in
- `should deny write on config/app when unauthenticated` — proves clients can't tamper with config
- `should deny write on config/app when authenticated` — proves even signed-in users can't modify config
- `should allow list on config collection when unauthenticated` — proves collection queries work (e.g. for future multi-doc config)
- Existing 9 deny-all tests still pass — proves the wildcard still blocks everything else

## Quiz
1. لو حطيت الـ `config/{docId}` match **بعد** الـ `{document=**}` wildcard بدل قبله، هل الـ read هيشتغل ولا لأ ولليه?
2. الـ seed script بيستخدم Admin SDK مش Client SDK — ايه الفرق العملي لما نيجي نكتب data في الـ emulator?
3. ليه الـ `allow write: if false` مكتوب صريح في الـ config rule مع إن الـ wildcard أصلا بيرفض الكتابة?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Same as the task commit. -->

````diff
diff --git a/firestore.rules b/firestore.rules
index 4291a68..29420cb 100644
--- a/firestore.rules
+++ b/firestore.rules
@@ -3,6 +3,11 @@ rules_version = '2';
 // Deny-all baseline. Each epic opens only the paths it needs, with Rules tests.
 service cloud.firestore {
   match /databases/{database}/documents {
+    match /config/{docId} {
+      allow read: if true;
+      allow write: if false;
+    }
+
     match /{document=**} {
       allow read, write: if false;
     }
diff --git a/functions/package.json b/functions/package.json
index 9409fbb..ccb0fe1 100644
--- a/functions/package.json
+++ b/functions/package.json
@@ -9,7 +9,8 @@
   "scripts": {
     "build": "tsc -p tsconfig.build.json",
     "lint": "eslint .",
-    "test:rules": "firebase emulators:exec --only firestore,storage \"node scripts/vitest.mjs run test/rules\""
+    "test:rules": "firebase emulators:exec --only firestore,storage \"node scripts/vitest.mjs run test/rules\"",
+    "seed:config": "node seed/seed-config.ts"
   },
   "dependencies": {
     "firebase-admin": "^14.5.1",
diff --git a/functions/seed/seed-config.ts b/functions/seed/seed-config.ts
new file mode 100644
index 0000000..41ad0f3
--- /dev/null
+++ b/functions/seed/seed-config.ts
@@ -0,0 +1,20 @@
+import { initializeApp } from 'firebase-admin/app';
+import { getFirestore } from 'firebase-admin/firestore';
+import console from 'node:console';
+import process from 'node:process';
+
+const app = initializeApp({ projectId: 'hika-dev-3fb2e' });
+const db = getFirestore(app);
+db.settings({ host: 'localhost:8080', ssl: false });
+
+const configData = {
+  minSupportedVersion: '1.0.0',
+  latestVersion: '1.0.0',
+  isUnderMaintenance: false,
+  maintenanceMessage: null,
+  maintenanceReturnTime: null,
+};
+
+await db.doc('config/app').set(configData);
+console.log('Seeded config/app:', configData);
+process.exit(0);
diff --git a/functions/test/rules/firestore.rules.test.ts b/functions/test/rules/firestore.rules.test.ts
index 948db22..aa5fdaf 100644
--- a/functions/test/rules/firestore.rules.test.ts
+++ b/functions/test/rules/firestore.rules.test.ts
@@ -1,5 +1,6 @@
 import {
   assertFails,
+  assertSucceeds,
   type RulesTestEnvironment,
 } from '@firebase/rules-unit-testing';
 import { afterAll, beforeAll, beforeEach, describe, test } from 'vitest';
@@ -20,6 +21,38 @@ afterAll(async () => {
   await testEnv.cleanup();
 });
 
+describe('firestore.rules (config)', () => {
+  test('should allow read on config/app when unauthenticated', async () => {
+    const db = testEnv.unauthenticatedContext().firestore();
+
+    await assertSucceeds(db.doc('config/app').get());
+  });
+
+  test('should allow read on config/app when authenticated', async () => {
+    const db = testEnv.authenticatedContext('alice').firestore();
+
+    await assertSucceeds(db.doc('config/app').get());
+  });
+
+  test('should deny write on config/app when unauthenticated', async () => {
+    const db = testEnv.unauthenticatedContext().firestore();
+
+    await assertFails(db.doc('config/app').set({ isUnderMaintenance: true }));
+  });
+
+  test('should deny write on config/app when authenticated', async () => {
+    const db = testEnv.authenticatedContext('alice').firestore();
+
+    await assertFails(db.doc('config/app').set({ isUnderMaintenance: true }));
+  });
+
+  test('should allow list on config collection when unauthenticated', async () => {
+    const db = testEnv.unauthenticatedContext().firestore();
+
+    await assertSucceeds(db.collection('config').get());
+  });
+});
+
 describe('firestore.rules (deny-all)', () => {
   test('should deny read when user is unauthenticated', async () => {
     const db = testEnv.unauthenticatedContext().firestore();
diff --git a/functions/tsconfig.json b/functions/tsconfig.json
index 0639332..98308ed 100644
--- a/functions/tsconfig.json
+++ b/functions/tsconfig.json
@@ -12,5 +12,5 @@
     "skipLibCheck": true,
     "noEmit": true
   },
-  "include": ["src", "test", "vitest.config.ts"]
+  "include": ["src", "test", "seed", "vitest.config.ts"]
 }
````
