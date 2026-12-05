# auth-02-08 — Auth field errors + safe names

## Problem
- F2: Auth's own rejections (`auth/invalid-email`, `auth/invalid-password`, `auth/password-does-not-meet-requirements`) reached the client as `internal` → the app could not point at a field
- F5: a name could carry invisible or direction-control characters (bidi override, zero-width, null) → spoofed or broken names in the app / admin panel
- F7: `completeProfile` had no test for an empty token email (`''`)

## Assumptions
- All 3 Auth codes exist in `firebase-admin` `AuthClientErrorCode`; `password-does-not-meet-requirements` is mapped from the backend `PASSWORD_DOES_NOT_MEET_REQUIREMENTS` (it appears once the password policy from task 06 is on)
- Arabic names never need ZWNJ / ZWJ (U+200C / U+200D) → rejecting all of `\p{Cf}` is fine
- Inner spaces are not collapsed (not asked)

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `AUTH_FIELD_ERRORS` map (code → field) | `if` chain per code · tighten the email regex instead | One place to add a code; Auth is the final judge of email / password anyway | Typed `Partial<Record<string, FieldKey>>` so a missing key is `undefined` (lint) |
| Same `invalid-argument {fields}` shape as `parseSignup` | New `HttpsError` code / detail shape | The app maps one shape for "bad field", whoever found it | Client cannot tell "our check" from "Auth's check" (it does not need to) |
| Reject `[\p{Cc}\p{Cf}]` | Strip them silently · allowlist Arabic + Latin letters only | Rejecting is visible to the user, no silent change; an allowlist would block valid names (digits, other scripts) | ZWNJ / ZWJ also rejected |
| `normalize('NFC')` before trim and length | Store as sent · NFKC | Same name always stored the same bytes; length counts composed letters | NFKC would also fold compatibility forms — more change than asked |
| Check hidden chars after trim | Before trim | `trim()` already removes edge U+FEFF; the check then covers what stays inside | none real |

## Thinking steps
1. Find every Auth code that is really a field problem → 3 codes, verified in the SDK error list
2. Reuse the field-error shape the app already handles
3. Names: what makes a name "look" different from its bytes → composed vs decomposed, and invisible chars
4. Normalize first, so the length rule and the stored value agree
5. Mutations: drop `\p{Cf}` → 2 tests fail · drop NFC → 1 fails · drop the email map → 1 fails

## Files
- `functions/src/auth/create-account.ts` — `createAuthUser` maps Auth field codes via `AUTH_FIELD_ERRORS`
- `functions/src/auth/validators.ts` — `parseName`: NFC + trim, reject control / format chars
- `functions/test/unit/validators.test.ts` — 3 hidden-char cases + NFC case
- `functions/test/functions/create-account.test.ts` — Auth email + 2 password codes
- `functions/test/functions/complete-profile.test.ts` — empty token email

## Principles & patterns
- **Lookup table over branches** — code → field map — overkill for a single code
- **Normalize then validate** — validate what you will store, not what was sent — overkill for ASCII-only IDs
- **Reject, do not repair** — user sees the problem instead of a silently changed name — repair is better for harmless input (trim)
- **Defense in depth** — our validators run first, Auth's checks are mapped too

## Tests
- `should report name when it has U+202E / U+0000 / U+200B` — bidi, control, zero-width each rejected; killed the "no `Cf`" mutation (Cc alone only catches U+0000)
- `should return the NFC-composed name when letters are decomposed` — `ا` + U+0654 is stored as `أ`; killed the "no NFC" mutation
- `should fail with email and create no Auth user when Auth rejects the email` — F2 + no orphan; killed the "no email map" mutation
- `should fail with password … with %s` — both password codes
- `should fail with failed-precondition when the token email is empty` — `''` is treated like a missing email
- Arabic name with a normal space: already covered by the «every field valid» test
- Not tested: a real Auth rejection from the emulator — it accepts what our regex accepts, so `createUser` is spied

## Quiz
1. Why does the NFC step come before the length check?
2. `\p{Cc}` alone — which of the 3 test cases would it still catch, and why not the others?
3. Why map Auth codes to `invalid-argument {fields}` instead of a new error shape?
4. When would `password-does-not-meet-requirements` actually be thrown in this project?
5. What would break for some users if we rejected `\p{Cf}` in a language that needs ZWNJ (e.g. Persian)?

## Diff

````diff
diff --git a/functions/src/auth/create-account.ts b/functions/src/auth/create-account.ts
index 414c673..5f410e1 100644
--- a/functions/src/auth/create-account.ts
+++ b/functions/src/auth/create-account.ts
@@ -5,7 +5,7 @@ import { HttpsError } from 'firebase-functions/https';
 
 import { errorCode, toHttpsError } from './errors.js';
 import { saveProfile } from './save-profile.js';
-import { parseSignup } from './validators.js';
+import { type FieldKey, parseSignup } from './validators.js';
 
 // Email sign-up (plan auth/02, decision 1): Auth first, then the profile.
 // Auth is not part of a Firestore transaction, so a failed profile write
@@ -49,13 +49,25 @@ async function createAuthUser(email: string, password: string, name: string): Pr
     const user = await getAuth().createUser({ email, password, displayName: name });
     return user.uid;
   } catch (error) {
-    if (errorCode(error) === 'auth/email-already-exists') {
+    const code = errorCode(error);
+    if (code === 'auth/email-already-exists') {
       throw new HttpsError('already-exists', 'Email already in use.', { field: 'email' });
     }
+    // Auth can reject what parseSignup let through (stricter email rules, a password policy).
+    const field = code === undefined ? undefined : AUTH_FIELD_ERRORS[code];
+    if (field !== undefined) {
+      throw new HttpsError('invalid-argument', 'Invalid fields.', { fields: [field] });
+    }
     throw error;
   }
 }
 
+const AUTH_FIELD_ERRORS: Partial<Record<string, FieldKey>> = {
+  'auth/invalid-email': 'email',
+  'auth/invalid-password': 'password',
+  'auth/password-does-not-meet-requirements': 'password',
+};
+
 // A failed read leaves the state unknown: the caller deletes and the original error wins.
 async function profileExists(uid: string): Promise<boolean> {
   try {
diff --git a/functions/src/auth/validators.ts b/functions/src/auth/validators.ts
index 136711f..76feac2 100644
--- a/functions/src/auth/validators.ts
+++ b/functions/src/auth/validators.ts
@@ -26,6 +26,8 @@ const PASSWORD_MAX = 128;
 // ASCII digits only: the app turns Arabic-Indic digits into ASCII before the call.
 const PHONE_PATTERN = /^01[0-9]{9}$/;
 const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
+// Control and format characters (bidi overrides, zero-width): invisible in the app.
+const HIDDEN_CHAR_PATTERN = /[\p{Cc}\p{Cf}]/u;
 
 export function parseSignup(data: unknown): ParseResult<SignupInput> {
   const payload = asRecord(data);
@@ -68,9 +70,11 @@ function asRecord(data: unknown): Record<string, unknown> {
   return data as Record<string, unknown>;
 }
 
+// NFC first: one name is always stored the same way, and the length counts composed letters.
 function parseName(value: unknown): string | null {
   if (typeof value !== 'string') return null;
-  const name = value.trim();
+  const name = value.normalize('NFC').trim();
+  if (HIDDEN_CHAR_PATTERN.test(name)) return null;
   return name.length >= NAME_MIN && name.length <= NAME_MAX ? name : null;
 }
 
diff --git a/functions/test/functions/complete-profile.test.ts b/functions/test/functions/complete-profile.test.ts
index cc45f4b..3936fb2 100644
--- a/functions/test/functions/complete-profile.test.ts
+++ b/functions/test/functions/complete-profile.test.ts
@@ -83,6 +83,14 @@ describe('handleCompleteProfile', () => {
     expect(await docCount('users')).toBe(0);
   });
 
+  test('should fail with failed-precondition when the token email is empty', async () => {
+    await expect(handleCompleteProfile(profile, callerAuth('apple.com', ''))).rejects.toMatchObject({
+      code: 'failed-precondition',
+    });
+
+    expect(await docCount('users')).toBe(0);
+  });
+
   test('should fail with phone when the phone belongs to another user', async () => {
     await getFirestore().doc('phone_index/01012345678').set({ uid: 'someone' });
 
diff --git a/functions/test/functions/create-account.test.ts b/functions/test/functions/create-account.test.ts
index 5153826..f071cc7 100644
--- a/functions/test/functions/create-account.test.ts
+++ b/functions/test/functions/create-account.test.ts
@@ -80,6 +80,31 @@ describe('handleCreateAccount', () => {
     expect((await getFirestore().doc('phone_index/01012345678').get()).exists).toBe(false);
   });
 
+  test('should fail with email and create no Auth user when Auth rejects the email', async () => {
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
+  test.each(['auth/invalid-password', 'auth/password-does-not-meet-requirements'])(
+    'should fail with password and create no Auth user when Auth rejects the password with %s',
+    async (code) => {
+      vi.spyOn(getAuth(), 'createUser').mockRejectedValueOnce(codedError(code));
+
+      await expect(handleCreateAccount(signup)).rejects.toMatchObject({
+        code: 'invalid-argument',
+        details: { fields: ['password'] },
+      });
+
+      expect(await authUserCount()).toBe(0);
+    },
+  );
+
   test('should fail with phone and create no Auth user when the phone is already used', async () => {
     await getFirestore().doc('phone_index/01012345678').set({ uid: 'someone' });
 
diff --git a/functions/test/unit/validators.test.ts b/functions/test/unit/validators.test.ts
index 5462ac7..4a1eb74 100644
--- a/functions/test/unit/validators.test.ts
+++ b/functions/test/unit/validators.test.ts
@@ -59,6 +59,23 @@ describe('parseSignup', () => {
 
       expect(result).toEqual({ ok: true, value: { ...validSignup, name: 'احمد علي' } });
     });
+
+    test.each([
+      ['U+202E right-to-left override', 'احمد‮علي'],
+      ['U+0000 null', 'احمد\u0000علي'],
+      ['U+200B zero-width space', 'احمد​علي'],
+    ])('should report name when it has %s', (_, name) => {
+      const result = parseSignup({ ...validSignup, name });
+
+      expect(result).toEqual({ ok: false, fields: ['name'] });
+    });
+
+    test('should return the NFC-composed name when letters are decomposed', () => {
+      // Alef + combining hamza above → precomposed «أ» (U+0623).
+      const result = parseSignup({ ...validSignup, name: 'أحمد علي' });
+
+      expect(result).toEqual({ ok: true, value: { ...validSignup, name: 'أحمد علي' } });
+    });
   });
 
   describe('email', () => {
````
