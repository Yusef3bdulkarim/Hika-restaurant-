import { HttpsError } from 'firebase-functions/https';

import { toHttpsError } from '../core/errors.js';
import { type Provider, saveProfile } from './save-profile.js';
import { parseProfile, parseTokenName } from './validators.js';

// The parts of the callable's `request.auth` this handler reads.
// `AuthData` from firebase-functions fits it; tests pass a plain object.
export interface CallerAuth {
  uid: string;
  token: {
    email?: string;
    name?: unknown;
    firebase: { sign_in_provider: string };
  };
}

// Token sign_in_provider → stored provider (plan auth/02). Anything else
// (email / password, anonymous) is refused (plan auth/03-24).
const PROVIDERS: Readonly<Partial<Record<string, Provider>>> = {
  'google.com': 'google',
  'apple.com': 'apple',
};

// A signed-in user with no profile adds a phone. Name, email and provider come from the
// ID token, never from the payload (B7). Logs hold the uid only (B8).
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
    const name = parseTokenName(auth.token.name) ?? undefined;
    await saveProfile(uid, { name, email, phone: parsed.value.phone, provider });
    return { uid };
  } catch (error) {
    throw toHttpsError(error, { fn: 'completeProfile', uid });
  }
}
