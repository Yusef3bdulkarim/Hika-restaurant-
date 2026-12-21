// startReceiptUpload (plan checkout_payment/03 task 04, R1, R5, R6): called before every upload of
// a receipt picture. The server names the file, a new name each time, and stores it in the order:
// Storage takes that name only. An upload that starts in the last 10 minutes of the hold adds 10
// minutes to it, once.
// Logs hold the uid, the order id and an error code only (R20).

import { randomUUID } from 'node:crypto';

import { getFirestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/https';

import { toHttpsError } from '../core/errors.js';
import { parseStartReceiptUpload } from './transfer-request.js';
import { readOwnOrder, refused, waitingPaymentOf } from './waiting-order.js';

// The app uploads to receipts/{uid}/{orderId}/{file}.
export interface StartReceiptUploadAnswer {
  file: string;
}

// How near the end of the hold an upload adds time, and how much it adds (R5).
const EXTENSION_MS = 10 * 60_000;

export async function handleStartReceiptUpload(
  data: unknown,
  auth: { uid: string } | undefined,
  now: Date,
): Promise<StartReceiptUploadAnswer> {
  if (auth === undefined) {
    throw new HttpsError('unauthenticated', 'Sign in first.');
  }
  // No details: the app never sends a bad payload, so it is a bug or a script.
  const parsed = parseStartReceiptUpload(data);
  if (!parsed.ok) {
    throw new HttpsError('invalid-argument', 'Invalid order.');
  }

  const { uid } = auth;
  const { orderId } = parsed.value;
  try {
    return await startReceiptUpload(uid, orderId, now);
  } catch (error) {
    throw toHttpsError(error, { fn: 'startReceiptUpload', uid, orderId });
  }
}

function startReceiptUpload(uid: string, orderId: string, now: Date): Promise<StartReceiptUploadAnswer> {
  // Random, so it cannot be guessed. No extension: the picture may be a JPEG or a PNG.
  const file = randomUUID();

  return getFirestore().runTransaction(async (tx) => {
    const { ref, order } = await readOwnOrder(tx, uid, orderId);
    const { holdUntil, holdExtended } = waitingPaymentOf(order);
    const left = holdUntil.getTime() - now.getTime();
    if (left <= 0) throw refused('holdOver');

    // Field paths, so the rest of `payment` stays. holdExtended is written as true only.
    const extension =
      left < EXTENSION_MS && !holdExtended
        ? { 'payment.holdUntil': new Date(holdUntil.getTime() + EXTENSION_MS), 'payment.holdExtended': true }
        : {};
    tx.update(ref, { 'payment.uploadFile': file, ...extension });
    return { file };
  });
}
