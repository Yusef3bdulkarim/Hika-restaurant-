import { type DocumentData, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { logger } from 'firebase-functions';
import { afterEach, beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';

import { readFullOrder } from '../../src/orders/order-doc.js';
import { cancelNotice, cashNotice, receiptCaption } from '../../src/staff/notices.js';
import { cardKey, MESSAGE_MAX, orderCard } from '../../src/staff/order-card.js';
import { type Bucket, syncOrder, TelegramFailed } from '../../src/staff/sync-order.js';
import type {
  EditResult,
  Picture,
  SendResult,
  Telegram,
  TextEdit,
  TextMessage,
} from '../../src/staff/telegram.js';
import { clearFirestore, clearStorage, initTestApp } from './test-env.js';

// A time of the evening of the order, in Cairo (winter, +2).
const stamp = (time: string) => Timestamp.fromDate(new Date(`2026-12-18T${time}+02:00`));

// Made-up account, customer and sender.
const phone = '01123456789';
const sender = '01098765432';
const file = 'file-1';
const picturePath = `receipts/user-1/order-1/${file}`;
const pictureBytes = 'picture';

const line = {
  type: 'item',
  itemId: 'drink-can',
  name: 'كانز',
  imageUrl: null,
  size: null,
  addons: [],
  flavors: [],
  note: null,
  qty: 2,
  unitPrice: 20,
  offerSaving: 0,
};

const noUpload = {
  method: 'vodafoneCash',
  to: { number: '01000000001', name: 'حساب تجربة' },
  holdUntil: stamp('22:00:00'),
  reviewMinutes: 10,
};
const uploadedPayment = { ...noUpload, uploadFile: file };

// A pickup paid by Vodafone Cash, waiting for its receipt.
const awaiting: DocumentData = {
  uid: 'user-1',
  number: 1024,
  status: 'awaitingReceipt',
  createdAt: stamp('21:00:00'),
  type: 'pickup',
  address: null,
  time: { kind: 'asap', expectedAt: stamp('21:20:00') },
  code: null,
  contact: { name: 'أحمد', phone },
  lines: [line],
  bill: { subtotal: 40, discount: 0, deliveryFee: null, deliveryFree: false, balance: 0, savings: 0, total: 40 },
  payment: noUpload,
};

// Each step of its life, as the server writes it.
const uploaded = { ...awaiting, payment: uploadedPayment };
const underReview = {
  ...awaiting,
  status: 'underReview',
  payment: { ...uploadedPayment, receipt: { file, sender, sentAt: stamp('21:10:00'), attempt: 1 } },
};
const toCash = { ...awaiting, status: 'received', payment: { method: 'cash' } };
const toInstapay = {
  ...awaiting,
  payment: { ...noUpload, method: 'instapay', to: { address: 'hika@instapay', name: 'حساب تجربة', link: null } },
};
const cancelled = (base: DocumentData, by: 'hold' | 'customer') => ({
  ...base,
  status: 'cancelled',
  cancel: { by, at: stamp('22:00:00') },
});

// Ten items whose text with [noteLength] in the first note sets the length of the order.
const tunedLines = (noteLength: number) =>
  Array.from({ length: 10 }, (_, i) => ({
    ...line,
    itemId: `item-${String(i)}`,
    note: i === 0 ? 'ن'.repeat(noteLength) : 'بدون بصل '.repeat(40),
  }));

// What each doc gives the group.
const card = (doc: DocumentData) => orderCard(readFullOrder(doc)).card;
const keyOf = (doc: DocumentData) => cardKey(readFullOrder(doc));

// A transfer just over the limit: as cash its head is shorter and the whole text is the limit.
const nearNote = MESSAGE_MAX - card({ ...toCash, lines: tunedLines(1) }).length + 1;
const nearAwaiting = { ...awaiting, lines: tunedLines(nearNote) };
const nearCash = { ...toCash, lines: tunedLines(nearNote) };

type Call =
  | ({ method: 'sendText' } & TextMessage)
  | ({ method: 'editText' } & TextEdit)
  | ({ method: 'sendPicture'; bytes: number } & Omit<Picture, 'bytes'>);

// The Telegram of the tests: records every call, answers from its script, then `sent` with the
// next message id.
class FakeTelegram implements Telegram {
  readonly calls: Call[] = [];
  readonly results: EditResult[] = [];
  private readonly script: EditResult[] = [];
  private nextId = 100;

  answer(...results: EditResult[]): void {
    this.script.push(...results);
  }

  down(times: number): void {
    for (let i = 0; i < times; i++) this.answer({ kind: 'retry', reason: 'network' });
  }

  // The calls Telegram took.
  delivered(): Call[] {
    return this.calls.filter((_, i) => ['sent', 'unchanged'].includes(this.results[i].kind));
  }

  sendText(message: TextMessage): Promise<SendResult> {
    return Promise.resolve(asSend(this.take({ method: 'sendText', ...message })));
  }

  editText(edit: TextEdit): Promise<EditResult> {
    return Promise.resolve(this.take({ method: 'editText', ...edit }));
  }

  sendPicture({ bytes, ...picture }: Picture): Promise<SendResult> {
    return Promise.resolve(asSend(this.take({ method: 'sendPicture', bytes: bytes.length, ...picture })));
  }

  private take(call: Call): EditResult {
    const result = this.script.shift() ?? { kind: 'sent', messageId: this.nextId++ };
    this.calls.push(call);
    this.results.push(result);
    return result;
  }
}

function asSend(result: EditResult): SendResult {
  if (result.kind === 'unchanged' || result.kind === 'gone') throw new Error(`Not a send answer: ${result.kind}`);
  return result;
}

let telegram: FakeTelegram;

const orderRef = () => getFirestore().doc('orders/order-1');

async function writeOrder(order: DocumentData): Promise<void> {
  await orderRef().set(order);
}

async function readRecord(): Promise<DocumentData | undefined> {
  return (await getFirestore().doc('staff_messages/order-1').get()).data();
}

async function writePicture(): Promise<void> {
  await getStorage().bucket().file(picturePath).save(pictureBytes, { contentType: 'image/jpeg', resumable: false });
}

// One run, and the proof that the order was not written: same data, same update time.
async function sync(): Promise<void> {
  const before = await orderRef().get();
  try {
    await syncOrder({ db: getFirestore(), bucket: getStorage().bucket(), telegram, orderId: 'order-1' });
  } finally {
    const after = await orderRef().get();
    expect(after.data()).toEqual(before.data());
    expect(after.updateTime).toEqual(before.updateTime);
  }
}

// The order goes through [docs], one run after each.
async function live(...docs: DocumentData[]): Promise<void> {
  for (const doc of docs) {
    await writeOrder(doc);
    await sync();
  }
}

function newCard(doc: DocumentData, silent: boolean): Call {
  return { method: 'sendText', text: card(doc), silent };
}

function edit(doc: DocumentData, messageId = 100): Call {
  return { method: 'editText', messageId, text: card(doc) };
}

function picture(caption: string): Call {
  return {
    method: 'sendPicture',
    bytes: pictureBytes.length,
    fileName: 'receipt-1024.jpg',
    contentType: 'image/jpeg',
    caption,
    silent: false,
    replyTo: 100,
  };
}

function reply(text: string, silent: boolean): Call {
  return { method: 'sendText', text, silent, replyTo: 100 };
}

function record(doc: DocumentData, changes: DocumentData = {}): DocumentData {
  return {
    cardId: 100,
    cardKey: keyOf(doc),
    firstStatus: 'awaitingReceipt',
    itemsSent: 0,
    receiptAttempt: 0,
    notices: [],
    ...changes,
  };
}

beforeAll(() => {
  initTestApp();
});

beforeEach(async () => {
  await clearFirestore();
  await clearStorage();
  telegram = new FakeTelegram();
});

afterEach(() => {
  vi.restoreAllMocks();
});

describe('syncOrder', () => {
  describe('life of a transfer order', () => {
    test('should send the card silent then edit it and reply with the receipt picture when the receipt is sent', async () => {
      await writePicture();

      await live(awaiting, uploaded, underReview);

      expect(telegram.delivered()).toEqual([
        newCard(awaiting, true),
        edit(underReview),
        picture(receiptCaption(readFullOrder(underReview))),
      ]);
      expect(await readRecord()).toEqual(record(underReview, { receiptAttempt: 1 }));
    });

    test('should edit the card and reply with sound when the order changed to cash', async () => {
      await live(awaiting, toCash);

      expect(telegram.delivered()).toEqual([
        newCard(awaiting, true),
        edit(toCash),
        reply(cashNotice(readFullOrder(toCash)), false),
      ]);
      expect(await readRecord()).toEqual(record(toCash, { notices: ['cash'] }));
    });

    test('should only edit the card when the order changed to the other transfer method', async () => {
      await live(awaiting, toInstapay);

      expect(telegram.delivered()).toEqual([newCard(awaiting, true), edit(toInstapay)]);
      expect(await readRecord()).toEqual(record(toInstapay));
    });

    test.each([
      ['the hold is over', 'hold'],
      ['the customer cancelled it', 'customer'],
    ] as const)('should edit the card and reply silent when %s with no picture', async (_, by) => {
      const ended = cancelled(awaiting, by);

      await live(awaiting, ended);

      expect(telegram.delivered()).toEqual([
        newCard(awaiting, true),
        edit(ended),
        reply(cancelNotice(readFullOrder(ended), false), true),
      ]);
      expect(await readRecord()).toEqual(record(ended, { notices: ['cancelled'] }));
    });

    test.each([
      ['the hold is over', 'hold'],
      ['the customer cancelled it', 'customer'],
    ] as const)('should reply with the unsent picture and sound when %s after an upload', async (_, by) => {
      await writePicture();
      const ended = cancelled(uploaded, by);

      await live(awaiting, uploaded, ended);

      expect(telegram.delivered()).toEqual([
        newCard(awaiting, true),
        edit(ended),
        picture(cancelNotice(readFullOrder(ended), true)),
      ]);
      expect(await readRecord()).toEqual(record(ended, { notices: ['cancelled'] }));
    });

    test('should send the items under the card silent when the order is too long for one message', async () => {
      const lines = Array.from({ length: 20 }, (_, i) => ({ ...line, itemId: `item-${String(i)}`, note: 'بدون بصل '.repeat(30) }));
      const long = { ...awaiting, lines };
      const { items } = orderCard(readFullOrder(long));

      await live(long);

      expect(items.length).toBeGreaterThan(0);
      expect(telegram.delivered()).toEqual([newCard(long, true), ...items.map((text) => reply(text, true))]);
      expect(await readRecord()).toEqual(record(long, { itemsSent: items.length }));
    });

    test('should keep the items out of the card and not send them again when a split transfer becomes cash and fits', async () => {
      const split = { split: true };
      const { items } = orderCard(readFullOrder(nearAwaiting));
      expect(items.length).toBeGreaterThan(0);
      expect(orderCard(readFullOrder(nearCash)).items).toEqual([]);

      await live(nearAwaiting, nearCash);

      expect(telegram.delivered()).toEqual([
        newCard(nearAwaiting, true),
        ...items.map((text) => reply(text, true)),
        { method: 'editText', messageId: 100, text: orderCard(readFullOrder(nearCash), split).card },
        reply(cashNotice(readFullOrder(nearCash)), false),
      ]);
      expect(await readRecord()).toEqual(
        record(nearCash, { cardKey: cardKey(readFullOrder(nearCash), split), itemsSent: items.length, notices: ['cash'] }),
      );
    });
  });

  describe('events again or out of order', () => {
    test('should send one message when the same event comes twice', async () => {
      await writeOrder(awaiting);

      await sync();
      await sync();

      expect(telegram.calls).toEqual([newCard(awaiting, true)]);
    });

    test('should send the last state when an older event comes after a newer one', async () => {
      await writePicture();
      await writeOrder(underReview);

      await sync();
      await sync();

      expect(telegram.calls).toEqual([newCard(underReview, true), picture(receiptCaption(readFullOrder(underReview)))]);
      expect(await readRecord()).toEqual(record(underReview, { firstStatus: 'underReview', receiptAttempt: 1 }));
    });
  });

  describe('Telegram down', () => {
    test('should send every step once when Telegram is down and then up', async () => {
      await writePicture();
      await live(awaiting);
      await writeOrder(underReview);
      telegram.down(2);

      await expect(sync()).rejects.toThrow(TelegramFailed);
      await expect(sync()).rejects.toThrow(TelegramFailed);
      await sync();

      expect(telegram.delivered()).toEqual([
        newCard(awaiting, true),
        edit(underReview),
        picture(receiptCaption(readFullOrder(underReview))),
      ]);
      expect(await readRecord()).toEqual(record(underReview, { receiptAttempt: 1 }));
    });

    test('should send only the picture when Telegram went down between the edit and the picture', async () => {
      await writePicture();
      await live(awaiting);
      await writeOrder(underReview);
      telegram.answer({ kind: 'sent', messageId: 100 }, { kind: 'retry', reason: 'serverError', status: 502 });

      await expect(sync()).rejects.toThrow(TelegramFailed);
      expect(await readRecord()).toEqual(record(underReview));
      const before = telegram.calls.length;
      await sync();

      expect(telegram.calls.slice(before)).toEqual([picture(receiptCaption(readFullOrder(underReview)))]);
      expect(await readRecord()).toEqual(record(underReview, { receiptAttempt: 1 }));
    });

    test('should log the step and the numbers only and throw when Telegram refuses', async () => {
      await writeOrder(awaiting);
      telegram.answer({ kind: 'error', status: 403, code: 403 });
      const error = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await expect(sync()).rejects.toThrow(TelegramFailed);

      expect(error.mock.calls).toEqual([['syncOrder failed', { orderId: 'order-1', step: 'card', status: 403, code: 403 }]]);
      expect(await readRecord()).toBeUndefined();
    });

    test('should send a new silent card and keep the first status when the card cannot be edited', async () => {
      await live(awaiting);
      await writeOrder(toInstapay);
      telegram.answer({ kind: 'gone' });

      await sync();

      expect(telegram.calls).toEqual([newCard(awaiting, true), edit(toInstapay), newCard(toInstapay, true)]);
      expect(await readRecord()).toEqual(record(toInstapay, { cardId: 101 }));
    });

    test('should take the edit as done when the card already shows the order', async () => {
      await live(awaiting);
      await writeOrder(toInstapay);
      telegram.answer({ kind: 'unchanged' });

      await sync();
      await sync();

      expect(telegram.calls).toEqual([newCard(awaiting, true), edit(toInstapay)]);
      expect(await readRecord()).toEqual(record(toInstapay));
    });
  });

  describe('picture not in Storage', () => {
    test('should send the receipt words with sound and log it when the file is not in Storage', async () => {
      const warn = vi.spyOn(logger, 'warn').mockImplementation(() => undefined);

      await live(awaiting, underReview);

      expect(telegram.delivered()).toEqual([
        newCard(awaiting, true),
        edit(underReview),
        reply(receiptCaption(readFullOrder(underReview)), false),
      ]);
      expect(warn.mock.calls).toEqual([
        ['syncOrder sent no picture', { orderId: 'order-1', step: 'receipt', reason: 'no file' }],
      ]);
      expect(await readRecord()).toEqual(record(underReview, { receiptAttempt: 1 }));
    });

    test('should send the cancel words with the phone and log it when the uploaded file is not in Storage', async () => {
      const warn = vi.spyOn(logger, 'warn').mockImplementation(() => undefined);
      const ended = cancelled(uploaded, 'hold');

      await live(awaiting, ended);

      expect(telegram.delivered()).toEqual([
        newCard(awaiting, true),
        edit(ended),
        reply(cancelNotice(readFullOrder(ended), true), false),
      ]);
      expect(warn.mock.calls).toEqual([
        ['syncOrder sent no picture', { orderId: 'order-1', step: 'notice', reason: 'no file' }],
      ]);
    });

    test('should send the receipt words and log it when the file in Storage is not a picture', async () => {
      await getStorage().bucket().file(picturePath).save('text', { contentType: 'text/plain', resumable: false });
      const warn = vi.spyOn(logger, 'warn').mockImplementation(() => undefined);

      await live(awaiting, underReview);

      expect(telegram.delivered().at(-1)).toEqual(reply(receiptCaption(readFullOrder(underReview)), false));
      expect(warn.mock.calls).toEqual([
        ['syncOrder sent no picture', { orderId: 'order-1', step: 'receipt', reason: 'not a picture' }],
      ]);
    });
  });

  describe('Storage failing', () => {
    test('should log the code only and throw a plain error when Storage fails with other than not found', async () => {
      await live(awaiting);
      await writeOrder(underReview);
      const failure = Object.assign(new Error(`Could not read ${picturePath}`), { code: 503 });
      const bucket = { file: () => ({ getMetadata: () => Promise.reject(failure) }) } as unknown as Bucket;
      const error = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      const thrown: unknown = await syncOrder({ db: getFirestore(), bucket, telegram, orderId: 'order-1' }).catch(
        (caught: unknown) => caught,
      );

      expect(thrown).toBeInstanceOf(Error);
      expect((thrown as Error).message).toBe('storage');
      expect(error.mock.calls).toEqual([['syncOrder failed', { orderId: 'order-1', step: 'receipt', code: 503 }]]);
      expect(JSON.stringify(error.mock.calls)).not.toContain('user-1');
    });
  });

  describe('nothing to send', () => {
    test('should send nothing and write nothing when the order is missing', async () => {
      await syncOrder({ db: getFirestore(), bucket: getStorage().bucket(), telegram, orderId: 'order-1' });

      expect(telegram.calls).toEqual([]);
      expect(await readRecord()).toBeUndefined();
    });

    test('should log the order id and the step only and not throw when the order is bad', async () => {
      await writeOrder({ ...awaiting, lines: [] });
      const error = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await sync();

      expect(telegram.calls).toEqual([]);
      expect(error.mock.calls).toEqual([['syncOrder failed', { orderId: 'order-1', step: 'read', code: 'config-order' }]]);
      expect(JSON.stringify(error.mock.calls)).not.toContain(phone);
      expect(await readRecord()).toBeUndefined();
    });

    test('should log and send nothing when the record is bad', async () => {
      await writeOrder(awaiting);
      await getFirestore().doc('staff_messages/order-1').set({ ...record(awaiting), notices: ['other'] });
      const error = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await sync();

      expect(telegram.calls).toEqual([]);
      expect(error.mock.calls).toEqual([['syncOrder failed', { orderId: 'order-1', step: 'record', code: 'bad-record' }]]);
    });
  });
});
