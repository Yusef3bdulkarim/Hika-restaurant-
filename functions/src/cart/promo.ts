// Code check (plan cart/01 task 05, B4, P2, Q3): one promo code against the cart subtotal
// gives its state and discount. The doc schema is menu 07 A1 and the field rules mirror the
// app's lib/features/offers/data/models/promo_code_model.dart. The app only sees docs with
// `public == true` and `active == true` (its query); the server reads by id, so both are
// required bools here, private codes work and `active` is decided by the check.

const CODE_SHAPE = /^[A-Za-z0-9]{3,20}$/;
const PERCENT_MIN = 1;
const PERCENT_MAX = 99;

export type PromoValue =
  | { type: 'percent'; percent: number; maxDiscount: number | null }
  | { type: 'amount'; amount: number };

export interface PromoCodeDoc {
  active: boolean;
  value: PromoValue;
  // The lowest subtotal the code works on, null when there is none.
  minOrder: number | null;
  endsAt: Date;
}

export type CodeCheck =
  | { code: string; state: 'applied'; discount: number }
  | { code: string; state: 'belowMin'; minOrder: number; left: number }
  | { code: string; state: 'notFound' }
  | { code: string; state: 'expired'; endsAt: Date }
  | { code: string; state: 'used' };

export interface CodeCheckInput {
  // Already normalized (normalizeCode).
  code: string;
  // The raw `promo_codes/{code}` data, undefined when the doc is missing.
  doc: unknown;
  // `promo_redemptions/{uid}_{code}` exists: every code works once per account (P2).
  redeemed: boolean;
  subtotal: number;
  now: Date;
}

type DocMap = Record<string, unknown>;

// Thrown by the field readers on a bad value; readPromoCode turns it into null.
class BadDoc extends Error {}

// Trimmed and upper-cased, or null when it is not 3-20 ASCII letters or digits. The shape is
// checked before upper-casing, so a non-ASCII letter that upper-cases to ASCII is refused.
export function normalizeCode(raw: string): string | null {
  const trimmed = raw.trim();
  return CODE_SHAPE.test(trimmed) ? trimmed.toUpperCase() : null;
}

// A typed code, or null for a bad doc (wrong type, fraction, value out of range, missing field).
export function readPromoCode(data: unknown): PromoCodeDoc | null {
  try {
    const doc = asDocMap(data);
    readBool(doc, 'public');
    return {
      active: readBool(doc, 'active'),
      value: readValue(doc),
      minOrder: readOptionalAmount(doc, 'minOrder'),
      endsAt: toDate(doc.endsAt),
    };
  } catch (error) {
    if (error instanceof BadDoc) return null;
    throw error;
  }
}

// First match wins: notFound · expired · used · belowMin · applied.
export function checkCode({ code, doc, redeemed, subtotal, now }: CodeCheckInput): CodeCheck {
  const promo = doc === undefined ? null : readPromoCode(doc);
  if (promo === null || !promo.active) return { code, state: 'notFound' };
  if (now.getTime() >= promo.endsAt.getTime()) return { code, state: 'expired', endsAt: promo.endsAt };
  if (redeemed) return { code, state: 'used' };
  if (promo.minOrder !== null && subtotal < promo.minOrder) {
    return { code, state: 'belowMin', minOrder: promo.minOrder, left: promo.minOrder - subtotal };
  }
  return { code, state: 'applied', discount: discountOf(promo.value, subtotal) };
}

function discountOf(value: PromoValue, subtotal: number): number {
  if (value.type === 'amount') return Math.min(value.amount, subtotal);
  const discount = Math.floor((subtotal * value.percent) / 100);
  return value.maxDiscount === null ? discount : Math.min(discount, value.maxDiscount);
}

// `maxDiscount` is read for a percent code only, as the app does.
function readValue(doc: DocMap): PromoValue {
  switch (doc.type) {
    case 'percent': {
      const percent = readInt(doc, 'value');
      if (percent < PERCENT_MIN || percent > PERCENT_MAX) throw new BadDoc('Percent out of 1-99');
      return { type: 'percent', percent, maxDiscount: readOptionalAmount(doc, 'maxDiscount') };
    }
    case 'amount':
      return { type: 'amount', amount: readAmount(doc, 'value') };
    default:
      throw new BadDoc('Unknown code type');
  }
}

// Whole pounds, 1 or more.
function readAmount(doc: DocMap, key: string): number {
  const amount = readInt(doc, key);
  if (amount < 1) throw new BadDoc(`Below 1: ${key}`);
  return amount;
}

// Absent or null = none, as the app's `== null`.
function readOptionalAmount(doc: DocMap, key: string): number | null {
  const value = doc[key];
  return value === undefined || value === null ? null : readAmount(doc, key);
}

// A whole number; `130.0` is the same number as `130` in JS. A fraction, NaN or Infinity throws.
function readInt(doc: DocMap, key: string): number {
  const value = doc[key];
  if (typeof value !== 'number' || !Number.isInteger(value)) throw new BadDoc(`Not a whole number: ${key}`);
  return value;
}

function readBool(doc: DocMap, key: string): boolean {
  const value = doc[key];
  if (typeof value !== 'boolean') throw new BadDoc(`Not a bool: ${key}`);
  return value;
}

function asDocMap(value: unknown): DocMap {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) throw new BadDoc('Not a map');
  return value as DocMap;
}

// A Firestore Timestamp (anything with `toDate()`) as a valid Date. Same rule as menu-docs.ts,
// which does not export its reader.
function toDate(value: unknown): Date {
  if (!hasToDate(value)) throw new BadDoc('Not a timestamp');
  const date = value.toDate();
  if (!(date instanceof Date) || Number.isNaN(date.getTime())) throw new BadDoc('Not a date');
  return date;
}

function hasToDate(value: unknown): value is { toDate(): unknown } {
  return typeof value === 'object' && value !== null && typeof (value as DocMap).toDate === 'function';
}
