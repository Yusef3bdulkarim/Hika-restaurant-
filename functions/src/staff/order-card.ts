// The message of an order in the staff group (plan checkout_payment/04 task 03, Y6-Y9): the
// order as the kitchen and the courier read it, in Telegram HTML. A part without a value is left
// out. When the whole text is over Telegram's limit (Y7), the items go into messages of their
// own under the card: nothing is cut and no item is split between two messages. Once they went
// out on their own they stay out (`split`), even when a shorter head would make the order fit.

import { createHash } from 'node:crypto';

import type { SizeKey } from '../cart/request.js';
import { ConfigError } from '../core/errors.js';
import type { FullOrder } from '../orders/order-doc.js';
import type { OrderLine } from '../orders/order-lines.js';
import { clockText, dayText, escapeHtml, money, phoneText, sizeText } from './format.js';

// Telegram's limit for one text, in UTF-16 code units (`String.length`). The HTML tags and
// entities count here too, so a text that fits here fits there.
export const MESSAGE_MAX = 4096;

// [items] is empty when everything fits in [card].
export interface OrderCard {
  card: string;
  items: string[];
}

export interface CardOptions {
  // The items already went out in messages of their own: keep them out of the card. When false,
  // they go out only when the whole text is too long.
  split: boolean;
}

const INDENT = '   ';

// The card, and the messages of items when the order is too long for one message or [split].
export function orderCard(order: FullOrder, { split }: CardOptions = { split: false }): OrderCard {
  const head = headLines(order);
  const blocks = order.lines.map(lineBlock);
  const bill = billLines(order);
  const customer = customerLines(order);

  const whole = sections([head, blocks.flat(), bill, customer]);
  if (!split && whole.length <= MESSAGE_MAX) return { card: whole, items: [] };
  return { card: sections([head, bill, customer]), items: itemMessages(order.number, blocks) };
}

// A hash of every text the order gives with [options], so it changes exactly when the group must
// see another text (status, cancel reason, payment method, fee, ...). Deterministic: the same order
// gives the same key on every run.
export function cardKey(order: FullOrder, options?: CardOptions): string {
  const { card, items } = orderCard(order, options);
  return createHash('sha256')
    .update([card, ...items].join('\u0000'))
    .digest('hex')
    .slice(0, 16);
}

function sections(parts: string[][]): string {
  return parts.map((lines) => lines.join('\n')).join('\n\n');
}

// Type, time, state (none for `received`), payment.
function headLines(order: FullOrder): string[] {
  const state = stateText(order);
  return [
    `طلب ${String(order.number)} · ${order.type === 'delivery' ? 'توصيل' : 'استلام من الفرع'}`,
    timeText(order),
    ...(state === null ? [] : [state]),
    paymentText(order),
  ];
}

// By phone wins over a time (Y6): the fee and the time are agreed in the call.
function timeText(order: FullOrder): string {
  if (isByPhone(order)) return callText(order);
  const { time } = order;
  if (time === null) throw new ConfigError('order', 'No time');
  switch (time.kind) {
    case 'asap':
      return `${order.type === 'delivery' ? 'الوصول' : 'الاستلام'} ${clockText(time.expectedAt)}`;
    case 'slot':
      return `${dayText(time.from)} · ${clockText(time.from)} إلى ${clockText(time.to)}`;
  }
}

// When to call: a waiting order after the opening, with no hour when closed by hand (plan
// checkout_payment/10 P4).
function callText({ waitsForOpening }: FullOrder): string {
  if (waitsForOpening === null) return 'اتصل بالعميل لتحديد الرسوم';
  const { opensAt } = waitsForOpening;
  return opensAt === null
    ? 'اتصل بالعميل بعد الفتح لتحديد الرسوم'
    : `اتصل بالعميل بعد الفتح الساعة ${clockText(opensAt)} لتحديد الرسوم`;
}

function paymentText({ payment }: FullOrder): string {
  switch (payment.method) {
    case 'cash':
      return 'الدفع نقدا';
    case 'vodafoneCash':
      return 'الدفع Vodafone Cash';
    case 'instapay':
      return 'الدفع InstaPay';
  }
}

// The later statuses use the words of the app's order screens.
function stateText(order: FullOrder): string | null {
  switch (order.status) {
    case 'received':
      return null;
    case 'awaitingReceipt':
      return 'في انتظار التحويل · لا تبدأ التحضير';
    case 'underReview':
      return 'الإيصال قيد المراجعة · لا تبدأ التحضير';
    case 'receiptRejected':
      return 'الإيصال اترفض';
    case 'preparing':
      return 'قيد التحضير';
    case 'onTheWay':
      return 'في الطريق';
    case 'ready':
      return 'جاهز للاستلام';
    case 'delivered':
      return order.type === 'delivery' ? 'تم التوصيل' : 'تم الاستلام';
    case 'cancelled':
      return cancelText(order);
  }
}

// Also the reply when an order is cancelled (notices.ts).
export function cancelText({ cancel }: FullOrder): string {
  if (cancel === null) throw new ConfigError('order', 'No cancel');
  switch (cancel.by) {
    case 'hold':
      return 'ملغي · انتهى وقت التحويل';
    case 'customer':
      return 'ملغي · ألغاه العميل';
  }
}

// An item: its line, then its flavors, add-ons and note, indented. A meal: its line, then one
// line for each part with its size, and its note.
function lineBlock(line: OrderLine): string[] {
  const first = `${String(line.qty)}× ${escapeHtml(line.name)}`;
  const note = line.note === null ? [] : [`${INDENT}ملاحظة · ${escapeHtml(line.note)}`];
  switch (line.type) {
    case 'item':
      return [
        withSize(first, line.size),
        ...line.flavors.map(({ name, count }) => INDENT + withCount(escapeHtml(name), count)),
        ...line.addons.map(({ name }) => INDENT + escapeHtml(name)),
        ...note,
      ];
    case 'meal':
      return [first, ...line.picks.map(({ name, size }) => INDENT + withSize(escapeHtml(name), size)), ...note];
  }
}

function withSize(text: string, size: SizeKey | null): string {
  return size === null ? text : `${text} · ${sizeText(size)}`;
}

// A flavor taken more than once: `رانش 2×`.
function withCount(text: string, count: number): string {
  return count > 1 ? `${text} ${String(count)}×` : text;
}

function billLines(order: FullOrder): string[] {
  const { bill, code } = order;
  const byPhone = isByPhone(order);
  return [
    `المجموع ${money(bill.subtotal)}`,
    ...(code === null ? [] : [`كود ${escapeHtml(code)} · خصم ${money(bill.discount)}`]),
    ...feeLines(order),
    ...(bill.balance > 0 ? [`الرصيد المستخدم ${money(bill.balance)}`] : []),
    `${byPhone ? 'الإجمالي من غير التوصيل' : 'الإجمالي'} ${money(bill.total)}`,
  ];
}

function feeLines(order: FullOrder): string[] {
  const { deliveryFee, deliveryFree } = order.bill;
  if (order.type === 'pickup') return [];
  if (deliveryFee === null) return ['التوصيل يحدد بالتليفون'];
  if (deliveryFree) return ['التوصيل مجاني'];
  return [`التوصيل ${money(deliveryFee)}`];
}

// Name, phone, then the place for a delivery: area, description and the map when shared.
function customerLines({ contact, address }: FullOrder): string[] {
  const place =
    address === null
      ? []
      : [
          escapeHtml(address.areaName),
          escapeHtml(address.description),
          ...(address.location === null ? [] : [mapLink(address.location)]),
        ];
  return [...(contact.name === null ? [] : [escapeHtml(contact.name)]), phoneText(contact.phone), ...place];
}

// The only HTML of the card: numbers, so nothing in it needs escaping.
function mapLink({ lat, lng }: { lat: number; lng: number }): string {
  return `<a href="https://maps.google.com/?q=${String(lat)},${String(lng)}">الموقع على الخريطة</a>`;
}

// A delivery whose fee is agreed by phone.
function isByPhone(order: FullOrder): boolean {
  return order.type === 'delivery' && order.bill.deliveryFee === null;
}

// Whole items packed into as few messages as fit, each under its heading. placeOrder's limits
// keep an item far under one message; a longer one is a bad order, never cut.
function itemMessages(number: number, blocks: string[][]): string[] {
  const heading = `أصناف طلب ${String(number)}`;
  const messages: string[] = [];
  let current = '';
  for (const block of blocks) {
    const text = block.join('\n');
    const joined = `${current}\n${text}`;
    if (current !== '' && joined.length <= MESSAGE_MAX) {
      current = joined;
      continue;
    }
    if (current !== '') messages.push(current);
    current = `${heading}\n\n${text}`;
    if (current.length > MESSAGE_MAX) throw new ConfigError('order', 'Item longer than one message');
  }
  messages.push(current);
  return messages;
}
