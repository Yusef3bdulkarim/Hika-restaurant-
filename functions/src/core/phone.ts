// An Egyptian mobile number: the account phone and a wallet number.

// ASCII digits only: the app turns Arabic-Indic digits into ASCII before the call.
const PHONE_PATTERN = /^01[0-9]{9}$/;

export function isPhone(value: unknown): value is string {
  return typeof value === 'string' && PHONE_PATTERN.test(value);
}
