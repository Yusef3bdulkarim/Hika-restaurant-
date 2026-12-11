import { getFirestore } from 'firebase-admin/firestore';
import { beforeAll, beforeEach, describe, expect, test } from 'vitest';

import { resetSoldOut } from '../../src/menu/reset-sold-out.js';
import { clearFirestore, initTestApp } from './test-env.js';

const sizedItem = {
  categoryId: 'pizza',
  name: 'بيتزا فور سيزون',
  order: 1,
  active: true,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
  sizes: [
    { key: 'small', price: 170, soldOut: true },
    { key: 'medium', price: 220, soldOut: false },
    { key: 'large', price: 270, soldOut: false },
  ],
};

const fixedItem = {
  categoryId: 'hawawshi',
  name: 'حواوشي لحمة',
  order: 1,
  active: true,
  isBestSeller: true,
  isNew: false,
  soldOut: true,
  price: 95,
};

const meal = {
  name: 'وجبة الفرد',
  price: 160,
  oldPrice: 180,
  order: 1,
  active: true,
  soldOut: true,
  slots: [
    {
      name: 'صاروخ',
      fixed: true,
      defaultItemId: 'tuna-rocket',
      options: [{ itemId: 'tuna-rocket', priceDiff: 0 }],
    },
  ],
};

beforeAll(() => {
  initTestApp();
});

beforeEach(async () => {
  await clearFirestore();
});

describe('resetSoldOut', () => {
  test('should clear the item flag when an item is sold out', async () => {
    const db = getFirestore();
    await db.doc('menu_items/hawawshi-meat').set(fixedItem);

    await resetSoldOut(db);

    expect((await db.doc('menu_items/hawawshi-meat').get()).get('soldOut')).toBe(false);
  });

  test('should clear the sold-out size and keep the other sizes when one size is sold out', async () => {
    const db = getFirestore();
    await db.doc('menu_items/pizza-four-seasons').set(sizedItem);

    await resetSoldOut(db);

    expect((await db.doc('menu_items/pizza-four-seasons').get()).get('sizes')).toEqual([
      { key: 'small', price: 170, soldOut: false },
      { key: 'medium', price: 220, soldOut: false },
      { key: 'large', price: 270, soldOut: false },
    ]);
  });

  test('should clear the meal flag when a meal is sold out', async () => {
    const db = getFirestore();
    await db.doc('combos/single-meal').set(meal);

    await resetSoldOut(db);

    expect((await db.doc('combos/single-meal').get()).get('soldOut')).toBe(false);
  });

  test('should keep the other fields when it clears a doc', async () => {
    const db = getFirestore();
    await db.doc('menu_items/hawawshi-meat').set(fixedItem);
    await db.doc('combos/single-meal').set(meal);

    await resetSoldOut(db);

    expect((await db.doc('menu_items/hawawshi-meat').get()).data()).toEqual({ ...fixedItem, soldOut: false });
    expect((await db.doc('combos/single-meal').get()).data()).toEqual({ ...meal, soldOut: false });
  });

  // A write that changes nothing keeps `updateTime`, so the count is what shows a doc was skipped.
  test('should write only the sold-out docs when some docs have nothing sold out', async () => {
    const db = getFirestore();
    await db.doc('menu_items/hawawshi-chicken').set({ ...fixedItem, soldOut: false });
    await db
      .doc('menu_items/pizza-margherita')
      .set({ ...sizedItem, sizes: [{ key: 'small', price: 150, soldOut: false }] });
    await db.doc('menu_items/hawawshi-meat').set(fixedItem);

    expect(await resetSoldOut(db)).toBe(1);
  });

  test('should write nothing when nothing is sold out', async () => {
    const db = getFirestore();
    await db.doc('menu_items/hawawshi-chicken').set({ ...fixedItem, soldOut: false });

    expect(await resetSoldOut(db)).toBe(0);
  });
});
