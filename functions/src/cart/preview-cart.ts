// previewCart (plan cart/01 task 09, B10): checks the request and the caller, then returns the
// bill `readCart` builds with the database. Logs hold the uid and an error code only.

import { getFirestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/https';

import { toHttpsError } from '../core/errors.js';
import type { Bill } from './bill.js';
import { readCart } from './read-cart.js';
import { parseCartRequest } from './request.js';

// The part of the callable's `request.auth` this handler reads. `AuthData` fits it.
export interface CartCaller {
  uid: string;
}

export async function handlePreviewCart(
  data: unknown,
  auth: CartCaller | undefined,
  now: Date = new Date(),
): Promise<Bill> {
  if (auth === undefined) {
    throw new HttpsError('unauthenticated', 'Sign in first.');
  }
  // No details: the app never sends a bad cart, so it is a bug or a script (B10).
  const parsed = parseCartRequest(data);
  if (!parsed.ok) {
    throw new HttpsError('invalid-argument', 'Invalid cart.');
  }

  const { uid } = auth;
  try {
    const { bill } = await readCart(getFirestore(), uid, parsed.value, now);
    return bill;
  } catch (error) {
    throw toHttpsError(error, { fn: 'previewCart', uid });
  }
}
