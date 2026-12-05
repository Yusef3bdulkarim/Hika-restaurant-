import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { HttpsError } from 'firebase-functions/https';

import { saveProfile } from './save-profile.js';
import { parseSignup } from './validators.js';

// Email sign-up (plan auth/02, decision 1): Auth first, then the profile.
// Auth is not part of a Firestore transaction, so a failed profile write
// deletes the new Auth user again. Logs hold the uid and error code only (B8).
export async function handleCreateAccount(data: unknown): Promise<{ uid: string }> {
  const parsed = parseSignup(data);
  if (!parsed.ok) {
    throw new HttpsError('invalid-argument', 'Invalid fields.', { fields: parsed.fields });
  }
  const { name, email, phone, password } = parsed.value;

  try {
    // Cheap check so a used phone does not create (and then delete) an Auth user.
    // saveProfile checks again inside its transaction.
    const phoneSnap = await getFirestore().doc(`phone_index/${phone}`).get();
    if (phoneSnap.exists) {
      throw new HttpsError('already-exists', 'Phone already in use.', { field: 'phone' });
    }

    const uid = await createAuthUser(email, password, name);
    try {
      await saveProfile(uid, { name, email, phone, provider: 'password' });
    } catch (error) {
      await deleteAuthUser(uid);
      throw error;
    }
    return { uid };
  } catch (error) {
    throw toHttpsError(error);
  }
}

async function createAuthUser(email: string, password: string, name: string): Promise<string> {
  try {
    const user = await getAuth().createUser({ email, password, displayName: name });
    return user.uid;
  } catch (error) {
    if (errorCode(error) === 'auth/email-already-exists') {
      throw new HttpsError('already-exists', 'Email already in use.', { field: 'email' });
    }
    throw error;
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

// HttpsError passes through; anything else becomes `internal` with no raw text.
function toHttpsError(error: unknown): HttpsError {
  if (error instanceof HttpsError) {
    return error;
  }
  logger.error('createAccount failed', { code: errorCode(error) });
  return new HttpsError('internal', 'Internal error.');
}

function errorCode(error: unknown): string | undefined {
  if (typeof error === 'object' && error !== null && 'code' in error) {
    return String(error.code);
  }
  return undefined;
}
