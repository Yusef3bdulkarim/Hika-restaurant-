// Cancel step (plan checkout_payment/03 task 03, R15, R16): the one place that cancels an order
// and gives back what placeOrder took: the balance it used and its code. Writes only, so it comes
// after every read of the transaction: the caller read the order and its user in the same one, and
// checked that the status can still be cancelled. That check is what gives the balance back once.
// Everything else in the order stays as it was.

import { type DocumentReference, FieldValue, type Transaction } from 'firebase-admin/firestore';

import type { StoredOrder } from './order-doc.js';

// 'hold': the time to send the receipt is over.
export type CancelledBy = 'customer' | 'hold';

export interface CancelOrderInput {
  ref: DocumentReference;
  order: StoredOrder;
  // false when the account was deleted: there is no balance to give back to (R16).
  userExists: boolean;
  by: CancelledBy;
  now: Date;
}

export function cancelOrder(tx: Transaction, { ref, order, userExists, by, now }: CancelOrderInput): void {
  const { uid, balanceUsed, code } = order;
  const db = ref.firestore;

  tx.update(ref, { status: 'cancelled', cancel: { by, at: now } });
  if (balanceUsed > 0 && userExists) {
    tx.update(db.doc(`users/${uid}`), { balance: FieldValue.increment(balanceUsed) });
  }
  if (code !== null) {
    tx.delete(db.doc(`promo_redemptions/${uid}_${code}`));
  }
}
