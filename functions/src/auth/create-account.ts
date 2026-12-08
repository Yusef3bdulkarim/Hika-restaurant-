import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { HttpsError } from 'firebase-functions/https';

import { errorCode, toHttpsError } from './errors.js';
import { saveProfile } from './save-profile.js';
import { type FieldKey, parseSignup } from './validators.js';

// Email sign-up (plan auth/02, decision 1): Auth first, then the profile.
// Auth is not part of a Firestore transaction, so a failed profile write
// deletes the new Auth user again. Logs hold the uid and error code only (B8).
export async function handleCreateAccount(data: unknown): Promise<{ uid: string }> {
  const parsed = parseSignup(data);
  if (!parsed.ok) {
    throw new HttpsError('invalid-argument', 'Invalid fields.', { fields: parsed.fields });
  }
  const { firstName, lastName, email, phone, password } = parsed.value;

  try {
    // Checked before createUser so one call reports every taken field and a used
    // phone never creates (and then deletes) an Auth user. Not atomic with the
    // writes: createUser and saveProfile check again (race paths).
    const taken = await takenFields(email, phone);
    if (taken.length > 0) {
      throw new HttpsError('already-exists', 'Fields already in use.', { fields: taken });
    }

    const uid = await createAuthUser(email, password, `${firstName} ${lastName}`);
    try {
      await saveProfile(uid, { firstName, lastName, email, phone, provider: 'password' });
    } catch (error) {
      // The write can succeed and still look failed (lost response, or a retry
      // that sees `already-exists profile`). Only this call writes this new uid,
      // so a stored profile means the sign-up worked: keep the Auth user.
      if (await profileExists(uid)) {
        return { uid };
      }
      await deleteAuthUser(uid);
      throw toHttpsError(error, { fn: 'createAccount', uid });
    }
    return { uid };
  } catch (error) {
    throw toHttpsError(error, { fn: 'createAccount' });
  }
}

async function createAuthUser(
  email: string,
  password: string,
  displayName: string,
): Promise<string> {
  try {
    const user = await getAuth().createUser({ email, password, displayName });
    return user.uid;
  } catch (error) {
    const code = errorCode(error);
    if (code === 'auth/email-already-exists') {
      throw new HttpsError('already-exists', 'Email already in use.', { fields: ['email'] });
    }
    // Auth can reject what parseSignup let through (stricter email rules, a password policy).
    const field = code === undefined ? undefined : AUTH_FIELD_ERRORS[code];
    if (field !== undefined) {
      throw new HttpsError('invalid-argument', 'Invalid fields.', { fields: [field] });
    }
    throw error;
  }
}

// Fixed order (email, phone) so the client always gets the same list.
async function takenFields(email: string, phone: string): Promise<FieldKey[]> {
  const [emailTaken, phoneSnap] = await Promise.all([
    isEmailTaken(email),
    getFirestore().doc(`phone_index/${phone}`).get(),
  ]);
  const fields: FieldKey[] = [];
  if (emailTaken) {
    fields.push('email');
  }
  if (phoneSnap.exists) {
    fields.push('phone');
  }
  return fields;
}

// `auth/invalid-email` = Auth is stricter than parseSignup: not taken here,
// createUser then reports it as `invalid-argument email`. Any other error is rethrown.
async function isEmailTaken(email: string): Promise<boolean> {
  try {
    await getAuth().getUserByEmail(email);
    return true;
  } catch (error) {
    const code = errorCode(error);
    if (code === 'auth/user-not-found' || code === 'auth/invalid-email') {
      return false;
    }
    throw error;
  }
}

const AUTH_FIELD_ERRORS: Partial<Record<string, FieldKey>> = {
  'auth/invalid-email': 'email',
  'auth/invalid-password': 'password',
  'auth/password-does-not-meet-requirements': 'password',
};

// A failed read leaves the state unknown: the caller deletes and the original error wins.
async function profileExists(uid: string): Promise<boolean> {
  try {
    return (await getFirestore().doc(`users/${uid}`).get()).exists;
  } catch (error) {
    logger.error('createAccount: could not read profile', { uid, code: errorCode(error) });
    return false;
  }
}

// A failed delete leaves an Auth user with no profile: the app sends that user
// to complete-profile (plan auth/02, decision 1). The original error still goes out.
async function deleteAuthUser(uid: string): Promise<void> {
  try {
    await getAuth().deleteUser(uid);
  } catch (error) {
    logger.error('createAccount: could not delete Auth user', { uid, code: errorCode(error) });
  }
}
