// endHolds (plan checkout_payment/03 task 09, R7, R15-R17): the job that cancels every order whose
// time to send the receipt is over. The query only finds the orders: each one is read again in its
// own transaction, because it may have been sent, changed, cancelled or extended in between.
// Logs hold the order id and an error code only (R20).

import type { DocumentReference, Firestore } from 'firebase-admin/firestore';

import { toHttpsError } from '../core/errors.js';
import { cancelOrder } from './cancel-order.js';
import { readOrder } from './order-doc.js';

// Returns how many orders were cancelled. An order that fails is logged and the others go on (R17);
// the next run finds it again. A failure of the query is thrown, so the run shows as failed.
export async function endHolds(db: Firestore, now: Date): Promise<number> {
  const over = await db
    .collection('orders')
    .where('status', '==', 'awaitingReceipt')
    .where('payment.holdUntil', '<=', now)
    // No fields: only the refs are used.
    .select()
    .get();

  let cancelled = 0;
  for (const { ref } of over.docs) {
    try {
      if (await endHold(ref, now)) cancelled++;
    } catch (error) {
      // Only for its log.
      toHttpsError(error, { fn: 'endHolds', orderId: ref.id });
    }
  }
  return cancelled;
}

// Whether the order was cancelled: false when its hold is no longer over.
async function endHold(ref: DocumentReference, now: Date): Promise<boolean> {
  const db = ref.firestore;
  return db.runTransaction(async (tx) => {
    const order = readOrder((await tx.get(ref)).data());
    const { uid, status, payment } = order;
    if (status !== 'awaitingReceipt' || payment.method === 'cash' || payment.holdUntil > now) return false;

    const user = await tx.get(db.doc(`users/${uid}`));
    cancelOrder(tx, { ref, order, userExists: user.exists, by: 'hold', now });
    return true;
  });
}
