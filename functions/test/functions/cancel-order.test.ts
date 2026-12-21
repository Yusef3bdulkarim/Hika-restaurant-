import { type DocumentData, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { beforeAll, beforeEach, describe, expect, test } from 'vitest';

import { handlePreviewCart } from '../../src/cart/preview-cart.js';
import { type CancelledBy, cancelOrder } from '../../src/orders/cancel-order.js';
import { readOrder } from '../../src/orders/order-doc.js';
import { handlePlaceOrder } from '../../src/orders/place-order.js';
import { clearFirestore, initTestApp } from './test-env.js';

// 21:00 in Cairo (winter, +2).
const now = new Date('2026-12-18T19:00:00.000Z');
const cancelledAt = new Date('2026-12-18T19:30:00.000Z');
const later = Timestamp.fromDate(new Date('2027-01-01T00:00:00.000Z'));
const auth = { uid: 'user-1' };

const can = {
  categoryId: 'drinks',
  name: 'كانز',
  price: 20,
  order: 1,
  active: true,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
};

// 20 % up to 50, from 200.
const hika20 = {
  public: true,
  active: true,
  type: 'percent',
  value: 20,
  maxDiscount: 50,
  minOrder: 200,
  endsAt: later,
};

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
  'menu_items/drink-can': can,
  'promo_codes/HIKA20': hika20,
};

const cartLine = {
  key: 'line-can',
  type: 'item',
  itemId: 'drink-can',
  size: null,
  addonIds: [],
  flavors: {},
  qty: 15,
  unitPrice: 20,
};

// 300 · code 50 · balance 17 → 233.
const transfer = {
  id: 'order-1',
  lines: [{ ...cartLine, note: null }],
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

// The same cart with no code and no balance: 300.
const plainTransfer = {
  ...transfer,
  id: 'order-2',
  promoCode: null,
  useBalance: false,
  seen: { discount: 0, deliveryFee: null, balance: 0 },
};

async function place(request: DocumentData): Promise<void> {
  const answer = await handlePlaceOrder(request, auth, now);
  if (answer.result !== 'placed') throw new Error('Not placed');
}

// As the callers do it: the order and its user are read, then the step writes, in one transaction.
async function cancel(orderId: string, by: CancelledBy = 'customer'): Promise<void> {
  const db = getFirestore();
  const ref = db.doc(`orders/${orderId}`);
  await db.runTransaction(async (tx) => {
    const order = readOrder((await tx.get(ref)).data());
    const user = await tx.get(db.doc(`users/${order.uid}`));
    cancelOrder(tx, { ref, order, userExists: user.exists, by, now: cancelledAt });
  });
}

async function readData(path: string): Promise<DocumentData | undefined> {
  return (await getFirestore().doc(path).get()).data();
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

describe('cancelOrder', () => {
  describe('order', () => {
    test('should change only the status and add who cancelled and when when the customer cancels', async () => {
      await place(transfer);
      const placed = await readData('orders/order-1');

      await cancel('order-1');

      expect(placed).toMatchObject({ status: 'awaitingReceipt', code: 'HIKA20', bill: { balance: 17, total: 233 } });
      expect(await readData('orders/order-1')).toEqual({
        ...placed,
        status: 'cancelled',
        cancel: { by: 'customer', at: Timestamp.fromDate(cancelledAt) },
      });
    });

    test('should store hold as who cancelled when the hold is over', async () => {
      await place(transfer);

      await cancel('order-1', 'hold');

      expect(await readData('orders/order-1')).toMatchObject({ status: 'cancelled', cancel: { by: 'hold' } });
    });
  });

  describe('balance', () => {
    test('should give back the balance used when the order used it', async () => {
      await place(transfer);
      const taken = await readData('users/user-1');

      await cancel('order-1');

      expect(taken).toMatchObject({ balance: 0 });
      expect(await readData('users/user-1')).toEqual(baseDocs['users/user-1']);
    });

    test('should add to the balance of now when it changed after the order', async () => {
      await place(transfer);
      await getFirestore().doc('users/user-1').update({ balance: 5 });

      await cancel('order-1');

      expect(await readData('users/user-1')).toMatchObject({ balance: 22 });
    });

    test('should give back the balance and the code when a cash order is cancelled', async () => {
      await place({ ...transfer, payment: 'cash' });

      await cancel('order-1');

      expect(await readData('users/user-1')).toMatchObject({ balance: 17 });
      expect(await readData('promo_redemptions/user-1_HIKA20')).toBeUndefined();
    });

    test('should not write the user when the order used no balance', async () => {
      await place(plainTransfer);
      const before = await getFirestore().doc('users/user-1').get();

      await cancel('order-2');

      const after = await getFirestore().doc('users/user-1').get();
      expect(after.updateTime).toEqual(before.updateTime);
    });
  });

  describe('code', () => {
    test('should delete the redemption when the order used a code', async () => {
      await place(transfer);
      const taken = await readData('promo_redemptions/user-1_HIKA20');

      await cancel('order-1');

      expect(taken).toMatchObject({ orderId: 'order-1' });
      expect(await readData('promo_redemptions/user-1_HIKA20')).toBeUndefined();
    });

    test('should let previewCart apply the code again when the order is cancelled', async () => {
      const cart = { lines: [cartLine], promoCode: 'HIKA20', useBalance: false };
      await place(transfer);
      const used = await handlePreviewCart(cart, auth, now);

      await cancel('order-1');

      const again = await handlePreviewCart(cart, auth, now);
      expect(used.code).toEqual({ code: 'HIKA20', state: 'used' });
      expect(again.code).toEqual({ code: 'HIKA20', state: 'applied', discount: 50 });
    });

    test('should keep the redemption of another order when the order has no code', async () => {
      await place({ ...transfer, payment: 'cash' });
      await place(plainTransfer);

      await cancel('order-2');

      expect(await readData('promo_redemptions/user-1_HIKA20')).toMatchObject({ orderId: 'order-1' });
    });
  });

  describe('deleted account', () => {
    test('should cancel the order and make no user when the user doc is gone', async () => {
      await place(transfer);
      await getFirestore().doc('users/user-1').delete();

      await cancel('order-1');

      expect(await readData('orders/order-1')).toMatchObject({ status: 'cancelled' });
      expect(await readData('users/user-1')).toBeUndefined();
    });
  });
});
