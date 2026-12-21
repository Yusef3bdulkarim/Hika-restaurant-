// Stored order reader (plan checkout_payment/03 task 01): the parts of `orders/{id}` that decide
// what can still happen to an order, read strictly. A bad value is a ConfigError('order'): the
// server wrote the doc, so nothing in it is guessed. Parts not read here (the account to pay, the
// lines, the rest of the bill) are not checked.

import { normalizeCode } from '../cart/promo.js';
import type { TransferMethod } from '../checkout/payments.js';
import { readConfigDoc } from '../core/config-doc.js';
import { asDocMap, BadDoc, type DocMap, readInt, readNonEmptyString, toDate } from '../core/doc-fields.js';
import type { OrderTimeDoc } from './build-order.js';

// Every status an order can have: the first ones (W15), then those of 03 and E8.
export type StoredOrderStatus =
  | 'received'
  | 'awaitingReceipt'
  | 'underReview'
  | 'receiptRejected'
  | 'preparing'
  | 'onTheWay'
  | 'ready'
  | 'delivered'
  | 'cancelled';

// [sender] is null when the customer gave none (InstaPay only).
export interface OrderReceipt {
  file: string;
  sender: string | null;
  sentAt: Date;
  attempt: number;
}

export interface StoredTransfer {
  method: TransferMethod;
  holdUntil: Date;
  reviewMinutes: number;
  // The last name given for an upload; null before the first one.
  uploadFile: string | null;
  holdExtended: boolean;
  // null until it is sent.
  receipt: OrderReceipt | null;
}

export type StoredPayment = { method: 'cash' } | StoredTransfer;

export interface StoredOrder {
  uid: string;
  status: StoredOrderStatus;
  createdAt: Date;
  time: OrderTimeDoc;
  // `bill.balance`: what goes back when the order is cancelled.
  balanceUsed: number;
  code: string | null;
  payment: StoredPayment;
}

const STATUSES: readonly StoredOrderStatus[] = [
  'received',
  'awaitingReceipt',
  'underReview',
  'receiptRejected',
  'preparing',
  'onTheWay',
  'ready',
  'delivered',
  'cancelled',
];

export function readOrder(data: unknown): StoredOrder {
  return readConfigDoc('order', data, (doc) => ({
    uid: readNonEmptyString(doc, 'uid'),
    status: readStatus(doc),
    createdAt: toDate(doc.createdAt),
    time: readTime(doc),
    balanceUsed: readIntFrom(asDocMap(doc.bill), 'balance', 0),
    code: readCode(doc),
    payment: readPayment(asDocMap(doc.payment)),
  }));
}

function readStatus(doc: DocMap): StoredOrderStatus {
  const status = STATUSES.find((known) => known === doc.status);
  if (status === undefined) throw new BadDoc('Unknown status');
  return status;
}

// Only an explicit null means no time (by phone): a missing key is a bad doc.
function readTime(doc: DocMap): OrderTimeDoc {
  if (doc.time === null) return null;
  const time = asDocMap(doc.time);
  switch (time.kind) {
    case 'asap':
      return { kind: 'asap', expectedAt: toDate(time.expectedAt) };
    case 'slot':
      return { kind: 'slot', from: toDate(time.from), to: toDate(time.to) };
    default:
      throw new BadDoc('Unknown time kind');
  }
}

// Only an explicit null means no code. It is stored normalized, as in the redemption's id.
function readCode(doc: DocMap): string | null {
  if (doc.code === null) return null;
  const code = readNonEmptyString(doc, 'code');
  if (normalizeCode(code) !== code) throw new BadDoc('Bad code');
  return code;
}

function readPayment(payment: DocMap): StoredPayment {
  const { method } = payment;
  switch (method) {
    case 'cash':
      return { method };
    case 'vodafoneCash':
    case 'instapay':
      return {
        method,
        holdUntil: toDate(payment.holdUntil),
        reviewMinutes: readIntFrom(payment, 'reviewMinutes', 1),
        uploadFile: payment.uploadFile === undefined ? null : readNonEmptyString(payment, 'uploadFile'),
        holdExtended: readHoldExtended(payment),
        receipt: payment.receipt === undefined ? null : readReceipt(asDocMap(payment.receipt)),
      };
    default:
      throw new BadDoc('Unknown payment method');
  }
}

// Written as true only; absent = not extended.
function readHoldExtended(payment: DocMap): boolean {
  if (payment.holdExtended === undefined) return false;
  if (payment.holdExtended !== true) throw new BadDoc('Bad holdExtended');
  return true;
}

function readReceipt(receipt: DocMap): OrderReceipt {
  return {
    file: readNonEmptyString(receipt, 'file'),
    sender: receipt.sender === null ? null : readNonEmptyString(receipt, 'sender'),
    sentAt: toDate(receipt.sentAt),
    attempt: readIntFrom(receipt, 'attempt', 1),
  };
}

function readIntFrom(doc: DocMap, key: string, min: number): number {
  const value = readInt(doc, key);
  if (value < min) throw new BadDoc(`Below ${String(min)}: ${key}`);
  return value;
}
