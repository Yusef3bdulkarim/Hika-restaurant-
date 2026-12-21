// The short texts under an order's message in the staff group (plan checkout_payment/04 task 04,
// Y3-Y5, P2): the caption of the receipt picture and the replies when the order changes to cash
// or is cancelled. Telegram HTML, the words of Y8.

import { ConfigError } from '../core/errors.js';
import type { CancelledBy } from '../orders/cancel-order.js';
import type { FullOrder } from '../orders/order-doc.js';
import { escapeHtml, money, phoneText } from './format.js';

// Telegram's limit for a picture's caption, in UTF-16 code units (`String.length`).
export const CAPTION_MAX = 1024;

// Amount and account, where the money came from, and which try it is (Y3). placeOrder's limits
// keep it far under the caption limit; a longer one is a bad order, never cut.
export function receiptCaption(order: FullOrder): string {
  const { payment } = order;
  if (payment.method === 'cash' || payment.receipt === null) throw new ConfigError('order', 'No receipt');
  const { sender, attempt } = payment.receipt;
  const [methodName, account] =
    payment.method === 'vodafoneCash'
      ? ['Vodafone Cash', payment.to.number]
      : ['InstaPay', escapeHtml(payment.to.address)];
  const caption = [
    `إيصال طلب ${String(order.number)}`,
    `${money(order.bill.total)} على ${methodName}`,
    `حسابنا ${account}`,
    sender === null ? 'لم يكتب العميل اسم المحول' : `محول من ${escapeHtml(sender)}`,
    `المحاولة ${String(attempt)}`,
  ].join('\n');
  if (caption.length > CAPTION_MAX) throw new ConfigError('order', 'Receipt caption too long');
  return caption;
}

// The kitchen can start now (Y4).
export function cashNotice(order: FullOrder): string {
  if (order.payment.method !== 'cash') throw new ConfigError('order', 'Not cash');
  return `طلب ${String(order.number)} أصبح نقدا · يمكن بدء التحضير`;
}

// Why it was cancelled (Y5). With [hasPicture], an upload that was never sent: the staff call the
// customer before anything else (P2).
export function cancelNotice(order: FullOrder, hasPicture: boolean): string {
  const { cancel } = order;
  if (cancel === null) throw new ConfigError('order', 'No cancel');
  const first = `طلب ${String(order.number)} ملغي · ${cancelReason(cancel.by)}`;
  if (!hasPicture) return first;
  return [first, 'رفع العميل صورة ولم يرسلها · اتصل به قبل أي شيء', phoneText(order.contact.phone)].join('\n');
}

function cancelReason(by: CancelledBy): string {
  switch (by) {
    case 'hold':
      return 'انتهى وقت التحويل';
    case 'customer':
      return 'ألغاه العميل';
  }
}
