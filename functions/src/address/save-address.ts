// saveAddress (plan address/01 task 09): creates, edits or brings back («تراجع») one address of
// the caller. Every read is in the transaction, so two saves at once cannot pass the limit or
// take the same name. The app makes the id (G9): a request sent again writes the same doc.
// Logs and error messages never hold the address, the name or the location (G15).

import { FieldValue, type Firestore, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/https';

import { readStoredAddress } from '../core/address-doc.js';
import { readDeliveryArea } from '../core/delivery-area.js';
import { toHttpsError } from '../core/errors.js';
import { checkAddress, readMaxAddresses } from './check-address.js';
import { parseSaveAddress, type SaveAddressRequest } from './request.js';

export async function handleSaveAddress(
  data: unknown,
  auth: { uid: string } | undefined,
  now: Date = new Date(),
): Promise<Record<string, never>> {
  if (auth === undefined) {
    throw new HttpsError('unauthenticated', 'Sign in first.');
  }
  const parsed = parseSaveAddress(data, now);
  if (!parsed.ok) {
    // No fields = a payload the app never sends, so no details.
    const details = parsed.fields.length === 0 ? undefined : { fields: parsed.fields };
    throw new HttpsError('invalid-argument', 'Invalid address.', details);
  }

  const { uid } = auth;
  try {
    await saveAddress(getFirestore(), uid, parsed.value);
    return {};
  } catch (error) {
    throw toHttpsError(error, { fn: 'saveAddress', uid });
  }
}

async function saveAddress(db: Firestore, uid: string, request: SaveAddressRequest): Promise<void> {
  const userRef = db.doc(`users/${uid}`);
  const appRef = db.doc('config/app');
  const areaRef = db.doc(`delivery_areas/${request.areaId}`);
  const addressesRef = userRef.collection('addresses');

  await db.runTransaction(async (tx) => {
    const [[userSnap, appSnap, areaSnap], addresses] = await Promise.all([
      tx.getAll(userRef, appRef, areaRef),
      tx.get(addressesRef),
    ]);
    if (!userSnap.exists) throw refused('profile');

    const previous = addresses.docs.find((doc) => doc.id === request.id);
    const reason = checkAddress({
      request,
      stored: addresses.docs
        .map((doc) => readStoredAddress(doc.id, doc.data()))
        .filter((address) => address !== null),
      storedCount: addresses.size,
      exists: previous !== undefined,
      area: readDeliveryArea(areaSnap.id, areaSnap.data()),
      maxAddresses: readMaxAddresses(appSnap.data()),
    });
    if (reason !== null) throw refused(reason);

    const { label, name, areaId, description, location, restoreCreatedAt } = request;
    tx.set(addressesRef.doc(request.id), {
      label,
      name,
      areaId,
      description,
      location,
      createdAt: createdAtOf(previous?.get('createdAt'), restoreCreatedAt),
      updatedAt: FieldValue.serverTimestamp(),
    });
  });
}

function refused(reason: string): HttpsError {
  return new HttpsError('failed-precondition', 'Address refused.', { reason });
}

// The list order comes from createdAt, so an address keeps its first one. A stored value that is
// not a timestamp (a bad doc) counts as none: the save repairs it.
function createdAtOf(stored: unknown, restoreCreatedAt: number | null): Timestamp | FieldValue {
  if (stored instanceof Timestamp) return stored;
  return restoreCreatedAt === null ? FieldValue.serverTimestamp() : Timestamp.fromMillis(restoreCreatedAt);
}
