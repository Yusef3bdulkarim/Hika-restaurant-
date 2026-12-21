import { type DocumentData, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { logger } from 'firebase-functions';
import { afterEach, beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';

import { handleStartReceiptUpload } from '../../src/orders/start-receipt-upload.js';
import { handleSubmitReceipt } from '../../src/orders/submit-receipt.js';
import { clearFirestore, clearStorage, initTestApp } from './test-env.js';

const auth = { uid: 'user-1' };

// A time of the evening of the order, in Cairo (winter, +2).
const at = (time: string) => new Date(`2026-12-18T${time}+02:00`);
const stamp = (time: string) => Timestamp.fromDate(at(time));

const now = at('21:10:00');
const sentAt = stamp('21:10:00');

// The values the logs must never hold (R20). Made-up account and sender.
const account = { number: '01000000001', name: 'حساب تجربة' };
const sender = '01098765432';
const file = 'file-2';

const request = { orderId: 'order-1', file, sender };

// Before the first upload.
const noUpload = {
  method: 'vodafoneCash',
  to: account,
  holdUntil: stamp('22:05:00'),
  reviewMinutes: 10,
};

const payment = { ...noUpload, uploadFile: file, holdExtended: true };

// Held until 22:05, the last picture that was started is file-2.
const waiting = {
  uid: 'user-1',
  number: 1001,
  status: 'awaitingReceipt',
  createdAt: stamp('21:05:00'),
  type: 'pickup',
  time: { kind: 'asap', expectedAt: stamp('21:25:00') },
  bill: { itemsTotal: 300, balance: 17, total: 283 },
  code: 'HIKA10',
  payment,
};

const instapay = { ...waiting, payment: { ...payment, method: 'instapay' } };

const receipt = { file, sender, sentAt: stamp('21:08:00'), attempt: 1 };
const sent = { ...waiting, status: 'underReview', payment: { ...payment, receipt } };

const pictureMissing = { code: 'failed-precondition', details: { reason: 'pictureMissing' } };
const notWaiting = { code: 'failed-precondition', details: { reason: 'notWaiting' } };

async function writeOrder(order: DocumentData): Promise<void> {
  await getFirestore().doc('orders/order-1').set(order);
}

async function readStored(): Promise<DocumentData | undefined> {
  return (await getFirestore().doc('orders/order-1').get()).data();
}

async function writePicture(path = `receipts/user-1/order-1/${file}`): Promise<void> {
  await getStorage().bucket().file(path).save('picture', { contentType: 'image/jpeg', resumable: false });
}

// A failure of Storage that is not a missing file.
function failStorage(): void {
  vi.spyOn(getStorage(), 'bucket').mockImplementation(() => {
    throw Object.assign(new Error(`No answer for ${file}`), { code: 503 });
  });
}

beforeAll(() => {
  initTestApp();
});

beforeEach(async () => {
  await clearFirestore();
  await clearStorage();
});

afterEach(() => {
  vi.restoreAllMocks();
});

describe('handleSubmitReceipt', () => {
  describe('sent receipt', () => {
    test('should put the order under review with its receipt and change nothing else when all is right', async () => {
      await writeOrder(waiting);
      await writePicture();

      const answer = await handleSubmitReceipt(request, auth, now);

      expect(answer).toEqual({});
      expect(await readStored()).toEqual({
        ...waiting,
        status: 'underReview',
        payment: { ...payment, receipt: { file, sender, sentAt, attempt: 1 } },
      });
    });

    test.each([
      ['a name was given', 'أحمد علي', 'أحمد علي'],
      ['the name has extra spaces', '  أحمد   علي ', 'أحمد علي'],
      ['no sender was given', null, null],
      ['the sender is blank', '   ', null],
    ])('should store the sender of an InstaPay order cleaned when %s', async (_, given, stored) => {
      await writeOrder(instapay);
      await writePicture();

      await handleSubmitReceipt({ ...request, sender: given }, auth, now);

      expect(await readStored()).toEqual({
        ...instapay,
        status: 'underReview',
        payment: { ...instapay.payment, receipt: { file, sender: stored, sentAt, attempt: 1 } },
      });
    });

    test('should take the picture startReceiptUpload named when it was uploaded', async () => {
      await writeOrder(waiting);
      const upload = await handleStartReceiptUpload({ orderId: 'order-1' }, auth, now);
      await writePicture(`receipts/user-1/order-1/${upload.file}`);

      await handleSubmitReceipt({ ...request, file: upload.file }, auth, now);

      expect(await readStored()).toMatchObject({ status: 'underReview', payment: { receipt: { file: upload.file } } });
    });

    test('should take the receipt when the hold is over and the job did not end it yet', async () => {
      await writeOrder(waiting);
      await writePicture();

      await handleSubmitReceipt(request, auth, at('22:05:30'));

      expect(await readStored()).toMatchObject({
        status: 'underReview',
        payment: { holdUntil: stamp('22:05:00'), receipt: { sentAt: stamp('22:05:30') } },
      });
    });
  });

  describe('same call again', () => {
    test('should answer the same and write nothing when the receipt was sent before', async () => {
      await writeOrder(waiting);
      await writePicture();
      await handleSubmitReceipt(request, auth, now);
      const first = await readStored();

      const answer = await handleSubmitReceipt(request, auth, at('21:12:00'));

      expect(answer).toEqual({});
      expect(await readStored()).toEqual(first);
    });

    test.each([
      ['the order is being prepared', { ...sent, status: 'preparing' }],
      ['the order was cancelled', { ...sent, status: 'cancelled' }],
      ['the picture is not in Storage any more', sent],
    ])('should answer the same and write nothing when %s', async (_, order) => {
      await writeOrder(order);

      const answer = await handleSubmitReceipt(request, auth, now);

      expect(answer).toEqual({});
      expect(await readStored()).toEqual(order);
    });

    test('should refuse with notWaiting when another picture was sent', async () => {
      await writeOrder(sent);
      await writePicture('receipts/user-1/order-1/file-1');

      await expect(handleSubmitReceipt({ ...request, file: 'file-1' }, auth, now)).rejects.toMatchObject(notWaiting);

      expect(await readStored()).toEqual(sent);
    });
  });

  describe('picture', () => {
    test.each([
      ['a newer picture was started', waiting, 'file-1', 'receipts/user-1/order-1/file-1'],
      ['no upload was started', { ...waiting, payment: noUpload }, file, `receipts/user-1/order-1/${file}`],
      ['the picture is under another order', waiting, file, `receipts/user-1/order-2/${file}`],
      ['the picture is under another account', waiting, file, `receipts/user-2/order-1/${file}`],
    ])('should refuse with pictureMissing and write nothing when %s', async (_, order, name, path) => {
      await writeOrder(order);
      await writePicture(path);

      await expect(handleSubmitReceipt({ ...request, file: name }, auth, now)).rejects.toMatchObject(pictureMissing);

      expect(await readStored()).toEqual(order);
    });

    test('should refuse with pictureMissing and write nothing when the picture was not uploaded', async () => {
      await writeOrder(waiting);

      await expect(handleSubmitReceipt(request, auth, now)).rejects.toMatchObject(pictureMissing);

      expect(await readStored()).toEqual(waiting);
    });

    test('should fail with internal and write nothing when Storage fails', async () => {
      await writeOrder(waiting);
      failStorage();
      vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await expect(handleSubmitReceipt(request, auth, now)).rejects.toMatchObject({ code: 'internal' });

      expect(await readStored()).toEqual(waiting);
    });
  });

  describe('error table', () => {
    test('should fail with unauthenticated when no user is signed in', async () => {
      await writeOrder(waiting);

      await expect(handleSubmitReceipt(request, undefined, now)).rejects.toMatchObject({ code: 'unauthenticated' });
    });

    test.each([
      ['the order id is missing', { file, sender }],
      ['the file is a path', { ...request, file: `../${file}` }],
      ['the sender is left out', { orderId: 'order-1', file }],
      ['a key is unknown', { ...request, extra: 1 }],
    ])('should fail with invalid-argument when %s', async (_, payload) => {
      await writeOrder(waiting);
      await writePicture();

      await expect(handleSubmitReceipt(payload, auth, now)).rejects.toMatchObject({ code: 'invalid-argument' });
    });

    test.each([
      ['a Vodafone Cash order has no sender', waiting, null],
      ['the number of a Vodafone Cash order is bad', waiting, '0109876543'],
      ['the sender of an InstaPay order is over 60', instapay, 'a'.repeat(61)],
    ])('should fail with invalid-argument and write nothing when %s', async (_, order, given) => {
      await writeOrder(order);
      await writePicture();

      await expect(handleSubmitReceipt({ ...request, sender: given }, auth, now)).rejects.toMatchObject({
        code: 'invalid-argument',
      });

      expect(await readStored()).toEqual(order);
    });

    test('should give one answer when the order is missing or of another account', async () => {
      const others = { ...sent, uid: 'user-2' };
      const answerOf = () => handleSubmitReceipt(request, auth, now).catch((error: unknown) => error);
      const missing = await answerOf();
      await writeOrder(others);
      const ofOthers = await answerOf();

      expect(missing).toMatchObject({ code: 'failed-precondition', details: { reason: 'orderMissing' } });
      expect(ofOthers).toEqual(missing);
      expect(await readStored()).toEqual(others);
    });

    test.each([
      ['it is a cash order', { ...waiting, status: 'received', payment: { method: 'cash' } }],
      ['the customer cancelled it', { ...waiting, status: 'cancelled' }],
      ['the job ended its hold', { ...waiting, status: 'cancelled', cancel: { by: 'hold', at: stamp('22:06:00') } }],
    ])('should refuse with notWaiting and write nothing when %s', async (_, order) => {
      await writeOrder(order);
      await writePicture();

      await expect(handleSubmitReceipt(request, auth, now)).rejects.toMatchObject(notWaiting);

      expect(await readStored()).toEqual(order);
    });

    test('should refuse with notWaiting when the order is cancelled and the sender is bad', async () => {
      await writeOrder({ ...waiting, status: 'cancelled' });

      await expect(handleSubmitReceipt({ ...request, sender: null }, auth, now)).rejects.toMatchObject(notWaiting);
    });

    test('should fail with invalid-argument when the sender is bad and the picture is missing', async () => {
      await writeOrder(waiting);

      await expect(handleSubmitReceipt({ ...request, sender: null }, auth, now)).rejects.toMatchObject({
        code: 'invalid-argument',
      });
    });

    test('should fail with internal when the order doc is bad', async () => {
      await writeOrder({ ...waiting, status: 'x' });
      vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await expect(handleSubmitReceipt(request, auth, now)).rejects.toMatchObject({ code: 'internal' });
    });
  });

  describe('logs', () => {
    test('should log the uid, the order id and an error code only when the order doc is bad', async () => {
      await writeOrder({ ...waiting, status: 'x' });
      const error = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await handleSubmitReceipt(request, auth, now).catch(() => undefined);

      expect(error.mock.calls).toEqual([
        ['submitReceipt failed', { uid: 'user-1', orderId: 'order-1', code: 'config-order' }],
      ]);
    });

    test('should log the uid, the order id and an error code only when Storage fails', async () => {
      await writeOrder(waiting);
      failStorage();
      const error = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await handleSubmitReceipt(request, auth, now).catch(() => undefined);

      expect(error.mock.calls).toEqual([
        ['submitReceipt failed', { uid: 'user-1', orderId: 'order-1', code: '503' }],
      ]);
    });
  });
});
