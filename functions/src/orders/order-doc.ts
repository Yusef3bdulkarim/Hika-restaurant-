// Stored order reader (plan checkout_payment/03 task 01): the parts of `orders/{id}` that decide
// what can still happen to an order, read strictly. A bad value is a ConfigError('order'): the
// server wrote the doc, so nothing in it is guessed. `readOrder` leaves the account to pay, the
// lines and the rest of the bill unchecked; `readFullOrder` (plan checkout_payment/04 task 01)
// reads the whole order, for the staff messages.

import { normalizeCode } from '../cart/promo.js';
import type { SizeKey } from '../cart/request.js';
import type { Instapay, TransferMethod, VodafoneCash } from '../checkout/payments.js';
import { readFullAddress } from '../core/address-doc.js';
import { readConfigDoc } from '../core/config-doc.js';
import {
  asDocMap,
  BadDoc,
  type DocMap,
  isPresent,
  readBool,
  readInt,
  readNonEmptyString,
  toDate,
} from '../core/doc-fields.js';
import { isPhone } from '../core/phone.js';
import type { OrderAddress, OrderBill, OrderTimeDoc, WaitsForOpening } from './build-order.js';
import type { CancelledBy } from './cancel-order.js';
import type { OrderFlavor, OrderLine, OrderMealPick, OrderNamedId } from './order-lines.js';
import type { OrderType } from './request.js';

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
  // null when it does not wait, and for an order of before the field.
  waitsForOpening: WaitsForOpening | null;
  // `bill.balance`: what goes back when the order is cancelled.
  balanceUsed: number;
  code: string | null;
  payment: StoredPayment;
}

// The transfer with the account to pay; `changePayment` replaces it with the method.
export type FullTransfer =
  | (StoredTransfer & { method: 'vodafoneCash'; to: VodafoneCash })
  | (StoredTransfer & { method: 'instapay'; to: Instapay });

export type FullPayment = { method: 'cash' } | FullTransfer;

export interface OrderCancel {
  by: CancelledBy;
  at: Date;
}

export interface OrderContact {
  // null when the profile had no name.
  name: string | null;
  phone: string;
}

// The whole order. [address] is null for pickup; [cancel] is there only when it is cancelled.
export interface FullOrder extends StoredOrder {
  number: number;
  type: OrderType;
  address: OrderAddress | null;
  contact: OrderContact;
  lines: OrderLine[];
  bill: OrderBill;
  payment: FullPayment;
  cancel: OrderCancel | null;
}

export const STATUSES: readonly StoredOrderStatus[] = [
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

const ORDER_TYPES: readonly OrderType[] = ['delivery', 'pickup'];
const SIZES: readonly SizeKey[] = ['small', 'medium', 'large'];
const CANCELLED_BY: readonly CancelledBy[] = ['customer', 'hold'];

export function readOrder(data: unknown): StoredOrder {
  return readConfigDoc('order', data, (doc) => ({
    uid: readNonEmptyString(doc, 'uid'),
    status: readStatus(doc),
    createdAt: toDate(doc.createdAt),
    time: readTime(doc),
    waitsForOpening: readWaitsForOpening(doc),
    balanceUsed: readIntFrom(asDocMap(doc.bill), 'balance', 0),
    code: readCode(doc),
    payment: readPayment(asDocMap(doc.payment)),
  }));
}

// What `readOrder` reads, then the rest of the doc.
export function readFullOrder(data: unknown): FullOrder {
  const order = readOrder(data);
  return readConfigDoc('order', data, (doc) => {
    const type = oneOf(ORDER_TYPES, doc.type, 'type');
    return {
      ...order,
      number: readIntFrom(doc, 'number', 1),
      type,
      address: readAddress(doc, type),
      contact: readContact(asDocMap(doc.contact)),
      lines: readLines(doc.lines),
      bill: readBill(asDocMap(doc.bill)),
      payment: readFullPayment(order.payment, asDocMap(doc.payment)),
      cancel: readCancel(doc, order.status),
    };
  });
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

// A missing key is an order of before the field (plan checkout_payment/10 C3). Inside the map only an
// explicit null means closed by hand.
function readWaitsForOpening(doc: DocMap): WaitsForOpening | null {
  if (!isPresent(doc.waitsForOpening)) return null;
  const { opensAt } = asDocMap(doc.waitsForOpening);
  return { opensAt: opensAt === null ? null : toDate(opensAt) };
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

// A delivery has its address, a pickup has an explicit null.
function readAddress(doc: DocMap, type: OrderType): OrderAddress | null {
  if (type === 'pickup') {
    if (doc.address !== null) throw new BadDoc('Address on a pickup');
    return null;
  }
  const address = asDocMap(doc.address);
  const full = readFullAddress(readNonEmptyString(address, 'id'), address);
  if (full === null) throw new BadDoc('Bad address');
  return { ...full, areaName: readNonEmptyString(address, 'areaName') };
}

function readContact(contact: DocMap): OrderContact {
  const { phone } = contact;
  if (!isPhone(phone)) throw new BadDoc('Bad contact phone');
  return { name: readNullableString(contact, 'name'), phone };
}

// At least one line, as placeOrder takes them.
function readLines(value: unknown): OrderLine[] {
  if (!Array.isArray(value) || value.length === 0) throw new BadDoc('No lines');
  return value.map((entry) => readLine(asDocMap(entry)));
}

function readLine(line: DocMap): OrderLine {
  const common = {
    name: readNonEmptyString(line, 'name'),
    imageUrl: readNullableString(line, 'imageUrl'),
    note: readNullableString(line, 'note'),
    qty: readIntFrom(line, 'qty', 1),
    unitPrice: readIntFrom(line, 'unitPrice', 0),
  };
  switch (line.type) {
    case 'item':
      return {
        type: 'item',
        itemId: readNonEmptyString(line, 'itemId'),
        ...common,
        size: readSize(line),
        addons: readList(line.addons, readNamedId),
        flavors: readList(line.flavors, readFlavor),
        offerSaving: readIntFrom(line, 'offerSaving', 0),
      };
    case 'meal':
      return {
        type: 'meal',
        mealId: readNonEmptyString(line, 'mealId'),
        ...common,
        picks: readList(line.picks, readPick),
      };
    default:
      throw new BadDoc('Unknown line type');
  }
}

function readList<T>(value: unknown, read: (entry: DocMap) => T): T[] {
  if (!Array.isArray(value)) throw new BadDoc('Not a list');
  return value.map((entry) => read(asDocMap(entry)));
}

function readNamedId(entry: DocMap): OrderNamedId {
  return { id: readNonEmptyString(entry, 'id'), name: readNonEmptyString(entry, 'name') };
}

function readFlavor(entry: DocMap): OrderFlavor {
  return { ...readNamedId(entry), count: readIntFrom(entry, 'count', 1) };
}

function readPick(entry: DocMap): OrderMealPick {
  return { itemId: readNonEmptyString(entry, 'itemId'), name: readNonEmptyString(entry, 'name'), size: readSize(entry) };
}

// Only an explicit null means no size.
function readSize(doc: DocMap): SizeKey | null {
  return doc.size === null ? null : oneOf(SIZES, doc.size, 'size');
}

// [deliveryFee] is null for pickup and by phone.
function readBill(bill: DocMap): OrderBill {
  return {
    subtotal: readIntFrom(bill, 'subtotal', 0),
    discount: readIntFrom(bill, 'discount', 0),
    deliveryFee: bill.deliveryFee === null ? null : readIntFrom(bill, 'deliveryFee', 0),
    deliveryFree: readBool(bill, 'deliveryFree'),
    balance: readIntFrom(bill, 'balance', 0),
    savings: readIntFrom(bill, 'savings', 0),
    total: readIntFrom(bill, 'total', 0),
  };
}

// Cash has no account; a transfer has the account of its method.
function readFullPayment(payment: StoredPayment, doc: DocMap): FullPayment {
  switch (payment.method) {
    case 'cash':
      return payment;
    case 'vodafoneCash':
      return { ...payment, method: 'vodafoneCash', to: readVodafoneCash(asDocMap(doc.to)) };
    case 'instapay':
      return { ...payment, method: 'instapay', to: readInstapay(asDocMap(doc.to)) };
  }
}

function readVodafoneCash(to: DocMap): VodafoneCash {
  const { number } = to;
  if (!isPhone(number)) throw new BadDoc('Bad account number');
  return { number, name: readNonEmptyString(to, 'name') };
}

function readInstapay(to: DocMap): Instapay {
  const { link } = to;
  if (link !== null && (typeof link !== 'string' || URL.parse(link)?.protocol !== 'https:')) {
    throw new BadDoc('Bad account link');
  }
  return { address: readNonEmptyString(to, 'address'), name: readNonEmptyString(to, 'name'), link };
}

// Written with the cancelled status, and only then.
function readCancel(doc: DocMap, status: StoredOrderStatus): OrderCancel | null {
  if (status !== 'cancelled') {
    if (doc.cancel !== undefined) throw new BadDoc('Cancel on an order not cancelled');
    return null;
  }
  const cancel = asDocMap(doc.cancel);
  return { by: oneOf(CANCELLED_BY, cancel.by, 'cancel by'), at: toDate(cancel.at) };
}

// Only an explicit null means none: a missing key is a bad doc.
function readNullableString(doc: DocMap, key: string): string | null {
  return doc[key] === null ? null : readNonEmptyString(doc, key);
}

function oneOf<T>(known: readonly T[], value: unknown, name: string): T {
  const found = known.find((candidate) => candidate === value);
  if (found === undefined) throw new BadDoc(`Unknown ${name}`);
  return found;
}

// A whole number of at least [min].
export function readIntFrom(doc: DocMap, key: string, min: number): number {
  const value = readInt(doc, key);
  if (value < min) throw new BadDoc(`Below ${String(min)}: ${key}`);
  return value;
}
