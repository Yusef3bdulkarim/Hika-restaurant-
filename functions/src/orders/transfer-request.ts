// Payload checks for the calls on an order that waits for its transfer (plan checkout_payment/03
// task 02): the unknown payload becomes a typed request, or it is refused as a whole. Every key is
// required, null where the contract allows it; unknown keys are refused. What the sender may be
// depends on the method of the order, so submitReceipt checks it with checkSender once the order
// is read. Lengths are UTF-16 units (String.length).

import type { TransferMethod } from '../checkout/payments.js';
import { asRecord, hasOnlyKeys, isDocId } from '../core/payload.js';
import { isPhone } from '../core/phone.js';
import { cleanText } from '../core/text.js';
import type { PaymentMethod } from './request.js';

// startReceiptUpload and cancelWaitingOrder.
export interface OrderIdRequest {
  orderId: string;
}

// [sender] is as it was sent: checkSender has its rules.
export interface SubmitReceiptRequest {
  orderId: string;
  file: string;
  sender: string | null;
}

export interface ChangePaymentRequest {
  orderId: string;
  method: PaymentMethod;
}

export type RequestResult<T> = { ok: true; value: T } | { ok: false };

const PAYMENTS: readonly PaymentMethod[] = ['cash', 'vodafoneCash', 'instapay'];
const SENDER_MAX = 60;

// One segment of a Storage path: no slash, and no dot at the start. The server names the file
// (R1); whether it is the name it gave is the transaction's check.
const FILE_PATTERN = /^[A-Za-z0-9_-][A-Za-z0-9._-]{0,99}$/;

const ORDER_ID_KEYS = ['orderId'];
const SUBMIT_KEYS = ['orderId', 'file', 'sender'];
const CHANGE_KEYS = ['orderId', 'method'];

const REFUSED = { ok: false } as const;

export function parseStartReceiptUpload(data: unknown): RequestResult<OrderIdRequest> {
  return parseOrderId(data);
}

export function parseSubmitReceipt(data: unknown): RequestResult<SubmitReceiptRequest> {
  const payload = asRecord(data);
  if (payload === null || !hasOnlyKeys(payload, SUBMIT_KEYS)) return REFUSED;

  const { orderId, file, sender } = payload;
  if (!isDocId(orderId) || !isFileName(file) || (sender !== null && typeof sender !== 'string')) return REFUSED;
  return { ok: true, value: { orderId, file, sender } };
}

export function parseChangePayment(data: unknown): RequestResult<ChangePaymentRequest> {
  const payload = asRecord(data);
  if (payload === null || !hasOnlyKeys(payload, CHANGE_KEYS)) return REFUSED;

  const { orderId } = payload;
  const method = PAYMENTS.find((known) => known === payload.method);
  if (!isDocId(orderId) || method === undefined) return REFUSED;
  return { ok: true, value: { orderId, method } };
}

export function parseCancelWaitingOrder(data: unknown): RequestResult<OrderIdRequest> {
  return parseOrderId(data);
}

// The sender as it is stored (R10). Vodafone Cash needs the number the money came from. InstaPay
// takes any name or address, cleaned; null = none was given.
export function checkSender(method: TransferMethod, raw: string | null): RequestResult<string | null> {
  switch (method) {
    case 'vodafoneCash':
      return isPhone(raw) ? { ok: true, value: raw } : REFUSED;
    case 'instapay': {
      const sender = cleanText(raw ?? '');
      if (sender.length > SENDER_MAX) return REFUSED;
      return { ok: true, value: sender === '' ? null : sender };
    }
  }
}

function parseOrderId(data: unknown): RequestResult<OrderIdRequest> {
  const payload = asRecord(data);
  if (payload === null || !hasOnlyKeys(payload, ORDER_ID_KEYS) || !isDocId(payload.orderId)) return REFUSED;
  return { ok: true, value: { orderId: payload.orderId } };
}

function isFileName(value: unknown): value is string {
  return typeof value === 'string' && FILE_PATTERN.test(value);
}
