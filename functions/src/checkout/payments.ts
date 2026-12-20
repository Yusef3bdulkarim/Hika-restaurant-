// Payment and pickup config (plan checkout_payment/01 task 05). `config/payments` is read so that
// a mistake in it never stops cash (V14): it never throws. A method with a bad value is off and
// its field name goes in `problems`; a missing doc, or a bad `holdMinutes` or `reviewMinutes`,
// turns both methods off. `null` is the owner switching a method off: off, no problem. An absent
// field is a bad value, so a typo in a key is reported. `problems` holds names, never values.

import { readConfigDoc } from '../core/config-doc.js';
import { BadDoc, type DocMap, readDoc, readInt, readNonEmptyString } from '../core/doc-fields.js';

export type TransferMethod = 'vodafoneCash' | 'instapay';

export interface VodafoneCash {
  number: string;
  name: string;
}

export interface Instapay {
  address: string;
  name: string;
  link: string | null;
}

// [holdMinutes] and [reviewMinutes] are null when bad: both methods are off then.
export interface Payments {
  vodafoneCash: VodafoneCash | null;
  instapay: Instapay | null;
  holdMinutes: number | null;
  reviewMinutes: number | null;
  problems: string[];
}

const PAYMENTS_DOC = 'payments';
const MIN_HOLD_MINUTES = 15;
const MIN_REVIEW_MINUTES = 1;
const MIN_PICKUP_MINUTES = 1;
const WALLET_NUMBER_PATTERN = /^01\d{9}$/;

export function readPayments(data: unknown): Payments {
  const doc = readDoc(data, (map) => map);
  if (doc === null) {
    return { vodafoneCash: null, instapay: null, holdMinutes: null, reviewMinutes: null, problems: [PAYMENTS_DOC] };
  }

  const problems: string[] = [];
  const vodafoneCash = readMethod(doc, 'vodafoneCash', readVodafoneCash, problems);
  const instapay = readMethod(doc, 'instapay', readInstapay, problems);
  const holdMinutes = readMinutes(doc, 'holdMinutes', MIN_HOLD_MINUTES, problems);
  const reviewMinutes = readMinutes(doc, 'reviewMinutes', MIN_REVIEW_MINUTES, problems);

  if (holdMinutes === null || reviewMinutes === null) {
    return { vodafoneCash: null, instapay: null, holdMinutes, reviewMinutes, problems };
  }
  return { vodafoneCash, instapay, holdMinutes, reviewMinutes, problems };
}

// The methods that are on, Vodafone Cash first.
export function transfersOf(payments: Pick<Payments, TransferMethod>): TransferMethod[] {
  const methods: TransferMethod[] = [];
  if (payments.vodafoneCash !== null) methods.push('vodafoneCash');
  if (payments.instapay !== null) methods.push('instapay');
  return methods;
}

// `config/app.pickupMinutes`: a whole number ≥ 1, else a ConfigError.
export function readPickupMinutes(appData: unknown): number {
  return readConfigDoc('app', appData, (doc) => {
    const pickupMinutes = readInt(doc, 'pickupMinutes');
    if (pickupMinutes < MIN_PICKUP_MINUTES) throw new BadDoc('pickupMinutes below 1');
    return pickupMinutes;
  });
}

function readMethod<T>(doc: DocMap, key: TransferMethod, read: (method: DocMap) => T, problems: string[]): T | null {
  if (doc[key] === null) return null;
  const method = readDoc(doc[key], read);
  if (method === null) problems.push(key);
  return method;
}

function readMinutes(doc: DocMap, key: string, min: number, problems: string[]): number | null {
  const minutes = readDoc(doc, (map) => readInt(map, key));
  if (minutes === null || minutes < min) {
    problems.push(key);
    return null;
  }
  return minutes;
}

function readVodafoneCash(method: DocMap): VodafoneCash {
  const number = method.number;
  if (typeof number !== 'string' || !WALLET_NUMBER_PATTERN.test(number)) throw new BadDoc('Bad number');
  return { number, name: readNonEmptyString(method, 'name') };
}

function readInstapay(method: DocMap): Instapay {
  return {
    address: readNonEmptyString(method, 'address'),
    name: readNonEmptyString(method, 'name'),
    link: readLink(method.link),
  };
}

function readLink(value: unknown): string | null {
  if (value === null) return null;
  if (typeof value !== 'string' || URL.parse(value)?.protocol !== 'https:') throw new BadDoc('Bad link');
  return value;
}
