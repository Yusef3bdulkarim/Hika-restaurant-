// placeOrder (plan checkout_payment/02 task 10, W1, W2, W8): one transaction reads, checks,
// compares and writes. The app makes the order id (W1): the same id again gives the stored order
// back with nothing written. The checks run in the W8 order, the first match refuses: profile ·
// maintenance · old version · address · a waiting transfer · changes (`changed`, nothing written).
// Reads, in three rounds: the order and the address · the cart (readCart's two rounds), the
// payments and, for a transfer, the waiting orders · the counter, last, so the busiest doc is held
// for the shortest time and only by an order that is placed.
// Logs hold the uid, the order id and an error code only (W21).

import {
  type DocumentSnapshot,
  FieldValue,
  type Firestore,
  getFirestore,
  type Query,
  type QuerySnapshot,
  type Transaction,
} from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { HttpsError } from 'firebase-functions/https';

import { type CartRead, readCart } from '../cart/read-cart.js';
import { readPayments, readPickupMinutes } from '../checkout/payments.js';
import { readFullAddress } from '../core/address-doc.js';
import { readConfigDoc } from '../core/config-doc.js';
import { readDoc, readInt, readNonEmptyString, toDate } from '../core/doc-fields.js';
import { toHttpsError } from '../core/errors.js';
import { readOpeningHours } from '../core/opening-hours.js';
import { buildOrder } from './build-order.js';
import { type Changes, changesOf } from './compare.js';
import { orderLinesOf } from './order-lines.js';
import { parsePlaceOrder, type PlaceOrderRequest } from './request.js';
import { serviceGateOf } from './service-gate.js';

// [status] is the stored one: the first status, or a later one when the same id comes again (W1).
export type PlaceOrderAnswer =
  | { result: 'placed'; number: number; status: string }
  | ({ result: 'changed' } & Changes);

type Refusal = 'profile' | 'maintenance' | 'update' | 'addressMissing';

const ORDERS = 'orders';
const AWAITING_RECEIPT = 'awaitingReceipt';

export async function handlePlaceOrder(
  data: unknown,
  auth: { uid: string } | undefined,
  now: Date,
): Promise<PlaceOrderAnswer> {
  if (auth === undefined) {
    throw new HttpsError('unauthenticated', 'Sign in first.');
  }
  // No details: the app never sends a bad payload, so it is a bug or a script.
  const parsed = parsePlaceOrder(data);
  if (!parsed.ok) {
    throw new HttpsError('invalid-argument', 'Invalid order.');
  }

  const { uid } = auth;
  const request = parsed.value;
  try {
    return await placeOrder(getFirestore(), uid, request, now);
  } catch (error) {
    throw toHttpsError(error, { fn: 'placeOrder', uid, orderId: request.id });
  }
}

function placeOrder(db: Firestore, uid: string, request: PlaceOrderRequest, now: Date): Promise<PlaceOrderAnswer> {
  const orderRef = db.doc(`${ORDERS}/${request.id}`);
  const addressRef = request.addressId === null ? null : db.doc(`users/${uid}/addresses/${request.addressId}`);
  const counterRef = db.doc('counters/orders');

  return db.runTransaction(async (tx) => {
    // Round 1: the order (W1), and the address, whose area the bill needs.
    // getAll keeps the order of the refs; the address is there only when a ref was sent.
    const [orderSnap, addressSnap] = await tx.getAll(orderRef, ...(addressRef === null ? [] : [addressRef]));
    if (orderSnap.exists) return placedBefore(orderSnap, uid);
    // Missing, bad, or of another account (its id is not under this uid). A pickup sends none.
    const address = addressRef === null ? null : readFullAddress(addressSnap.id, addressSnap.data());

    // Round 2: the cart, the payments and, for a transfer only, the waiting orders (W12).
    const [cart, paymentsSnap, waiting] = await Promise.all([
      readOrderCart(tx, uid, request, address?.areaId ?? null, now),
      tx.get(db.doc('config/payments')),
      request.payment === 'cash' ? null : tx.get(waitingTransfers(db, uid)),
    ]);

    const gate = serviceGateOf(cart.app, request.appVersion);
    if (gate !== null) throw refused(gate);
    if (request.type === 'delivery' && address === null) throw refused('addressMissing');
    const waitingId = waiting === null ? null : waitingTransferOf(waiting, now);
    if (waitingId !== null) {
      throw new HttpsError('failed-precondition', 'Order refused.', { reason: 'transferWaiting', orderId: waitingId });
    }

    // Hours, payments and pickup minutes as checkoutOptions reads them.
    const hours = readOpeningHours(cart.app);
    const payments = readPayments(paymentsSnap.data());
    if (payments.problems.length > 0) {
      logger.warn('placeOrder bad payments config', { problems: payments.problems });
    }
    const pickupMinutes = request.type === 'pickup' ? readPickupMinutes(cart.app) : null;
    const changes = changesOf({ request, bill: cart.bill, area: cart.area, payments, hours, pickupMinutes, now });
    if (changes !== null) return { result: 'changed', ...changes };

    // Round 3: the counter (W14).
    const number = readLastNumber((await tx.get(counterRef)).data()) + 1;
    const order = buildOrder({
      uid,
      number,
      now,
      request,
      bill: cart.bill,
      lines: orderLinesOf(request.lines, cart.lines, cart.items, cart.meals),
      address,
      area: cart.area,
      user: cart.user,
      payments,
      hours,
      pickupMinutes,
    });

    tx.update(counterRef, { last: number });
    tx.create(orderRef, order);
    // Only a code that counts in the bill is used, and only the balance it used is taken.
    if (order.code !== null) {
      tx.create(db.doc(`promo_redemptions/${uid}_${order.code}`), {
        uid,
        code: order.code,
        orderId: request.id,
        createdAt: now,
      });
    }
    if (order.bill.balance > 0) {
      tx.update(db.doc(`users/${uid}`), { balance: FieldValue.increment(-order.bill.balance) });
    }
    return { result: 'placed', number, status: order.status };
  });
}

// W1: the stored order of this account, as it is now. Another account's id is a bad request.
function placedBefore(snap: DocumentSnapshot, uid: string): PlaceOrderAnswer {
  if (snap.get('uid') !== uid) throw new HttpsError('invalid-argument', 'Invalid order.');
  const stored = readDoc(snap.data(), (doc) => ({
    number: readInt(doc, 'number'),
    status: readNonEmptyString(doc, 'status'),
  }));
  if (stored === null) throw new Error('Bad order doc');
  return { result: 'placed', ...stored };
}

// readCart refuses a missing profile with no reason (previewCart's answer); here it is named (W8).
async function readOrderCart(
  tx: Transaction,
  uid: string,
  { lines, promoCode, useBalance }: PlaceOrderRequest,
  areaId: string | null,
  now: Date,
): Promise<CartRead> {
  try {
    return await readCart(tx, uid, { lines, promoCode, useBalance, areaId }, now);
  } catch (error) {
    if (error instanceof HttpsError && error.code === 'failed-precondition') throw refused('profile');
    throw error;
  }
}

// Equality filters only, so no composite index: the hold is checked on the docs read.
function waitingTransfers(db: Firestore, uid: string): Query {
  return db.collection(ORDERS).where('uid', '==', uid).where('status', '==', AWAITING_RECEIPT);
}

// W12: a hold that is over does not count, even before task 03's job closes the order.
function waitingTransferOf(waiting: QuerySnapshot, now: Date): string | null {
  const open = waiting.docs.find((doc) => toDate(doc.get('payment.holdUntil')).getTime() > now.getTime());
  return open?.id ?? null;
}

// W14: a missing or bad counter stops orders; starting again by itself would repeat numbers.
function readLastNumber(data: unknown): number {
  return readConfigDoc('counter', data, (doc) => readInt(doc, 'last'));
}

function refused(reason: Refusal): HttpsError {
  return new HttpsError('failed-precondition', 'Order refused.', { reason });
}
