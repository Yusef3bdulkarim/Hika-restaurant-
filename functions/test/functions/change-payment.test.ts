import { type DocumentData, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { logger } from 'firebase-functions';
import { afterEach, beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';

import { handleChangePayment } from '../../src/orders/change-payment.js';
import { handleSubmitReceipt } from '../../src/orders/submit-receipt.js';
import { clearFirestore, clearStorage, initTestApp } from './test-env.js';

const auth = { uid: 'user-1' };

// A time of the evening of the order, in Cairo (winter, +2).
const at = (time: string) => new Date(`2026-12-18T${time}+02:00`);
const stamp = (time: string) => Timestamp.fromDate(at(time));

const now = at('21:50:00');

// Made-up accounts: the logs must never hold their values (R20).
const vodafoneCash = { number: '01000000001', name: 'حساب تجربة' };
const instapay = { address: 'hika.test@instapay', name: 'حساب تجربة', link: 'https://example.com/pay' };
const config = { vodafoneCash, instapay, holdMinutes: 60, reviewMinutes: 10 };

const toInstapay = { orderId: 'order-1', method: 'instapay' };
const toVodafoneCash = { orderId: 'order-1', method: 'vodafoneCash' };
const toCash = { orderId: 'order-1', method: 'cash' };

const file = 'file-2';
// The review minutes are not those of the config: the order keeps its own.
const payment = {
  method: 'vodafoneCash',
  to: vodafoneCash,
  holdUntil: stamp('22:10:00'),
  reviewMinutes: 15,
  uploadFile: file,
  holdExtended: true,
};

// Ordered at 21:00 for 21:45, held until 22:10.
const waiting = {
  uid: 'user-1',
  number: 1001,
  status: 'awaitingReceipt',
  createdAt: stamp('21:00:00'),
  type: 'delivery',
  time: { kind: 'asap', expectedAt: stamp('21:45:00') },
  bill: { itemsTotal: 300, balance: 17, total: 283 },
  code: 'HIKA10',
  payment,
};

const receipt = { file, sender: '01098765432', sentAt: stamp('21:40:00'), attempt: 1 };
const sent = { ...waiting, status: 'underReview', payment: { ...payment, receipt } };

const methodOff = { code: 'failed-precondition', details: { reason: 'methodOff' } };
const notWaiting = { code: 'failed-precondition', details: { reason: 'notWaiting' } };

async function writeOrder(order: DocumentData): Promise<void> {
  await getFirestore().doc('orders/order-1').set(order);
}

async function writeConfig(payments: DocumentData): Promise<void> {
  await getFirestore().doc('config/payments').set(payments);
}

async function read(path: string): Promise<DocumentData | undefined> {
  return (await getFirestore().doc(path).get()).data();
}

const readStored = () => read('orders/order-1');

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

describe('handleChangePayment', () => {
  describe('to the other transfer method', () => {
    test('should change the method and the account only when a Vodafone Cash order goes to InstaPay', async () => {
      await writeOrder(waiting);
      await writeConfig(config);

      const answer = await handleChangePayment(toInstapay, auth, now);

      expect(answer).toEqual({});
      expect(await readStored()).toEqual({ ...waiting, payment: { ...payment, method: 'instapay', to: instapay } });
    });

    test('should keep nothing of the InstaPay account when the order goes back to Vodafone Cash', async () => {
      await writeOrder(waiting);
      await writeConfig(config);
      await handleChangePayment(toInstapay, auth, now);

      await handleChangePayment(toVodafoneCash, auth, at('21:51:00'));

      expect(await readStored()).toEqual(waiting);
    });

    test('should add no upload fields when no upload was started', async () => {
      const noUpload = { method: 'vodafoneCash', to: vodafoneCash, holdUntil: stamp('22:10:00'), reviewMinutes: 15 };
      await writeOrder({ ...waiting, payment: noUpload });
      await writeConfig(config);

      await handleChangePayment(toInstapay, auth, now);

      expect((await readStored())?.payment).toEqual({ ...noUpload, method: 'instapay', to: instapay });
    });

    test('should let submitReceipt take the picture uploaded before the change', async () => {
      await writeOrder(waiting);
      await writeConfig(config);
      await getStorage()
        .bucket()
        .file(`receipts/user-1/order-1/${file}`)
        .save('picture', { contentType: 'image/jpeg', resumable: false });
      await handleChangePayment(toInstapay, auth, now);

      await handleSubmitReceipt({ orderId: 'order-1', file, sender: null }, auth, at('21:52:00'));

      expect(await readStored()).toMatchObject({
        status: 'underReview',
        payment: { method: 'instapay', receipt: { file, sender: null } },
      });
    });

    test('should change the method when the hold is over and the job did not end it yet', async () => {
      await writeOrder(waiting);
      await writeConfig(config);

      await handleChangePayment(toInstapay, auth, at('22:10:30'));

      expect(await readStored()).toMatchObject({
        status: 'awaitingReceipt',
        payment: { method: 'instapay', holdUntil: stamp('22:10:00') },
      });
    });

    test('should change the method and log the bad field name only when the method it leaves is bad', async () => {
      await writeOrder(waiting);
      await writeConfig({ ...config, vodafoneCash: { ...vodafoneCash, number: '0100' } });
      const warn = vi.spyOn(logger, 'warn').mockImplementation(() => undefined);

      await handleChangePayment(toInstapay, auth, now);

      expect(await readStored()).toMatchObject({ payment: { method: 'instapay', to: instapay } });
      expect(warn.mock.calls).toEqual([['changePayment bad payments config', { problems: ['vodafoneCash'] }]]);
    });
  });

  describe('method off', () => {
    test('should refuse with methodOff, write nothing and log nothing when the owner switched it off', async () => {
      await writeOrder(waiting);
      await writeConfig({ ...config, instapay: null });
      const warn = vi.spyOn(logger, 'warn').mockImplementation(() => undefined);

      await expect(handleChangePayment(toInstapay, auth, now)).rejects.toMatchObject(methodOff);

      expect(await readStored()).toEqual(waiting);
      expect(warn).not.toHaveBeenCalled();
    });

    test.each([
      ['its account is bad', { ...config, instapay: { ...instapay, link: 'x' } }, 'instapay'],
      ['the hold minutes are bad', { ...config, holdMinutes: 0 }, 'holdMinutes'],
      ['the review minutes are bad', { ...config, reviewMinutes: 0 }, 'reviewMinutes'],
    ])('should refuse with methodOff, write nothing and log the field name when %s', async (_, payments, problem) => {
      await writeOrder(waiting);
      await writeConfig(payments);
      const warn = vi.spyOn(logger, 'warn').mockImplementation(() => undefined);

      await expect(handleChangePayment(toInstapay, auth, now)).rejects.toMatchObject(methodOff);

      expect(await readStored()).toEqual(waiting);
      expect(warn.mock.calls).toEqual([['changePayment bad payments config', { problems: [problem] }]]);
    });

    test('should refuse with methodOff when there is no payments config', async () => {
      await writeOrder(waiting);
      vi.spyOn(logger, 'warn').mockImplementation(() => undefined);

      await expect(handleChangePayment(toInstapay, auth, now)).rejects.toMatchObject(methodOff);

      expect(await readStored()).toEqual(waiting);
    });
  });

  describe('to cash', () => {
    test.each([
      ['a delivery', waiting, '22:35:00'],
      ['a pickup', { ...waiting, type: 'pickup', time: { kind: 'asap', expectedAt: stamp('21:20:00') } }, '22:10:00'],
    ])('should receive the order and count its minutes from now when it is %s', async (_, order, expectedAt) => {
      await writeOrder(order);
      await writeConfig(config);

      const answer = await handleChangePayment(toCash, auth, now);

      expect(answer).toEqual({});
      expect(await readStored()).toEqual({
        ...order,
        status: 'received',
        time: { kind: 'asap', expectedAt: stamp(expectedAt) },
        payment: { method: 'cash' },
      });
    });

    test.each([
      ['a set time', { kind: 'slot', from: stamp('23:00:00'), to: stamp('23:30:00') }],
      ['no time', null],
    ])('should keep the time of the order when it has %s', async (_, time) => {
      await writeOrder({ ...waiting, time });

      await handleChangePayment(toCash, auth, now);

      expect(await readStored()).toEqual({ ...waiting, status: 'received', time, payment: { method: 'cash' } });
    });

    test('should receive the order and log nothing when the payments config is broken', async () => {
      await writeOrder(waiting);
      await writeConfig({ holdMinutes: 'x' });
      const warn = vi.spyOn(logger, 'warn').mockImplementation(() => undefined);

      await handleChangePayment(toCash, auth, now);

      expect(await readStored()).toMatchObject({ status: 'received', payment: { method: 'cash' } });
      expect(warn).not.toHaveBeenCalled();
    });

    test('should receive the order when the hold is over and the job did not end it yet', async () => {
      await writeOrder(waiting);

      await handleChangePayment(toCash, auth, at('22:10:30'));

      expect(await readStored()).toMatchObject({ status: 'received', time: { expectedAt: stamp('22:55:30') } });
    });
  });

  test.each([
    ['InstaPay', toInstapay],
    ['cash', toCash],
  ])('should keep the balance and the code used when the order goes to %s', async (_, request) => {
    const user = { name: 'أحمد', balance: 3 };
    const redemption = { uid: 'user-1', code: 'HIKA10', orderId: 'order-1', createdAt: stamp('21:00:00') };
    await writeOrder(waiting);
    await writeConfig(config);
    await getFirestore().doc('users/user-1').set(user);
    await getFirestore().doc('promo_redemptions/user-1_HIKA10').set(redemption);

    await handleChangePayment(request, auth, now);

    expect(await read('users/user-1')).toEqual(user);
    expect(await read('promo_redemptions/user-1_HIKA10')).toEqual(redemption);
  });

  describe('same method', () => {
    test('should answer the same and keep the first time when the change to cash comes again', async () => {
      await writeOrder(waiting);
      await handleChangePayment(toCash, auth, now);
      const first = await readStored();

      const answer = await handleChangePayment(toCash, auth, at('21:55:00'));

      expect(answer).toEqual({});
      expect(await readStored()).toEqual(first);
    });

    test.each([
      ['the config account changed', waiting, { ...config, vodafoneCash: { ...vodafoneCash, name: 'حساب اخر' } }],
      ['the method is off now', waiting, { ...config, vodafoneCash: null }],
      ['the receipt was sent', sent, config],
      ['the order was cancelled', { ...waiting, status: 'cancelled' }, config],
    ])('should answer the same and write nothing when %s', async (_, order, payments) => {
      await writeOrder(order);
      await writeConfig(payments);

      const answer = await handleChangePayment(toVodafoneCash, auth, now);

      expect(answer).toEqual({});
      expect(await readStored()).toEqual(order);
    });
  });

  describe('error table', () => {
    test('should fail with unauthenticated when no user is signed in', async () => {
      await writeOrder(waiting);

      await expect(handleChangePayment(toCash, undefined, now)).rejects.toMatchObject({ code: 'unauthenticated' });
    });

    test.each([
      ['the order id is missing', { method: 'cash' }],
      ['the method is unknown', { orderId: 'order-1', method: 'card' }],
      ['a key is unknown', { ...toCash, extra: 1 }],
    ])('should fail with invalid-argument and write nothing when %s', async (_, payload) => {
      await writeOrder(waiting);

      await expect(handleChangePayment(payload, auth, now)).rejects.toMatchObject({ code: 'invalid-argument' });

      expect(await readStored()).toEqual(waiting);
    });

    test('should give one answer when the order is missing or of another account', async () => {
      // It has the method already: only its owner may learn that.
      const others = { ...waiting, uid: 'user-2' };
      const answerOf = () => handleChangePayment(toVodafoneCash, auth, now).catch((error: unknown) => error);
      const missing = await answerOf();
      await writeOrder(others);
      const ofOthers = await answerOf();

      expect(missing).toMatchObject({ code: 'failed-precondition', details: { reason: 'orderMissing' } });
      expect(ofOthers).toEqual(missing);
      expect(await readStored()).toEqual(others);
    });

    test.each([
      ['the receipt was sent and cash is asked', sent, toCash],
      ['the receipt was sent and InstaPay is asked', sent, toInstapay],
      ['the customer cancelled it', { ...waiting, status: 'cancelled' }, toCash],
      ['the hold ended', { ...waiting, status: 'cancelled', cancel: { by: 'hold', at: stamp('22:11:00') } }, toCash],
      ['it is a cash order', { ...waiting, status: 'received', payment: { method: 'cash' } }, toInstapay],
    ])('should refuse with notWaiting and write nothing when %s', async (_, order, request) => {
      await writeOrder(order);
      await writeConfig(config);

      await expect(handleChangePayment(request, auth, now)).rejects.toMatchObject(notWaiting);

      expect(await readStored()).toEqual(order);
    });

    test('should refuse with notWaiting when the order is cancelled and the method is off', async () => {
      await writeOrder({ ...waiting, status: 'cancelled' });
      await writeConfig({ ...config, instapay: null });

      await expect(handleChangePayment(toInstapay, auth, now)).rejects.toMatchObject(notWaiting);
    });

    test('should fail with internal and log the ids and an error code only when the order doc is bad', async () => {
      await writeOrder({ ...waiting, status: 'x' });
      const error = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await expect(handleChangePayment(toCash, auth, now)).rejects.toMatchObject({ code: 'internal' });

      expect(error.mock.calls).toEqual([
        ['changePayment failed', { uid: 'user-1', orderId: 'order-1', code: 'config-order' }],
      ]);
    });
  });
});
