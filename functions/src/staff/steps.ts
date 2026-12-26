// What is missing in the staff group (plan checkout_payment/04 task 06): the order as it is now and
// what the group already got → the steps still to send, in order. Pure: the sync (task 07) sends
// the first step, writes it down in the record, and asks again, so a stop after any step leaves
// exactly the rest. Steps after a card or an edit are on the same order, so they agree with it.

import type { StoredOrderStatus, FullOrder } from '../orders/order-doc.js';
import { cardKey, orderCard } from './order-card.js';

export type Notice = 'cash' | 'cancelled';

// `staff_messages/{orderId}`: what the group got. null when the group never saw the order.
export interface StaffRecord {
  cardId: number;
  // The key of the order the card shows now.
  cardKey: string;
  // The status in the first card; a card sent again after Y13 keeps it.
  firstStatus: StoredOrderStatus;
  // How many messages of items were sent under the card now (Y7).
  itemsSent: number;
  // The last receipt sent; 0 before the first.
  receiptAttempt: number;
  notices: Notice[];
}

export type Step =
  | { kind: 'card'; silent: boolean }
  | { kind: 'items'; index: number }
  | { kind: 'edit' }
  | { kind: 'receipt'; attempt: number }
  | { kind: 'notice'; notice: 'cash' }
  | { kind: 'notice'; notice: 'cancelled'; silent: boolean; hasPicture: boolean };

export interface StepsOptions {
  // A picture was uploaded and never sent as a receipt (P2).
  hasPicture: boolean;
  // Telegram refused the edit of the card (Y13): it is sent again.
  cardGone: boolean;
  // The items went out in messages of their own: they stay out of the card (Y7).
  split: boolean;
}

export function stepsFor(order: FullOrder, record: StaffRecord | null, options: StepsOptions): Step[] {
  const newCard = record === null || options.cardGone;
  const firstStatus = record?.firstStatus ?? order.status;
  const cardOptions = { split: options.split };
  const itemCount = orderCard(order, cardOptions).items.length;
  const itemsSent = newCard ? 0 : record.itemsSent;
  const receiptAttempt = record?.receiptAttempt ?? 0;
  const notices = record?.notices ?? [];

  const steps: Step[] = [];
  if (newCard) {
    // A waiting order is silent whenever its card goes out: the message at the opening rings (plan
    // checkout_payment/10 P4, C9).
    const silent = record !== null || waitsForReceipt(order.status) || order.waitsForOpening !== null;
    steps.push({ kind: 'card', silent });
  }
  for (let index = itemsSent; index < itemCount; index++) steps.push({ kind: 'items', index });
  if (!newCard && record.cardKey !== cardKey(order, cardOptions)) steps.push({ kind: 'edit' });

  const { payment } = order;
  if (payment.method !== 'cash' && payment.receipt !== null && payment.receipt.attempt > receiptAttempt) {
    steps.push({ kind: 'receipt', attempt: payment.receipt.attempt });
  }
  if (payment.method === 'cash' && firstStatus === 'awaitingReceipt' && !notices.includes('cash')) {
    steps.push({ kind: 'notice', notice: 'cash' });
  }
  // A first card that already said cancelled needs no reply, unless there is a picture to show.
  const { hasPicture } = options;
  if (order.cancel !== null && !notices.includes('cancelled') && (firstStatus !== 'cancelled' || hasPicture)) {
    steps.push({ kind: 'notice', notice: 'cancelled', silent: !hasPicture, hasPicture });
  }
  return steps;
}

// The kitchen must not start yet (Y2): the receipt brings the sound.
function waitsForReceipt(status: StoredOrderStatus): boolean {
  return status === 'awaitingReceipt' || status === 'underReview';
}
