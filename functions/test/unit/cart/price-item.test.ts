import { describe, expect, test } from 'vitest';

import type { CategoryDoc, ItemDoc } from '../../../src/cart/menu-docs.js';
import { priceItemLine } from '../../../src/cart/price-item.js';
import type { ItemLineInput } from '../../../src/cart/request.js';

const now = new Date('2026-12-18T12:00:00Z');
const later = new Date('2026-12-31T00:00:00Z');

const category: CategoryDoc = { id: 'pizza', active: true };
const cheese = { id: 'cheese', name: 'جبنة زيادة', price: 25 };
const nutella = { id: 'nutella', name: 'نوتيلا' };
const lotus = { id: 'lotus', name: 'لوتس' };

function fixedItem(overrides: Partial<ItemDoc> = {}): ItemDoc {
  return {
    id: 'margherita',
    name: 'بيتزا مارجريتا',
    imageUrl: null,
    categoryId: 'pizza',
    active: true,
    price: 130,
    sizes: [],
    addons: [],
    flavors: null,
    discount: null,
    soldOut: false,
    ...overrides,
  };
}

function sizedItem(overrides: Partial<ItemDoc> = {}): ItemDoc {
  return fixedItem({
    price: null,
    sizes: [
      { key: 'small', price: 170, soldOut: false },
      { key: 'medium', price: 220, soldOut: true },
      { key: 'large', price: 270, soldOut: false },
    ],
    ...overrides,
  });
}

function line(overrides: Partial<ItemLineInput> = {}): ItemLineInput {
  return {
    key: 'line-1',
    type: 'item',
    itemId: 'margherita',
    size: null,
    addonIds: [],
    flavors: {},
    qty: 1,
    unitPrice: 130,
    ...overrides,
  };
}

const removed = { status: 'removed', unitPrice: null, oldUnitPrice: null, offerSaving: 0 };

describe('priceItemLine', () => {
  describe('price', () => {
    test('should be the fixed price when the item has no sizes', () => {
      expect(priceItemLine(line(), fixedItem(), category, now)).toEqual({
        status: 'ok',
        unitPrice: 130,
        oldUnitPrice: null,
        offerSaving: 0,
      });
    });

    test('should be the chosen size price when the item is sized', () => {
      const result = priceItemLine(line({ size: 'large', unitPrice: 270 }), sizedItem(), category, now);

      expect(result).toEqual({ status: 'ok', unitPrice: 270, oldUnitPrice: null, offerSaving: 0 });
    });

    test('should add every chosen add-on price to the base', () => {
      const item = fixedItem({
        addons: [
          cheese,
          { id: 'olives', name: 'زيتون', price: 15 },
          { id: 'mushroom', name: 'مشروم', price: 10 },
        ],
      });

      const result = priceItemLine(line({ addonIds: ['cheese', 'olives'], unitPrice: 170 }), item, category, now);

      expect(result).toEqual({ status: 'ok', unitPrice: 170, oldUnitPrice: null, offerSaving: 0 });
    });

    test('should round the discounted base down when the discount is active', () => {
      const item = fixedItem({ discount: { percent: 15, endsAt: later } });

      const result = priceItemLine(line({ unitPrice: 110 }), item, category, now);

      expect(result).toEqual({ status: 'ok', unitPrice: 110, oldUnitPrice: null, offerSaving: 20 });
    });

    test('should discount the base only and add add-ons at full price when the discount is active', () => {
      const item = fixedItem({ addons: [cheese], discount: { percent: 15, endsAt: later } });

      const result = priceItemLine(line({ addonIds: ['cheese'], unitPrice: 135 }), item, category, now);

      expect(result).toEqual({ status: 'ok', unitPrice: 135, oldUnitPrice: null, offerSaving: 20 });
    });

    test('should discount the chosen size price when a sized item has an active discount', () => {
      const item = sizedItem({ discount: { percent: 10, endsAt: later } });

      const result = priceItemLine(line({ size: 'small', unitPrice: 153 }), item, category, now);

      expect(result).toEqual({ status: 'ok', unitPrice: 153, oldUnitPrice: null, offerSaving: 17 });
    });

    test('should ignore the discount when now is exactly its end', () => {
      const item = fixedItem({ discount: { percent: 15, endsAt: now } });

      expect(priceItemLine(line(), item, category, now)).toEqual({
        status: 'ok',
        unitPrice: 130,
        oldUnitPrice: null,
        offerSaving: 0,
      });
    });

    test('should apply the discount when now is one millisecond before its end', () => {
      const item = fixedItem({ discount: { percent: 15, endsAt: new Date(now.getTime() + 1) } });

      const result = priceItemLine(line({ unitPrice: 110 }), item, category, now);

      expect(result).toEqual({ status: 'ok', unitPrice: 110, oldUnitPrice: null, offerSaving: 20 });
    });

    test('should not charge flavors when the item has flavors', () => {
      const item = fixedItem({ flavors: { count: 4, options: [nutella, lotus] } });

      const result = priceItemLine(line({ flavors: { nutella: 3, lotus: 1 } }), item, category, now);

      expect(result).toEqual({ status: 'ok', unitPrice: 130, oldUnitPrice: null, offerSaving: 0 });
    });
  });

  describe('removed', () => {
    test('should be removed when the item is missing', () => {
      expect(priceItemLine(line(), null, category, now)).toEqual(removed);
    });

    test('should be removed when the item is inactive', () => {
      expect(priceItemLine(line(), fixedItem({ active: false }), category, now)).toEqual(removed);
    });

    test('should be removed when the category is missing', () => {
      expect(priceItemLine(line(), fixedItem(), null, now)).toEqual(removed);
    });

    test('should be removed when the category is inactive', () => {
      expect(priceItemLine(line(), fixedItem(), { id: 'pizza', active: false }, now)).toEqual(removed);
    });

    test('should be removed when the chosen size is no longer on the item', () => {
      const item = sizedItem({ sizes: [{ key: 'small', price: 170, soldOut: false }] });

      expect(priceItemLine(line({ size: 'large', unitPrice: 270 }), item, category, now)).toEqual(removed);
    });

    test('should be removed when a size is sent for a fixed-price item', () => {
      expect(priceItemLine(line({ size: 'small' }), fixedItem(), category, now)).toEqual(removed);
    });

    test('should be removed when no size is sent for a sized item', () => {
      expect(priceItemLine(line({ unitPrice: 170 }), sizedItem(), category, now)).toEqual(removed);
    });

    test('should be removed when an add-on is no longer on the item', () => {
      const item = fixedItem({ addons: [cheese] });

      expect(priceItemLine(line({ addonIds: ['cheese', 'olives'], unitPrice: 170 }), item, category, now)).toEqual(
        removed,
      );
    });

    test('should be removed when a flavor is no longer on the item', () => {
      const item = fixedItem({ flavors: { count: 4, options: [nutella] } });

      expect(priceItemLine(line({ flavors: { nutella: 3, lotus: 1 } }), item, category, now)).toEqual(removed);
    });

    test('should be removed when the flavors add up to less than the item count', () => {
      const item = fixedItem({ flavors: { count: 4, options: [nutella, lotus] } });

      expect(priceItemLine(line({ flavors: { nutella: 2, lotus: 1 } }), item, category, now)).toEqual(removed);
    });

    test('should be removed when the flavors add up to more than the item count', () => {
      const item = fixedItem({ flavors: { count: 4, options: [nutella, lotus] } });

      expect(priceItemLine(line({ flavors: { nutella: 3, lotus: 2 } }), item, category, now)).toEqual(removed);
    });

    test('should be removed when no flavors are sent for an item with flavors', () => {
      const item = fixedItem({ flavors: { count: 4, options: [nutella] } });

      expect(priceItemLine(line(), item, category, now)).toEqual(removed);
    });

    test('should be removed when flavors are sent for an item without flavors', () => {
      expect(priceItemLine(line({ flavors: { nutella: 1 } }), fixedItem(), category, now)).toEqual(removed);
    });

    test('should be removed rather than sold out when the item is sold out and a choice is gone', () => {
      const item = fixedItem({ soldOut: true });

      expect(priceItemLine(line({ addonIds: ['cheese'], unitPrice: 155 }), item, category, now)).toEqual(removed);
    });
  });

  describe('sold out', () => {
    test('should be sold out with the live price when the item is sold out', () => {
      const item = fixedItem({ soldOut: true });

      expect(priceItemLine(line(), item, category, now)).toEqual({
        status: 'soldOut',
        unitPrice: 130,
        oldUnitPrice: null,
        offerSaving: 0,
      });
    });

    test('should be sold out when the chosen size is sold out and another size is free', () => {
      const result = priceItemLine(line({ size: 'medium', unitPrice: 220 }), sizedItem(), category, now);

      expect(result).toEqual({ status: 'soldOut', unitPrice: 220, oldUnitPrice: null, offerSaving: 0 });
    });

    test('should be sold out with the live price when the item is sold out and the price changed', () => {
      const item = fixedItem({ soldOut: true });

      expect(priceItemLine(line({ unitPrice: 120 }), item, category, now)).toEqual({
        status: 'soldOut',
        unitPrice: 130,
        oldUnitPrice: null,
        offerSaving: 0,
      });
    });
  });

  describe('price changed', () => {
    test('should report the app price as old when the live price went up', () => {
      expect(priceItemLine(line({ unitPrice: 120 }), fixedItem(), category, now)).toEqual({
        status: 'priceChanged',
        unitPrice: 130,
        oldUnitPrice: 120,
        offerSaving: 0,
      });
    });

    test('should report the app price as old when the live price went down', () => {
      expect(priceItemLine(line({ unitPrice: 150 }), fixedItem(), category, now)).toEqual({
        status: 'priceChanged',
        unitPrice: 130,
        oldUnitPrice: 150,
        offerSaving: 0,
      });
    });

    test('should report the full price when the discount ended after the app priced the line', () => {
      const item = fixedItem({ discount: { percent: 15, endsAt: now } });

      expect(priceItemLine(line({ unitPrice: 110 }), item, category, now)).toEqual({
        status: 'priceChanged',
        unitPrice: 130,
        oldUnitPrice: 110,
        offerSaving: 0,
      });
    });
  });

  describe('price math', () => {
    // 199 with 33 % off = 133.33 → 133, saving 66; add-ons 7 + 3 at full price → 143.
    // Rounding up, adding the add-ons as negative, taking the percent itself, or discounting
    // the add-ons all give another number.
    test('should be the rounded-down discounted base plus the full add-on prices', () => {
      const item = fixedItem({
        price: 199,
        addons: [
          { id: 'cheese', name: 'جبنة زيادة', price: 7 },
          { id: 'olives', name: 'زيتون', price: 3 },
        ],
        discount: { percent: 33, endsAt: later },
      });

      const result = priceItemLine(line({ addonIds: ['cheese', 'olives'], unitPrice: 143 }), item, category, now);

      expect(result).toEqual({ status: 'ok', unitPrice: 143, oldUnitPrice: null, offerSaving: 66 });
    });

    // 99 with 1 % off = 98.01 → 98: round gives 98 too, so this pins floor against ceil (99).
    test('should round down a small fraction when the discount is active', () => {
      const item = fixedItem({ price: 99, discount: { percent: 1, endsAt: later } });

      const result = priceItemLine(line({ unitPrice: 98 }), item, category, now);

      expect(result).toEqual({ status: 'ok', unitPrice: 98, oldUnitPrice: null, offerSaving: 1 });
    });

    // 13 with 10 % off = 11.7 → 11: round and ceil give 12.
    test('should round down a fraction of more than a half when the discount is active', () => {
      const item = fixedItem({ price: 13, discount: { percent: 10, endsAt: later } });

      const result = priceItemLine(line({ unitPrice: 11 }), item, category, now);

      expect(result).toEqual({ status: 'ok', unitPrice: 11, oldUnitPrice: null, offerSaving: 2 });
    });
  });
});
