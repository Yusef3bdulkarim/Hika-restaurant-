// Sync one order with the staff group (plan checkout_payment/04 task 07, Y10, Y11, Y13, Y15, Y17,
// P2): read the order as it is now and what the group already got, send the first step that is
// missing, write it down, and ask again until nothing is missing. The event that started the run
// is never looked at, so an event twice or out of order ends in the same place. Nothing is ever
// written into the order. The record is written only after a step went through: a stop between
// the two can repeat one message (Y11), never skip one.
// Logs hold the order id, the step and an error code or number only (Y17).

import type { Firestore } from 'firebase-admin/firestore';
import type { Storage } from 'firebase-admin/storage';
import { logger } from 'firebase-functions';

import { BadDoc, type DocMap, readDoc, readNonEmptyString } from '../core/doc-fields.js';
import { ConfigError } from '../core/errors.js';
import { type FullOrder, readFullOrder, readIntFrom, STATUSES, type StoredOrderStatus } from '../orders/order-doc.js';
import { cancelNotice, cashNotice, receiptCaption } from './notices.js';
import { cardKey, orderCard } from './order-card.js';
import { type Notice, type StaffRecord, type Step, stepsFor } from './steps.js';
import type { SendResult, Telegram } from './telegram.js';

export type Bucket = ReturnType<Storage['bucket']>;

export interface SyncOrderInput {
  db: Firestore;
  // Where the receipt pictures are: receipts/{uid}/{orderId}/{file}.
  bucket: Bucket;
  telegram: Telegram;
  orderId: string;
}

type StepName = 'read' | 'record' | 'steps' | Step['kind'];

// A Telegram answer that is not a success: thrown, so the trigger tries again later (Y10).
export class TelegramFailed extends Error {
  constructor(step: StepName, result: Exclude<SendResult, { kind: 'sent' }>) {
    super(`Telegram ${result.kind} on ${step}`);
    this.name = 'TelegramFailed';
  }
}

// What a picture in Storage became: a receipt picture is a JPEG or a PNG (storage.rules).
interface StoredPicture {
  bytes: Uint8Array;
  contentType: 'image/jpeg' | 'image/png';
}

const EXTENSIONS = { 'image/jpeg': 'jpg', 'image/png': 'png' } as const;

// Returns normally for a missing order and for a bad order or record (logged, Y15: no retry).
// Throws `TelegramFailed` when Telegram did not take a step, `Error('storage')` when Storage failed
// (logged with its code only), and any failure of Firestore, so the trigger tries again.
export async function syncOrder({ db, bucket, telegram, orderId }: SyncOrderInput): Promise<void> {
  let step: StepName = 'read';
  try {
    const orderSnap = await db.doc(`orders/${orderId}`).get();
    if (!orderSnap.exists) return;
    const order = readFullOrder(orderSnap.data());

    step = 'record';
    const recordRef = db.doc(`staff_messages/${orderId}`);
    const recordSnap = await recordRef.get();
    let record = recordSnap.exists ? readDoc(recordSnap.data(), readRecord) : null;
    if (recordSnap.exists && record === null) {
      logger.error('syncOrder failed', { orderId, step, code: 'bad-record' });
      return;
    }

    const send: SendContext = { bucket, telegram, orderId, order };
    const hasPicture = hasUnsentPicture(order);
    let cardGone = false;
    // Items once sent on their own stay out of the card (Y7), also under a card sent again.
    let split = record !== null && record.itemsSent > 0;
    for (;;) {
      step = 'steps';
      const next = stepsFor(order, record, { hasPicture, cardGone, split }).at(0);
      if (next === undefined) return;

      step = next.kind;
      const done = await sendStep(send, next, record, split);
      if (done.kind === 'gone') {
        cardGone = true;
        continue;
      }
      record = done.record;
      cardGone = false;
      split ||= record.itemsSent > 0;
      await recordRef.set(record);
    }
  } catch (error) {
    if (!(error instanceof ConfigError)) throw error;
    logger.error('syncOrder failed', { orderId, step, code: `config-${error.doc}` });
  }
}

interface SendContext {
  bucket: Bucket;
  telegram: Telegram;
  orderId: string;
  order: FullOrder;
}

// The record after the step, or `gone` when the card cannot be edited and is sent again (Y13).
type StepDone = { kind: 'done'; record: StaffRecord } | { kind: 'gone' };

async function sendStep(
  send: SendContext,
  step: Step,
  record: StaffRecord | null,
  split: boolean,
): Promise<StepDone> {
  const { telegram, order } = send;
  const options = { split };
  if (step.kind === 'card') {
    const text = orderCard(order, options).card;
    const messageId = sentId(send, step.kind, await telegram.sendText({ text, silent: step.silent }));
    return {
      kind: 'done',
      record: {
        cardId: messageId,
        cardKey: cardKey(order, options),
        firstStatus: record?.firstStatus ?? order.status,
        itemsSent: 0,
        receiptAttempt: record?.receiptAttempt ?? 0,
        notices: record?.notices ?? [],
      },
    };
  }

  // Every other step comes after a card.
  if (record === null) throw new Error(`No card before ${step.kind}`);
  const replyTo = record.cardId;
  switch (step.kind) {
    case 'items': {
      const text = orderCard(order, options).items[step.index];
      sentId(send, step.kind, await telegram.sendText({ text, silent: true, replyTo }));
      return { kind: 'done', record: { ...record, itemsSent: step.index + 1 } };
    }
    case 'edit': {
      const result = await telegram.editText({ messageId: replyTo, text: orderCard(order, options).card });
      if (result.kind === 'gone') return { kind: 'gone' };
      if (result.kind !== 'unchanged') sentId(send, step.kind, result);
      return { kind: 'done', record: { ...record, cardKey: cardKey(order, options) } };
    }
    case 'receipt': {
      const { payment } = order;
      if (payment.method === 'cash' || payment.receipt === null) throw new ConfigError('order', 'No receipt');
      await sendWithPicture(send, step.kind, payment.receipt.file, receiptCaption(order), replyTo);
      return { kind: 'done', record: { ...record, receiptAttempt: step.attempt } };
    }
    case 'notice':
      await sendNotice(send, step, replyTo);
      return { kind: 'done', record: { ...record, notices: [...record.notices, step.notice] } };
  }
}

async function sendNotice(send: SendContext, step: Extract<Step, { kind: 'notice' }>, replyTo: number): Promise<void> {
  const { telegram, order } = send;
  if (step.notice === 'cash') {
    sentId(send, step.kind, await telegram.sendText({ text: cashNotice(order), silent: false, replyTo }));
    return;
  }
  if (!step.hasPicture) {
    sentId(send, step.kind, await telegram.sendText({ text: cancelNotice(order, false), silent: step.silent, replyTo }));
    return;
  }
  const { payment } = order;
  if (payment.method === 'cash' || payment.uploadFile === null) throw new ConfigError('order', 'No upload');
  await sendWithPicture(send, step.kind, payment.uploadFile, cancelNotice(order, true), replyTo);
}

// The picture with [caption] under it, with sound. A file that is no longer in Storage (or is not
// a picture) sends the words alone, and the log says so: the staff still learn what happened.
async function sendWithPicture(
  send: SendContext,
  step: StepName,
  file: string,
  caption: string,
  replyTo: number,
): Promise<void> {
  const { bucket, telegram, orderId, order } = send;
  const picture = await readPicture(bucket, `receipts/${order.uid}/${orderId}/${file}`, { orderId, step });
  if (typeof picture === 'string') {
    logger.warn('syncOrder sent no picture', { orderId, step, reason: picture });
    sentId(send, step, await telegram.sendText({ text: caption, silent: false, replyTo }));
    return;
  }
  const fileName = `receipt-${String(order.number)}.${EXTENSIONS[picture.contentType]}`;
  const result = await telegram.sendPicture({ ...picture, fileName, caption, silent: false, replyTo });
  sentId(send, step, result);
}

// Why there is no picture, when the file is not there or is not a JPEG or a PNG. Any other failure
// of Storage is logged with its code only and thrown as `Error('storage')`: its message can hold the
// path, and the path holds the uid (Y17).
async function readPicture(
  bucket: Bucket,
  path: string,
  where: { orderId: string; step: StepName },
): Promise<StoredPicture | 'no file' | 'not a picture'> {
  const file = bucket.file(path);
  try {
    const [metadata] = await file.getMetadata();
    const { contentType } = metadata;
    if (contentType !== 'image/jpeg' && contentType !== 'image/png') return 'not a picture';
    const [bytes] = await file.download();
    return { bytes, contentType };
  } catch (error) {
    const code = errorCode(error);
    if (code === 404) return 'no file';
    logger.error('syncOrder failed', { ...where, code });
    // eslint-disable-next-line preserve-caught-error -- the cause would log the path (Y17)
    throw new Error('storage');
  }
}

// The code or status number of a failure, never its message.
function errorCode(error: unknown): number | string {
  if (typeof error !== 'object' || error === null || !('code' in error)) return 'unknown';
  const { code } = error;
  return typeof code === 'number' || typeof code === 'string' ? code : 'unknown';
}

// The id of the sent message. A refusal is logged with its numbers only (Y17) and thrown; a busy
// or silent Telegram is thrown: either way the trigger tries again (Y10).
function sentId({ orderId }: SendContext, step: StepName, result: SendResult): number {
  switch (result.kind) {
    case 'sent':
      return result.messageId;
    case 'retry':
      throw new TelegramFailed(step, result);
    case 'error':
      logger.error('syncOrder failed', { orderId, step, status: result.status, code: result.code });
      throw new TelegramFailed(step, result);
  }
}

// A picture was uploaded for a cancelled transfer and never sent as its receipt (P2): the last
// upload is not the file of the receipt.
function hasUnsentPicture({ cancel, payment }: FullOrder): boolean {
  if (cancel === null || payment.method === 'cash' || payment.uploadFile === null) return false;
  return payment.receipt?.file !== payment.uploadFile;
}

const NOTICES: readonly Notice[] = ['cash', 'cancelled'];

// `staff_messages/{orderId}`, read strictly: only this module writes it.
function readRecord(doc: DocMap): StaffRecord {
  return {
    cardId: readIntFrom(doc, 'cardId', 1),
    cardKey: readNonEmptyString(doc, 'cardKey'),
    firstStatus: readFirstStatus(doc),
    itemsSent: readIntFrom(doc, 'itemsSent', 0),
    receiptAttempt: readIntFrom(doc, 'receiptAttempt', 0),
    notices: readNotices(doc.notices),
  };
}

function readFirstStatus(doc: DocMap): StoredOrderStatus {
  const status = readNonEmptyString(doc, 'firstStatus');
  const known = STATUSES.find((candidate) => candidate === status);
  if (known === undefined) throw new BadDoc('Unknown firstStatus');
  return known;
}

function readNotices(value: unknown): Notice[] {
  if (!Array.isArray(value)) throw new BadDoc('Not a list: notices');
  return value.map((entry) => {
    const notice = NOTICES.find((known) => known === entry);
    if (notice === undefined) throw new BadDoc('Unknown notice');
    return notice;
  });
}
