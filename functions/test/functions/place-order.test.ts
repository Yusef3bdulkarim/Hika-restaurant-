import { type DocumentData, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { afterEach, beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';

import { handlePlaceOrder } from '../../src/orders/place-order.js';
import { clearFirestore, initTestApp } from './test-env.js';

// 21:00 in Cairo (winter, +2).
const now = new Date('2026-12-18T19:00:00.000Z');
const later = Timestamp.fromDate(new Date('2027-01-01T00:00:00.000Z'));
const auth = { uid: 'user-1' };

const minutesFromNow = (minutes: number) => Timestamp.fromMillis(now.getTime() + minutes * 60_000);

const category = (name: string, order: number) => ({ name, order, active: true });

const itemBase = { order: 1, active: true, isBestSeller: false, isNew: false, soldOut: false };

// Medium 160, 10 % off → 144 (16 saved), + add-ons 30 + 20 = 194 a piece.
const pizza = {
  ...itemBase,
  categoryId: 'pizza',
  name: 'بيتزا مارجريتا',
  sizes: [
    { key: 'small', price: 120, soldOut: false },
    { key: 'medium', price: 160, soldOut: false },
    { key: 'large', price: 200, soldOut: false },
  ],
  addons: [
    { id: 'extra-mozzarella', name: 'جبنة موتزاريلا زيادة', price: 30 },
    { id: 'mushroom', name: 'مشروم', price: 20 },
  ],
  discount: { percent: 10, endsAt: later },
};

const can = { ...itemBase, categoryId: 'drinks', name: 'كانز', price: 20 };

const loyalty = {
  pointsPaused: false,
  pointsPerPound: 20,
  minBalanceUse: 50,
  tiers: [
    { key: 'bronze', rate: 3 },
    { key: 'silver', rate: 5 },
    { key: 'gold', rate: 7 },
  ],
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

const village = {
  name: 'كفر شبرا',
  group: 'village',
  fee: 25,
  minutes: 45,
  open: true,
  center: { lat: 30.5, lng: 31.2 },
};

// Made-up account.
const vodafoneCash = { number: '01000000001', name: 'حساب تجربة' };

const description = 'شارع المدرسة بجوار المسجد الكبير';
const location = { lat: 30.51, lng: 31.21 };

const baseDocs: Record<string, DocumentData> = {
  'users/user-1': { name: 'احمد علي', phone: '01012345678', balance: 100 },
  'users/user-1/addresses/address-1': {
    label: 'home',
    name: null,
    areaId: 'village-1',
    description,
    location,
    createdAt: Timestamp.fromDate(new Date('2026-11-01T09:30:00.000Z')),
    updatedAt: Timestamp.fromDate(new Date('2026-11-01T09:30:00.000Z')),
  },
  'config/app': {
    openingHours: { opens: '11:00', closes: '03:00', lastOrder: '02:30' },
    pickupMinutes: 20,
    isUnderMaintenance: false,
    minSupportedVersion: '1.0.0',
    freeDelivery: { enabled: true, minOrder: 700 },
  },
  'config/loyalty': loyalty,
  'config/payments': { vodafoneCash, instapay: null, holdMinutes: 60, reviewMinutes: 10 },
  'counters/orders': { last: 1000 },
  'menu_categories/pizza': category('بيتزا', 1),
  'menu_categories/drinks': category('مشروبات', 2),
  'menu_items/pizza-margherita': pizza,
  'menu_items/drink-can': can,
  'promo_codes/HIKA20': hika20,
  'delivery_areas/village-1': village,
};

const pizzaLine = {
  key: 'line-pizza',
  type: 'item',
  itemId: 'pizza-margherita',
  size: 'medium',
  addonIds: ['extra-mozzarella', 'mushroom'],
  flavors: {},
  qty: 2,
  unitPrice: 194,
  note: 'من غير بصل',
};

const canLine = {
  key: 'line-can',
  type: 'item',
  itemId: 'drink-can',
  size: null,
  addonIds: [],
  flavors: {},
  qty: 1,
  unitPrice: 20,
  note: null,
};

// 388 + 20 = 408 · code 50 · balance 100 · fee 25 → 283.
const cashDelivery = {
  id: 'order-1',
  lines: [pizzaLine, canLine],
  promoCode: 'HIKA20',
  useBalance: true,
  type: 'delivery',
  addressId: 'address-1',
  time: { kind: 'asap' },
  phone: '01098765432',
  payment: 'cash',
  seen: { discount: 50, deliveryFee: 25, balance: 100 },
  appVersion: '1.0.0',
};

// 20, no code, no balance, no fee.
const transferPickup = {
  id: 'order-2',
  lines: [canLine],
  promoCode: null,
  useBalance: false,
  type: 'pickup',
  addressId: null,
  time: { kind: 'asap' },
  phone: '01012345678',
  payment: 'vodafoneCash',
  seen: { discount: 0, deliveryFee: null, balance: 0 },
  appVersion: '1.0.0',
};

// 04:00 in Cairo, an hour after the closing; it opens at 11:00.
const closedNight = new Date('2026-12-19T02:00:00.000Z');
const nextOpening = new Date('2026-12-19T09:00:00.000Z');

const byPhoneDocs = { ...baseDocs, 'delivery_areas/village-1': { ...village, fee: null, minutes: null } };

const byPhoneDelivery = { ...cashDelivery, seen: { ...cashDelivery.seen, deliveryFee: null } };

// The can at 15, live 20: a price that went up.
const priceUp = { ...cashDelivery, lines: [pizzaLine, { ...canLine, unitPrice: 15 }] };

async function writeDocs(docs: Record<string, DocumentData>): Promise<void> {
  const db = getFirestore();
  const batch = db.batch();
  for (const [path, data] of Object.entries(docs)) batch.set(db.doc(path), data);
  await batch.commit();
}

function docsWithout(path: string): Record<string, DocumentData> {
  return Object.fromEntries(Object.entries(baseDocs).filter(([docPath]) => docPath !== path));
}

async function readData(path: string): Promise<DocumentData | undefined> {
  return (await getFirestore().doc(path).get()).data();
}

async function orderIds(): Promise<string[]> {
  return (await getFirestore().collection('orders').get()).docs.map((doc) => doc.id);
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

describe('handlePlaceOrder', () => {
  describe('placed', () => {
    test('should answer placed with the first number and received when a cash order has no change', async () => {
      await writeDocs(baseDocs);

      const answer = await handlePlaceOrder(cashDelivery, auth, now);

      expect(answer).toEqual({ result: 'placed', number: 1001, status: 'received' });
    });

    test('should store the cash delivery order as the schema says when it is placed', async () => {
      await writeDocs(baseDocs);

      await handlePlaceOrder(cashDelivery, auth, now);

      expect(await readData('orders/order-1')).toEqual({
        uid: 'user-1',
        number: 1001,
        status: 'received',
        createdAt: Timestamp.fromDate(now),
        type: 'delivery',
        address: {
          id: 'address-1',
          label: 'home',
          name: null,
          areaId: 'village-1',
          areaName: 'كفر شبرا',
          description,
          location,
        },
        contact: { name: 'احمد علي', phone: '01098765432' },
        time: { kind: 'asap', expectedAt: minutesFromNow(45) },
        waitsForOpening: null,
        lines: [
          {
            type: 'item',
            itemId: 'pizza-margherita',
            name: 'بيتزا مارجريتا',
            imageUrl: null,
            size: 'medium',
            addons: [
              { id: 'extra-mozzarella', name: 'جبنة موتزاريلا زيادة' },
              { id: 'mushroom', name: 'مشروم' },
            ],
            flavors: [],
            note: 'من غير بصل',
            qty: 2,
            unitPrice: 194,
            offerSaving: 16,
          },
          {
            type: 'item',
            itemId: 'drink-can',
            name: 'كانز',
            imageUrl: null,
            size: null,
            addons: [],
            flavors: [],
            note: null,
            qty: 1,
            unitPrice: 20,
            offerSaving: 0,
          },
        ],
        bill: { subtotal: 408, discount: 50, deliveryFee: 25, deliveryFree: false, balance: 100, savings: 82, total: 283 },
        code: 'HIKA20',
        points: { points: 240, value: 12 },
        payment: { method: 'cash' },
      });
    });

    test('should answer placed with awaitingReceipt when the order pays by transfer', async () => {
      await writeDocs(baseDocs);

      const answer = await handlePlaceOrder(transferPickup, auth, now);

      expect(answer).toEqual({ result: 'placed', number: 1001, status: 'awaitingReceipt' });
    });

    test('should store the transfer pickup order with a copy of the account and its hold when it is placed', async () => {
      await writeDocs(baseDocs);

      await handlePlaceOrder(transferPickup, auth, now);

      expect(await readData('orders/order-2')).toEqual({
        uid: 'user-1',
        number: 1001,
        status: 'awaitingReceipt',
        createdAt: Timestamp.fromDate(now),
        type: 'pickup',
        address: null,
        contact: { name: 'احمد علي', phone: '01012345678' },
        time: { kind: 'asap', expectedAt: minutesFromNow(20) },
        waitsForOpening: null,
        lines: [
          {
            type: 'item',
            itemId: 'drink-can',
            name: 'كانز',
            imageUrl: null,
            size: null,
            addons: [],
            flavors: [],
            note: null,
            qty: 1,
            unitPrice: 20,
            offerSaving: 0,
          },
        ],
        bill: { subtotal: 20, discount: 0, deliveryFee: null, deliveryFree: false, balance: 0, savings: 0, total: 20 },
        code: null,
        points: null,
        // The hold: now + 60.
        payment: { method: 'vodafoneCash', to: vodafoneCash, holdUntil: minutesFromNow(60), reviewMinutes: 10 },
      });
    });

    test('should place a transfer with a full hold when it comes 22 minutes before the closing', async () => {
      const noLastOrder = { ...baseDocs['config/app'], openingHours: { opens: '11:00', closes: '03:00' } };
      await writeDocs({ ...baseDocs, 'config/app': noLastOrder });

      // 02:38 in Cairo, held to 03:38; it closes at 03:00.
      const answer = await handlePlaceOrder(transferPickup, auth, new Date('2026-12-19T00:38:00.000Z'));

      expect(answer).toMatchObject({ result: 'placed', status: 'awaitingReceipt' });
      expect(await readData('orders/order-2')).toMatchObject({
        payment: { holdUntil: Timestamp.fromDate(new Date('2026-12-19T01:38:00.000Z')) },
      });
    });

    test('should place a transfer with a full hold when the slot starts before the hold ends', async () => {
      await writeDocs(baseDocs);
      const slot = { kind: 'slot', start: '2026-12-18T18:00:00.000Z' };

      // 19:25 in Cairo for the slot of 20:00, held to 20:25.
      const answer = await handlePlaceOrder(
        { ...transferPickup, time: slot },
        auth,
        new Date('2026-12-18T17:25:00.000Z'),
      );

      expect(answer).toMatchObject({ result: 'placed', status: 'awaitingReceipt' });
      expect(await readData('orders/order-2')).toMatchObject({
        payment: { holdUntil: Timestamp.fromDate(new Date('2026-12-18T18:25:00.000Z')) },
      });
    });

    test('should give 1001 then 1002 and keep 1002 as the last number when two orders are placed', async () => {
      await writeDocs(baseDocs);

      const first = await handlePlaceOrder(transferPickup, auth, now);
      const second = await handlePlaceOrder({ ...transferPickup, id: 'order-3', payment: 'cash' }, auth, now);

      expect([first, second]).toMatchObject([{ number: 1001 }, { number: 1002 }]);
      expect(await readData('counters/orders')).toEqual({ last: 1002 });
    });
  });

  describe('code and balance', () => {
    test('should write the redemption of the code when the code counts in the bill', async () => {
      await writeDocs(baseDocs);

      await handlePlaceOrder(cashDelivery, auth, now);

      expect(await readData('promo_redemptions/user-1_HIKA20')).toEqual({
        uid: 'user-1',
        code: 'HIKA20',
        orderId: 'order-1',
        createdAt: Timestamp.fromDate(now),
      });
    });

    test('should lower the balance by the balance used when the order uses it', async () => {
      await writeDocs(baseDocs);

      await handlePlaceOrder(cashDelivery, auth, now);

      expect(await readData('users/user-1')).toMatchObject({ balance: 0 });
    });

    test('should write no redemption and store no code when the code is below its minimum', async () => {
      await writeDocs(baseDocs);

      // 20 is below the 200 of the code, so it gives no discount.
      await handlePlaceOrder({ ...transferPickup, promoCode: 'HIKA20', payment: 'cash' }, auth, now);

      expect(await readData('promo_redemptions/user-1_HIKA20')).toBeUndefined();
      expect(await readData('orders/order-2')).toMatchObject({ code: null, bill: { discount: 0 } });
    });

    test('should leave the balance when the order does not use it', async () => {
      await writeDocs(baseDocs);

      await handlePlaceOrder(transferPickup, auth, now);

      expect(await readData('users/user-1')).toMatchObject({ balance: 100 });
    });
  });

  describe('the same id again', () => {
    test('should answer the stored number and keep one order when the same id comes again with another cart', async () => {
      await writeDocs(baseDocs);
      const first = await handlePlaceOrder(cashDelivery, auth, now);

      const again = await handlePlaceOrder(priceUp, auth, now);

      expect(again).toEqual(first);
      expect(await orderIds()).toEqual(['order-1']);
    });

    test('should take the balance and the number once when the same id comes again', async () => {
      await writeDocs(baseDocs);
      await handlePlaceOrder(cashDelivery, auth, now);

      await handlePlaceOrder(cashDelivery, auth, now);

      expect(await readData('users/user-1')).toMatchObject({ balance: 0 });
      expect(await readData('counters/orders')).toEqual({ last: 1001 });
    });
  });

  describe('by phone while closed', () => {
    test('should place a cash order that waits for the opening when it comes at 4:00', async () => {
      await writeDocs(byPhoneDocs);

      const answer = await handlePlaceOrder(byPhoneDelivery, auth, closedNight);

      expect(answer).toEqual({ result: 'placed', number: 1001, status: 'received' });
      expect(await readData('orders/order-1')).toMatchObject({
        status: 'received',
        time: null,
        waitsForOpening: { opensAt: Timestamp.fromDate(nextOpening) },
        bill: { deliveryFee: null },
        payment: { method: 'cash' },
      });
    });

    test('should answer the same order and leave it as it is when the same id comes again after the opening', async () => {
      await writeDocs(byPhoneDocs);
      const first = await handlePlaceOrder(byPhoneDelivery, auth, closedNight);
      const placed = await readData('orders/order-1');

      const again = await handlePlaceOrder(byPhoneDelivery, auth, nextOpening);

      expect(again).toEqual(first);
      expect(await orderIds()).toEqual(['order-1']);
      expect(await readData('orders/order-1')).toEqual(placed);
    });
  });

  describe('changed', () => {
    test('should answer changed with the live bill when a price went up', async () => {
      await writeDocs(baseDocs);

      const answer = await handlePlaceOrder(priceUp, auth, now);

      expect(answer).toMatchObject({ result: 'changed', time: null, transferOff: null });
      expect(answer.result === 'changed' && answer.bill.lines[1]).toEqual({
        key: 'line-can',
        status: 'priceChanged',
        unitPrice: 20,
        oldUnitPrice: 15,
        outItemId: null,
      });
    });

    test('should answer changed with byPhone when a transfer is sent for a by phone area', async () => {
      await writeDocs(byPhoneDocs);

      const answer = await handlePlaceOrder({ ...byPhoneDelivery, payment: 'vodafoneCash' }, auth, now);

      expect(answer).toMatchObject({ result: 'changed', time: null, transferOff: 'byPhone' });
    });

    test('should answer changed with methodOff when the transfer method is null in the config', async () => {
      await writeDocs(baseDocs);

      const answer = await handlePlaceOrder({ ...transferPickup, payment: 'instapay' }, auth, now);

      expect(answer).toMatchObject({ result: 'changed', time: null, transferOff: 'methodOff' });
    });

    test('should write no order, number, code or balance when the answer is changed', async () => {
      await writeDocs(baseDocs);

      await handlePlaceOrder(priceUp, auth, now);

      expect(await orderIds()).toEqual([]);
      expect(await readData('counters/orders')).toEqual({ last: 1000 });
      expect(await readData('promo_redemptions/user-1_HIKA20')).toBeUndefined();
      expect(await readData('users/user-1')).toMatchObject({ balance: 100 });
    });

    test('should give the first number when the same id comes again after changed', async () => {
      await writeDocs(baseDocs);
      await handlePlaceOrder(priceUp, auth, now);

      const answer = await handlePlaceOrder(cashDelivery, auth, now);

      expect(answer).toEqual({ result: 'placed', number: 1001, status: 'received' });
    });
  });

  describe('counter', () => {
    test('should fail with internal and log the uid, the order id and config-counter when the counter is missing', async () => {
      await writeDocs(docsWithout('counters/orders'));
      const logSpy = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await expect(handlePlaceOrder(cashDelivery, auth, now)).rejects.toMatchObject({
        code: 'internal',
        message: 'Internal error.',
      });

      expect(logSpy.mock.calls).toEqual([
        ['placeOrder failed', { uid: 'user-1', orderId: 'order-1', code: 'config-counter' }],
      ]);
    });
  });
});
