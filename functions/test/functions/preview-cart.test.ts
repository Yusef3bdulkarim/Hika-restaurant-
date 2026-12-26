import { DocumentReference, Firestore, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { afterEach, beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';

import { handlePreviewCart } from '../../src/cart/preview-cart.js';
import { clearFirestore, initTestApp } from './test-env.js';

const now = new Date('2026-12-18T12:00:00.000Z');
const later = Timestamp.fromDate(new Date('2027-01-01T00:00:00.000Z'));
const auth = { uid: 'user-1' };

const category = (name: string, order: number) => ({ name, order, active: true });

const itemBase = { order: 1, active: true, isBestSeller: false, isNew: false, soldOut: false };

// Medium 160, 10 % off → 144, + add-ons 30 + 20 = 194 a piece.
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

const sausage = { ...itemBase, categoryId: 'sarokh', name: 'صاروخ سجق', price: 110 };
const shrimp = { ...itemBase, categoryId: 'sarokh', name: 'صاروخ جمبري', price: 150 };
const can = { ...itemBase, categoryId: 'drinks', name: 'كانز', price: 20 };

// 160 + shrimp 40 = 200.
const meal = {
  name: 'وجبة الفرد',
  price: 160,
  oldPrice: 180,
  order: 1,
  active: true,
  soldOut: false,
  slots: [
    {
      name: 'الصاروخ',
      fixed: false,
      defaultItemId: 'sarokh-sausage',
      options: [
        { itemId: 'sarokh-sausage', priceDiff: 0 },
        { itemId: 'sarokh-shrimp', priceDiff: 40 },
      ],
    },
    { name: 'المشروب', fixed: true, defaultItemId: 'drink-can', options: [{ itemId: 'drink-can', priceDiff: 0 }] },
  ],
};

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

const hika20 = {
  public: true,
  active: true,
  type: 'percent',
  value: 20,
  maxDiscount: 50,
  minOrder: 200,
  endsAt: later,
};

const vip30 = { public: false, active: true, type: 'percent', value: 30, endsAt: later };

const village = {
  name: 'كفر شبرا',
  group: 'village',
  fee: 25,
  minutes: 40,
  open: true,
  center: { lat: 30.5, lng: 31.2 },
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
};

const mealLine = {
  key: 'line-meal',
  type: 'meal',
  mealId: 'meal-single',
  picks: [
    { itemId: 'sarokh-shrimp', size: null },
    { itemId: 'drink-can', size: null },
  ],
  qty: 1,
  unitPrice: 190,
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
};

const baseDocs: Record<string, Record<string, unknown>> = {
  'users/user-1': { name: 'احمد علي', phone: '01012345678', balance: 100 },
  'config/app': { freeDelivery: { enabled: true, minOrder: 700 } },
  'config/loyalty': loyalty,
  'menu_categories/pizza': category('بيتزا', 1),
  'menu_categories/sarokh': category('صواريخ', 2),
  'menu_categories/drinks': category('مشروبات', 3),
  'menu_items/pizza-margherita': pizza,
  'menu_items/sarokh-sausage': sausage,
  'menu_items/sarokh-shrimp': shrimp,
  'menu_items/drink-can': can,
  'combos/meal-single': meal,
  'promo_codes/HIKA20': hika20,
  'promo_codes/VIP30': vip30,
  'delivery_areas/village-1': village,
};

async function writeDocs(docs: Record<string, Record<string, unknown>>): Promise<void> {
  const db = getFirestore();
  const batch = db.batch();
  for (const [path, data] of Object.entries(docs)) batch.set(db.doc(path), data);
  await batch.commit();
}

function docsWithout(path: string): Record<string, Record<string, unknown>> {
  return Object.fromEntries(Object.entries(baseDocs).filter(([docPath]) => docPath !== path));
}

// The doc paths passed to every getAll call.
function readPaths(getAllSpy: { mock: { calls: unknown[][] } }): string[] {
  return getAllSpy.mock.calls.flat().flatMap((arg) => (arg instanceof DocumentReference ? [arg.path] : []));
}

function cart(lines: unknown[], promoCode: string | null, useBalance = false) {
  return { lines, promoCode, useBalance };
}

function cartTo(areaId: string | null, lines: unknown[], promoCode: string | null = null, useBalance = false) {
  return { ...cart(lines, promoCode, useBalance), areaId };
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

describe('handlePreviewCart', () => {
  test('should fail with unauthenticated when there is no signed-in user', async () => {
    await expect(handlePreviewCart(cart([canLine], null), undefined, now)).rejects.toMatchObject({
      code: 'unauthenticated',
    });
  });

  test('should fail with invalid-argument and no details when the payload is bad', async () => {
    await writeDocs(baseDocs);

    const error: unknown = await handlePreviewCart({ lines: [], promoCode: null, useBalance: false }, auth, now)
      .catch((caught: unknown) => caught);

    expect(error).toMatchObject({ code: 'invalid-argument', details: undefined });
  });

  test('should fail with failed-precondition when the user has no profile doc', async () => {
    await writeDocs(docsWithout('users/user-1'));

    await expect(handlePreviewCart(cart([canLine], null), auth, now)).rejects.toMatchObject({
      code: 'failed-precondition',
    });
  });

  test('should return the full bill when the cart has a sized pizza with add-ons, a meal and a code', async () => {
    await writeDocs(baseDocs);

    const bill = await handlePreviewCart(cart([pizzaLine, mealLine], ' hika20 ', true), auth, now);

    // Subtotal 194 × 2 + 200 = 588 · HIKA20: 20 % = 117, capped at 50 · after the code 538.
    expect(bill).toEqual({
      lines: [
        { key: 'line-pizza', status: 'ok', unitPrice: 194, oldUnitPrice: null, outItemId: null },
        { key: 'line-meal', status: 'priceChanged', unitPrice: 200, oldUnitPrice: 190, outItemId: null },
      ],
      subtotal: 588,
      code: { code: 'HIKA20', state: 'applied', discount: 50 },
      codeRule: {
        type: 'percent',
        value: 20,
        maxDiscount: 50,
        minOrder: 200,
        endsAt: '2027-01-01T00:00:00.000Z',
      },
      freeDelivery: { minOrder: 700, left: 162 },
      balance: { available: 100, minUse: 50, applied: 100, left: 0 },
      points: { points: 340, value: 17 },
      earn: { rate: 3, pointsPerPound: 20 },
      deliveryFee: null,
      delivery: null,
      savings: 82,
      total: 438,
    });
  });

  test('should apply the code when it is a private code', async () => {
    await writeDocs(baseDocs);

    const bill = await handlePreviewCart(cart([canLine], 'vip30'), auth, now);

    expect(bill.code).toEqual({ code: 'VIP30', state: 'applied', discount: 6 });
  });

  test('should return used when the user already redeemed the code', async () => {
    await writeDocs({
      ...baseDocs,
      'promo_redemptions/user-1_HIKA20': { uid: 'user-1', code: 'HIKA20', orderId: 'order-1', createdAt: later },
    });

    const bill = await handlePreviewCart(cart([pizzaLine], 'HIKA20'), auth, now);

    expect(bill.code).toEqual({ code: 'HIKA20', state: 'used' });
  });

  test('should return code null when no code is sent', async () => {
    await writeDocs(baseDocs);

    const bill = await handlePreviewCart(cart([canLine], null), auth, now);

    expect(bill.code).toBeNull();
  });

  test('should return notFound with the trimmed text and read no code doc when the code shape is bad', async () => {
    await writeDocs(baseDocs);
    const getAllSpy = vi.spyOn(Firestore.prototype, 'getAll');

    const bill = await handlePreviewCart(cart([canLine], ' hi '), auth, now);

    expect(bill.code).toEqual({ code: 'hi', state: 'notFound' });
    const paths = readPaths(getAllSpy);
    expect(paths.some((path) => path.startsWith('promo_'))).toBe(false);
  });

  test('should fail with internal and log only the uid and an error code when config/loyalty is missing', async () => {
    await writeDocs(docsWithout('config/loyalty'));
    const logSpy = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

    await expect(handlePreviewCart(cart([canLine], null), auth, now)).rejects.toMatchObject({
      code: 'internal',
      message: 'Internal error.',
    });

    expect(logSpy.mock.calls).toEqual([['previewCart failed', { uid: 'user-1', code: 'config-loyalty' }]]);
  });

  test('should leave a sold-out line out of the bill when its size is sold out', async () => {
    await writeDocs({
      ...baseDocs,
      'menu_items/pizza-margherita': {
        ...pizza,
        sizes: [
          { key: 'small', price: 120, soldOut: false },
          { key: 'medium', price: 160, soldOut: true },
        ],
      },
    });

    const bill = await handlePreviewCart(cart([pizzaLine, canLine], null), auth, now);

    expect(bill.lines).toEqual([
      { key: 'line-pizza', status: 'soldOut', unitPrice: 194, oldUnitPrice: null, outItemId: null },
      { key: 'line-can', status: 'ok', unitPrice: 20, oldUnitPrice: null, outItemId: null },
    ]);
    expect(bill.subtotal).toBe(20);
    expect(bill.savings).toBe(0);
  });

  test('should return the full bill with the fee when the area is open', async () => {
    await writeDocs(baseDocs);

    const bill = await handlePreviewCart(
      cartTo('village-1', [pizzaLine, mealLine], 'HIKA20', true),
      auth,
      now,
    );

    // As the full bill with no area (438), + the fee 25.
    expect(bill).toEqual({
      lines: [
        { key: 'line-pizza', status: 'ok', unitPrice: 194, oldUnitPrice: null, outItemId: null },
        { key: 'line-meal', status: 'priceChanged', unitPrice: 200, oldUnitPrice: 190, outItemId: null },
      ],
      subtotal: 588,
      code: { code: 'HIKA20', state: 'applied', discount: 50 },
      codeRule: {
        type: 'percent',
        value: 20,
        maxDiscount: 50,
        minOrder: 200,
        endsAt: '2027-01-01T00:00:00.000Z',
      },
      freeDelivery: { minOrder: 700, left: 162 },
      balance: { available: 100, minUse: 50, applied: 100, left: 0 },
      points: { points: 340, value: 17 },
      earn: { rate: 3, pointsPerPound: 20 },
      deliveryFee: 25,
      delivery: { areaId: 'village-1', state: 'ok', fee: 25, free: false },
      savings: 82,
      total: 463,
    });
  });

  test('should waive the fee when the cart reaches the free delivery minimum', async () => {
    await writeDocs(baseDocs);

    const bill = await handlePreviewCart(cartTo('village-1', [{ ...pizzaLine, qty: 4 }]), auth, now);

    // 194 × 4 = 776, over 700 · savings: the item offer 16 × 4 + the waived fee 25.
    expect(bill).toMatchObject({
      freeDelivery: { minOrder: 700, left: 0 },
      deliveryFee: 0,
      delivery: { areaId: 'village-1', state: 'ok', fee: 25, free: true },
      savings: 89,
      total: 776,
    });
  });

  test('should return byPhone with no fee when the area has a null fee', async () => {
    await writeDocs({ ...baseDocs, 'delivery_areas/village-1': { ...village, fee: null, minutes: null } });

    const bill = await handlePreviewCart(cartTo('village-1', [canLine]), auth, now);

    expect(bill).toMatchObject({
      freeDelivery: null,
      deliveryFee: null,
      delivery: { areaId: 'village-1', state: 'byPhone' },
      total: 20,
    });
  });

  test('should return closed with no fee when the area is closed', async () => {
    await writeDocs({ ...baseDocs, 'delivery_areas/village-1': { ...village, open: false } });

    const bill = await handlePreviewCart(cartTo('village-1', [canLine]), auth, now);

    expect(bill.delivery).toEqual({ areaId: 'village-1', state: 'closed' });
    expect(bill.deliveryFee).toBeNull();
    expect(bill.total).toBe(20);
  });

  test('should return missing with no fee when the area has no doc', async () => {
    await writeDocs(docsWithout('delivery_areas/village-1'));

    const bill = await handlePreviewCart(cartTo('village-1', [canLine]), auth, now);

    expect(bill.delivery).toEqual({ areaId: 'village-1', state: 'missing' });
    expect(bill.deliveryFee).toBeNull();
    expect(bill.total).toBe(20);
  });

  test('should return missing with no fee when the area doc is bad', async () => {
    await writeDocs({ ...baseDocs, 'delivery_areas/village-1': { ...village, fee: '25' } });

    const bill = await handlePreviewCart(cartTo('village-1', [canLine]), auth, now);

    expect(bill.delivery).toEqual({ areaId: 'village-1', state: 'missing' });
    expect(bill.deliveryFee).toBeNull();
    expect(bill.total).toBe(20);
  });

  test.each([
    ['absent', cart([canLine], null)],
    ['null', cartTo(null, [canLine])],
  ])('should return no delivery and read no area doc when areaId is %s', async (_, data) => {
    await writeDocs(baseDocs);
    const getAllSpy = vi.spyOn(Firestore.prototype, 'getAll');

    const bill = await handlePreviewCart(data, auth, now);

    expect(bill).toMatchObject({ deliveryFee: null, delivery: null, total: 20 });
    const paths = readPaths(getAllSpy);
    expect(paths.some((path) => path.startsWith('delivery_areas/'))).toBe(false);
  });

  test('should call getAll at most twice when the cart has items, a meal, a code and an area', async () => {
    await writeDocs(baseDocs);
    const getAllSpy = vi.spyOn(Firestore.prototype, 'getAll');

    await handlePreviewCart(cartTo('village-1', [pizzaLine, mealLine, canLine], 'HIKA20'), auth, now);

    expect(getAllSpy.mock.calls.length).toBeLessThanOrEqual(2);
  });

  test('should read each doc once when an item is both a line and a meal option', async () => {
    await writeDocs(baseDocs);
    const getAllSpy = vi.spyOn(Firestore.prototype, 'getAll');

    await handlePreviewCart(cart([pizzaLine, mealLine, canLine], 'HIKA20'), auth, now);

    const paths = readPaths(getAllSpy);
    expect(paths.filter((path) => path === 'menu_items/drink-can')).toHaveLength(1);
  });
});
