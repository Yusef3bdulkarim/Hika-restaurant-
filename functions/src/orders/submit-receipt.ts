// submitReceipt (plan checkout_payment/03 task 06, R7, R9-R11): the customer sends the receipt of
// the transfer, and the order goes under review. Only the last picture that was started can be
// sent, and it has to be in Storage. The end of the hold is not checked: until the job ends it, a
// receipt is taken. The time of the order stays: its count starts when the payment is accepted.
// Logs hold the uid, the order id and an error code only (R20).

import { getFirestore } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { HttpsError } from 'firebase-functions/https';

import { toHttpsError } from '../core/errors.js';
import type { OrderReceipt, StoredOrder } from './order-doc.js';
import { checkSender, parseSubmitReceipt, type SubmitReceiptRequest } from './transfer-request.js';
import { readOwnOrder, refused, waitingPaymentOf } from './waiting-order.js';

// The app reads the new status from the live order.
export type SubmitReceiptAnswer = Record<string, never>;

export async function handleSubmitReceipt(
  data: unknown,
  auth: { uid: string } | undefined,
  now: Date,
): Promise<SubmitReceiptAnswer> {
  if (auth === undefined) {
    throw new HttpsError('unauthenticated', 'Sign in first.');
  }
  // No details: the app never sends a bad payload, so it is a bug or a script.
  const parsed = parseSubmitReceipt(data);
  if (!parsed.ok) {
    throw new HttpsError('invalid-argument', 'Invalid receipt.');
  }

  const { uid } = auth;
  const { orderId } = parsed.value;
  try {
    await submitReceipt(uid, parsed.value, now);
    return {};
  } catch (error) {
    throw toHttpsError(error, { fn: 'submitReceipt', uid, orderId });
  }
}

async function submitReceipt(uid: string, request: SubmitReceiptRequest, now: Date): Promise<void> {
  const { orderId, file } = request;
  // Before the transaction, so a retry of it does not look again.
  const inStorage = await isInStorage(`receipts/${uid}/${orderId}/${file}`);

  await getFirestore().runTransaction(async (tx) => {
    const { ref, order } = await readOwnOrder(tx, uid, orderId);
    // The same call again (R18): nothing to write, whatever the status is now.
    if (sentFileOf(order) === file) return;

    const { method, uploadFile } = waitingPaymentOf(order);
    const sender = checkSender(method, request.sender);
    if (!sender.ok) throw new HttpsError('invalid-argument', 'Invalid receipt.');
    if (uploadFile !== file || !inStorage) throw refused('pictureMissing');

    const receipt: OrderReceipt = { file, sender: sender.value, sentAt: now, attempt: 1 };
    // A field path, so the rest of `payment` stays.
    tx.update(ref, { status: 'underReview', 'payment.receipt': receipt });
  });
}

// False only when the file is not there: any other failure of Storage is thrown.
async function isInStorage(path: string): Promise<boolean> {
  const [exists] = await getStorage().bucket().file(path).exists();
  return exists;
}

function sentFileOf({ payment }: StoredOrder): string | null {
  return payment.method === 'cash' ? null : (payment.receipt?.file ?? null);
}
