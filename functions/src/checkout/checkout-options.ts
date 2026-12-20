// checkoutOptions (plan checkout_payment/01 task 08): what the checkout page can choose right now,
// in Cairo time. Reads at most 3 docs in one round: `config/app`, `config/payments`, and the area
// of a delivery with an address. The only checkout file that reads Firestore.
// A bad `config/payments` never stops the answer (V14): its bad field names are logged, never
// their values. The answer holds no account number, name, address or link (V15).

import { type DocumentSnapshot, type Firestore, getFirestore } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { HttpsError } from 'firebase-functions/https';

import { readDeliveryArea } from '../core/delivery-area.js';
import { toHttpsError } from '../core/errors.js';
import { readOpeningHours, workingDays } from '../core/opening-hours.js';
import { readPayments, readPickupMinutes, type TransferMethod, transfersOf } from './payments.js';
import { type CheckoutOptionsRequest, parseCheckoutOptions } from './request.js';
import { type Asap, type SlotDay, asapOf, slotDays } from './times.js';

export type Place = 'ok' | 'byPhone' | 'none' | 'closed' | 'missing';

export interface CheckoutOptions {
  place: Place;
  asap: Asap;
  // The two working days when the place is ok, else none.
  days: SlotDay[];
  transfers: TransferMethod[];
}

// Only an ok place gives minutes: the pickup minutes, or the area's.
type PlaceOf = { place: 'ok'; minutes: number } | { place: Exclude<Place, 'ok'> };

const AREAS = 'delivery_areas';

export async function handleCheckoutOptions(
  data: unknown,
  auth: { uid: string } | undefined,
  now: Date,
): Promise<CheckoutOptions> {
  if (auth === undefined) {
    throw new HttpsError('unauthenticated', 'Sign in first.');
  }
  // No details: the app never sends a bad payload, so it is a bug or a script.
  const parsed = parseCheckoutOptions(data);
  if (!parsed.ok) {
    throw new HttpsError('invalid-argument', 'Invalid checkout options request.');
  }

  const { uid } = auth;
  try {
    return await checkoutOptions(getFirestore(), parsed.value, now);
  } catch (error) {
    throw toHttpsError(error, { fn: 'checkoutOptions', uid });
  }
}

async function checkoutOptions(db: Firestore, request: CheckoutOptionsRequest, now: Date): Promise<CheckoutOptions> {
  const areaId = request.type === 'delivery' ? request.areaId : null;
  // getAll keeps the order of the refs.
  const snaps = await db.getAll(
    db.doc('config/app'),
    db.doc('config/payments'),
    ...(areaId === null ? [] : [db.doc(`${AREAS}/${areaId}`)]),
  );
  const [appSnap, paymentsSnap] = snaps;
  // Read only for a delivery with an area.
  const areaSnap: DocumentSnapshot | undefined = snaps[2];

  const appData = appSnap.data();
  const hours = readOpeningHours(appData);
  const placeOf = request.type === 'pickup' ? pickupPlace(appData) : deliveryPlace(areaId, areaSnap);

  const payments = readPayments(paymentsSnap.data());
  if (payments.problems.length > 0) {
    logger.warn('checkoutOptions bad payments config', { problems: payments.problems });
  }

  const days = workingDays(hours, now);
  if (placeOf.place === 'ok') {
    const { minutes } = placeOf;
    return {
      place: 'ok',
      asap: asapOf({ hours, days, minutes, now }),
      days: slotDays({ hours, days, minutes, now }),
      transfers: transfersOf(payments),
    };
  }

  const asap = asapOf({ hours, days, minutes: null, now });
  return {
    place: placeOf.place,
    // A by phone area takes no transfer at all; with no usable area yet it stays open.
    asap: placeOf.place === 'byPhone' && asap.state === 'ok' ? { ...asap, transfer: false } : asap,
    days: [],
    transfers: transfersOf(payments),
  };
}

function pickupPlace(appData: unknown): PlaceOf {
  return { place: 'ok', minutes: readPickupMinutes(appData) };
}

// As previewCart: no area sent → none · a missing or a bad doc → missing · closed · by phone · ok.
function deliveryPlace(areaId: string | null, areaSnap: DocumentSnapshot | undefined): PlaceOf {
  if (areaId === null) return { place: 'none' };
  const area = readDeliveryArea(areaId, areaSnap?.data());
  if (area === null) return { place: 'missing' };
  if (!area.open) return { place: 'closed' };
  if (area.fee === null) return { place: 'byPhone' };
  // The reader gives minutes to every fixed fee area (G2): none would be a bad doc.
  if (area.minutes === null) return { place: 'missing' };
  return { place: 'ok', minutes: area.minutes };
}
