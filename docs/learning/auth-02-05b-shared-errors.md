# auth-02-05b — Shared `errors.ts`

## Problem
- `toHttpsError` + reading the error `code` lived in 2 callables (`createAccount`, `completeProfile`) → one copy in `functions/src/auth/errors.ts`

## Assumptions
- No behavior change wanted: same `internal` message, same log text `"{fn} failed"`
- `createAccount` log now gets `uid: undefined` → the Cloud Logging JSON drops undefined keys, so the log is the same

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Move now (user) | Keep 2 copies until a 3rd use | Rule: code used in 2+ places is shared · 2 copies had already drifted (one inlined `errorCode`) | 1 more file |
| `context: { fn, uid? }` object | `(error, fn, uid?)` positional · caller logs itself | Named fields read clearly at the call site, `uid` optional fits `createAccount` (no uid yet) | Small object per call |
| File in `src/auth/`, not a shared `src/core/` | `functions/src/core/errors.ts` | Only auth callables use it today | Move it when another feature (orders) needs it |
| Unit tests (no emulator) | Cover only through `test:functions` | Pure function → fast, exact checks on the log fields | Spy on `logger.error` |

## Thinking steps
1. Compare the 2 copies → same logic, only fn name + uid differ
2. Those 2 differences become parameters, the rest moves
3. `errorCode` also used by `createAuthUser` / `deleteAuthUser` → export it too
4. Unit tests for the helper; existing 21 `test:functions` prove the callables did not change

## Files
- `functions/src/auth/errors.ts` — `errorCode`, `toHttpsError`
- `functions/src/auth/create-account.ts` — uses the shared helpers, local copies removed
- `functions/src/auth/complete-profile.ts` — same, `logger` import removed
- `functions/test/unit/errors.test.ts` — 6 unit tests

## Principles & patterns
- **DRY (rule of 2 in this project)** — one error mapper for callables — overkill if the 2 copies would differ on purpose
- **Error boundary** — callables only throw `HttpsError`; raw text never reaches the client — n/a
- **Log codes, not messages (B8)** — messages can hold email / phone — n/a

## Tests
- `errorCode` × 3 — code as string · object with no code · non-object / null (the `typeof` + `null` guard)
- `should return the same error when it is already an HttpsError` — `already-exists {field}` must reach the app unchanged, and nothing is logged
- `should return internal with no raw text …` — `secret detail` never leaks
- `should log the fn, uid and code only …` — exact log fields, no message
- Not tested again: callable wiring — the existing 21 `test:functions` cover it (all pass)

## Quiz
1. Why does `errorCode` check `error !== null` before `'code' in error`?
2. Why log `code` and never `error.message`?
3. When would you move `errors.ts` from `src/auth/` to a shared folder?
4. If `toHttpsError` wrapped an `HttpsError` into `internal`, what would the app lose?
5. Why is `context` an object and not two positional args?

## Diff

````diff
diff --git a/functions/src/auth/complete-profile.ts b/functions/src/auth/complete-profile.ts
index 0396c15..8a61573 100644
--- a/functions/src/auth/complete-profile.ts
+++ b/functions/src/auth/complete-profile.ts
@@ -1,6 +1,6 @@
-import { logger } from 'firebase-functions';
 import { HttpsError } from 'firebase-functions/https';
 
+import { toHttpsError } from './errors.js';
 import { type Provider, saveProfile } from './save-profile.js';
 import { parseProfile } from './validators.js';
 
@@ -49,17 +49,6 @@ export async function handleCompleteProfile(
     await saveProfile(uid, { name: parsed.value.name, email, phone: parsed.value.phone, provider });
     return { uid };
   } catch (error) {
-    throw toHttpsError(error, uid);
+    throw toHttpsError(error, { fn: 'completeProfile', uid });
   }
 }
-
-// HttpsError passes through; anything else becomes `internal` with no raw text.
-function toHttpsError(error: unknown, uid: string): HttpsError {
-  if (error instanceof HttpsError) {
-    return error;
-  }
-  const code =
-    typeof error === 'object' && error !== null && 'code' in error ? String(error.code) : undefined;
-  logger.error('completeProfile failed', { uid, code });
-  return new HttpsError('internal', 'Internal error.');
-}
diff --git a/functions/src/auth/create-account.ts b/functions/src/auth/create-account.ts
index ea0647f..07871b3 100644
--- a/functions/src/auth/create-account.ts
+++ b/functions/src/auth/create-account.ts
@@ -3,6 +3,7 @@ import { getFirestore } from 'firebase-admin/firestore';
 import { logger } from 'firebase-functions';
 import { HttpsError } from 'firebase-functions/https';
 
+import { errorCode, toHttpsError } from './errors.js';
 import { saveProfile } from './save-profile.js';
 import { parseSignup } from './validators.js';
 
@@ -33,7 +34,7 @@ export async function handleCreateAccount(data: unknown): Promise<{ uid: string
     }
     return { uid };
   } catch (error) {
-    throw toHttpsError(error);
+    throw toHttpsError(error, { fn: 'createAccount' });
   }
 }
 
@@ -58,19 +59,3 @@ async function deleteAuthUser(uid: string): Promise<void> {
     logger.error('createAccount: could not delete Auth user', { uid, code: errorCode(error) });
   }
 }
-
-// HttpsError passes through; anything else becomes `internal` with no raw text.
-function toHttpsError(error: unknown): HttpsError {
-  if (error instanceof HttpsError) {
-    return error;
-  }
-  logger.error('createAccount failed', { code: errorCode(error) });
-  return new HttpsError('internal', 'Internal error.');
-}
-
-function errorCode(error: unknown): string | undefined {
-  if (typeof error === 'object' && error !== null && 'code' in error) {
-    return String(error.code);
-  }
-  return undefined;
-}
diff --git a/functions/src/auth/errors.ts b/functions/src/auth/errors.ts
new file mode 100644
index 0000000..f077ac4
--- /dev/null
+++ b/functions/src/auth/errors.ts
@@ -0,0 +1,19 @@
+import { logger } from 'firebase-functions';
+import { HttpsError } from 'firebase-functions/https';
+
+// The `code` of an Admin SDK / Firestore error, if it has one. Logs hold this, never the message (B8).
+export function errorCode(error: unknown): string | undefined {
+  if (typeof error === 'object' && error !== null && 'code' in error) {
+    return String(error.code);
+  }
+  return undefined;
+}
+
+// HttpsError passes through; anything else becomes `internal` with no raw text.
+export function toHttpsError(error: unknown, context: { fn: string; uid?: string }): HttpsError {
+  if (error instanceof HttpsError) {
+    return error;
+  }
+  logger.error(`${context.fn} failed`, { uid: context.uid, code: errorCode(error) });
+  return new HttpsError('internal', 'Internal error.');
+}
diff --git a/functions/test/unit/errors.test.ts b/functions/test/unit/errors.test.ts
new file mode 100644
index 0000000..ab2ba97
--- /dev/null
+++ b/functions/test/unit/errors.test.ts
@@ -0,0 +1,54 @@
+import { logger } from 'firebase-functions';
+import { HttpsError } from 'firebase-functions/https';
+import { afterEach, describe, expect, test, vi } from 'vitest';
+
+import { errorCode, toHttpsError } from '../../src/auth/errors.js';
+
+afterEach(() => {
+  vi.restoreAllMocks();
+});
+
+describe('errorCode', () => {
+  test('should return the code as a string when the error has a code', () => {
+    expect(errorCode({ code: 5 })).toBe('5');
+  });
+
+  test('should return undefined when the error object has no code', () => {
+    expect(errorCode(new Error('boom'))).toBeUndefined();
+  });
+
+  test('should return undefined when the error is not an object', () => {
+    expect(errorCode('boom')).toBeUndefined();
+    expect(errorCode(null)).toBeUndefined();
+  });
+});
+
+describe('toHttpsError', () => {
+  test('should return the same error when it is already an HttpsError', () => {
+    const logSpy = vi.spyOn(logger, 'error').mockImplementation(() => undefined);
+    const original = new HttpsError('already-exists', 'Phone already in use.', { field: 'phone' });
+
+    const result = toHttpsError(original, { fn: 'createAccount' });
+
+    expect(result).toBe(original);
+    expect(logSpy).not.toHaveBeenCalled();
+  });
+
+  test('should return internal with no raw text when the error is not an HttpsError', () => {
+    vi.spyOn(logger, 'error').mockImplementation(() => undefined);
+
+    const result = toHttpsError(new Error('secret detail'), { fn: 'createAccount' });
+
+    expect(result.code).toBe('internal');
+    expect(result.message).toBe('Internal error.');
+  });
+
+  test('should log the fn, uid and code only when the error is not an HttpsError', () => {
+    const logSpy = vi.spyOn(logger, 'error').mockImplementation(() => undefined);
+    const error = Object.assign(new Error('secret detail'), { code: 'aborted' });
+
+    toHttpsError(error, { fn: 'completeProfile', uid: 'u1' });
+
+    expect(logSpy).toHaveBeenCalledWith('completeProfile failed', { uid: 'u1', code: 'aborted' });
+  });
+});
````
