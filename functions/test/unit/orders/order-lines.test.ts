import { describe, expect, test } from 'vitest';

import type { PricedLine } from '../../../src/cart/bill.js';
import type { ItemDoc, MealDoc } from '../../../src/cart/menu-docs.js';
import type { ItemLinePrice } from '../../../src/cart/price-item.js';
import type { MealLinePrice } from '../../../src/cart/price-meal.js';
import type { ItemLineInput, NotedLineInput } from '../../../src/cart/request.js';
import { orderLinesOf } from '../../../src/orders/order-lines.js';

// Menu: a fixed price feteer with add-ons, a sized pizza with two flavors to choose, two drinks,
// and a meal of one pizza and one drink (cola by default, pepsi in its place).

function fixedItem(id: string, name: string, overrides: Partial<ItemDoc> = {}): ItemDoc {
  return {
    id,
    name,
    imageUrl: null,
    categoryId: 'menu',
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

function feteer(overrides: Partial<ItemDoc> = {}): ItemDoc {
  return fixedItem('feteer', 'فطير مشكل', {
    imageUrl: 'https://img.example/feteer.jpg',
    price: 120,
    addons: [
      { id: 'cheese', name: 'جبنة زيادة', price: 15 },
      { id: 'honey', name: 'عسل', price: 10 },
    ],
    ...overrides,
  });
}

function pizza(overrides: Partial<ItemDoc> = {}): ItemDoc {
  return fixedItem('pizza', 'بيتزا نص ونص', {
    price: null,
    sizes: [
      { key: 'small', price: 150, soldOut: false },
      { key: 'large', price: 220, soldOut: false },
    ],
    flavors: {
      count: 2,
      options: [
        { id: 'ranch', name: 'رانش' },
        { id: 'tuna', name: 'تونة' },
      ],
    },
    ...overrides,
  });
}

function mealDoc(): MealDoc {
  return {
    id: 'duo',
    name: 'وجبة دويتو',
    imageUrl: 'https://img.example/duo.jpg',
    active: true,
    price: 200,
    soldOut: false,
    slots: [
      { defaultItemId: 'pizza', options: [{ itemId: 'pizza', sizeKey: 'small', priceDiff: 0 }] },
      {
        defaultItemId: 'cola',
        options: [
          { itemId: 'cola', sizeKey: null, priceDiff: 0 },
          { itemId: 'pepsi', sizeKey: null, priceDiff: 0 },
        ],
      },
    ],
  };
}

function items(overrides: Record<string, ItemDoc | null> = {}): Map<string, ItemDoc | null> {
  return new Map(
    Object.entries({
      feteer: feteer(),
      pizza: pizza(),
      cola: fixedItem('cola', 'كولا'),
      pepsi: fixedItem('pepsi', 'بيبسي'),
      ...overrides,
    }),
  );
}

function meals(overrides: Record<string, MealDoc | null> = {}): Map<string, MealDoc | null> {
  return new Map(Object.entries({ duo: mealDoc(), ...overrides }));
}

function feteerLine(overrides: Partial<ItemLineInput & { note: string | null }> = {}): NotedLineInput {
  return {
    key: 'line-1',
    type: 'item',
    itemId: 'feteer',
    size: null,
    addonIds: [],
    flavors: {},
    qty: 2,
    unitPrice: 120,
    note: null,
    ...overrides,
  };
}

function pizzaLine(flavors: Record<string, number>): NotedLineInput {
  return feteerLine({ itemId: 'pizza', size: 'large', flavors, qty: 1, unitPrice: 220 });
}

function mealLine(drinkId = 'cola'): NotedLineInput {
  return {
    key: 'line-2',
    type: 'meal',
    mealId: 'duo',
    picks: [
      { itemId: 'pizza', size: 'small' },
      { itemId: drinkId, size: null },
    ],
    qty: 1,
    unitPrice: 200,
    note: null,
  };
}

function itemOk(unitPrice: number, offerSaving = 0): ItemLinePrice {
  return { status: 'ok', unitPrice, oldUnitPrice: null, offerSaving };
}

function mealOk(unitPrice: number): MealLinePrice {
  return { status: 'ok', unitPrice, oldUnitPrice: null, outItemId: null };
}

function pricedItem(price: ItemLinePrice, key = 'line-1'): PricedLine {
  return { key, qty: 1, type: 'item', price };
}

function pricedMeal(price: MealLinePrice, key = 'line-2'): PricedLine {
  return { key, qty: 1, type: 'meal', price };
}

// The order line of one item line priced [price], with the menu [itemDocs].
function itemOrderLine(line: NotedLineInput, price: ItemLinePrice = itemOk(120), itemDocs = items()) {
  const [orderLine] = orderLinesOf([line], [pricedItem(price)], itemDocs, meals());
  if (orderLine.type !== 'item') throw new Error('Not an item line');
  return orderLine;
}

describe('orderLinesOf', () => {
  test('should copy the name, photo, qty and price of the doc when a fixed price item is billed', () => {
    expect(itemOrderLine(feteerLine())).toEqual({
      type: 'item',
      itemId: 'feteer',
      name: 'فطير مشكل',
      imageUrl: 'https://img.example/feteer.jpg',
      size: null,
      addons: [],
      flavors: [],
      note: null,
      qty: 2,
      unitPrice: 120,
      offerSaving: 0,
    });
  });

  test('should keep the size key when the item is sized', () => {
    expect(itemOrderLine(pizzaLine({ ranch: 1, tuna: 1 }), itemOk(220)).size).toBe('large');
  });

  test('should name the add-ons from the doc in the request order when the line has add-ons', () => {
    const line = feteerLine({ addonIds: ['honey', 'cheese'] });
    expect(itemOrderLine(line, itemOk(145)).addons).toEqual([
      { id: 'honey', name: 'عسل' },
      { id: 'cheese', name: 'جبنة زيادة' },
    ]);
  });

  test('should keep one flavor with a count of 2 when the same flavor is chosen twice', () => {
    expect(itemOrderLine(pizzaLine({ tuna: 2 }), itemOk(220)).flavors).toEqual([{ id: 'tuna', name: 'تونة', count: 2 }]);
  });

  test('should keep the flavors in the request order when two flavors are chosen', () => {
    expect(itemOrderLine(pizzaLine({ tuna: 1, ranch: 1 }), itemOk(220)).flavors).toEqual([
      { id: 'tuna', name: 'تونة', count: 1 },
      { id: 'ranch', name: 'رانش', count: 1 },
    ]);
  });

  test('should take the first name when a flavor id repeats in the doc', () => {
    const options = [
      { id: 'tuna', name: 'تونة' },
      { id: 'tuna', name: 'تونة حارة' },
    ];
    const docs = items({ pizza: pizza({ flavors: { count: 2, options } }) });
    expect(itemOrderLine(pizzaLine({ tuna: 2 }), itemOk(220), docs).flavors).toEqual([
      { id: 'tuna', name: 'تونة', count: 2 },
    ]);
  });

  test('should keep the offer saving of one piece when the item has an offer', () => {
    expect(itemOrderLine(feteerLine({ unitPrice: 96 }), itemOk(96, 24)).offerSaving).toBe(24);
  });

  test('should keep the note when the line has one', () => {
    expect(itemOrderLine(feteerLine({ note: 'من غير بصل' })).note).toBe('من غير بصل');
  });

  test('should keep the live price when the price changed', () => {
    const price: ItemLinePrice = { status: 'priceChanged', unitPrice: 130, oldUnitPrice: 120, offerSaving: 0 };
    expect(itemOrderLine(feteerLine(), price).unitPrice).toBe(130);
  });

  test('should take the names from the docs when they changed since the cart was filled', () => {
    const docs = items({ feteer: feteer({ name: 'فطير مشكل جديد' }) });
    expect(itemOrderLine(feteerLine(), itemOk(120), docs).name).toBe('فطير مشكل جديد');
  });

  test('should copy a meal with the names of its picks when a part is swapped', () => {
    const [line] = orderLinesOf([mealLine('pepsi')], [pricedMeal(mealOk(200))], items(), meals());
    expect(line).toEqual({
      type: 'meal',
      mealId: 'duo',
      name: 'وجبة دويتو',
      imageUrl: 'https://img.example/duo.jpg',
      picks: [
        { itemId: 'pizza', name: 'بيتزا نص ونص', size: 'small' },
        { itemId: 'pepsi', name: 'بيبسي', size: null },
      ],
      note: null,
      qty: 1,
      unitPrice: 200,
    });
  });

  test('should keep the request order when the order has an item and a meal', () => {
    const lines = orderLinesOf(
      [mealLine(), feteerLine()],
      [pricedMeal(mealOk(200)), pricedItem(itemOk(120))],
      items(),
      meals(),
    );
    expect(lines.map((line) => line.type)).toEqual(['meal', 'item']);
  });

  test.each<[string, ItemLinePrice]>([
    ['sold out', { status: 'soldOut', unitPrice: 120, oldUnitPrice: null, offerSaving: 0 }],
    ['removed', { status: 'removed', unitPrice: null, oldUnitPrice: null, offerSaving: 0 }],
  ])('should throw when an item line is %s', (_, price) => {
    expect(() => itemOrderLine(feteerLine(), price)).toThrow('Line not billed: line-1');
  });

  test.each<[string, MealLinePrice]>([
    ['sold out', { status: 'soldOut', unitPrice: 200, oldUnitPrice: null, outItemId: null }],
    ['part out', { status: 'mealPartOut', unitPrice: 200, oldUnitPrice: null, outItemId: 'cola' }],
    ['removed', { status: 'removed', unitPrice: null, oldUnitPrice: null, outItemId: null }],
  ])('should throw when a meal line is %s', (_, price) => {
    expect(() => orderLinesOf([mealLine()], [pricedMeal(price)], items(), meals())).toThrow(
      'Line not billed: line-2',
    );
  });

  test('should throw when the priced line has another key', () => {
    expect(() => orderLinesOf([feteerLine()], [pricedItem(itemOk(120), 'line-9')], items(), meals())).toThrow(
      'Line not priced: line-1',
    );
  });

  test('should throw when the priced line has another type', () => {
    expect(() => orderLinesOf([feteerLine()], [pricedMeal(mealOk(120), 'line-1')], items(), meals())).toThrow(
      'Line not priced: line-1',
    );
  });

  test('should throw when a line has no priced line', () => {
    expect(() => orderLinesOf([feteerLine()], [], items(), meals())).toThrow('Lines and priced lines differ');
  });

  test('should throw when the item doc was not read', () => {
    expect(() => itemOrderLine(feteerLine(), itemOk(120), items({ feteer: null }))).toThrow('Doc not read: feteer');
  });

  test('should throw when a pick item doc was not read', () => {
    const docs = items();
    docs.delete('pepsi');
    expect(() => orderLinesOf([mealLine('pepsi')], [pricedMeal(mealOk(200))], docs, meals())).toThrow(
      'Doc not read: pepsi',
    );
  });

  test('should throw when an add-on is not on the doc', () => {
    expect(() => itemOrderLine(feteerLine({ addonIds: ['olives'] }))).toThrow('Option not on the doc: olives');
  });
});
