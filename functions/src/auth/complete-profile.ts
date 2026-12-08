import { HttpsError } from 'firebase-functions/https';

import { toHttpsError } from './errors.js';
import { type Provider, saveProfile } from './save-profile.js';
import { parseProfile } from './validators.js';

// The parts of the callable's `request.auth` this handler reads.
// `AuthData` from firebase-functions fits it; tests pass a plain object.
export interface CallerAuth {
  uid: string;
  token: {
    email?: string;
    firebase: { sign_in_provider: string };
  };
}

// Token sign_in_provider → stored provider (plan auth/02).
// `password` = a createAccount that died before the profile (decision 1).
const PROVIDERS: Readonly<Partial<Record<string, Provider>>> = {
  password: 'password',
  'google.com': 'google',
  'apple.com': 'apple',
};

// A signed-in user with no profile adds first name, last name + phone. Email and provider come
// from the ID token, never from the payload (B7). Logs hold the uid only (B8).
export async function handleCompleteProfile(
  data: unknown,
  auth: CallerAuth | undefined,
): Promise<{ uid: string }> {
  if (auth === undefined) {
    throw new HttpsError('unauthenticated', 'Sign in first.');
  }
  const parsed = parseProfile(data);
  if (!parsed.ok) {
    throw new HttpsError('invalid-argument', 'Invalid fields.', { fields: parsed.fields });
  }
  const provider = PROVIDERS[auth.token.firebase.sign_in_provider];
  if (provider === undefined) {
    throw new HttpsError('failed-precondition', 'Unsupported sign-in provider.');
  }
  const email = auth.token.email;
  if (email === undefined || email === '') {
    throw new HttpsError('failed-precondition', 'Account has no email.');
  }

  const { uid } = auth;
  try {
    const { firstName, lastName, phone } = parsed.value;
    await saveProfile(uid, { firstName, lastName, email, phone, provider });
    return { uid };
  } catch (error) {
    throw toHttpsError(error, { fn: 'completeProfile', uid });
  }
}
