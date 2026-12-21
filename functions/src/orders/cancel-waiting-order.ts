// cancelWaitingOrder (plan checkout_payment/03 task 08, R7, R15, R16, R18): the customer drops the
// order that waits for its transfer. A cash order and a sent receipt are refused. The end of the
// hold is not checked: until the job ends it, the customer can still cancel.
// Logs hold the uid, the order id and an error code only (R20).

import { getFirestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/https';

import { toHttpsError } from '../core/errors.js';
import { cancelOrder } from './cancel-order.js';
import { parseCancelWaitingOrder } from './transfer-request.js';
import { readOwnOrder, waitingPaymentOf } from './waiting-order.js';

// The app reads the new status from the live order.
export type CancelWaitingOrderAnswer = Record<string, never>;

export async function handleCancelWaitingOrder(
  data: unknown,
  auth: { uid: string } | undefined,
  now: Date,
): Promise<CancelWaitingOrderAnswer> {
  if (auth === undefined) {
    throw new HttpsError('unauthenticated', 'Sign in first.');
  }
  // No details: the app never sends a bad payload, so it is a bug or a script.
  const parsed = parseCancelWaitingOrder(data);
  if (!parsed.ok) {
    throw new HttpsError('invalid-argument', 'Invalid order cancel.');
  }

  const { uid } = auth;
  const { orderId } = parsed.value;
  try {
    await cancelWaitingOrder(uid, orderId, now);
    return {};
  } catch (error) {
    throw toHttpsError(error, { fn: 'cancelWaitingOrder', uid, orderId });
  }
}

async function cancelWaitingOrder(uid: string, orderId: string, now: Date): Promise<void> {
  const db = getFirestore();
  await db.runTransaction(async (tx) => {
    const { ref, order } = await readOwnOrder(tx, uid, orderId);
    // The same call again (R18), or the job was first: nothing to write, whoever cancelled it.
    if (order.status === 'cancelled') return;
    // Only for its refusal.
    waitingPaymentOf(order);

    const user = await tx.get(db.doc(`users/${uid}`));
    cancelOrder(tx, { ref, order, userExists: user.exists, by: 'customer', now });
  });
}
