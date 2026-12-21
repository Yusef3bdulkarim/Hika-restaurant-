// changePayment (plan checkout_payment/03 task 07, R7, R12-R14): the customer pays the waiting order
// another way. The other transfer method must be on, and its account is copied into the order: the
// hold and the picture stay. Cash ends the waiting: the order is received, and as soon as possible
// is counted again from now. Nothing else is checked again: the order was accepted before. The end
// of the hold is not checked: until the job ends it, a change is taken.
// Logs hold the uid, the order id and an error code only (R20), and the bad field names of
// `config/payments`, never their values.

import { getFirestore, type Transaction } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { HttpsError } from 'firebase-functions/https';

import { type Instapay, readPayments, type TransferMethod, type VodafoneCash } from '../checkout/payments.js';
import { toHttpsError } from '../core/errors.js';
import type { StoredOrder } from './order-doc.js';
import { type ChangePaymentRequest, parseChangePayment } from './transfer-request.js';
import { readOwnOrder, refused, waitingPaymentOf } from './waiting-order.js';

// The app reads the new method from the live order.
export type ChangePaymentAnswer = Record<string, never>;

export async function handleChangePayment(
  data: unknown,
  auth: { uid: string } | undefined,
  now: Date,
): Promise<ChangePaymentAnswer> {
  if (auth === undefined) {
    throw new HttpsError('unauthenticated', 'Sign in first.');
  }
  // No details: the app never sends a bad payload, so it is a bug or a script.
  const parsed = parseChangePayment(data);
  if (!parsed.ok) {
    throw new HttpsError('invalid-argument', 'Invalid payment change.');
  }

  const { uid } = auth;
  const { orderId } = parsed.value;
  try {
    await changePayment(uid, parsed.value, now);
    return {};
  } catch (error) {
    throw toHttpsError(error, { fn: 'changePayment', uid, orderId });
  }
}

async function changePayment(uid: string, { orderId, method }: ChangePaymentRequest, now: Date): Promise<void> {
  await getFirestore().runTransaction(async (tx) => {
    const { ref, order } = await readOwnOrder(tx, uid, orderId);
    // The same call again (R18): nothing to write, whatever the status is now.
    if (order.payment.method === method) return;
    // Only for its refusal.
    waitingPaymentOf(order);

    if (method === 'cash') {
      // `payment` whole, so nothing of the transfer stays.
      tx.update(ref, { status: 'received', payment: { method }, ...newTimeOf(order, now) });
      return;
    }
    const to = await readAccount(tx, method);
    // Field paths, so the rest of `payment` stays. `to` is replaced whole.
    tx.update(ref, { 'payment.method': method, 'payment.to': to });
  });
}

// The account to pay, when the method is on (R12). readPayments gives none when transfers are off.
async function readAccount(tx: Transaction, method: TransferMethod): Promise<VodafoneCash | Instapay> {
  const snap = await tx.get(getFirestore().doc('config/payments'));
  const payments = readPayments(snap.data());
  if (payments.problems.length > 0) {
    logger.warn('changePayment bad payments config', { problems: payments.problems });
  }
  const account = payments[method];
  if (account === null) throw refused('methodOff');
  return account;
}

// R13: the same minutes, counted from now. A set time, or none, stays: nothing to write.
function newTimeOf({ time, createdAt }: StoredOrder, now: Date): { 'time.expectedAt'?: Date } {
  if (time?.kind !== 'asap') return {};
  const waitMs = time.expectedAt.getTime() - createdAt.getTime();
  return { 'time.expectedAt': new Date(now.getTime() + waitMs) };
}
