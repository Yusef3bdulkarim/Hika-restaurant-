// Code check (plan cart/01 task 05, B4, P2, Q3): one promo code against the cart subtotal
// gives its state and discount. The doc schema is menu 07 A1 and the field rules mirror the
// app's lib/features/offers/data/models/promo_code_model.dart. The app only sees docs with
// `public == true` and `active == true` (its query); the server reads by id, so both are
// required bools here, private codes work and `active` is decided by the check.

import { BadDoc, type DocMap, isPresent, readBool, readDoc, readInt, toDate } from '../core/doc-fields.js';

const CODE_SHAPE = /^[A-Za-z0-9]{3,20}$/;
const PERCENT_MIN = 1;
const PERCENT_MAX = 99;

export type PromoValue =
  | { type: 'percent'; percent: number; maxDiscount: number | null }
  | { type: 'amount'; amount: number };

// What a code gives and until when. The app keeps it to work the discount out by itself (plan
// checkout_payment/11 P3).
export interface PromoRule {
  value: PromoValue;
  // The lowest subtotal the code works on, null when there is none.
  minOrder: number | null;
  endsAt: Date;
}

export interface PromoCodeDoc extends PromoRule {
  active: boolean;
}

export type CodeCheck =
  | { code: string; state: 'applied'; discount: number; rule: PromoRule }
  | { code: string; state: 'belowMin'; minOrder: number; left: number; rule: PromoRule }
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

// Trimmed and upper-cased, or null when it is not 3-20 ASCII letters or digits. The shape is
// checked before upper-casing, so a non-ASCII letter that upper-cases to ASCII is refused.
export function normalizeCode(raw: string): string | null {
  const trimmed = raw.trim();
  return CODE_SHAPE.test(trimmed) ? trimmed.toUpperCase() : null;
}

// A typed code, or null for a bad doc (wrong type, fraction, value out of range, missing field).
export function readPromoCode(data: unknown): PromoCodeDoc | null {
  return readDoc(data, (doc) => {
    readBool(doc, 'public');
    return {
      active: readBool(doc, 'active'),
      value: readValue(doc),
      minOrder: readOptionalAmount(doc, 'minOrder'),
      endsAt: toDate(doc.endsAt),
    };
  });
}

// First match wins: notFound · expired · used · belowMin · applied.
export function checkCode({ code, doc, redeemed, subtotal, now }: CodeCheckInput): CodeCheck {
  const promo = doc === undefined ? null : readPromoCode(doc);
  if (promo === null || !promo.active) return { code, state: 'notFound' };
  if (now.getTime() >= promo.endsAt.getTime()) return { code, state: 'expired', endsAt: promo.endsAt };
  if (redeemed) return { code, state: 'used' };
  const { value, minOrder, endsAt } = promo;
  const rule: PromoRule = { value, minOrder, endsAt };
  if (minOrder !== null && subtotal < minOrder) {
    return { code, state: 'belowMin', minOrder, left: minOrder - subtotal, rule };
  }
  return { code, state: 'applied', discount: discountOf(value, subtotal), rule };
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
  return isPresent(doc[key]) ? readAmount(doc, key) : null;
}
