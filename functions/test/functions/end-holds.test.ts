import { type DocumentData, type Firestore, getFirestore, Query, Timestamp } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { afterEach, beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';

import { endHolds } from '../../src/orders/end-holds.js';
import { handlePlaceOrder } from '../../src/orders/place-order.js';
import { clearFirestore, initTestApp } from './test-env.js';

// A time of the evening of the order, in Cairo (winter, +2).
const at = (time: string) => new Date(`2026-12-18T${time}+02:00`);
const stamp = (time: string) => Timestamp.fromDate(at(time));

// Ordered at 21:00, held until 22:00.
const placedAt = at('21:00:00');
const now = at('22:00:30');

const user = { name: 'احمد علي', phone: '01012345678', balance: 17 };

const baseDocs: Record<string, DocumentData> = {
  'users/user-1': user,
  'users/user-2': user,
  'users/user-3': user,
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

const receipt = { file: 'file-1', sender: '01098765432', sentAt: stamp('21:20:00'), attempt: 1 };

const orderRef = (n = 1) => getFirestore().doc(`orders/order-${String(n)}`);

// The order [n] of the user [n]: an account has one waiting transfer at a time.
async function place(n = 1, time = placedAt, order: DocumentData = transfer): Promise<void> {
  const id = String(n);
  const answer = await handlePlaceOrder({ ...order, id: `order-${id}` }, { uid: `user-${id}` }, time);
  if (answer.result !== 'placed') throw new Error('Not placed');
}

async function read(path: string): Promise<DocumentData | undefined> {
  return (await getFirestore().doc(path).get()).data();
}

// What the job can write for the order 1.
async function readAll(): Promise<(DocumentData | undefined)[]> {
  return Promise.all(['orders/order-1', 'users/user-1', 'promo_redemptions/user-1_HIKA20'].map(read));
}

// Something else changes the order 1 after the query found it and before its transaction. Gives
// the docs as that change left them.
function changeAfterQuery(db: Firestore, change: DocumentData): Promise<(DocumentData | undefined)[]> {
  const runTransaction = db.runTransaction.bind(db);
  return new Promise((resolve) => {
    vi.spyOn(db, 'runTransaction').mockImplementationOnce(async (update) => {
      await orderRef().update(change);
      resolve(await readAll());
      return runTransaction(update);
    });
  });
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

describe('endHolds', () => {
  describe('hold over', () => {
    test('should cancel the order by the hold and keep the rest of it when its hold is over', async () => {
      await place();
      const placed = await read('orders/order-1');

      const cancelled = await endHolds(getFirestore(), now);

      expect(cancelled).toBe(1);
      expect(placed).toMatchObject({ status: 'awaitingReceipt', payment: { holdUntil: stamp('22:00:00') } });
      expect(await read('orders/order-1')).toEqual({
        ...placed,
        status: 'cancelled',
        cancel: { by: 'hold', at: Timestamp.fromDate(now) },
      });
    });

    test('should give back the balance and the code when the order used them', async () => {
      await place();
      const [, takenUser, redemption] = await readAll();

      await endHolds(getFirestore(), now);

      expect(takenUser).toMatchObject({ balance: 0 });
      expect(redemption).toMatchObject({ orderId: 'order-1' });
      expect(await read('users/user-1')).toEqual(user);
      expect(await read('promo_redemptions/user-1_HIKA20')).toBeUndefined();
    });

    test('should cancel the order when it is exactly the end of the hold', async () => {
      await place();

      expect(await endHolds(getFirestore(), at('22:00:00'))).toBe(1);

      expect(await read('orders/order-1')).toMatchObject({ status: 'cancelled' });
    });

    // P2: the staff call this customer, the order is not kept.
    test('should cancel the order when a picture was uploaded and not sent', async () => {
      await place();
      await orderRef().update({ 'payment.uploadFile': 'file-1' });

      expect(await endHolds(getFirestore(), now)).toBe(1);

      expect(await read('orders/order-1')).toMatchObject({ status: 'cancelled', payment: { uploadFile: 'file-1' } });
    });

    test('should cancel the order and make no user when the user doc is gone', async () => {
      await place();
      await getFirestore().doc('users/user-1').delete();

      expect(await endHolds(getFirestore(), now)).toBe(1);

      expect(await read('orders/order-1')).toMatchObject({ status: 'cancelled' });
      expect(await read('users/user-1')).toBeUndefined();
    });

    test('should cancel only the orders whose hold is over when others still wait', async () => {
      await place(1);
      await place(2, at('21:00:10'));
      await place(3, at('21:10:00'));

      expect(await endHolds(getFirestore(), now)).toBe(2);

      expect(await read('orders/order-1')).toMatchObject({ status: 'cancelled' });
      expect(await read('orders/order-2')).toMatchObject({ status: 'cancelled' });
      expect(await read('orders/order-3')).toMatchObject({ status: 'awaitingReceipt' });
    });

    test('should give the balance back once when the job runs again', async () => {
      await place();
      await endHolds(getFirestore(), now);
      const first = await readAll();

      expect(await endHolds(getFirestore(), at('22:01:30'))).toBe(0);

      expect(await readAll()).toEqual(first);
      expect(first[1]).toMatchObject({ balance: 17 });
    });
  });

  describe('nothing to end', () => {
    test('should run the query only when there is no order', async () => {
      const db = getFirestore();
      const runTransaction = vi.spyOn(db, 'runTransaction');

      expect(await endHolds(db, now)).toBe(0);

      expect(runTransaction).not.toHaveBeenCalled();
    });

    test('should not touch the order when one second is left', async () => {
      await place();
      const before = await readAll();

      expect(await endHolds(getFirestore(), at('21:59:59'))).toBe(0);

      expect(await readAll()).toEqual(before);
    });

    test.each([
      ['the hold was extended', { 'payment.holdUntil': stamp('22:10:00'), 'payment.holdExtended': true }],
      ['the receipt was sent', { status: 'underReview', 'payment.receipt': receipt }],
      ['the receipt was rejected', { status: 'receiptRejected', 'payment.receipt': receipt }],
    ])('should not touch the order when %s', async (_, change) => {
      await place();
      await orderRef().update(change);
      const before = await readAll();

      expect(await endHolds(getFirestore(), now)).toBe(0);

      expect(await readAll()).toEqual(before);
    });

    test('should not touch the order when it is a cash order', async () => {
      await place(1, placedAt, { ...transfer, payment: 'cash' });
      const before = await readAll();

      expect(await endHolds(getFirestore(), now)).toBe(0);

      expect(before[0]).toMatchObject({ status: 'received' });
      expect(await readAll()).toEqual(before);
    });
  });

  describe('changed after the query', () => {
    test.each([
      ['the hold is extended', { 'payment.holdUntil': stamp('22:10:00'), 'payment.holdExtended': true }],
      ['the receipt is sent', { status: 'underReview', 'payment.receipt': receipt }],
      ['it becomes a cash order', { status: 'received', payment: { method: 'cash' } }],
      ['the customer cancels it', { status: 'cancelled', cancel: { by: 'customer', at: stamp('22:00:29') } }],
    ])('should write nothing and not count the order when %s', async (_, change) => {
      await place();
      const db = getFirestore();
      const changed = changeAfterQuery(db, change);

      expect(await endHolds(db, now)).toBe(0);

      expect(await readAll()).toEqual(await changed);
    });
  });

  describe('failures', () => {
    test('should cancel the others and log the order id and an error code only when one doc is bad', async () => {
      await place(1);
      await place(2, at('21:00:10'));
      await place(3, at('21:00:20'));
      await orderRef(2).update({ 'bill.balance': -1 });
      const bad = await read('orders/order-2');
      const error = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      expect(await endHolds(getFirestore(), now)).toBe(2);

      expect(await read('orders/order-1')).toMatchObject({ status: 'cancelled' });
      expect(await read('orders/order-2')).toEqual(bad);
      expect(await read('orders/order-3')).toMatchObject({ status: 'cancelled' });
      expect(error.mock.calls).toEqual([['endHolds failed', { orderId: 'order-2', code: 'config-order' }]]);
    });

    test('should cancel the others and log the code of the error when one transaction fails', async () => {
      await place(1);
      await place(2, at('21:00:10'));
      const db = getFirestore();
      vi.spyOn(db, 'runTransaction').mockRejectedValueOnce(Object.assign(new Error('Busy'), { code: 10 }));
      const error = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      expect(await endHolds(db, now)).toBe(1);

      expect(await read('orders/order-1')).toMatchObject({ status: 'awaitingReceipt' });
      expect(await read('orders/order-2')).toMatchObject({ status: 'cancelled' });
      expect(error.mock.calls).toEqual([['endHolds failed', { orderId: 'order-1', code: '10' }]]);
    });

    test('should throw when the query fails', async () => {
      vi.spyOn(Query.prototype, 'get').mockRejectedValueOnce(new Error('No index'));

      await expect(endHolds(getFirestore(), now)).rejects.toThrow('No index');
    });
  });
});
