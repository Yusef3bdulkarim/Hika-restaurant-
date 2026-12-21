import { describe, expect, test } from 'vitest';

import type { CategoryDoc, ItemDoc, MealDoc } from '../../../src/cart/menu-docs.js';
import { priceMealLine, resolveMeal } from '../../../src/cart/price-meal.js';
import type { MealLineInput, MealPickInput } from '../../../src/cart/request.js';

// Meal: a fixed pizza slot (medium margherita), a drink slot (cola default, pepsi free, juice +15)
// and a side slot (fries default, wedges +7). Price 200 with the defaults.

function fixedItem(id: string, overrides: Partial<ItemDoc> = {}): ItemDoc {
  return {
    id,
    name: id,
    imageUrl: null,
    categoryId: 'sides',
    active: true,
    price: 30,
    sizes: [],
    addons: [],
    flavors: null,
    discount: null,
    soldOut: false,
    ...overrides,
  };
}

function margherita(overrides: Partial<ItemDoc> = {}): ItemDoc {
  return fixedItem('margherita', {
    categoryId: 'pizza',
    price: null,
    sizes: [
      { key: 'small', price: 170, soldOut: false },
      { key: 'medium', price: 220, soldOut: false },
    ],
    ...overrides,
  });
}

function items(overrides: Record<string, ItemDoc | null> = {}): Map<string, ItemDoc | null> {
  return new Map(
    Object.entries({
      margherita: margherita(),
      cola: fixedItem('cola'),
      pepsi: fixedItem('pepsi'),
      juice: fixedItem('juice'),
      fries: fixedItem('fries'),
      wedges: fixedItem('wedges'),
      ...overrides,
    }),
  );
}

function categories(overrides: Record<string, CategoryDoc | null> = {}): Map<string, CategoryDoc | null> {
  return new Map(
    Object.entries({
      pizza: { id: 'pizza', active: true },
      sides: { id: 'sides', active: true },
      ...overrides,
    }),
  );
}

function mealDoc(overrides: Partial<MealDoc> = {}): MealDoc {
  return {
    id: 'family',
    name: 'وجبة العيلة',
    imageUrl: null,
    active: true,
    price: 200,
    soldOut: false,
    slots: [
      { defaultItemId: 'margherita', options: [{ itemId: 'margherita', sizeKey: 'medium', priceDiff: 0 }] },
      {
        defaultItemId: 'cola',
        options: [
          { itemId: 'cola', sizeKey: null, priceDiff: 0 },
          { itemId: 'pepsi', sizeKey: null, priceDiff: 0 },
          { itemId: 'juice', sizeKey: null, priceDiff: 15 },
        ],
      },
      {
        defaultItemId: 'fries',
        options: [
          { itemId: 'fries', sizeKey: null, priceDiff: 0 },
          { itemId: 'wedges', sizeKey: null, priceDiff: 7 },
        ],
      },
    ],
    ...overrides,
  };
}

const defaultPicks: MealPickInput[] = [
  { itemId: 'margherita', size: 'medium' },
  { itemId: 'cola', size: null },
  { itemId: 'fries', size: null },
];

function line(picks: MealPickInput[] = defaultPicks, unitPrice = 200): MealLineInput {
  return { key: 'line-1', type: 'meal', mealId: 'family', picks, qty: 1, unitPrice };
}

function paidPicks(): MealPickInput[] {
  return [defaultPicks[0], { itemId: 'juice', size: null }, { itemId: 'wedges', size: null }];
}

interface MenuOverrides {
  meal?: MealDoc | null;
  items?: Record<string, ItemDoc | null>;
  categories?: Record<string, CategoryDoc | null>;
}

// Resolves the meal against the items and categories, then prices [lineInput].
function price(lineInput: MealLineInput, overrides: MenuOverrides = {}) {
  const meal = overrides.meal === undefined ? mealDoc() : overrides.meal;
  return priceMealLine(lineInput, resolveMeal(meal, items(overrides.items), categories(overrides.categories)));
}

const removed = { status: 'removed', unitPrice: null, oldUnitPrice: null, outItemId: null };

function ok(unitPrice: number) {
  return { status: 'ok', unitPrice, oldUnitPrice: null, outItemId: null };
}

function soldOut(unitPrice: number) {
  return { status: 'soldOut', unitPrice, oldUnitPrice: null, outItemId: null };
}

describe('resolveMeal', () => {
  test('should keep every option with its out state when all items are on the menu', () => {
    expect(resolveMeal(mealDoc(), items({ pepsi: fixedItem('pepsi', { soldOut: true }) }), categories())).toEqual({
      price: 200,
      soldOut: false,
      slots: [
        { options: [{ itemId: 'margherita', sizeKey: 'medium', priceDiff: 0, out: false }] },
        {
          options: [
            { itemId: 'cola', sizeKey: null, priceDiff: 0, out: false },
            { itemId: 'pepsi', sizeKey: null, priceDiff: 0, out: true },
            { itemId: 'juice', sizeKey: null, priceDiff: 15, out: false },
          ],
        },
        {
          options: [
            { itemId: 'fries', sizeKey: null, priceDiff: 0, out: false },
            { itemId: 'wedges', sizeKey: null, priceDiff: 7, out: false },
          ],
        },
      ],
    });
  });

  test('should be null when the meal is missing', () => {
    expect(resolveMeal(null, items(), categories())).toBeNull();
  });

  test('should be null when the meal is inactive', () => {
    expect(resolveMeal(mealDoc({ active: false }), items(), categories())).toBeNull();
  });

  test('should drop an option whose item is missing', () => {
    const map = items();
    map.delete('juice');
    const drinkIds = resolveMeal(mealDoc(), map, categories())?.slots[1].options.map((o) => o.itemId);
    expect(drinkIds).toEqual(['cola', 'pepsi']);
  });

  test.each([
    ['a bad doc', null],
    ['inactive', fixedItem('juice', { active: false })],
  ])('should drop an option whose item is %s', (_, juice) => {
    const drinkIds = resolveMeal(mealDoc(), items({ juice }), categories())?.slots[1].options.map((o) => o.itemId);
    expect(drinkIds).toEqual(['cola', 'pepsi']);
  });

  test.each([
    ['inactive', { id: 'drinks', active: false }],
    ['a bad doc', null],
  ])('should drop an option whose item category is %s', (_, drinks) => {
    const map = items({ juice: fixedItem('juice', { categoryId: 'drinks' }) });
    const drinkIds = resolveMeal(mealDoc(), map, categories({ drinks }))?.slots[1].options.map((o) => o.itemId);
    expect(drinkIds).toEqual(['cola', 'pepsi']);
  });

  test('should drop an option whose item category is missing', () => {
    const map = items({ juice: fixedItem('juice', { categoryId: 'drinks' }) });
    const drinkIds = resolveMeal(mealDoc(), map, categories())?.slots[1].options.map((o) => o.itemId);
    expect(drinkIds).toEqual(['cola', 'pepsi']);
  });

  test('should drop an option whose size the item does not have', () => {
    const meal = mealDoc();
    meal.slots[0].options.push({ itemId: 'margherita', sizeKey: 'large', priceDiff: 30 });
    expect(resolveMeal(meal, items(), categories())?.slots[0].options).toEqual([
      { itemId: 'margherita', sizeKey: 'medium', priceDiff: 0, out: false },
    ]);
  });

  test('should drop an option with a size when the item has a fixed price', () => {
    const meal = mealDoc();
    meal.slots[1].options[2] = { itemId: 'juice', sizeKey: 'small', priceDiff: 15 };
    expect(resolveMeal(meal, items(), categories())?.slots[1].options.map((o) => o.itemId)).toEqual(['cola', 'pepsi']);
  });

  test('should be null when the default option has no size and the item has sizes', () => {
    const meal = mealDoc();
    meal.slots[0].options[0] = { itemId: 'margherita', sizeKey: null, priceDiff: 0 };
    expect(resolveMeal(meal, items(), categories())).toBeNull();
  });

  test('should be null when a slot loses its default option', () => {
    expect(resolveMeal(mealDoc(), items({ fries: null }), categories())).toBeNull();
  });

  test('should be null when a slot is left empty', () => {
    expect(resolveMeal(mealDoc(), items(), categories({ pizza: { id: 'pizza', active: false } }))).toBeNull();
  });

  test('should mark an option out when its size is sold out and not for another size', () => {
    const map = items({
      margherita: margherita({
        sizes: [
          { key: 'small', price: 170, soldOut: true },
          { key: 'medium', price: 220, soldOut: false },
        ],
      }),
    });
    expect(resolveMeal(mealDoc(), map, categories())?.slots[0].options[0].out).toBe(false);
    const medium = items({
      margherita: margherita({ sizes: [{ key: 'medium', price: 220, soldOut: true }] }),
    });
    expect(resolveMeal(mealDoc(), medium, categories())?.slots[0].options[0].out).toBe(true);
  });

  test('should mark an option out when its item is sold out', () => {
    const map = items({ margherita: margherita({ soldOut: true }) });
    expect(resolveMeal(mealDoc(), map, categories())?.slots[0].options[0].out).toBe(true);
  });
});

describe('priceMealLine', () => {
  describe('price', () => {
    test('should be the meal price when every pick is a default', () => {
      expect(price(line())).toEqual(ok(200));
    });

    test('should add the price difference of every paid pick', () => {
      expect(price(line(paidPicks(), 222))).toEqual(ok(222));
    });

    test('should add a free non-default pick at no cost', () => {
      const picks = [defaultPicks[0], { itemId: 'pepsi', size: null }, defaultPicks[2]];
      expect(price(line(picks))).toEqual(ok(200));
    });

    test('should not apply an item discount inside a meal', () => {
      const discount = { percent: 50, endsAt: new Date('2027-01-01T00:00:00Z') };
      const itemOverrides = { juice: fixedItem('juice', { discount }), margherita: margherita({ discount }) };
      expect(price(line(paidPicks(), 222), { items: itemOverrides })).toEqual(ok(222));
    });

    test('should be the live price with the old one when a price difference changed', () => {
      const meal = mealDoc();
      meal.slots[1].options[2] = { itemId: 'juice', sizeKey: null, priceDiff: 20 };
      expect(price(line(paidPicks(), 222), { meal })).toEqual({
        status: 'priceChanged',
        unitPrice: 227,
        oldUnitPrice: 222,
        outItemId: null,
      });
    });

    test('should be price changed when the meal price went down', () => {
      expect(price(line(), { meal: mealDoc({ price: 180 }) })).toEqual({
        status: 'priceChanged',
        unitPrice: 180,
        oldUnitPrice: 200,
        outItemId: null,
      });
    });
  });

  describe('removed', () => {
    test('should be removed when the meal is missing', () => {
      expect(price(line(), { meal: null })).toEqual(removed);
    });

    test('should be removed when the meal is inactive', () => {
      expect(price(line(), { meal: mealDoc({ active: false }) })).toEqual(removed);
    });

    test('should be removed when there are fewer picks than slots', () => {
      expect(price(line(defaultPicks.slice(0, 2)))).toEqual(removed);
    });

    test('should be removed when there are more picks than slots', () => {
      expect(price(line([...defaultPicks, { itemId: 'fries', size: null }]))).toEqual(removed);
    });

    test('should be removed when a pick item is not an option of its slot', () => {
      const picks = [defaultPicks[0], { itemId: 'fries', size: null }, defaultPicks[2]];
      expect(price(line(picks))).toEqual(removed);
    });

    test('should be removed when a pick size is not the size of its option', () => {
      const picks = [{ itemId: 'margherita', size: 'small' as const }, defaultPicks[1], defaultPicks[2]];
      expect(price(line(picks))).toEqual(removed);
    });

    test('should be removed when a pick has no size and its option has one', () => {
      const picks = [{ itemId: 'margherita', size: null }, defaultPicks[1], defaultPicks[2]];
      expect(price(line(picks))).toEqual(removed);
    });

    test('should be removed when the picked option was dropped with its item', () => {
      expect(price(line(paidPicks(), 222), { items: { juice: null } })).toEqual(removed);
    });

    test('should keep the default picks when a non-default option was dropped', () => {
      expect(price(line(), { items: { juice: null } })).toEqual(ok(200));
    });

    test('should be removed when a default option was dropped', () => {
      expect(price(line(), { items: { cola: fixedItem('cola', { active: false }) } })).toEqual(removed);
    });

    test('should be removed before sold out', () => {
      expect(price(line(defaultPicks.slice(0, 2)), { meal: mealDoc({ soldOut: true }) })).toEqual(removed);
    });
  });

  describe('sold out', () => {
    test('should be sold out with the live price when the meal flag is on', () => {
      expect(price(line(paidPicks(), 100), { meal: mealDoc({ soldOut: true }) })).toEqual(soldOut(222));
    });

    test('should be sold out when the fixed slot item is out', () => {
      expect(price(line(), { items: { margherita: margherita({ soldOut: true }) } })).toEqual(soldOut(200));
    });

    test('should be sold out when every free option of a slot is out and a paid one is left', () => {
      const itemOverrides = { cola: fixedItem('cola', { soldOut: true }), pepsi: fixedItem('pepsi', { soldOut: true }) };
      expect(price(line(paidPicks(), 222), { items: itemOverrides })).toEqual(soldOut(222));
    });

    test('should not be sold out when a free option of every slot is left', () => {
      const picks = [defaultPicks[0], { itemId: 'pepsi', size: null }, defaultPicks[2]];
      expect(price(line(picks), { items: { cola: fixedItem('cola', { soldOut: true }) } })).toEqual(ok(200));
    });
  });

  describe('meal part out', () => {
    test('should be part out with the out pick when the meal is not out', () => {
      expect(price(line(), { items: { cola: fixedItem('cola', { soldOut: true }) } })).toEqual({
        status: 'mealPartOut',
        unitPrice: 200,
        oldUnitPrice: null,
        outItemId: 'cola',
      });
    });

    test('should be part out with the first out pick in slot order when two picks are out', () => {
      const itemOverrides = { juice: fixedItem('juice', { soldOut: true }), wedges: fixedItem('wedges', { soldOut: true }) };
      expect(price(line(paidPicks(), 222), { items: itemOverrides })).toMatchObject({
        status: 'mealPartOut',
        outItemId: 'juice',
      });
    });

    test('should be part out before price changed', () => {
      const itemOverrides = { wedges: fixedItem('wedges', { soldOut: true }) };
      expect(price(line(paidPicks(), 100), { items: itemOverrides })).toEqual({
        status: 'mealPartOut',
        unitPrice: 222,
        oldUnitPrice: null,
        outItemId: 'wedges',
      });
    });
  });
});
