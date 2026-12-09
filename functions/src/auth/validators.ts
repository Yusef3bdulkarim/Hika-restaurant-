// Payload and token checks for the auth callables (plan auth/02, auth/03-24).
// A wrong type or a missing value counts as a bad field.
// Lengths are UTF-16 units (String.length): one Arabic letter = 1.

export type FieldKey = 'phone';

export type ParseResult<T> =
  | { ok: true; value: T }
  | { ok: false; fields: FieldKey[] };

export interface ProfileInput {
  phone: string;
}

const NAME_MIN = 2;
const NAME_MAX = 100;
// ASCII digits only: the app turns Arabic-Indic digits into ASCII before the call.
const PHONE_PATTERN = /^01[0-9]{9}$/;
// Control, format and line / paragraph separator characters (bidi overrides, zero-width,
// U+2028 / U+2029): invisible or break the line in the app.
const HIDDEN_CHAR_PATTERN = /[\p{Cc}\p{Cf}\p{Zl}\p{Zp}]/u;

// Reads `phone` only: name, email and provider come from the ID token, never from the payload.
export function parseProfile(data: unknown): ParseResult<ProfileInput> {
  const phone = parsePhone(asRecord(data).phone);
  if (phone === null) {
    return { ok: false, fields: ['phone'] };
  }
  return { ok: true, value: { phone } };
}

// The ID token `name` claim (the provider's display name). NFC first: a name is always
// stored the same way, and the length counts composed letters. null = no usable name;
// the name is optional, so the caller saves the profile without it (no error).
export function parseTokenName(value: unknown): string | null {
  if (typeof value !== 'string') return null;
  const name = value.normalize('NFC').trim();
  if (HIDDEN_CHAR_PATTERN.test(name)) return null;
  return name.length >= NAME_MIN && name.length <= NAME_MAX ? name : null;
}

function asRecord(data: unknown): Record<string, unknown> {
  if (typeof data !== 'object' || data === null || Array.isArray(data)) {
    return {};
  }
  return data as Record<string, unknown>;
}

function parsePhone(value: unknown): string | null {
  if (typeof value !== 'string') return null;
  return PHONE_PATTERN.test(value) ? value : null;
}
