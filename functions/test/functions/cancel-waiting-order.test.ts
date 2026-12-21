import { type DocumentData, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { afterEach, beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';

import { handleCancelWaitingOrder } from '../../src/orders/cancel-waiting-order.js';
import { handlePlaceOrder } from '../../src/orders/place-order.js';
import { clearFirestore, initTestApp } from './test-env.js';

const auth = { uid: 'user-1' };

// A time of the evening of the order, in Cairo (winter, +2).
const at = (time: string) => new Date(`2026-12-18T${time}+02:00`);
const stamp = (time: string) => Timestamp.fromDate(at(time));

// Ordered at 21:00, held until 22:00.
const placedAt = at('21:00:00');
const now = at('21:30:00');

const baseDocs: Record<string, DocumentData> = {
  'users/user-1': { name: 'احمد علي', phone: '01012345678', balance: 17 },
  'config/app': {
    openingHours: { opens: '11:00', closes: '03:00', lastOrder: '02:30' },
    pickupMinutes: 20,
    isUnderMaintenance: false,
    minSupportedVersion: '1.0.0',
    freeDelivery: { enabled: true, minOrder: 700 },
  },
  'config/loyalty': {
    pointsPaused: false,
    pointsPerPound: 20,
    minBalanceUse: 10,
    tiers: [
      { key: 'bronze', rate: 3 },
      { key: 'silver', rate: 5 },
      { key: 'gold', rate: 7 },
    ],
  },
  // Made-up account.
  'config/payments': {
    vodafoneCash: { number: '01000000001', name: 'حساب تجربة' },
    instapay: null,
    holdMinutes: 60,
    reviewMinutes: 10,
  },
  'counters/orders': { last: 1000 },
  'menu_categories/drinks': { name: 'مشروبات', order: 1, active: true },
  'menu_items/drink-can': {
    categoryId: 'drinks',
    name: 'كانز',
    price: 20,
    order: 1,
    active: true,
    isBestSeller: false,
    isNew: false,
    soldOut: false,
  },
  // 20 % up to 50, from 200.
  'promo_codes/HIKA20': {
    public: true,
    active: true,
    type: 'percent',
    value: 20,
    maxDiscount: 50,
    minOrder: 200,
    endsAt: Timestamp.fromDate(new Date('2027-01-01T00:00:00.000Z')),
  },
};

// 300 · code 50 · balance 17 → 233.
const transfer = {
  id: 'order-1',
  lines: [
    {
      key: 'line-can',
      type: 'item',
      itemId: 'drink-can',
      size: null,
      addonIds: [],
      flavors: {},
      qty: 15,
      unitPrice: 20,
      note: null,
    },
  ],
  promoCode: 'HIKA20',
  useBalance: true,
  type: 'pickup',
  addressId: null,
  time: { kind: 'asap' },
  phone: '01012345678',
  payment: 'vodafoneCash',
  seen: { discount: 50, deliveryFee: null, balance: 17 },
  appVersion: '1.0.0',
};

const request = { orderId: 'order-1' };
const receipt = { file: 'file-1', sender: '01098765432', sentAt: stamp('21:20:00'), attempt: 1 };

const orderRef = () => getFirestore().doc('orders/order-1');

async function place(order: DocumentData = transfer, time = placedAt): Promise<void> {
  const answer = await handlePlaceOrder(order, auth, time);
  if (answer.result !== 'placed') throw new Error('Not placed');
}

async function read(path: string): Promise<DocumentData | undefined> {
  return (await getFirestore().doc(path).get()).data();
}

// What a cancel can write.
async function readAll(): Promise<(DocumentData | undefined)[]> {
  return Promise.all(['orders/order-1', 'users/user-1', 'promo_redemptions/user-1_HIKA20'].map(read));
}

beforeAll(() => {
  initTestApp();
});

beforeEach(async () => {
  await clearFirestore();
  const db = getFirestore();
  const batch = db.batch();
  for (const [path, data] of Object.entries(baseDocs)) batch.set(db.doc(path), data);
  await batch.commit();
});

afterEach(() => {
  vi.restoreAllMocks();
});

describe('handleCancelWaitingOrder', () => {
  describe('cancel', () => {
    test('should cancel the order as the customer and keep the rest of it when it waits', async () => {
      await place();
      const placed = await read('orders/order-1');

      const answer = await handleCancelWaitingOrder(request, auth, now);

      expect(answer).toEqual({});
      expect(placed).toMatchObject({ status: 'awaitingReceipt' });
      expect(await read('orders/order-1')).toEqual({
        ...placed,
        status: 'cancelled',
        cancel: { by: 'customer', at: Timestamp.fromDate(now) },
      });
    });

    test('should give back the balance and the code when the order used them', async () => {
      await place();
      const [, takenUser, redemption] = await readAll();

      await handleCancelWaitingOrder(request, auth, now);

      expect(takenUser).toMatchObject({ balance: 0 });
      expect(redemption).toMatchObject({ orderId: 'order-1' });
      expect(await read('users/user-1')).toEqual(baseDocs['users/user-1']);
      expect(await read('promo_redemptions/user-1_HIKA20')).toBeUndefined();
    });

    test('should cancel the order when a picture was uploaded and not sent', async () => {
      await place();
      await orderRef().update({ 'payment.uploadFile': 'file-1' });

      await handleCancelWaitingOrder(request, auth, now);

      expect(await read('orders/order-1')).toMatchObject({ status: 'cancelled', payment: { uploadFile: 'file-1' } });
    });

    test('should cancel as the customer when the hold is over and the job did not end it yet', async () => {
      await place();

      await handleCancelWaitingOrder(request, auth, at('22:00:30'));

      expect(await read('orders/order-1')).toMatchObject({ status: 'cancelled', cancel: { by: 'customer' } });
    });

    test('should cancel the order and make no user when the user doc is gone', async () => {
      await place();
      await getFirestore().doc('users/user-1').delete();

      await handleCancelWaitingOrder(request, auth, now);

      expect(await read('orders/order-1')).toMatchObject({ status: 'cancelled' });
      expect(await read('users/user-1')).toBeUndefined();
    });

    test('should let placeOrder take a new transfer order when the waiting one is cancelled', async () => {
      const next = { ...transfer, id: 'order-2' };
      await place();
      await expect(handlePlaceOrder(next, auth, now)).rejects.toMatchObject({
        code: 'failed-precondition',
        details: { reason: 'transferWaiting', orderId: 'order-1' },
      });

      await handleCancelWaitingOrder(request, auth, now);
      await place(next, now);

      // With the same code and balance: both came back.
      expect(await read('orders/order-2')).toMatchObject({
        status: 'awaitingReceipt',
        code: 'HIKA20',
        bill: { balance: 17, total: 233 },
      });
    });
  });

  describe('already cancelled', () => {
    test('should answer the same and give the balance back once when the call comes again', async () => {
      await place();
      await handleCancelWaitingOrder(request, auth, now);
      const first = await readAll();

      const answer = await handleCancelWaitingOrder(request, auth, at('21:35:00'));

      expect(answer).toEqual({});
      expect(await readAll()).toEqual(first);
      expect(first[1]).toMatchObject({ balance: 17 });
    });

    test('should answer the same and write nothing when the hold ended it', async () => {
      await place();
      await orderRef().update({ status: 'cancelled', cancel: { by: 'hold', at: stamp('22:01:00') } });
      const before = await readAll();

      const answer = await handleCancelWaitingOrder(request, auth, at('22:01:30'));

      expect(answer).toEqual({});
      expect(await readAll()).toEqual(before);
    });
  });

  describe('error table', () => {
    test('should fail with unauthenticated when no user is signed in', async () => {
      await place();

      await expect(handleCancelWaitingOrder(request, undefined, now)).rejects.toMatchObject({
        code: 'unauthenticated',
      });
    });

    test.each([
      ['the order id is missing', {}],
      ['the order id is not an id', { orderId: 'a/b' }],
      ['a key is unknown', { ...request, extra: 1 }],
    ])('should fail with invalid-argument and write nothing when %s', async (_, payload) => {
      await place();
      const before = await readAll();

      await expect(handleCancelWaitingOrder(payload, auth, now)).rejects.toMatchObject({ code: 'invalid-argument' });

      expect(await readAll()).toEqual(before);
    });

    test('should give one answer when the order is missing or of another account', async () => {
      const answerOf = () => handleCancelWaitingOrder(request, auth, now).catch((error: unknown) => error);
      const missing = await answerOf();
      await place();
      // It is cancelled already: only its owner may learn that.
      await orderRef().update({ uid: 'user-2', status: 'cancelled' });
      const before = await readAll();
      const ofOthers = await answerOf();

      expect(missing).toMatchObject({ code: 'failed-precondition', details: { reason: 'orderMissing' } });
      expect(ofOthers).toEqual(missing);
      expect(await readAll()).toEqual(before);
    });

    test.each([
      ['it is a cash order', { ...transfer, payment: 'cash' }, { status: 'received' }],
      ['the receipt was sent', transfer, { status: 'underReview', 'payment.receipt': receipt }],
      ['the receipt was rejected', transfer, { status: 'receiptRejected', 'payment.receipt': receipt }],
    ])('should refuse with notWaiting and give nothing back when %s', async (_, order, change) => {
      await place(order);
      await orderRef().update(change);
      const before = await readAll();

      await expect(handleCancelWaitingOrder(request, auth, now)).rejects.toMatchObject({
        code: 'failed-precondition',
        details: { reason: 'notWaiting' },
      });

      expect(await readAll()).toEqual(before);
    });

    test('should fail with internal and log the ids and an error code only when the order doc is bad', async () => {
      await place();
      await orderRef().update({ status: 'x' });
      const error = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await expect(handleCancelWaitingOrder(request, auth, now)).rejects.toMatchObject({ code: 'internal' });

      expect(error.mock.calls).toEqual([
        ['cancelWaitingOrder failed', { uid: 'user-1', orderId: 'order-1', code: 'config-order' }],
      ]);
    });
  });
});
