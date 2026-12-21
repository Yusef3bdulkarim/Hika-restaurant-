import { type DocumentData, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { HttpsError } from 'firebase-functions/https';
import { afterEach, beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';

import { handlePlaceOrder, type PlaceOrderAnswer } from '../../src/orders/place-order.js';
import { clearFirestore, initTestApp } from './test-env.js';

// 21:00 in Cairo (winter, +2).
const now = new Date('2026-12-18T19:00:00.000Z');
const later = Timestamp.fromDate(new Date('2027-01-01T00:00:00.000Z'));
const auth = { uid: 'user-1' };

const minutesFromNow = (minutes: number) => Timestamp.fromMillis(now.getTime() + minutes * 60_000);

const itemBase = { order: 1, active: true, isBestSeller: false, isNew: false, soldOut: false, categoryId: 'menu' };

// The values the logs must never hold (W21).
const profileName = 'احمد علي';
const accountPhone = '01012345678';
const orderPhone = '01098765432';
const addressName = 'بيت جدي';
const description = 'شارع المدرسة بجوار المسجد الكبير';
const note = 'من غير بصل';
// Made-up account.
const vodafoneCash = { number: '01000000001', name: 'حساب تجربة' };

const address = {
  label: 'other',
  name: addressName,
  areaId: 'village-1',
  description,
  location: { lat: 30.51, lng: 31.21 },
  createdAt: Timestamp.fromDate(new Date('2026-11-01T09:30:00.000Z')),
  updatedAt: Timestamp.fromDate(new Date('2026-11-01T09:30:00.000Z')),
};

const appConfig = {
  openingHours: { opens: '11:00', closes: '03:00', lastOrder: '02:30' },
  pickupMinutes: 20,
  isUnderMaintenance: false,
  minSupportedVersion: '1.0.0',
  freeDelivery: { enabled: true, minOrder: 700 },
};

const baseDocs: Record<string, DocumentData> = {
  'users/user-1': { name: profileName, phone: accountPhone, balance: 100 },
  'users/user-1/addresses/address-1': address,
  'config/app': appConfig,
  'config/loyalty': {
    pointsPaused: false,
    pointsPerPound: 20,
    minBalanceUse: 50,
    tiers: [
      { key: 'bronze', rate: 3 },
      { key: 'silver', rate: 5 },
      { key: 'gold', rate: 7 },
    ],
  },
  'config/payments': { vodafoneCash, instapay: null, holdMinutes: 60, reviewMinutes: 10 },
  'counters/orders': { last: 1000 },
  'menu_categories/menu': { name: 'المنيو', order: 1, active: true },
  'menu_items/family-pizza': { ...itemBase, name: 'بيتزا عائلي', price: 250 },
  'menu_items/drink-can': { ...itemBase, name: 'كانز', price: 20 },
  // 20 % up to 50, from 200.
  'promo_codes/HIKA20': {
    public: true,
    active: true,
    type: 'percent',
    value: 20,
    maxDiscount: 50,
    minOrder: 200,
    endsAt: later,
  },
  'delivery_areas/village-1': {
    name: 'كفر شبرا',
    group: 'village',
    fee: 25,
    minutes: 45,
    open: true,
    center: { lat: 30.5, lng: 31.2 },
  },
};

const pizzaLine = {
  key: 'line-pizza',
  type: 'item',
  itemId: 'family-pizza',
  size: null,
  addonIds: [],
  flavors: {},
  qty: 1,
  unitPrice: 250,
  note,
};

const canLine = { ...pizzaLine, key: 'line-can', itemId: 'drink-can', unitPrice: 20, note: null };

// 250 · code 50 · fee 25 · balance 100 → 125.
const cashDelivery = {
  id: 'order-1',
  lines: [pizzaLine],
  promoCode: 'HIKA20',
  useBalance: true,
  type: 'delivery',
  addressId: 'address-1',
  time: { kind: 'asap' },
  phone: orderPhone,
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
  phone: orderPhone,
  payment: 'vodafoneCash',
  seen: { discount: 0, deliveryFee: null, balance: 0 },
  appVersion: '1.0.0',
};

// The code alone: 250 − 50 + 25.
const codeOnly = { ...cashDelivery, useBalance: false, seen: { discount: 50, deliveryFee: 25, balance: 0 } };

// The balance alone: 250 + 25 − 100.
const balanceOnly = { ...cashDelivery, promoCode: null, seen: { discount: 0, deliveryFee: 25, balance: 100 } };

// A transfer order of user-1 that waits for its receipt until [holdUntil].
const waitingOrder = (holdUntil: Timestamp) => ({
  uid: 'user-1',
  number: 1000,
  status: 'awaitingReceipt',
  payment: { method: 'vodafoneCash', to: vodafoneCash, holdUntil, reviewMinutes: 10 },
});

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

// The order ids whose call was placed, and the other answers, in the order of [ids].
function splitPlaced(ids: string[], answers: PromiseSettledResult<PlaceOrderAnswer>[]) {
  const isPlaced = (answer: PromiseSettledResult<PlaceOrderAnswer>) =>
    answer.status === 'fulfilled' && answer.value.result === 'placed';
  return {
    placedIds: answers.flatMap((answer, index) => (isPlaced(answer) ? [ids[index]] : [])),
    others: answers.filter((answer) => !isPlaced(answer)),
  };
}

// The Emulator's simple locks can time a losing call out: the SDK's retry then meets a closed
// transaction ("Transaction is invalid or closed"), which it does not retry, so the call ends as
// `internal` with nothing written. A losing call is its planned answer or that failure; the stored
// state is checked strictly either way.
function withoutLockTimeouts(answers: PromiseSettledResult<PlaceOrderAnswer>[]) {
  return answers.filter(
    (answer) => !(answer.status === 'rejected' && answer.reason instanceof HttpsError && answer.reason.code === 'internal'),
  );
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

describe('handlePlaceOrder guards', () => {
  describe('error table', () => {
    test('should fail with unauthenticated when no user is signed in', async () => {
      await writeDocs(baseDocs);

      await expect(handlePlaceOrder(cashDelivery, undefined, now)).rejects.toMatchObject({ code: 'unauthenticated' });
    });

    const withoutPhone = Object.fromEntries(Object.entries(cashDelivery).filter(([key]) => key !== 'phone'));
    test.each([
      ['a key has the wrong type', { ...cashDelivery, useBalance: 'yes' }],
      ['a key is unknown', { ...cashDelivery, extra: 1 }],
      ['a key is missing', withoutPhone],
      ['the phone is bad', { ...cashDelivery, phone: '0101234' }],
    ])('should fail with invalid-argument when %s', async (_, payload) => {
      await writeDocs(baseDocs);

      await expect(handlePlaceOrder(payload, auth, now)).rejects.toMatchObject({ code: 'invalid-argument' });
    });

    test('should fail with invalid-argument and keep the order when the id belongs to another account', async () => {
      const othersOrder = { ...waitingOrder(minutesFromNow(30)), uid: 'user-2' };
      await writeDocs({ ...baseDocs, 'orders/order-1': othersOrder });

      await expect(handlePlaceOrder(cashDelivery, auth, now)).rejects.toMatchObject({ code: 'invalid-argument' });

      expect(await readData('orders/order-1')).toEqual(othersOrder);
    });

    test.each([
      ['profile', 'the account has no profile', docsWithout('users/user-1')],
      ['maintenance', 'the app is under maintenance', { ...baseDocs, 'config/app': { ...appConfig, isUnderMaintenance: true } }],
      ['update', 'the app is older than the minimum', { ...baseDocs, 'config/app': { ...appConfig, minSupportedVersion: '1.1.0' } }],
      ['addressMissing', 'the address is missing', docsWithout('users/user-1/addresses/address-1')],
    ])('should refuse with %s when %s', async (reason, _, docs) => {
      await writeDocs(docs);

      await expect(handlePlaceOrder(cashDelivery, auth, now)).rejects.toMatchObject({
        code: 'failed-precondition',
        details: { reason },
      });
    });

    test('should refuse with addressMissing when the address belongs to another account', async () => {
      await writeDocs({ ...docsWithout('users/user-1/addresses/address-1'), 'users/user-2/addresses/address-2': address });

      await expect(handlePlaceOrder({ ...cashDelivery, addressId: 'address-2' }, auth, now)).rejects.toMatchObject({
        code: 'failed-precondition',
        details: { reason: 'addressMissing' },
      });
    });

    test('should refuse with transferWaiting and the waiting order id when a transfer still waits for its receipt', async () => {
      await writeDocs({ ...baseDocs, 'orders/waiting-1': waitingOrder(minutesFromNow(30)) });

      await expect(handlePlaceOrder(transferPickup, auth, now)).rejects.toMatchObject({
        code: 'failed-precondition',
        details: { reason: 'transferWaiting', orderId: 'waiting-1' },
      });
    });

    test('should write no order, number, code or balance when the order is refused', async () => {
      await writeDocs({ ...baseDocs, 'config/app': { ...appConfig, isUnderMaintenance: true } });

      await expect(handlePlaceOrder(cashDelivery, auth, now)).rejects.toMatchObject({ code: 'failed-precondition' });

      expect(await orderIds()).toEqual([]);
      expect(await readData('counters/orders')).toEqual({ last: 1000 });
      expect(await readData('promo_redemptions/user-1_HIKA20')).toBeUndefined();
      expect(await readData('users/user-1')).toMatchObject({ balance: 100 });
    });

    test.each([
      ['the app config is bad', { ...baseDocs, 'config/app': { ...appConfig, isUnderMaintenance: 'no' } }],
      ['the counter is bad', { ...baseDocs, 'counters/orders': { last: 'x' } }],
    ])('should fail with internal when %s', async (_, docs) => {
      await writeDocs(docs);
      vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await expect(handlePlaceOrder(cashDelivery, auth, now)).rejects.toMatchObject({ code: 'internal' });
    });
  });

  describe('order of the refusals', () => {
    test('should refuse with profile when there is no profile and the app is under maintenance', async () => {
      await writeDocs({ ...docsWithout('users/user-1'), 'config/app': { ...appConfig, isUnderMaintenance: true } });

      await expect(handlePlaceOrder(cashDelivery, auth, now)).rejects.toMatchObject({ details: { reason: 'profile' } });
    });

    test('should refuse with maintenance when the app is under maintenance and too old', async () => {
      await writeDocs({
        ...baseDocs,
        'config/app': { ...appConfig, isUnderMaintenance: true, minSupportedVersion: '1.1.0' },
      });

      await expect(handlePlaceOrder(cashDelivery, auth, now)).rejects.toMatchObject({
        details: { reason: 'maintenance' },
      });
    });

    test('should refuse with update when the app is too old and the address is missing', async () => {
      await writeDocs({
        ...docsWithout('users/user-1/addresses/address-1'),
        'config/app': { ...appConfig, minSupportedVersion: '1.1.0' },
      });

      await expect(handlePlaceOrder(cashDelivery, auth, now)).rejects.toMatchObject({ details: { reason: 'update' } });
    });

    test('should refuse with addressMissing when the address is missing and a transfer waits', async () => {
      await writeDocs({
        ...docsWithout('users/user-1/addresses/address-1'),
        'orders/waiting-1': waitingOrder(minutesFromNow(30)),
      });

      await expect(
        handlePlaceOrder({ ...cashDelivery, payment: 'vodafoneCash' }, auth, now),
      ).rejects.toMatchObject({ details: { reason: 'addressMissing' } });
    });

    test('should refuse with transferWaiting when a transfer waits and a price changed', async () => {
      await writeDocs({ ...baseDocs, 'orders/waiting-1': waitingOrder(minutesFromNow(30)) });

      await expect(
        handlePlaceOrder({ ...transferPickup, lines: [{ ...canLine, unitPrice: 15 }] }, auth, now),
      ).rejects.toMatchObject({ details: { reason: 'transferWaiting', orderId: 'waiting-1' } });
    });
  });

  describe('a waiting transfer', () => {
    test('should place a cash order when a transfer waits for its receipt', async () => {
      await writeDocs({ ...baseDocs, 'orders/waiting-1': waitingOrder(minutesFromNow(30)) });

      const answer = await handlePlaceOrder({ ...transferPickup, payment: 'cash' }, auth, now);

      expect(answer).toEqual({ result: 'placed', number: 1001, status: 'received' });
    });

    test('should place a transfer when the hold of the waiting order is over', async () => {
      await writeDocs({ ...baseDocs, 'orders/waiting-1': waitingOrder(minutesFromNow(-1)) });

      const answer = await handlePlaceOrder(transferPickup, auth, now);

      expect(answer).toEqual({ result: 'placed', number: 1001, status: 'awaitingReceipt' });
    });
  });

  describe('calls at the same time', () => {
    beforeEach(() => {
      vi.spyOn(logger, 'error').mockImplementation(() => undefined);
    });

    test('should make one order, one number and take the code and balance once when 5 calls send one id', async () => {
      await writeDocs(baseDocs);

      const answers = await Promise.allSettled(Array.from({ length: 5 }, () => handlePlaceOrder(cashDelivery, auth, now)));

      const planned = withoutLockTimeouts(answers);
      expect(planned.length).toBeGreaterThan(0);
      expect(planned).toEqual(
        planned.map(() => ({ status: 'fulfilled', value: { result: 'placed', number: 1001, status: 'received' } })),
      );
      expect(await orderIds()).toEqual(['order-1']);
      expect(await readData('counters/orders')).toEqual({ last: 1001 });
      expect(await readData('promo_redemptions/user-1_HIKA20')).toMatchObject({ orderId: 'order-1' });
      expect(await readData('users/user-1')).toMatchObject({ balance: 0 });
    });

    test('should use the code for one order and answer changed to the other when two ids send the same code', async () => {
      await writeDocs(baseDocs);
      const ids = ['order-a', 'order-b'];

      const answers = await Promise.allSettled(ids.map((id) => handlePlaceOrder({ ...codeOnly, id }, auth, now)));

      const { placedIds, others } = splitPlaced(ids, answers);
      expect(placedIds).toHaveLength(1);
      expect(others).toHaveLength(1);
      const planned = withoutLockTimeouts(others);
      expect(planned).toMatchObject(
        planned.map(() => ({ status: 'fulfilled', value: { result: 'changed', bill: { code: { state: 'used' } } } })),
      );
      expect(await orderIds()).toEqual(placedIds);
      expect(await readData('promo_redemptions/user-1_HIKA20')).toMatchObject({ orderId: placedIds[0] });
      expect(await readData('counters/orders')).toEqual({ last: 1001 });
    });

    test('should take the balance once and never below 0 when two ids use it at the same time', async () => {
      await writeDocs(baseDocs);
      const ids = ['order-a', 'order-b'];

      const answers = await Promise.allSettled(ids.map((id) => handlePlaceOrder({ ...balanceOnly, id }, auth, now)));

      const { placedIds, others } = splitPlaced(ids, answers);
      expect(placedIds).toHaveLength(1);
      expect(others).toHaveLength(1);
      const planned = withoutLockTimeouts(others);
      expect(planned).toMatchObject(planned.map(() => ({ status: 'fulfilled', value: { result: 'changed' } })));
      expect(await orderIds()).toEqual(placedIds);
      expect(await readData('users/user-1')).toMatchObject({ balance: 0 });
      expect(await readData('counters/orders')).toEqual({ last: 1001 });
    });

    test('should place one transfer and refuse the other with transferWaiting when two transfers come at once', async () => {
      await writeDocs(baseDocs);
      const ids = ['order-a', 'order-b'];

      const answers = await Promise.allSettled(ids.map((id) => handlePlaceOrder({ ...transferPickup, id }, auth, now)));

      const { placedIds, others } = splitPlaced(ids, answers);
      expect(placedIds).toHaveLength(1);
      expect(others).toHaveLength(1);
      const planned = withoutLockTimeouts(others);
      expect(planned).toMatchObject(
        planned.map(() => ({
          status: 'rejected',
          reason: { code: 'failed-precondition', details: { reason: 'transferWaiting', orderId: placedIds[0] } },
        })),
      );
      expect(await orderIds()).toEqual(placedIds);
      expect(await readData('counters/orders')).toEqual({ last: 1001 });
    });
  });

  describe('logs', () => {
    test('should log no phone, address, name, note or account when orders are placed, changed, refused or fail', async () => {
      const spies = [
        vi.spyOn(logger, 'debug').mockImplementation(() => undefined),
        vi.spyOn(logger, 'info').mockImplementation(() => undefined),
        vi.spyOn(logger, 'log').mockImplementation(() => undefined),
        vi.spyOn(logger, 'warn').mockImplementation(() => undefined),
        vi.spyOn(logger, 'error').mockImplementation(() => undefined),
        vi.spyOn(logger, 'write').mockImplementation(() => undefined),
      ];
      // A bad account (warn) and a bad counter (error), with every private value in the docs.
      await writeDocs({
        ...baseDocs,
        'config/payments': { vodafoneCash: { ...vodafoneCash, name: '' }, instapay: null, holdMinutes: 60, reviewMinutes: 10 },
        'counters/orders': { last: 'x' },
      });

      // Fails on the counter · changed (a price went down) · refused (addressMissing).
      for (const payload of [
        cashDelivery,
        { ...cashDelivery, id: 'order-3', lines: [{ ...pizzaLine, unitPrice: 200 }] },
        { ...cashDelivery, id: 'order-4', addressId: 'address-9' },
      ]) {
        await handlePlaceOrder(payload, auth, now).catch(() => undefined);
      }

      const calls = spies.flatMap((spy) => spy.mock.calls);
      expect(calls.length).toBeGreaterThan(0);
      const logged = JSON.stringify(calls);
      for (const secret of [
        orderPhone,
        accountPhone,
        addressName,
        description,
        profileName,
        note,
        vodafoneCash.number,
        vodafoneCash.name,
      ]) {
        expect(logged).not.toContain(secret);
      }
    });
  });
});
