// Payload check for placeOrder (plan checkout_payment/02 task 05): the unknown payload becomes a
// typed request, or it is refused as a whole. Every key is required, null where the contract
// allows it; unknown keys are refused. Lines are the previewCart lines with their note (W18).
// The id is made by the app (W1); whose it is, is the transaction's check.

import { isPromoCode, type NotedLineInput, parseLines } from '../cart/request.js';
import type { TransferMethod } from '../checkout/payments.js';
import { asRecord, hasOnlyKeys, isDocId } from '../core/payload.js';
import { isPhone } from '../core/phone.js';

export type OrderType = 'delivery' | 'pickup';

export type PaymentMethod = 'cash' | TransferMethod;

// [start] is the real start of the slot, as checkoutOptions gave it (ISO 8601 UTC).
export type OrderTime = { kind: 'asap' } | { kind: 'slot'; start: string };

// What the bill showed (W5). [deliveryFee] is null when no fee was shown (pickup, by phone).
export interface SeenBill {
  discount: number;
  deliveryFee: number | null;
  balance: number;
}

export interface PlaceOrderRequest {
  id: string;
  lines: NotedLineInput[];
  promoCode: string | null;
  useBalance: boolean;
  type: OrderType;
  // Set for delivery, null for pickup.
  addressId: string | null;
  time: OrderTime;
  phone: string;
  payment: PaymentMethod;
  seen: SeenBill;
  appVersion: string;
}

export type PlaceOrderResult = { ok: true; value: PlaceOrderRequest } | { ok: false };

// The rule of the app for a version (app_config.dart): numeric parts only.
const VERSION_PATTERN = /^\d{1,9}(\.\d{1,9})*$/;
const PAYMENTS: readonly PaymentMethod[] = ['cash', 'vodafoneCash', 'instapay'];

const PAYLOAD_KEYS = [
  'id',
  'lines',
  'promoCode',
  'useBalance',
  'type',
  'addressId',
  'time',
  'phone',
  'payment',
  'seen',
  'appVersion',
];
const ASAP_KEYS = ['kind'];
const SLOT_KEYS = ['kind', 'start'];
const SEEN_KEYS = ['discount', 'deliveryFee', 'balance'];

const REFUSED = { ok: false } as const;

export function parsePlaceOrder(data: unknown): PlaceOrderResult {
  const payload = asRecord(data);
  if (payload === null || !hasOnlyKeys(payload, PAYLOAD_KEYS)) return REFUSED;

  const { id, useBalance, phone, appVersion } = payload;
  const lines = parseLines(payload.lines, true);
  const promoCode = parsePromoCode(payload.promoCode);
  const place = parsePlace(payload.type, payload.addressId);
  const time = parseTime(payload.time);
  const payment = PAYMENTS.find((method) => method === payload.payment);
  const seen = parseSeen(payload.seen);
  if (
    !isDocId(id) ||
    lines === null ||
    promoCode === undefined ||
    typeof useBalance !== 'boolean' ||
    place === null ||
    time === null ||
    !isPhone(phone) ||
    payment === undefined ||
    seen === null ||
    !isVersion(appVersion)
  ) {
    return REFUSED;
  }
  return {
    ok: true,
    value: { id, lines, promoCode, useBalance, ...place, time, phone, payment, seen, appVersion },
  };
}

// undefined = refused (a missing key too); null = no code.
function parsePromoCode(value: unknown): string | null | undefined {
  if (value === null) return null;
  return isPromoCode(value) ? value : undefined;
}

// Delivery needs an address id; pickup sends null.
function parsePlace(type: unknown, addressId: unknown): Pick<PlaceOrderRequest, 'type' | 'addressId'> | null {
  switch (type) {
    case 'delivery':
      return isDocId(addressId) ? { type, addressId } : null;
    case 'pickup':
      return addressId === null ? { type, addressId } : null;
    default:
      return null;
  }
}

function parseTime(value: unknown): OrderTime | null {
  const time = asRecord(value);
  if (time === null) return null;
  switch (time.kind) {
    case 'asap':
      return hasOnlyKeys(time, ASAP_KEYS) ? { kind: 'asap' } : null;
    case 'slot':
      return hasOnlyKeys(time, SLOT_KEYS) && isIsoInstant(time.start) ? { kind: 'slot', start: time.start } : null;
    default:
      return null;
  }
}

// Exactly the form of Date.toISOString, the form checkoutOptions sends: a real date and time.
function isIsoInstant(value: unknown): value is string {
  if (typeof value !== 'string') return false;
  const ms = Date.parse(value);
  return !Number.isNaN(ms) && new Date(ms).toISOString() === value;
}

function parseSeen(value: unknown): SeenBill | null {
  const seen = asRecord(value);
  if (seen === null || !hasOnlyKeys(seen, SEEN_KEYS)) return null;
  const { discount, deliveryFee, balance } = seen;
  if (!isAmount(discount) || (deliveryFee !== null && !isAmount(deliveryFee)) || !isAmount(balance)) {
    return null;
  }
  return { discount, deliveryFee, balance };
}

// A whole number of pounds, 0 or more.
function isAmount(value: unknown): value is number {
  return typeof value === 'number' && Number.isSafeInteger(value) && value >= 0;
}

function isVersion(value: unknown): value is string {
  return typeof value === 'string' && VERSION_PATTERN.test(value);
}
