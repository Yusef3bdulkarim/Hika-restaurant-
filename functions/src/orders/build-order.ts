// Build the order (plan checkout_payment/02 task 09, W11, W14-W17): the checked parts become the
// `orders/{id}` doc. Pure: the caller read the docs, compared (task 07) and took the number, so a
// part that cannot be there after that (a delivery with no area, a transfer that is off) is a
// programming error and throws. Instants are Dates; Firestore stores them as Timestamps.

import type { Bill } from '../cart/bill.js';
import type { Instapay, Payments, TransferMethod, VodafoneCash } from '../checkout/payments.js';
import { asapOf } from '../checkout/times.js';
import type { FullAddress } from '../core/address-doc.js';
import { readConfigDoc } from '../core/config-doc.js';
import type { DeliveryArea } from '../core/delivery-area.js';
import { isPresent, readNonEmptyString } from '../core/doc-fields.js';
import { nextOpening, type OpeningHours, workingDays } from '../core/opening-hours.js';
import type { OrderLine } from './order-lines.js';
import type { OrderType, PlaceOrderRequest } from './request.js';

// The first status (W15); later ones are written by 03 and E8.
export type OrderStatus = 'received' | 'awaitingReceipt';

export interface OrderAddress extends FullAddress {
  areaName: string;
}

// null when the fee is agreed by phone: no time can be promised (W11).
export type OrderTimeDoc = { kind: 'asap'; expectedAt: Date } | { kind: 'slot'; from: Date; to: Date } | null;

// A by phone order sent while the restaurant is closed (plan checkout_payment/10 C2): the restaurant
// calls after [opensAt], null when closed by hand. Written once, it never changes (C4).
export interface WaitsForOpening {
  opensAt: Date | null;
}

// The bill as the customer saw it. [deliveryFee] is 0 when free, null for pickup or by phone;
// [balance] is the balance used.
export interface OrderBill {
  subtotal: number;
  discount: number;
  deliveryFee: number | null;
  deliveryFree: boolean;
  balance: number;
  savings: number;
  total: number;
}

// A copy of the account to pay (W16), so a later change in `config/payments` never moves it.
export type OrderPayment =
  | { method: 'cash' }
  | { method: 'vodafoneCash'; to: VodafoneCash; holdUntil: Date; reviewMinutes: number }
  | { method: 'instapay'; to: Instapay; holdUntil: Date; reviewMinutes: number };

export interface OrderDoc {
  uid: string;
  number: number;
  status: OrderStatus;
  createdAt: Date;
  type: OrderType;
  address: OrderAddress | null;
  contact: { name: string | null; phone: string };
  time: OrderTimeDoc;
  // null for every order that does not wait (C3).
  waitsForOpening: WaitsForOpening | null;
  lines: OrderLine[];
  bill: OrderBill;
  // The applied code only: one that does not count in the bill is not used.
  code: string | null;
  points: { points: number; value: number } | null;
  payment: OrderPayment;
}

export interface OrderInput {
  uid: string;
  // From `counters/orders` (W14).
  number: number;
  now: Date;
  request: PlaceOrderRequest;
  bill: Bill;
  // From `orderLinesOf`.
  lines: OrderLine[];
  // From `readFullAddress` for a delivery; null for pickup.
  address: FullAddress | null;
  // The area of the address; null for pickup.
  area: DeliveryArea | null;
  // `users/{uid}`, as readCart read it.
  user: unknown;
  payments: Payments;
  hours: OpeningHours;
  // Read for pickup only, null for delivery (as changesOf).
  pickupMinutes: number | null;
}

const MS_PER_MINUTE = 60_000;
// A slot lasts 30 minutes, as slotDays makes it.
const SLOT_MINUTES = 30;

export function buildOrder({
  uid,
  number,
  now,
  request,
  bill,
  lines,
  address,
  area,
  user,
  payments,
  hours,
  pickupMinutes,
}: OrderInput): OrderDoc {
  const place = placeOf(request.type, address, area, pickupMinutes);
  return {
    uid,
    number,
    status: request.payment === 'cash' ? 'received' : 'awaitingReceipt',
    createdAt: now,
    type: request.type,
    address: place.address,
    contact: { name: profileNameOf(user), phone: request.phone },
    time: timeOf(request, place.minutes, now),
    waitsForOpening: waitsForOpeningOf(request, place.minutes, hours, now),
    lines,
    bill: orderBillOf(bill),
    code: bill.code?.state === 'applied' ? bill.code.code : null,
    points: bill.points,
    payment: paymentOf(request, payments, hours, place.minutes, now),
  };
}

// The address with its area name (W17), and the minutes of the place: pickup's, the area's, or
// none for a by phone area.
function placeOf(
  type: OrderType,
  address: FullAddress | null,
  area: DeliveryArea | null,
  pickupMinutes: number | null,
): { address: OrderAddress | null; minutes: number | null } {
  if (type === 'pickup') {
    if (pickupMinutes === null) throw new Error('No pickup minutes for a pickup');
    return { address: null, minutes: pickupMinutes };
  }
  if (address === null || area === null) throw new Error('No area for a delivery');
  const minutes = area.fee === null ? null : area.minutes;
  return { address: { ...address, areaName: area.name }, minutes };
}

// A missing name is null (Apple may give none); a name that is there must be a real one.
function profileNameOf(user: unknown): string | null {
  return readConfigDoc('user', user, (doc) => (isPresent(doc.name) ? readNonEmptyString(doc, 'name') : null));
}

function timeOf({ time }: PlaceOrderRequest, minutes: number | null, now: Date): OrderTimeDoc {
  if (minutes === null) return null;
  if (time.kind === 'asap') return { kind: 'asap', expectedAt: addMinutes(now, minutes) };
  const from = new Date(time.start);
  return { kind: 'slot', from, to: addMinutes(from, SLOT_MINUTES) };
}

// Only as soon as possible for a by phone area, the place with no minutes. Closed is asapOf's rule (C1).
function waitsForOpeningOf(
  { time }: PlaceOrderRequest,
  minutes: number | null,
  hours: OpeningHours,
  now: Date,
): WaitsForOpening | null {
  if (minutes !== null || time.kind !== 'asap') return null;
  const asap = asapOf({ hours, days: workingDays(hours, now), minutes, now });
  return asap.state === 'closed' ? { opensAt: nextOpening(hours, now) } : null;
}

function orderBillOf(bill: Bill): OrderBill {
  return {
    subtotal: bill.subtotal,
    discount: bill.code?.state === 'applied' ? bill.code.discount : 0,
    deliveryFee: bill.deliveryFee,
    deliveryFree: bill.delivery?.state === 'ok' && bill.delivery.free,
    balance: bill.balance?.applied ?? 0,
    savings: bill.savings,
    total: bill.total,
  };
}

// A transfer keeps a copy of the chosen account only, the review minutes and its hold (W16).
function paymentOf(
  request: PlaceOrderRequest,
  payments: Payments,
  hours: OpeningHours,
  minutes: number | null,
  now: Date,
): OrderPayment {
  const { payment: method } = request;
  if (method === 'cash') return { method };

  const { holdMinutes, reviewMinutes } = payments;
  if (holdMinutes === null || reviewMinutes === null || minutes === null) throw new Error('Transfer is off');
  const holdUntil = earlier(addMinutes(now, holdMinutes), lastTransferMoment(request, hours, minutes, now));
  switch (method) {
    case 'vodafoneCash':
      return { method, to: { ...accountOf(payments.vodafoneCash, method) }, holdUntil, reviewMinutes };
    case 'instapay':
      return { method, to: { ...accountOf(payments.instapay, method) }, holdUntil, reviewMinutes };
  }
}

function accountOf<T>(account: T | null, method: TransferMethod): T {
  if (account === null) throw new Error(`Transfer method off: ${method}`);
  return account;
}

// V12: the closing − the minutes for as soon as possible, the start of the slot − the minutes for
// a set time.
function lastTransferMoment({ time }: PlaceOrderRequest, hours: OpeningHours, minutes: number, now: Date): Date {
  const end = time.kind === 'asap' ? workingDays(hours, now)[0].closesAt : new Date(time.start);
  return addMinutes(end, -minutes);
}

function earlier(a: Date, b: Date): Date {
  return a.getTime() <= b.getTime() ? a : b;
}

function addMinutes(instant: Date, minutes: number): Date {
  return new Date(instant.getTime() + minutes * MS_PER_MINUTE);
}
