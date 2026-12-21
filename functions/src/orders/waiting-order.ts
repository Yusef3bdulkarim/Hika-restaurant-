// What the calls on an order that waits for its transfer share (plan checkout_payment/03 task 04):
// the read of the order in the transaction, and the refusals with their reason. The read and the
// waiting check are apart, so a call that comes again can be answered from the order (R18) before
// notWaiting refuses it.

import { type DocumentReference, getFirestore, type Transaction } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/https';

import { readOrder, type StoredOrder, type StoredTransfer } from './order-doc.js';

export interface OwnOrder {
  ref: DocumentReference;
  order: StoredOrder;
}

type Refusal = 'orderMissing' | 'notWaiting' | 'holdOver' | 'methodOff' | 'pictureMissing';

// The order of this account. Another account's order is answered as a missing one (R19), so the
// owner is checked before the strict read: a bad doc of another account gives the same answer too.
export async function readOwnOrder(tx: Transaction, uid: string, orderId: string): Promise<OwnOrder> {
  const ref = getFirestore().doc(`orders/${orderId}`);
  const snap = await tx.get(ref);
  if (snap.get('uid') !== uid) throw refused('orderMissing');
  return { ref, order: readOrder(snap.data()) };
}

// The transfer the order waits for. Sent, cancelled or cash already: refused. The end of the hold
// is not checked here: only startReceiptUpload stops at it (R6, R7).
export function waitingPaymentOf({ status, payment }: StoredOrder): StoredTransfer {
  if (status !== 'awaitingReceipt' || payment.method === 'cash') throw refused('notWaiting');
  return payment;
}

export function refused(reason: Refusal): HttpsError {
  return new HttpsError('failed-precondition', 'Order refused.', { reason });
}
