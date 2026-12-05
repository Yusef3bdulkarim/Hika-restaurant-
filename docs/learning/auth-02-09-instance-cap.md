# auth-02-09 — Instance cap on the callables

## Problem
- `createAccount` needs no sign-in, and Admin `createUser` skips Auth's per-IP sign-up limit → a script can call it in a loop and Cloud Run scales instances (and cost) with no ceiling. The 5 USD budget only alerts, it does not stop anything
- Re-review finding R1, fixed before the first prod deploy

## Assumptions
- 10 instances is enough for one restaurant branch (each instance serves many requests at once on gen 2) — number from the reviewer, approved by the user
- `__endpoint` is marked `@alpha` in `firebase-functions` but is in the public `.d.ts` and is what the CLI reads to build the deploy manifest → safe to read in a test

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `setGlobalOptions({ region, maxInstances: 10 })` | One shared `const opts` passed to each `onCall` | Every function a later epic adds gets the cap and region by default — nobody can forget it | Hidden global: a reader of one `onCall` does not see its options; order matters (must run before any `onCall`) |
| Region moved into the global options too | Keep `{ region }` on each `onCall` | One place for all deploy options | Same as above |
| Test reads `fn.__endpoint` | Read `functions:list` after deploy only | Fails in CI before any deploy; checked the field exists in `https.mjs` (`func.__endpoint = {...baseOpts, ...specificOpts}`) | Depends on an `@alpha` field; a major `firebase-functions` bump may rename it |
| Test in `test/unit` | `test/functions` (emulator) | Only reads metadata, needs no emulator | Importing `index.ts` runs `initializeApp()` — fine, it connects lazily |

## Thinking steps
1. Plan said: check how `onCall` exposes options before testing → found `__endpoint: ManifestEndpoint` in `https.d.ts` and how it is built in `https.mjs`
2. Saw `getGlobalOptions()` is read when `onCall` runs → `setGlobalOptions` must come before the exports
3. Wrote the code + test → build, lint, unit pass
4. Mutation: removed `maxInstances: 10` → both cap tests fail → restored
5. Redeployed dev → `gcloud functions describe` shows `maxInstanceCount 10` on both; `functions:list` still lists both
6. Added R1 + R4 notes under B6 in the plan

## Files
- `functions/src/index.ts` — global options (region + cap) before the callables
- `functions/test/unit/index.test.ts` — reads the deploy manifest of both callables
- `docs/plan/auth/02-auth_backend.md` — B6 notes: no per-IP limit (R1), email squatting (R4)

## Principles & patterns
- **Secure by default** — the cap is on every function, not opt-in per function — overkill if functions need very different limits (then pass per-function options, they override global)
- **Cost ceiling, not rate limit** — `maxInstances` bounds spend, it does not stop abuse; App Check (E11) is the real fix — a cap alone would be enough only for authenticated, low-risk functions
- **Test the contract the platform reads** — assert on the manifest the CLI deploys, not on our own constant

## Tests
- `should cap %s at 10 instances when deployed` (×2) — the cap really reaches the manifest for both callables; mutation (drop the cap) fails it
- `should deploy %s to europe-west1 when deployed` (×2) — guards the region move from per-function to global (wrong region = far from Firestore)
- Not tested: that Cloud Run enforces the cap under load — platform behavior; checked once on dev with `gcloud functions describe`

## Quiz
1. Why must `setGlobalOptions` run before the `export const ... = onCall(...)` lines?
2. A future function needs 50 instances. How do you give it that without raising the cap for the others?
3. Why does `maxInstances` not stop a script from creating thousands of fake accounts, and what does?
4. What would break in our test if `firebase-functions` renamed `__endpoint`, and why is that an acceptable risk here?
5. What is "email squatting" (R4) and which two features fix it?

## Diff

````diff
diff --git a/functions/src/index.ts b/functions/src/index.ts
index 65ad54e..dff4c37 100644
--- a/functions/src/index.ts
+++ b/functions/src/index.ts
@@ -1,4 +1,5 @@
 import { initializeApp } from 'firebase-admin/app';
+import { setGlobalOptions } from 'firebase-functions';
 import { onCall } from 'firebase-functions/https';
 
 import { handleCompleteProfile } from './auth/complete-profile.js';
@@ -7,11 +8,13 @@ import { handleCreateAccount } from './auth/create-account.js';
 // Admin SDK for all functions. Functions are exported from here as epics add them.
 initializeApp();
 
-// Region = Firestore location (plan auth/02, B1).
-export const createAccount = onCall({ region: 'europe-west1' }, (request) =>
-  handleCreateAccount(request.data),
-);
+// Every function: region = Firestore location (plan auth/02, B1) and at most 10 instances,
+// so a script calling an unauthenticated callable in a loop cannot scale cost without limit (B6).
+// Must run before any function is defined: options are read when the function is created.
+setGlobalOptions({ region: 'europe-west1', maxInstances: 10 });
+
+export const createAccount = onCall((request) => handleCreateAccount(request.data));
 
-export const completeProfile = onCall({ region: 'europe-west1' }, (request) =>
+export const completeProfile = onCall((request) =>
   handleCompleteProfile(request.data, request.auth),
 );
diff --git a/functions/test/unit/index.test.ts b/functions/test/unit/index.test.ts
new file mode 100644
index 0000000..9e428f9
--- /dev/null
+++ b/functions/test/unit/index.test.ts
@@ -0,0 +1,18 @@
+import { describe, expect, test } from 'vitest';
+
+import { completeProfile, createAccount } from '../../src/index.js';
+
+const callables = [
+  ['createAccount', createAccount],
+  ['completeProfile', completeProfile],
+] as const;
+
+describe('exported callables', () => {
+  test.each(callables)('should cap %s at 10 instances when deployed', (_, fn) => {
+    expect(fn.__endpoint.maxInstances).toBe(10);
+  });
+
+  test.each(callables)('should deploy %s to europe-west1 when deployed', (_, fn) => {
+    expect(fn.__endpoint.region).toEqual(['europe-west1']);
+  });
+});
````
