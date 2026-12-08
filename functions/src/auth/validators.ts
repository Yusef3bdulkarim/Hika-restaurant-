// Payload checks for the auth callables (plan auth/02, B2-B5).
// A wrong type or a missing value counts as a bad field.
// Lengths are UTF-16 units (String.length): one Arabic letter = 1.

export type FieldKey = 'firstName' | 'lastName' | 'email' | 'phone' | 'password';

export type ParseResult<T> =
  | { ok: true; value: T }
  | { ok: false; fields: FieldKey[] };

export interface ProfileInput {
  firstName: string;
  lastName: string;
  phone: string;
}

export interface SignupInput extends ProfileInput {
  email: string;
  password: string;
}

const NAME_MIN = 2;
const NAME_MAX = 50;
const EMAIL_MAX = 254;
const PASSWORD_MIN = 8;
const PASSWORD_MAX = 128;
// ASCII digits only: the app turns Arabic-Indic digits into ASCII before the call.
const PHONE_PATTERN = /^01[0-9]{9}$/;
const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
// Control and format characters (bidi overrides, zero-width): invisible in the app.
const HIDDEN_CHAR_PATTERN = /[\p{Cc}\p{Cf}]/u;

export function parseSignup(data: unknown): ParseResult<SignupInput> {
  const payload = asRecord(data);
  const firstName = parseName(payload.firstName);
  const lastName = parseName(payload.lastName);
  const email = parseEmail(payload.email);
  const phone = parsePhone(payload.phone);
  const password = parsePassword(payload.password);

  const fields: FieldKey[] = [];
  if (firstName === null) fields.push('firstName');
  if (lastName === null) fields.push('lastName');
  if (email === null) fields.push('email');
  if (phone === null) fields.push('phone');
  if (password === null) fields.push('password');

  if (
    firstName === null ||
    lastName === null ||
    email === null ||
    phone === null ||
    password === null
  ) {
    return { ok: false, fields };
  }
  return { ok: true, value: { firstName, lastName, email, phone, password } };
}

export function parseProfile(data: unknown): ParseResult<ProfileInput> {
  const payload = asRecord(data);
  const firstName = parseName(payload.firstName);
  const lastName = parseName(payload.lastName);
  const phone = parsePhone(payload.phone);

  const fields: FieldKey[] = [];
  if (firstName === null) fields.push('firstName');
  if (lastName === null) fields.push('lastName');
  if (phone === null) fields.push('phone');

  if (firstName === null || lastName === null || phone === null) {
    return { ok: false, fields };
  }
  return { ok: true, value: { firstName, lastName, phone } };
}

function asRecord(data: unknown): Record<string, unknown> {
  if (typeof data !== 'object' || data === null || Array.isArray(data)) {
    return {};
  }
  return data as Record<string, unknown>;
}

// One name part (first or last). NFC first: a name is always stored the same way,
// and the length counts composed letters.
function parseName(value: unknown): string | null {
  if (typeof value !== 'string') return null;
  const name = value.normalize('NFC').trim();
  if (HIDDEN_CHAR_PATTERN.test(name)) return null;
  return name.length >= NAME_MIN && name.length <= NAME_MAX ? name : null;
}

function parseEmail(value: unknown): string | null {
  if (typeof value !== 'string') return null;
  const email = value.trim().toLowerCase();
  if (email.length > EMAIL_MAX) return null;
  return EMAIL_PATTERN.test(email) ? email : null;
}

function parsePhone(value: unknown): string | null {
  if (typeof value !== 'string') return null;
  return PHONE_PATTERN.test(value) ? value : null;
}

// Not trimmed: spaces are part of the password.
function parsePassword(value: unknown): string | null {
  if (typeof value !== 'string') return null;
  return value.length >= PASSWORD_MIN && value.length <= PASSWORD_MAX ? value : null;
}
