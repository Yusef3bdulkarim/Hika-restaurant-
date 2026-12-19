// deleteAddress (plan address/01 task 10): deletes one address of the caller at once, location
// included (G14). The path comes from the caller's uid, so no one can reach another user's address.
// Logs and error messages never hold the address, the name or the location (G15).

import { getFirestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/https';

import { toHttpsError } from '../core/errors.js';
import { parseDeleteAddress } from './request.js';

export async function handleDeleteAddress(
  data: unknown,
  auth: { uid: string } | undefined,
): Promise<Record<string, never>> {
  if (auth === undefined) {
    throw new HttpsError('unauthenticated', 'Sign in first.');
  }
  const parsed = parseDeleteAddress(data);
  if (!parsed.ok) {
    throw new HttpsError('invalid-argument', 'Invalid address.');
  }

  const { uid } = auth;
  try {
    // No exists check: deleting a missing doc succeeds (second tap, second phone).
    await getFirestore().doc(`users/${uid}/addresses/${parsed.value.id}`).delete();
    return {};
  } catch (error) {
    throw toHttpsError(error, { fn: 'deleteAddress', uid });
  }
}
