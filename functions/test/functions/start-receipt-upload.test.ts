import { type DocumentData, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { afterEach, beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';

import { handleStartReceiptUpload } from '../../src/orders/start-receipt-upload.js';
import { parseSubmitReceipt } from '../../src/orders/transfer-request.js';
import { clearFirestore, initTestApp } from './test-env.js';

const auth = { uid: 'user-1' };
const request = { orderId: 'order-1' };

// A time of the evening of the order, in Cairo (winter, +2).
const at = (time: string) => new Date(`2026-12-18T${time}+02:00`);
const stamp = (time: string) => Timestamp.fromDate(at(time));

// Long before the end of the hold.
const early = at('21:10:00');

// The values the logs must never hold (R20). Made-up account and sender.
const account = { number: '01000000001', name: 'حساب تجربة' };
const sender = '01098765432';
const oldFile = 'old-file';

const payment = {
  method: 'vodafoneCash',
  to: account,
  holdUntil: stamp('22:05:00'),
  reviewMinutes: 10,
};

// Held until 22:05, no upload yet.
const waiting = {
  uid: 'user-1',
  number: 1001,
  status: 'awaitingReceipt',
  createdAt: stamp('21:05:00'),
  type: 'pickup',
  time: { kind: 'asap', expectedAt: stamp('21:25:00') },
  bill: { itemsTotal: 300, balance: 17, total: 283 },
  code: null,
  payment,
};

const receipt = { file: oldFile, sender, sentAt: stamp('21:08:00'), attempt: 1 };

async function writeOrder(order: DocumentData): Promise<void> {
  await getFirestore().doc('orders/order-1').set(order);
}

async function readStored(): Promise<DocumentData | undefined> {
  return (await getFirestore().doc('orders/order-1').get()).data();
}

beforeAll(() => {
  initTestApp();
});

beforeEach(async () => {
  await clearFirestore();
});

afterEach(() => {
  vi.restoreAllMocks();
});

describe('handleStartReceiptUpload', () => {
  describe('file name', () => {
    test('should store the name it answers and change nothing else when the order waits', async () => {
      await writeOrder(waiting);

      const answer = await handleStartReceiptUpload(request, auth, early);

      expect(await readStored()).toEqual({ ...waiting, payment: { ...payment, uploadFile: answer.file } });
    });

    test('should give a name submitReceipt takes when the order waits', async () => {
      await writeOrder(waiting);

      const { file } = await handleStartReceiptUpload(request, auth, early);

      expect(parseSubmitReceipt({ ...request, file, sender: null }).ok).toBe(true);
    });

    test('should give and store a new name when it is called again', async () => {
      await writeOrder(waiting);
      const first = await handleStartReceiptUpload(request, auth, early);

      const second = await handleStartReceiptUpload(request, auth, early);

      expect(second.file).not.toBe(first.file);
      expect(await readStored()).toMatchObject({ payment: { uploadFile: second.file } });
    });
  });

  describe('hold', () => {
    test.each([
      ['exactly 10 minutes are left', '21:55:00'],
      ['more than 10 minutes are left', '21:54:59'],
    ])('should not extend the hold when %s', async (_, time) => {
      await writeOrder(waiting);

      const { file } = await handleStartReceiptUpload(request, auth, at(time));

      expect(await readStored()).toEqual({ ...waiting, payment: { ...payment, uploadFile: file } });
    });

    test.each([
      ['one second less than 10 minutes is left', '21:55:01'],
      ['4 minutes are left', '22:01:00'],
      ['one second is left', '22:04:59'],
    ])('should add 10 minutes to the end of the hold when %s', async (_, time) => {
      await writeOrder(waiting);

      const { file } = await handleStartReceiptUpload(request, auth, at(time));

      expect(await readStored()).toEqual({
        ...waiting,
        payment: { ...payment, uploadFile: file, holdUntil: stamp('22:15:00'), holdExtended: true },
      });
    });

    test('should not extend the hold again when it was extended before', async () => {
      await writeOrder(waiting);
      await handleStartReceiptUpload(request, auth, at('22:01:00'));

      const { file } = await handleStartReceiptUpload(request, auth, at('22:12:00'));

      expect(await readStored()).toMatchObject({
        payment: { uploadFile: file, holdUntil: stamp('22:15:00'), holdExtended: true },
      });
    });

    test.each([
      ['the hold ends now', payment, '22:05:00'],
      ['the hold ended before', payment, '22:05:30'],
      ['the extended hold ends now', { ...payment, holdUntil: stamp('22:15:00'), holdExtended: true }, '22:15:00'],
    ])('should refuse with holdOver and write nothing when %s', async (_, stored, time) => {
      await writeOrder({ ...waiting, payment: stored });

      await expect(handleStartReceiptUpload(request, auth, at(time))).rejects.toMatchObject({
        code: 'failed-precondition',
        details: { reason: 'holdOver' },
      });

      expect(await readStored()).toEqual({ ...waiting, payment: stored });
    });
  });

  describe('error table', () => {
    test('should fail with unauthenticated when no user is signed in', async () => {
      await writeOrder(waiting);

      await expect(handleStartReceiptUpload(request, undefined, early)).rejects.toMatchObject({
        code: 'unauthenticated',
      });
    });

    test.each([
      ['the order id is missing', {}],
      ['the order id is a path', { orderId: 'order-1/x' }],
      ['a key is unknown', { ...request, extra: 1 }],
    ])('should fail with invalid-argument when %s', async (_, payload) => {
      await writeOrder(waiting);

      await expect(handleStartReceiptUpload(payload, auth, early)).rejects.toMatchObject({ code: 'invalid-argument' });
    });

    test('should give one answer when the order is missing, of another account, or a bad doc of another account', async () => {
      const answerOf = () => handleStartReceiptUpload(request, auth, early).catch((error: unknown) => error);
      const missing = await answerOf();
      await writeOrder({ ...waiting, uid: 'user-2' });
      const others = await answerOf();
      await writeOrder({ uid: 'user-2', status: 'x' });
      const othersBad = await answerOf();

      expect(missing).toMatchObject({ code: 'failed-precondition', details: { reason: 'orderMissing' } });
      expect(others).toEqual(missing);
      expect(othersBad).toEqual(missing);
    });

    test('should not write the order when it belongs to another account', async () => {
      const others = { ...waiting, uid: 'user-2' };
      await writeOrder(others);

      await expect(handleStartReceiptUpload(request, auth, early)).rejects.toMatchObject({
        code: 'failed-precondition',
      });

      expect(await readStored()).toEqual(others);
    });

    test.each([
      ['it is a cash order', { ...waiting, status: 'received', payment: { method: 'cash' } }],
      ['it is cancelled', { ...waiting, status: 'cancelled' }],
      ['the receipt was sent', { ...waiting, status: 'underReview', payment: { ...payment, uploadFile: oldFile, receipt } }],
    ])('should refuse with notWaiting and write nothing when %s', async (_, order) => {
      await writeOrder(order);

      await expect(handleStartReceiptUpload(request, auth, early)).rejects.toMatchObject({
        code: 'failed-precondition',
        details: { reason: 'notWaiting' },
      });

      expect(await readStored()).toEqual(order);
    });

    test('should refuse with notWaiting when the order is cancelled and its hold is over', async () => {
      await writeOrder({ ...waiting, status: 'cancelled' });

      await expect(handleStartReceiptUpload(request, auth, at('22:06:00'))).rejects.toMatchObject({
        details: { reason: 'notWaiting' },
      });
    });

    test('should fail with internal when the order doc is bad', async () => {
      await writeOrder({ ...waiting, status: 'x' });
      vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await expect(handleStartReceiptUpload(request, auth, early)).rejects.toMatchObject({ code: 'internal' });
    });
  });

  describe('logs', () => {
    test('should log the uid, the order id and an error code only when the order doc is bad', async () => {
      await writeOrder({ ...waiting, status: 'x', payment: { ...payment, uploadFile: oldFile, receipt } });
      const error = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await handleStartReceiptUpload(request, auth, early).catch(() => undefined);

      expect(error.mock.calls).toEqual([
        ['startReceiptUpload failed', { uid: 'user-1', orderId: 'order-1', code: 'config-order' }],
      ]);
    });
  });
});
