// Payload check for checkoutOptions (plan checkout_payment/01 task 08): the unknown payload becomes
// a typed request, or it is refused as a whole. Pickup has no other key. Delivery always sends
// `areaId`: null when no address is chosen yet, so a missing key is refused.

import { asRecord, hasOnlyKeys, isDocId } from '../core/payload.js';

export type CheckoutOptionsRequest = { type: 'pickup' } | { type: 'delivery'; areaId: string | null };

export type CheckoutOptionsResult = { ok: true; value: CheckoutOptionsRequest } | { ok: false };

const PICKUP_KEYS = ['type'];
const DELIVERY_KEYS = ['type', 'areaId'];

const REFUSED = { ok: false } as const;

export function parseCheckoutOptions(data: unknown): CheckoutOptionsResult {
  const payload = asRecord(data);
  if (payload === null) return REFUSED;

  switch (payload.type) {
    case 'pickup':
      return hasOnlyKeys(payload, PICKUP_KEYS) ? { ok: true, value: { type: 'pickup' } } : REFUSED;
    case 'delivery': {
      const { areaId } = payload;
      if (!hasOnlyKeys(payload, DELIVERY_KEYS) || (areaId !== null && !isDocId(areaId))) return REFUSED;
      return { ok: true, value: { type: 'delivery', areaId } };
    }
    default:
      return REFUSED;
  }
}
