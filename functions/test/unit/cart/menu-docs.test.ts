import { describe, expect, test } from 'vitest';

import { readCategory, readItem, readMeal } from '../../../src/cart/menu-docs.js';

// Cases mirror the app model tests (test/features/menu/data/models/), same answers: a doc the
// app parser throws on is null here.

const endsAt = new Date('2026-12-31T00:00:00Z');

function timestamp(date: Date): { toDate(): Date } {
  return { toDate: () => date };
}

function fixedItemDoc(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    categoryId: 'pizza',
    name: 'بيتزا مارجريتا',
    order: 1,
    price: 130,
    isBestSeller: false,
    isNew: false,
    soldOut: false,
    active: true,
    ...overrides,
  };
}

function sizedItemDoc(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return fixedItemDoc({
    price: undefined,
    sizes: [
      { key: 'small', price: 170, soldOut: false },
      { key: 'medium', price: 220, soldOut: true },
      { key: 'large', price: 270, soldOut: false },
    ],
    ...overrides,
  });
}

function addon(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return { id: 'cheese', name: 'جبنة زيادة', price: 25, ...overrides };
}

function flavors(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return { count: 4, options: [{ id: 'nutella', name: 'نوتيلا' }], ...overrides };
}

function discount(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return { percent: 20, endsAt: timestamp(endsAt), ...overrides };
}

function categoryDoc(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return { name: 'بيتزا', order: 2, active: true, ...overrides };
}

function rocketSlot(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    name: 'صاروخ',
    fixed: false,
    defaultItemId: 'rocket_chicken',
    options: [
      { itemId: 'rocket_chicken', priceDiff: 0 },
      { itemId: 'rocket_shrimp', priceDiff: 30 },
    ],
    ...overrides,
  };
}

function pizzaSlot(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    name: 'بيتزا',
    fixed: true,
    defaultItemId: 'pizza_margherita',
    options: [{ itemId: 'pizza_margherita', sizeKey: 'medium', priceDiff: 0 }],
    ...overrides,
  };
}

function mealDoc(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return { name: 'وجبة الفرد', price: 160, order: 1, soldOut: false, active: true, slots: [rocketSlot()], ...overrides };
}

function mealWithSlot(slot: Record<string, unknown>): Record<string, unknown> {
  return mealDoc({ slots: [slot] });
}

function mealWithOption(option: Record<string, unknown>): Record<string, unknown> {
  return mealWithSlot(rocketSlot({ options: [{ itemId: 'rocket_chicken', priceDiff: 0 }, option] }));
}

function without(doc: Record<string, unknown>, key: string): Record<string, unknown> {
  return Object.fromEntries(Object.entries(doc).filter(([field]) => field !== key));
}

function isItem(data: unknown): boolean {
  return readItem('m', data) !== null;
}

function isMeal(data: unknown): boolean {
  return readMeal('single_meal', data) !== null;
}

describe('readItem', () => {
  test('should read every kept field when the doc is full', () => {
    // Arrange
    const data = sizedItemDoc({
      description: 'صوص طماطم وجبنة موتزاريلا',
      imageUrl: 'https://example.com/pizza.png',
      addons: [addon()],
      flavors: flavors(),
      discount: discount(),
      isBestSeller: true,
      isNew: true,
    });

    // Act
    const item = readItem('margherita', data);

    // Assert
    expect(item).toEqual({
      id: 'margherita',
      name: 'بيتزا مارجريتا',
      imageUrl: 'https://example.com/pizza.png',
      categoryId: 'pizza',
      active: true,
      price: null,
      sizes: [
        { key: 'small', price: 170, soldOut: false },
        { key: 'medium', price: 220, soldOut: true },
        { key: 'large', price: 270, soldOut: false },
      ],
      addons: [{ id: 'cheese', name: 'جبنة زيادة', price: 25 }],
      flavors: { count: 4, options: [{ id: 'nutella', name: 'نوتيلا' }] },
      discount: { percent: 20, endsAt },
      soldOut: false,
    });
  });

  test('should keep the name when the item has one', () => {
    expect(readItem('m', fixedItemDoc())?.name).toBe('بيتزا مارجريتا');
  });

  test('should keep the imageUrl when the item has one', () => {
    const data = fixedItemDoc({ imageUrl: 'https://example.com/pizza.png' });

    expect(readItem('m', data)?.imageUrl).toBe('https://example.com/pizza.png');
  });

  test.each(['', '  '])('should give a null imageUrl when the item imageUrl is blank (%j)', (imageUrl) => {
    expect(readItem('m', fixedItemDoc({ imageUrl }))?.imageUrl).toBeNull();
  });

  test('should give a null imageUrl when the item imageUrl is absent', () => {
    expect(readItem('m', fixedItemDoc())?.imageUrl).toBeNull();
  });

  test('should give a null imageUrl when the item imageUrl is null', () => {
    expect(readItem('m', fixedItemDoc({ imageUrl: null }))?.imageUrl).toBeNull();
  });

  test('should read a fixed price with no sizes when price is set', () => {
    const item = readItem('m', fixedItemDoc());

    expect(item?.price).toBe(130);
    expect(item?.sizes).toEqual([]);
  });

  test('should read the sizes with no price when sizes are set', () => {
    const item = readItem('m', sizedItemDoc());

    expect(item?.price).toBeNull();
    expect(item?.sizes.map((size) => size.key)).toEqual(['small', 'medium', 'large']);
  });

  test('should keep active false and soldOut true as read when the doc has them', () => {
    const item = readItem('m', fixedItemDoc({ active: false, soldOut: true }));

    expect(item?.active).toBe(false);
    expect(item?.soldOut).toBe(true);
  });

  test('should accept a whole double when the price is 130.0', () => {
    expect(readItem('m', fixedItemDoc({ price: 130.0 }))?.price).toBe(130);
  });

  test('should return null when the price is a fraction', () => {
    expect(isItem(fixedItemDoc({ price: 130.5 }))).toBe(false);
  });

  test('should return null when the price is Infinity', () => {
    expect(isItem(fixedItemDoc({ price: Infinity }))).toBe(false);
  });

  test('should return null when the price is a string', () => {
    expect(isItem(fixedItemDoc({ price: '130' }))).toBe(false);
  });

  test('should return null when both price and sizes are set', () => {
    expect(isItem(sizedItemDoc({ price: 130 }))).toBe(false);
  });

  test('should return null when neither price nor sizes is set', () => {
    expect(isItem(without(fixedItemDoc(), 'price'))).toBe(false);
  });

  test('should read the sizes when price is null', () => {
    expect(readItem('m', sizedItemDoc({ price: null }))?.price).toBeNull();
  });

  test('should return null when sizes is an empty list', () => {
    expect(isItem(sizedItemDoc({ sizes: [] }))).toBe(false);
  });

  test('should return null when sizes is not a list', () => {
    expect(isItem(sizedItemDoc({ sizes: { key: 'small', price: 170, soldOut: false } }))).toBe(false);
  });

  test('should accept one size when sizes has a single entry', () => {
    const data = sizedItemDoc({ sizes: [{ key: 'large', price: 270, soldOut: false }] });

    expect(readItem('m', data)?.sizes).toEqual([{ key: 'large', price: 270, soldOut: false }]);
  });

  test('should return null when a size key is unknown', () => {
    expect(isItem(sizedItemDoc({ sizes: [{ key: 'family', price: 300, soldOut: false }] }))).toBe(false);
  });

  test('should return null when a size key repeats', () => {
    const data = sizedItemDoc({
      sizes: [
        { key: 'small', price: 170, soldOut: false },
        { key: 'small', price: 180, soldOut: false },
      ],
    });

    expect(isItem(data)).toBe(false);
  });

  test('should return null when sizes has 4 entries', () => {
    const data = sizedItemDoc({
      sizes: [
        { key: 'small', price: 170, soldOut: false },
        { key: 'medium', price: 220, soldOut: false },
        { key: 'large', price: 270, soldOut: false },
        { key: 'large', price: 290, soldOut: false },
      ],
    });

    expect(isItem(data)).toBe(false);
  });

  test('should return null when a size price is a fraction', () => {
    expect(isItem(sizedItemDoc({ sizes: [{ key: 'small', price: 170.5, soldOut: false }] }))).toBe(false);
  });

  test.each(['key', 'price', 'soldOut'])('should return null when a size has no %s', (field) => {
    const size = without({ key: 'small', price: 170, soldOut: false }, field);

    expect(isItem(sizedItemDoc({ sizes: [size] }))).toBe(false);
  });

  test('should accept the discount when the percent is 1', () => {
    expect(readItem('m', fixedItemDoc({ discount: discount({ percent: 1 }) }))?.discount?.percent).toBe(1);
  });

  test('should accept the discount when the percent is 99', () => {
    expect(readItem('m', fixedItemDoc({ discount: discount({ percent: 99 }) }))?.discount?.percent).toBe(99);
  });

  test('should return null when the discount percent is 0', () => {
    expect(isItem(fixedItemDoc({ discount: discount({ percent: 0 }) }))).toBe(false);
  });

  test('should return null when the discount percent is 100', () => {
    expect(isItem(fixedItemDoc({ discount: discount({ percent: 100 }) }))).toBe(false);
  });

  test('should return null when the discount percent is a fraction', () => {
    expect(isItem(fixedItemDoc({ discount: discount({ percent: 20.5 }) }))).toBe(false);
  });

  test.each(['percent', 'endsAt'])('should return null when the discount has no %s', (field) => {
    expect(isItem(fixedItemDoc({ discount: without(discount(), field) }))).toBe(false);
  });

  test('should return null when endsAt is a string', () => {
    expect(isItem(fixedItemDoc({ discount: discount({ endsAt: '2026-12-31' }) }))).toBe(false);
  });

  test('should return null when endsAt gives an invalid date', () => {
    expect(isItem(fixedItemDoc({ discount: discount({ endsAt: timestamp(new Date(Number.NaN)) }) }))).toBe(false);
  });

  test('should return null when the discount is not a map', () => {
    expect(isItem(fixedItemDoc({ discount: 20 }))).toBe(false);
  });

  test('should accept the flavors when the flavor count is 1', () => {
    expect(readItem('m', fixedItemDoc({ flavors: flavors({ count: 1 }) }))?.flavors?.count).toBe(1);
  });

  test('should return null when the flavor count is 0', () => {
    expect(isItem(fixedItemDoc({ flavors: flavors({ count: 0 }) }))).toBe(false);
  });

  test('should return null when the flavor options are empty', () => {
    expect(isItem(fixedItemDoc({ flavors: flavors({ options: [] }) }))).toBe(false);
  });

  test.each(['count', 'options'])('should return null when the flavors have no %s', (field) => {
    expect(isItem(fixedItemDoc({ flavors: without(flavors(), field) }))).toBe(false);
  });

  test.each(['id', 'name'])('should return null when a flavor option has no %s', (field) => {
    const option = without({ id: 'nutella', name: 'نوتيلا' }, field);

    expect(isItem(fixedItemDoc({ flavors: flavors({ options: [option] }) }))).toBe(false);
  });

  test('should keep a repeated flavor option id when the doc has one', () => {
    const options = [
      { id: 'nutella', name: 'نوتيلا' },
      { id: 'nutella', name: 'نوتيلا بندق' },
    ];

    expect(readItem('m', fixedItemDoc({ flavors: flavors({ options }) }))?.flavors?.options).toEqual(options);
  });

  test('should keep the id and name of each flavor option when the item has flavors', () => {
    const options = [
      { id: 'nutella', name: 'نوتيلا' },
      { id: 'lotus', name: 'لوتس' },
    ];

    expect(readItem('m', fixedItemDoc({ flavors: flavors({ options }) }))?.flavors?.options).toEqual(options);
  });

  test('should keep the id name and price of each addon when the item has addons', () => {
    const data = fixedItemDoc({ addons: [addon(), addon({ id: 'olives', name: 'زيتون', price: 15 })] });

    expect(readItem('m', data)?.addons).toEqual([
      { id: 'cheese', name: 'جبنة زيادة', price: 25 },
      { id: 'olives', name: 'زيتون', price: 15 },
    ]);
  });

  test('should return null when an addon id repeats', () => {
    const data = fixedItemDoc({ addons: [addon(), addon({ name: 'جبنة شيدر', price: 30 })] });

    expect(isItem(data)).toBe(false);
  });

  test.each(['id', 'name', 'price'])('should return null when an addon has no %s', (field) => {
    expect(isItem(fixedItemDoc({ addons: [without(addon(), field)] }))).toBe(false);
  });

  test('should return null when an addon price is a fraction', () => {
    expect(isItem(fixedItemDoc({ addons: [addon({ price: 25.5 })] }))).toBe(false);
  });

  test('should return null when an addon is not a map', () => {
    expect(isItem(fixedItemDoc({ addons: ['cheese'] }))).toBe(false);
  });

  test.each(['categoryId', 'name', 'order', 'isBestSeller', 'isNew', 'soldOut', 'active'])(
    'should return null when %s is missing',
    (field) => {
      expect(isItem(without(fixedItemDoc(), field))).toBe(false);
    },
  );

  test('should return null when active is not a bool', () => {
    expect(isItem(fixedItemDoc({ active: 'true' }))).toBe(false);
  });

  test('should return null when the name is blank', () => {
    expect(isItem(fixedItemDoc({ name: '  ' }))).toBe(false);
  });

  test('should return null when the categoryId is blank', () => {
    expect(isItem(fixedItemDoc({ categoryId: '' }))).toBe(false);
  });

  test('should return null when the order is a fraction', () => {
    expect(isItem(fixedItemDoc({ order: 1.5 }))).toBe(false);
  });

  test.each(['description', 'imageUrl'])('should return null when %s is not a string', (field) => {
    expect(isItem(fixedItemDoc({ [field]: 5 }))).toBe(false);
  });

  test('should give empty and null values when optional fields are absent', () => {
    const item = readItem('m', fixedItemDoc());

    expect(item?.addons).toEqual([]);
    expect(item?.flavors).toBeNull();
    expect(item?.discount).toBeNull();
  });

  test('should give empty and null values when optional fields are null', () => {
    const data = fixedItemDoc({ description: null, imageUrl: null, addons: null, flavors: null, discount: null });

    const item = readItem('m', data);

    expect(item?.addons).toEqual([]);
    expect(item?.flavors).toBeNull();
    expect(item?.discount).toBeNull();
  });

  test('should return null when the doc is missing', () => {
    expect(isItem(undefined)).toBe(false);
  });
});

describe('readCategory', () => {
  test('should read the id and active when the doc is full', () => {
    const data = categoryDoc({ imageUrl: 'https://example.com/pizza.png' });

    expect(readCategory('pizza', data)).toEqual({ id: 'pizza', active: true });
  });

  test('should read the category when imageUrl is absent', () => {
    expect(readCategory('pizza', categoryDoc())).toEqual({ id: 'pizza', active: true });
  });

  test('should keep active false when the category is inactive', () => {
    expect(readCategory('pizza', categoryDoc({ active: false }))).toEqual({ id: 'pizza', active: false });
  });

  test.each(['name', 'order', 'active'])('should return null when %s is missing', (field) => {
    expect(readCategory('pizza', without(categoryDoc(), field))).toBeNull();
  });

  test('should return null when the name is blank', () => {
    expect(readCategory('pizza', categoryDoc({ name: ' ' }))).toBeNull();
  });

  test('should return null when the order is a fraction', () => {
    expect(readCategory('pizza', categoryDoc({ order: 2.5 }))).toBeNull();
  });

  test('should return null when imageUrl is not a string', () => {
    expect(readCategory('pizza', categoryDoc({ imageUrl: 5 }))).toBeNull();
  });

  test('should return null when the doc is missing', () => {
    expect(readCategory('pizza', undefined)).toBeNull();
  });
});

describe('readMeal', () => {
  test('should read every kept field when the doc is full', () => {
    // Arrange
    const data = mealDoc({
      imageUrl: 'https://example.com/meal.png',
      oldPrice: 180,
      soldOut: true,
      slots: [pizzaSlot(), rocketSlot()],
    });

    // Act
    const meal = readMeal('single_meal', data);

    // Assert
    expect(meal).toEqual({
      id: 'single_meal',
      name: 'وجبة الفرد',
      imageUrl: 'https://example.com/meal.png',
      active: true,
      price: 160,
      soldOut: true,
      slots: [
        {
          defaultItemId: 'pizza_margherita',
          options: [{ itemId: 'pizza_margherita', sizeKey: 'medium', priceDiff: 0 }],
        },
        {
          defaultItemId: 'rocket_chicken',
          options: [
            { itemId: 'rocket_chicken', sizeKey: null, priceDiff: 0 },
            { itemId: 'rocket_shrimp', sizeKey: null, priceDiff: 30 },
          ],
        },
      ],
    });
  });

  test('should keep the name when the meal has one', () => {
    expect(readMeal('single_meal', mealDoc())?.name).toBe('وجبة الفرد');
  });

  test('should keep the imageUrl when the meal has one', () => {
    const data = mealDoc({ imageUrl: 'https://example.com/meal.png' });

    expect(readMeal('single_meal', data)?.imageUrl).toBe('https://example.com/meal.png');
  });

  test.each(['', '  '])('should give a null imageUrl when the meal imageUrl is blank (%j)', (imageUrl) => {
    expect(readMeal('single_meal', mealDoc({ imageUrl }))?.imageUrl).toBeNull();
  });

  test('should give a null imageUrl when the meal imageUrl is absent', () => {
    expect(readMeal('single_meal', mealDoc())?.imageUrl).toBeNull();
  });

  test('should give a null imageUrl when the meal imageUrl is null', () => {
    expect(readMeal('single_meal', mealDoc({ imageUrl: null }))?.imageUrl).toBeNull();
  });

  test('should read the meal when imageUrl and oldPrice are absent', () => {
    expect(isMeal(mealDoc())).toBe(true);
  });

  test('should read the meal when oldPrice is null', () => {
    expect(isMeal(mealDoc({ oldPrice: null }))).toBe(true);
  });

  test('should keep active false when the meal is inactive', () => {
    expect(readMeal('single_meal', mealDoc({ active: false }))?.active).toBe(false);
  });

  test('should read the meal when oldPrice is 1 above price', () => {
    expect(isMeal(mealDoc({ oldPrice: 161 }))).toBe(true);
  });

  test('should return null when oldPrice equals price', () => {
    expect(isMeal(mealDoc({ oldPrice: 160 }))).toBe(false);
  });

  test('should return null when oldPrice is below price', () => {
    expect(isMeal(mealDoc({ oldPrice: 150 }))).toBe(false);
  });

  test('should return null when oldPrice is a fraction', () => {
    expect(isMeal(mealDoc({ oldPrice: 180.5 }))).toBe(false);
  });

  test('should accept a whole double when the price is 160.0', () => {
    expect(readMeal('single_meal', mealDoc({ price: 160.0 }))?.price).toBe(160);
  });

  test('should return null when the price is a fraction', () => {
    expect(isMeal(mealDoc({ price: 160.5 }))).toBe(false);
  });

  test('should return null when slots is an empty list', () => {
    expect(isMeal(mealDoc({ slots: [] }))).toBe(false);
  });

  test('should return null when slots is missing', () => {
    expect(isMeal(without(mealDoc(), 'slots'))).toBe(false);
  });

  test('should return null when a slot has no options', () => {
    expect(isMeal(mealWithSlot(rocketSlot({ options: [] })))).toBe(false);
  });

  test('should return null when defaultItemId is not in the options', () => {
    expect(isMeal(mealWithSlot(rocketSlot({ defaultItemId: 'rocket_tuna' })))).toBe(false);
  });

  test('should return null when the default option priceDiff is not 0', () => {
    expect(isMeal(mealWithSlot(rocketSlot({ defaultItemId: 'rocket_shrimp' })))).toBe(false);
  });

  test('should return null when a fixed slot has 2 options', () => {
    expect(isMeal(mealWithSlot(rocketSlot({ fixed: true })))).toBe(false);
  });

  test('should return null when a priceDiff is negative', () => {
    expect(isMeal(mealWithOption({ itemId: 'rocket_tuna', priceDiff: -10 }))).toBe(false);
  });

  test('should return null when a priceDiff is a fraction', () => {
    expect(isMeal(mealWithOption({ itemId: 'rocket_tuna', priceDiff: 10.5 }))).toBe(false);
  });

  test('should return null when an itemId repeats in a slot', () => {
    expect(isMeal(mealWithOption({ itemId: 'rocket_chicken', priceDiff: 20 }))).toBe(false);
  });

  test('should read the same itemId when it is in 2 slots', () => {
    expect(isMeal(mealDoc({ slots: [rocketSlot(), rocketSlot()] }))).toBe(true);
  });

  test('should give a null sizeKey when the option has none', () => {
    const meal = readMeal('single_meal', mealWithOption({ itemId: 'rocket_tuna', priceDiff: 10 }));

    expect(meal?.slots[0]?.options[1]).toEqual({ itemId: 'rocket_tuna', sizeKey: null, priceDiff: 10 });
  });

  test('should give a null sizeKey when the option sizeKey is null', () => {
    const meal = readMeal('single_meal', mealWithOption({ itemId: 'rocket_tuna', sizeKey: null, priceDiff: 10 }));

    expect(meal?.slots[0]?.options[1]?.sizeKey).toBeNull();
  });

  test('should read the sizeKey when the option has one', () => {
    const meal = readMeal('single_meal', mealWithOption({ itemId: 'pizza_ranch', sizeKey: 'large', priceDiff: 40 }));

    expect(meal?.slots[0]?.options[1]?.sizeKey).toBe('large');
  });

  test('should return null when a sizeKey is unknown', () => {
    const slot = pizzaSlot({ options: [{ itemId: 'pizza_margherita', sizeKey: 'huge', priceDiff: 0 }] });

    expect(isMeal(mealWithSlot(slot))).toBe(false);
  });

  test('should return null when a sizeKey is not a string', () => {
    const slot = pizzaSlot({ options: [{ itemId: 'pizza_margherita', sizeKey: 2, priceDiff: 0 }] });

    expect(isMeal(mealWithSlot(slot))).toBe(false);
  });

  test.each(['name', 'price', 'order', 'soldOut', 'active'])('should return null when %s is missing', (field) => {
    expect(isMeal(without(mealDoc(), field))).toBe(false);
  });

  test.each(['name', 'fixed', 'defaultItemId', 'options'])('should return null when a slot has no %s', (field) => {
    expect(isMeal(mealWithSlot(without(rocketSlot(), field)))).toBe(false);
  });

  test.each(['itemId', 'priceDiff'])('should return null when an option has no %s', (field) => {
    expect(isMeal(mealWithOption(without({ itemId: 'rocket_tuna', priceDiff: 10 }, field)))).toBe(false);
  });

  test('should return null when soldOut is not a bool', () => {
    expect(isMeal(mealDoc({ soldOut: 'false' }))).toBe(false);
  });

  test('should return null when the name is blank', () => {
    expect(isMeal(mealDoc({ name: '  ' }))).toBe(false);
  });

  test('should return null when imageUrl is not a string', () => {
    expect(isMeal(mealDoc({ imageUrl: 5 }))).toBe(false);
  });

  test('should return null when the doc is not a map', () => {
    expect(isMeal([mealDoc()])).toBe(false);
  });
});
