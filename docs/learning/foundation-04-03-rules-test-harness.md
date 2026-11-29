# foundation-04-03 — Rules test harness (deny-all tests)

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Security Rules are the app's real security layer (architecture D1). Every Rules change must be proven by tests on the emulator, starting with the deny-all baseline.

## Assumptions
- Only `test:rules` script now; a plain `test` script (unit tests) comes with the first function in E5 — no script with nothing to run.
- Tests use the project id from `GCLOUD_PROJECT` (set by `firebase emulators:exec` = `.firebaserc` default) — matches `singleProjectMode`.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `@firebase/rules-unit-testing` + Vitest, run inside `firebase emulators:exec` | Start emulators by hand, then run tests | One command starts emulators, runs tests, stops everything | ~20 s startup per run |
| npm `overrides`: `@firebase/firestore` → `@grpc/grpc-js ^1.14.7` | Ignore audit; `npm audit fix --force` | `firebase` 13.4.0 pins `grpc-js` 1.9.16 (2 high advisories: GHSA-m9gg-hp2v-232j, GHSA-f596-whhp-79r4). Override → 0 vulnerabilities, tests pass | Override must be removed when `firebase` ships a fixed version |
| `tsconfig.json` (editor/lint/tests, `noEmit`, `skipLibCheck`) + `tsconfig.build.json` (`src` only, full lib check) | One tsconfig | Type-aware ESLint needs test files in a project; build must not compile tests | Two configs |
| `skipLibCheck` for tests only | Add `dom` + `esnext.temporal` libs | Firebase **client** `.d.ts` files need browser + Temporal types; we don't want those types available to our code | Third-party `.d.ts` errors are hidden in tests (build still checks fully) |
| `scripts/vitest.mjs` wrapper | Always open the project as `F:\` | Vitest bug: cwd with lower-case drive letter (`f:\`, how VS Code opens it) loads Vitest twice → "failed to find the runner". Setting `root` in config did not help; running from `realpathSync.native` (`F:\`) does | One small extra script |
| `fileParallelism: false` | Parallel files | Both files share one emulator; `clearFirestore` in one file could race the other | Slower (only matters with many files) |
| `Promise.resolve(uploadTask)` | Cast | `UploadTask` is thenable, not a `Promise`; `assertFails` needs a Promise | — |

## Thinking steps
1. Install test packages → `npm audit` = 5 high → traced to `grpc-js` 1.9.16 via `@firebase/firestore` → override + clean reinstall → 0.
2. Write a shared `createTestEnv()` that loads the real rules files from the repo root.
3. Type check failed (Temporal, ServiceWorkerRegistration from client SDK types) → tests-only `skipLibCheck`; build keeps full checks.
4. Runner failed only from `f:\` (reproduced: `F:\` works) → wrapper re-runs Vitest from the real path.
5. 5/5 pass. **Mutation check:** set both rules to `if true` → 5/5 fail → restored (no diff).

## Files
- `functions/test/rules/test-env.ts` — creates the test environment from `firestore.rules` / `storage.rules`.
- `functions/test/rules/firestore.rules.test.ts` (5) / `storage.rules.test.ts` (4).
- `functions/vitest.config.ts` — node env, sequential files, timeout.
- `functions/scripts/vitest.mjs` — Windows drive-letter workaround.
- `functions/tsconfig.json` / `tsconfig.build.json` — split configs.
- `functions/package.json` / `package-lock.json` — test deps, `overrides`, `build` + `test:rules` scripts.

## Principles & patterns
- **Test the guard, not the guarded** — Rules tests run real rules on the real emulator engine.
- **Mutation check** — break the code on purpose; a test that still passes protects nothing.
- **Fix supply-chain findings, don't ignore them** — even for dev-only deps.

## Tests
- Firestore: deny read unauthenticated · deny read authenticated · deny write authenticated · deny write unauthenticated · deny list authenticated.
- Storage: deny upload authenticated · deny read unauthenticated · deny upload unauthenticated · deny read authenticated.
- Review (opus) added the opposite-auth-state cases — when rules start allowing paths, bugs hide in the auth state nobody tested. 9 tests total.
- Run: `cd functions && npm run test:rules` (needs Java 21+).

## Quiz
1. Why run tests inside `emulators:exec` instead of against the real project?
2. What does the npm `overrides` entry do, and when should it be removed?
3. Why is `skipLibCheck` on for tests but off for the build?
4. What was the root cause of "Vitest failed to find the runner", and how did we prove it?
5. What did the mutation check prove that "5 passed" alone did not?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): a2542eb 53f970a. -->

### a2542eb — test(rules): add emulator-based deny-all rules tests

````diff
diff --git a/functions/package.json b/functions/package.json
index 3456adf..9409fbb 100644
--- a/functions/package.json
+++ b/functions/package.json
@@ -7,8 +7,9 @@
     "node": "24"
   },
   "scripts": {
-    "build": "tsc",
-    "lint": "eslint ."
+    "build": "tsc -p tsconfig.build.json",
+    "lint": "eslint .",
+    "test:rules": "firebase emulators:exec --only firestore,storage \"node scripts/vitest.mjs run test/rules\""
   },
   "dependencies": {
     "firebase-admin": "^14.5.1",
@@ -16,9 +17,17 @@
   },
   "devDependencies": {
     "@eslint/js": "^10.0.1",
+    "@firebase/rules-unit-testing": "^6.0.0",
     "@types/node": "^24.19.4",
     "eslint": "^10.16.0",
+    "firebase": "^13.4.0",
     "typescript": "~6.0.3",
-    "typescript-eslint": "^8.74.0"
+    "typescript-eslint": "^8.74.0",
+    "vitest": "^5.1.2"
+  },
+  "overrides": {
+    "@firebase/firestore": {
+      "@grpc/grpc-js": "^1.14.7"
+    }
   }
 }
diff --git a/functions/scripts/vitest.mjs b/functions/scripts/vitest.mjs
new file mode 100644
index 0000000..03ff9e7
--- /dev/null
+++ b/functions/scripts/vitest.mjs
@@ -0,0 +1,16 @@
+// Windows: when the shell's cwd has a lower-case drive letter (f:\), Vitest
+// loads itself twice and fails with "failed to find the runner".
+// Re-run Vitest from the real path (F:\). Args are passed through.
+import { spawnSync } from 'node:child_process';
+import { realpathSync } from 'node:fs';
+import { join } from 'node:path';
+import process from 'node:process';
+
+const cwd = realpathSync.native(process.cwd());
+const vitest = join(cwd, 'node_modules', 'vitest', 'vitest.mjs');
+const { status } = spawnSync(
+  process.execPath,
+  [vitest, ...process.argv.slice(2)],
+  { cwd, stdio: 'inherit' },
+);
+process.exit(status ?? 1);
diff --git a/functions/test/rules/firestore.rules.test.ts b/functions/test/rules/firestore.rules.test.ts
new file mode 100644
index 0000000..c7ab3cc
--- /dev/null
+++ b/functions/test/rules/firestore.rules.test.ts
@@ -0,0 +1,41 @@
+import {
+  assertFails,
+  type RulesTestEnvironment,
+} from '@firebase/rules-unit-testing';
+import { afterAll, beforeAll, beforeEach, describe, test } from 'vitest';
+
+import { createTestEnv } from './test-env.js';
+
+let testEnv: RulesTestEnvironment;
+
+beforeAll(async () => {
+  testEnv = await createTestEnv();
+});
+
+beforeEach(async () => {
+  await testEnv.clearFirestore();
+});
+
+afterAll(async () => {
+  await testEnv.cleanup();
+});
+
+describe('firestore.rules (deny-all)', () => {
+  test('should deny read when user is unauthenticated', async () => {
+    const db = testEnv.unauthenticatedContext().firestore();
+
+    await assertFails(db.doc('menu_items/any').get());
+  });
+
+  test('should deny read when user is authenticated', async () => {
+    const db = testEnv.authenticatedContext('alice').firestore();
+
+    await assertFails(db.doc('users/alice').get());
+  });
+
+  test('should deny write when user is authenticated', async () => {
+    const db = testEnv.authenticatedContext('alice').firestore();
+
+    await assertFails(db.doc('users/alice').set({ name: 'Alice' }));
+  });
+});
diff --git a/functions/test/rules/storage.rules.test.ts b/functions/test/rules/storage.rules.test.ts
new file mode 100644
index 0000000..4d5c6c5
--- /dev/null
+++ b/functions/test/rules/storage.rules.test.ts
@@ -0,0 +1,38 @@
+import {
+  assertFails,
+  type RulesTestEnvironment,
+} from '@firebase/rules-unit-testing';
+import { afterAll, beforeAll, describe, test } from 'vitest';
+
+import { createTestEnv } from './test-env.js';
+
+let testEnv: RulesTestEnvironment;
+
+beforeAll(async () => {
+  testEnv = await createTestEnv();
+});
+
+afterAll(async () => {
+  await testEnv.cleanup();
+});
+
+describe('storage.rules (deny-all)', () => {
+  test('should deny upload when user is authenticated', async () => {
+    const storage = testEnv.authenticatedContext('alice').storage();
+
+    await assertFails(
+      // UploadTask is thenable, not a Promise.
+      Promise.resolve(
+        storage.ref('receipts/alice/order1/receipt.jpg').putString('x'),
+      ),
+    );
+  });
+
+  test('should deny read when user is unauthenticated', async () => {
+    const storage = testEnv.unauthenticatedContext().storage();
+
+    await assertFails(
+      storage.ref('receipts/alice/order1/receipt.jpg').getDownloadURL(),
+    );
+  });
+});
diff --git a/functions/test/rules/test-env.ts b/functions/test/rules/test-env.ts
new file mode 100644
index 0000000..a30225c
--- /dev/null
+++ b/functions/test/rules/test-env.ts
@@ -0,0 +1,22 @@
+import { readFileSync } from 'node:fs';
+import { resolve } from 'node:path';
+
+import {
+  initializeTestEnvironment,
+  type RulesTestEnvironment,
+} from '@firebase/rules-unit-testing';
+
+// Set by `firebase emulators:exec` to the active project (.firebaserc default).
+const projectId = process.env.GCLOUD_PROJECT;
+
+export async function createTestEnv(): Promise<RulesTestEnvironment> {
+  if (projectId === undefined) {
+    throw new Error('GCLOUD_PROJECT missing — run via `npm run test:rules`.');
+  }
+  const root = resolve(import.meta.dirname, '../../..');
+  return initializeTestEnvironment({
+    projectId,
+    firestore: { rules: readFileSync(resolve(root, 'firestore.rules'), 'utf8') },
+    storage: { rules: readFileSync(resolve(root, 'storage.rules'), 'utf8') },
+  });
+}
diff --git a/functions/tsconfig.build.json b/functions/tsconfig.build.json
new file mode 100644
index 0000000..76d8dc3
--- /dev/null
+++ b/functions/tsconfig.build.json
@@ -0,0 +1,11 @@
+{
+  "extends": "./tsconfig.json",
+  "compilerOptions": {
+    "rootDir": "src",
+    "outDir": "lib",
+    "sourceMap": true,
+    "noEmit": false,
+    "skipLibCheck": false
+  },
+  "include": ["src"]
+}
diff --git a/functions/tsconfig.json b/functions/tsconfig.json
index ab1ea71..0639332 100644
--- a/functions/tsconfig.json
+++ b/functions/tsconfig.json
@@ -3,14 +3,14 @@
     "target": "es2024",
     "module": "nodenext",
     "moduleResolution": "nodenext",
-    "rootDir": "src",
-    "outDir": "lib",
     "strict": true,
     "noUnusedLocals": true,
     "noUnusedParameters": true,
     "noImplicitReturns": true,
-    "sourceMap": true,
-    "types": ["node"]
+    "types": ["node"],
+    "lib": ["es2024"],
+    "skipLibCheck": true,
+    "noEmit": true
   },
-  "include": ["src"]
+  "include": ["src", "test", "vitest.config.ts"]
 }
diff --git a/functions/vitest.config.ts b/functions/vitest.config.ts
new file mode 100644
index 0000000..784fe8c
--- /dev/null
+++ b/functions/vitest.config.ts
@@ -0,0 +1,10 @@
+import { defineConfig } from 'vitest/config';
+
+export default defineConfig({
+  test: {
+    environment: 'node',
+    // Rules tests share one emulator; run files one after another.
+    fileParallelism: false,
+    testTimeout: 15_000,
+  },
+});
````

Generated / asset files (not shown):

```text
 functions/package-lock.json | 2395 +++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++----
 1 file changed, 2302 insertions(+), 93 deletions(-)
```

### 53f970a — fix(rules): address backend_scaffold review nits (only this task's files)

````diff
diff --git a/functions/scripts/vitest.mjs b/functions/scripts/vitest.mjs
index 03ff9e7..b938dc7 100644
--- a/functions/scripts/vitest.mjs
+++ b/functions/scripts/vitest.mjs
@@ -4,13 +4,17 @@
 import { spawnSync } from 'node:child_process';
 import { realpathSync } from 'node:fs';
 import { join } from 'node:path';
+import console from 'node:console';
 import process from 'node:process';
 
 const cwd = realpathSync.native(process.cwd());
 const vitest = join(cwd, 'node_modules', 'vitest', 'vitest.mjs');
-const { status } = spawnSync(
+const { status, error } = spawnSync(
   process.execPath,
   [vitest, ...process.argv.slice(2)],
   { cwd, stdio: 'inherit' },
 );
+if (error) {
+  console.error(`Could not start Vitest: ${error.message}`);
+}
 process.exit(status ?? 1);
diff --git a/functions/test/rules/firestore.rules.test.ts b/functions/test/rules/firestore.rules.test.ts
index c7ab3cc..948db22 100644
--- a/functions/test/rules/firestore.rules.test.ts
+++ b/functions/test/rules/firestore.rules.test.ts
@@ -38,4 +38,16 @@ describe('firestore.rules (deny-all)', () => {
 
     await assertFails(db.doc('users/alice').set({ name: 'Alice' }));
   });
+
+  test('should deny write when user is unauthenticated', async () => {
+    const db = testEnv.unauthenticatedContext().firestore();
+
+    await assertFails(db.doc('users/alice').set({ name: 'Alice' }));
+  });
+
+  test('should deny list when user is authenticated', async () => {
+    const db = testEnv.authenticatedContext('alice').firestore();
+
+    await assertFails(db.collection('menu_items').get());
+  });
 });
diff --git a/functions/test/rules/storage.rules.test.ts b/functions/test/rules/storage.rules.test.ts
index 4d5c6c5..7358559 100644
--- a/functions/test/rules/storage.rules.test.ts
+++ b/functions/test/rules/storage.rules.test.ts
@@ -35,4 +35,22 @@ describe('storage.rules (deny-all)', () => {
       storage.ref('receipts/alice/order1/receipt.jpg').getDownloadURL(),
     );
   });
+
+  test('should deny upload when user is unauthenticated', async () => {
+    const storage = testEnv.unauthenticatedContext().storage();
+
+    await assertFails(
+      Promise.resolve(
+        storage.ref('receipts/alice/order1/receipt.jpg').putString('x'),
+      ),
+    );
+  });
+
+  test('should deny read when user is authenticated', async () => {
+    const storage = testEnv.authenticatedContext('alice').storage();
+
+    await assertFails(
+      storage.ref('receipts/alice/order1/receipt.jpg').getDownloadURL(),
+    );
+  });
 });
````
