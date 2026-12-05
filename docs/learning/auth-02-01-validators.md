# auth-02-01 — Validators

## Problem
- The callables `createAccount` and `completeProfile` get an `unknown` payload from the client
- One pure function per callable turns it into clean typed values, or a list of bad field keys the app maps to field errors (03)

## Assumptions
- B2-B5 from the plan, approved 2026-12-05 (name 2-50 trimmed · email trimmed + lower-cased, max 254 · phone `01` + 9 ASCII digits · password 8-128, not trimmed)
- Lengths use `String.length` (UTF-16 units). Arabic letters are 1 unit each; an emoji can count as 2
- Phone is not trimmed: the app sends it clean (03), so a space means a bad payload
- An array payload counts as "not an object" → every field is bad

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Result union `{ ok: true, value } \| { ok: false, fields }` | throw `HttpsError` inside the validator | stays pure: no `firebase-functions` import, easy unit tests; the callable decides the error (04 / 05) | each caller must check `ok` |
| Collect every bad field, fixed order | stop at the first bad field | the form can mark all wrong fields in one round trip | slightly more code |
| `FieldKey` string-literal type | plain `string[]` | a typo in a key fails at compile time; matches `details.fields` contract | none worth noting |
| `String.length` | code points (`[...s].length`) or `Intl.Segmenter` | lint rule `no-misused-spread` rejects string spread; Arabic text is all BMP | an emoji-heavy name hits the limit sooner |
| Hand-written checks | `zod` | decision 3: one package for 4 checks is not worth it | must keep the rules in sync with the app by hand |

## Thinking steps
1. Read the payload as a record only if it is a real object → else `{}` so every field reads `undefined` = bad
2. One small parser per field: wrong type → `null`, normalise (trim / lower-case), then check the range or pattern
3. Each top-level function collects the `null` fields in a fixed order and returns them, or the clean value
4. TypeScript narrowing: the `if (a === null || b === null …)` check lets the `ok: true` branch build a value with `string` types, no casts
5. `test:unit` runs Vitest without emulators, so it is fast and runs anywhere

## Files
- `functions/src/auth/validators.ts` — `parseSignup`, `parseProfile`, the field rules
- `functions/test/unit/validators.test.ts` — 43 unit tests
- `functions/package.json` — new script `test:unit`

## Principles & patterns
- **Parse, don't validate** — the result is a typed clean value, not just "true"; later code cannot forget to trim — overkill for a single boolean flag
- **Result type over exceptions** — expected bad input is a normal outcome, not an error — overkill when a failure can only be a bug
- **Pure core, thin shell** — validators know nothing about Firebase; `onCall` wrapping comes in 04 — overkill for a one-line script
- **Never trust the client** — the app validates too, but the server checks again because anyone can call the endpoint

## Tests
- valid payload → same values back — the happy path
- per field: missing · wrong type · too short / too long (and both edges accepted) — the edges are where off-by-one bugs live
- phone: not `01`, 10 and 12 digits, Arabic-Indic digits, a leading space — every way the 11-digit rule can break
- email trimmed + lower-cased, password kept with spaces — proves normalisation goes to the right fields only
- several bad fields reported together, in order · only the bad ones reported
- non-object payloads (`null`, `undefined`, string, number, array) → all fields
- `parseProfile` ignores an extra `email` — B7: email comes from the token, never from the payload
- Not tested: every possible bad email shape — Auth does the real email check in 04

## Quiz
1. Why does the validator return a result object instead of throwing `HttpsError` directly?
2. Why is the password not trimmed while the name and email are?
3. What would pass the phone check if the pattern had no `^` and `$` anchors?
4. Why does the server validate again if the app already validates the form?
5. Why does an array payload give "all fields bad" instead of reading its items?

## Diff

````diff
diff --git a/functions/package.json b/functions/package.json
index ccb0fe1..3380937 100644
--- a/functions/package.json
+++ b/functions/package.json
@@ -9,6 +9,7 @@
   "scripts": {
     "build": "tsc -p tsconfig.build.json",
     "lint": "eslint .",
+    "test:unit": "node scripts/vitest.mjs run test/unit",
     "test:rules": "firebase emulators:exec --only firestore,storage \"node scripts/vitest.mjs run test/rules\"",
     "seed:config": "node seed/seed-config.ts"
   },
diff --git a/functions/src/auth/validators.ts b/functions/src/auth/validators.ts
new file mode 100644
index 0000000..136711f
--- /dev/null
+++ b/functions/src/auth/validators.ts
@@ -0,0 +1,93 @@
+// Payload checks for the auth callables (plan auth/02, B2-B5).
+// A wrong type or a missing value counts as a bad field.
+// Lengths are UTF-16 units (String.length): one Arabic letter = 1.
+
+export type FieldKey = 'name' | 'email' | 'phone' | 'password';
+
+export type ParseResult<T> =
+  | { ok: true; value: T }
+  | { ok: false; fields: FieldKey[] };
+
+export interface ProfileInput {
+  name: string;
+  phone: string;
+}
+
+export interface SignupInput extends ProfileInput {
+  email: string;
+  password: string;
+}
+
+const NAME_MIN = 2;
+const NAME_MAX = 50;
+const EMAIL_MAX = 254;
+const PASSWORD_MIN = 8;
+const PASSWORD_MAX = 128;
+// ASCII digits only: the app turns Arabic-Indic digits into ASCII before the call.
+const PHONE_PATTERN = /^01[0-9]{9}$/;
+const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
+
+export function parseSignup(data: unknown): ParseResult<SignupInput> {
+  const payload = asRecord(data);
+  const name = parseName(payload.name);
+  const email = parseEmail(payload.email);
+  const phone = parsePhone(payload.phone);
+  const password = parsePassword(payload.password);
+
+  const fields: FieldKey[] = [];
+  if (name === null) fields.push('name');
+  if (email === null) fields.push('email');
+  if (phone === null) fields.push('phone');
+  if (password === null) fields.push('password');
+
+  if (name === null || email === null || phone === null || password === null) {
+    return { ok: false, fields };
+  }
+  return { ok: true, value: { name, email, phone, password } };
+}
+
+export function parseProfile(data: unknown): ParseResult<ProfileInput> {
+  const payload = asRecord(data);
+  const name = parseName(payload.name);
+  const phone = parsePhone(payload.phone);
+
+  const fields: FieldKey[] = [];
+  if (name === null) fields.push('name');
+  if (phone === null) fields.push('phone');
+
+  if (name === null || phone === null) {
+    return { ok: false, fields };
+  }
+  return { ok: true, value: { name, phone } };
+}
+
+function asRecord(data: unknown): Record<string, unknown> {
+  if (typeof data !== 'object' || data === null || Array.isArray(data)) {
+    return {};
+  }
+  return data as Record<string, unknown>;
+}
+
+function parseName(value: unknown): string | null {
+  if (typeof value !== 'string') return null;
+  const name = value.trim();
+  return name.length >= NAME_MIN && name.length <= NAME_MAX ? name : null;
+}
+
+function parseEmail(value: unknown): string | null {
+  if (typeof value !== 'string') return null;
+  const email = value.trim().toLowerCase();
+  if (email.length > EMAIL_MAX) return null;
+  return EMAIL_PATTERN.test(email) ? email : null;
+}
+
+function parsePhone(value: unknown): string | null {
+  if (typeof value !== 'string') return null;
+  return PHONE_PATTERN.test(value) ? value : null;
+}
+
+// Not trimmed: spaces are part of the password.
+function parsePassword(value: unknown): string | null {
+  if (typeof value !== 'string') return null;
+  return value.length >= PASSWORD_MIN && value.length <= PASSWORD_MAX ? value : null;
+}
diff --git a/functions/test/unit/validators.test.ts b/functions/test/unit/validators.test.ts
new file mode 100644
index 0000000..5462ac7
--- /dev/null
+++ b/functions/test/unit/validators.test.ts
@@ -0,0 +1,256 @@
+import { describe, expect, test } from 'vitest';
+
+import { parseProfile, parseSignup } from '../../src/auth/validators.js';
+
+const validSignup = {
+  name: 'احمد علي',
+  email: 'ahmed@example.com',
+  phone: '01012345678',
+  password: 'secret123',
+};
+
+const validProfile = {
+  name: 'احمد علي',
+  phone: '01012345678',
+};
+
+describe('parseSignup', () => {
+  test('should return the values when every field is valid', () => {
+    const result = parseSignup(validSignup);
+
+    expect(result).toEqual({ ok: true, value: validSignup });
+  });
+
+  describe('name', () => {
+    test('should report name when it is missing', () => {
+      const result = parseSignup({ ...validSignup, name: undefined });
+
+      expect(result).toEqual({ ok: false, fields: ['name'] });
+    });
+
+    test('should report name when it is not a string', () => {
+      const result = parseSignup({ ...validSignup, name: 42 });
+
+      expect(result).toEqual({ ok: false, fields: ['name'] });
+    });
+
+    test('should report name when it is shorter than 2 characters after trim', () => {
+      const result = parseSignup({ ...validSignup, name: '  ا  ' });
+
+      expect(result).toEqual({ ok: false, fields: ['name'] });
+    });
+
+    test('should report name when it is longer than 50 characters', () => {
+      const result = parseSignup({ ...validSignup, name: 'ا'.repeat(51) });
+
+      expect(result).toEqual({ ok: false, fields: ['name'] });
+    });
+
+    test('should accept name when it is exactly 2 or 50 characters', () => {
+      const short = parseSignup({ ...validSignup, name: 'اب' });
+      const long = parseSignup({ ...validSignup, name: 'ا'.repeat(50) });
+
+      expect(short.ok).toBe(true);
+      expect(long.ok).toBe(true);
+    });
+
+    test('should return the trimmed name when it has outer spaces', () => {
+      const result = parseSignup({ ...validSignup, name: '  احمد علي  ' });
+
+      expect(result).toEqual({ ok: true, value: { ...validSignup, name: 'احمد علي' } });
+    });
+  });
+
+  describe('email', () => {
+    test('should report email when it is missing', () => {
+      const result = parseSignup({ ...validSignup, email: undefined });
+
+      expect(result).toEqual({ ok: false, fields: ['email'] });
+    });
+
+    test('should report email when it is not a string', () => {
+      const result = parseSignup({ ...validSignup, email: true });
+
+      expect(result).toEqual({ ok: false, fields: ['email'] });
+    });
+
+    test('should report email when it has no @', () => {
+      const result = parseSignup({ ...validSignup, email: 'ahmed.example.com' });
+
+      expect(result).toEqual({ ok: false, fields: ['email'] });
+    });
+
+    test('should report email when its domain has no dot', () => {
+      const result = parseSignup({ ...validSignup, email: 'ahmed@example' });
+
+      expect(result).toEqual({ ok: false, fields: ['email'] });
+    });
+
+    test('should report email when it is longer than 254 characters', () => {
+      const email = `${'a'.repeat(243)}@example.com`;
+
+      const result = parseSignup({ ...validSignup, email });
+
+      expect(email).toHaveLength(255);
+      expect(result).toEqual({ ok: false, fields: ['email'] });
+    });
+
+    test('should return the email trimmed and lower-cased', () => {
+      const result = parseSignup({ ...validSignup, email: '  Ahmed@Example.COM ' });
+
+      expect(result).toEqual({
+        ok: true,
+        value: { ...validSignup, email: 'ahmed@example.com' },
+      });
+    });
+  });
+
+  describe('phone', () => {
+    test('should report phone when it is missing', () => {
+      const result = parseSignup({ ...validSignup, phone: undefined });
+
+      expect(result).toEqual({ ok: false, fields: ['phone'] });
+    });
+
+    test('should report phone when it is a number not a string', () => {
+      const result = parseSignup({ ...validSignup, phone: 1012345678 });
+
+      expect(result).toEqual({ ok: false, fields: ['phone'] });
+    });
+
+    test('should report phone when it does not start with 01', () => {
+      const result = parseSignup({ ...validSignup, phone: '02012345678' });
+
+      expect(result).toEqual({ ok: false, fields: ['phone'] });
+    });
+
+    test('should report phone when it has 10 digits', () => {
+      const result = parseSignup({ ...validSignup, phone: '0101234567' });
+
+      expect(result).toEqual({ ok: false, fields: ['phone'] });
+    });
+
+    test('should report phone when it has 12 digits', () => {
+      const result = parseSignup({ ...validSignup, phone: '010123456789' });
+
+      expect(result).toEqual({ ok: false, fields: ['phone'] });
+    });
+
+    test('should report phone when it uses Arabic-Indic digits', () => {
+      const result = parseSignup({ ...validSignup, phone: '٠١٠١٢٣٤٥٦٧٨' });
+
+      expect(result).toEqual({ ok: false, fields: ['phone'] });
+    });
+
+    test('should report phone when it has spaces', () => {
+      const result = parseSignup({ ...validSignup, phone: ' 01012345678' });
+
+      expect(result).toEqual({ ok: false, fields: ['phone'] });
+    });
+  });
+
+  describe('password', () => {
+    test('should report password when it is missing', () => {
+      const result = parseSignup({ ...validSignup, password: undefined });
+
+      expect(result).toEqual({ ok: false, fields: ['password'] });
+    });
+
+    test('should report password when it is not a string', () => {
+      const result = parseSignup({ ...validSignup, password: 12345678 });
+
+      expect(result).toEqual({ ok: false, fields: ['password'] });
+    });
+
+    test('should report password when it is shorter than 8 characters', () => {
+      const result = parseSignup({ ...validSignup, password: '1234567' });
+
+      expect(result).toEqual({ ok: false, fields: ['password'] });
+    });
+
+    test('should report password when it is longer than 128 characters', () => {
+      const result = parseSignup({ ...validSignup, password: 'a'.repeat(129) });
+
+      expect(result).toEqual({ ok: false, fields: ['password'] });
+    });
+
+    test('should accept password when it is exactly 8 or 128 characters', () => {
+      const short = parseSignup({ ...validSignup, password: 'a'.repeat(8) });
+      const long = parseSignup({ ...validSignup, password: 'a'.repeat(128) });
+
+      expect(short.ok).toBe(true);
+      expect(long.ok).toBe(true);
+    });
+
+    test('should keep outer spaces when the password has them', () => {
+      const result = parseSignup({ ...validSignup, password: '  secret123  ' });
+
+      expect(result).toEqual({
+        ok: true,
+        value: { ...validSignup, password: '  secret123  ' },
+      });
+    });
+  });
+
+  test('should report every bad field in order when several fields are bad', () => {
+    const result = parseSignup({ name: 'ا', email: 'bad', phone: '123', password: 'short' });
+
+    expect(result).toEqual({ ok: false, fields: ['name', 'email', 'phone', 'password'] });
+  });
+
+  test('should report only the bad fields when some fields are valid', () => {
+    const result = parseSignup({ ...validSignup, email: 'bad', password: 'short' });
+
+    expect(result).toEqual({ ok: false, fields: ['email', 'password'] });
+  });
+
+  test.each([null, undefined, 'text', 42, ['احمد']])(
+    'should report every field when the payload is %j',
+    (payload) => {
+      const result = parseSignup(payload);
+
+      expect(result).toEqual({ ok: false, fields: ['name', 'email', 'phone', 'password'] });
+    },
+  );
+});
+
+describe('parseProfile', () => {
+  test('should return the values when every field is valid', () => {
+    const result = parseProfile(validProfile);
+
+    expect(result).toEqual({ ok: true, value: validProfile });
+  });
+
+  test('should return only name and phone when the payload has extra fields', () => {
+    const result = parseProfile({ ...validProfile, email: 'other@example.com' });
+
+    expect(result).toEqual({ ok: true, value: validProfile });
+  });
+
+  test('should return the trimmed name when it has outer spaces', () => {
+    const result = parseProfile({ ...validProfile, name: ' احمد علي ' });
+
+    expect(result).toEqual({ ok: true, value: validProfile });
+  });
+
+  test('should report name when it is too short', () => {
+    const result = parseProfile({ ...validProfile, name: 'ا' });
+
+    expect(result).toEqual({ ok: false, fields: ['name'] });
+  });
+
+  test('should report phone when it is not a valid Egyptian mobile', () => {
+    const result = parseProfile({ ...validProfile, phone: '0101234567' });
+
+    expect(result).toEqual({ ok: false, fields: ['phone'] });
+  });
+
+  test.each([null, undefined, 'text', 42, ['احمد']])(
+    'should report name and phone when the payload is %j',
+    (payload) => {
+      const result = parseProfile(payload);
+
+      expect(result).toEqual({ ok: false, fields: ['name', 'phone'] });
+    },
+  );
+});
````
