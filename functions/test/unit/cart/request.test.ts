import { describe, expect, test } from 'vitest';

import { parseCartRequest, parseLines } from '../../../src/cart/request.js';

function itemLine(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    key: 'item-1',
    type: 'item',
    itemId: 'pizza_margherita',
    size: 'medium',
    addonIds: ['extra-cheese'],
    flavors: { nutella: 2 },
    qty: 2,
    unitPrice: 185,
    ...overrides,
  };
}

function mealLine(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    key: 'meal-1',
    type: 'meal',
    mealId: 'family_meal',
    picks: [
      { itemId: 'pizza_ranch', size: 'large' },
      { itemId: 'cola', size: null },
    ],
    qty: 1,
    unitPrice: 450,
    ...overrides,
  };
}

function payload(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return { lines: [itemLine()], promoCode: 'HIKA10', useBalance: false, ...overrides };
}

function ids(count: number): string[] {
  return Array.from({ length: count }, (_, index) => `id${String(index)}`);
}

function flavors(count: number): Record<string, number> {
  return Object.fromEntries(ids(count).map((id) => [id, 1]));
}

function picks(count: number): Record<string, unknown>[] {
  return ids(count).map((itemId) => ({ itemId, size: null }));
}

function itemLines(count: number): Record<string, unknown>[] {
  return ids(count).map((key) => itemLine({ key }));
}

function isAccepted(data: unknown): boolean {
  return parseCartRequest(data).ok;
}

describe('parseCartRequest', () => {
  describe('valid payloads', () => {
    test('should return the typed request when the payload has a valid item line', () => {
      const data = payload();

      const result = parseCartRequest(data);

      expect(result).toEqual({
        ok: true,
        value: {
          lines: [
            {
              key: 'item-1',
              type: 'item',
              itemId: 'pizza_margherita',
              size: 'medium',
              addonIds: ['extra-cheese'],
              flavors: { nutella: 2 },
              qty: 2,
              unitPrice: 185,
            },
          ],
          promoCode: 'HIKA10',
          useBalance: false,
          areaId: null,
        },
      });
    });

    test('should return the typed request when the payload has a valid meal line', () => {
      const data = payload({ lines: [mealLine()], promoCode: null, useBalance: true });

      const result = parseCartRequest(data);

      expect(result).toEqual({
        ok: true,
        value: {
          lines: [
            {
              key: 'meal-1',
              type: 'meal',
              mealId: 'family_meal',
              picks: [
                { itemId: 'pizza_ranch', size: 'large' },
                { itemId: 'cola', size: null },
              ],
              qty: 1,
              unitPrice: 450,
            },
          ],
          promoCode: null,
          useBalance: true,
          areaId: null,
        },
      });
    });

    test('should keep the lines in the request order when item and meal lines are mixed', () => {
      const data = payload({ lines: [mealLine(), itemLine()] });

      const result = parseCartRequest(data);

      expect(result.ok && result.value.lines.map((line) => line.key)).toEqual(['meal-1', 'item-1']);
    });

    test('should keep the promo code as sent when it has spaces and lower case', () => {
      const data = payload({ promoCode: ' hika10 ' });

      const result = parseCartRequest(data);

      expect(result.ok && result.value.promoCode).toBe(' hika10 ');
    });

    test('should accept the item line when size is null and add-ons and flavors are empty', () => {
      const data = payload({ lines: [itemLine({ size: null, addonIds: [], flavors: {} })] });

      expect(isAccepted(data)).toBe(true);
    });

    test('should keep a flavor id as an own key when the id is __proto__', () => {
      const protoFlavors = JSON.parse('{"__proto__": 3}') as unknown;
      const data = payload({ lines: [itemLine({ flavors: protoFlavors })] });

      const result = parseCartRequest(data);

      const parsed = result.ok ? result.value.lines[0] : null;
      expect(parsed?.type === 'item' && Object.entries(parsed.flavors)).toEqual([['__proto__', 3]]);
    });
  });

  describe('limits at the edge', () => {
    test.each([
      ['1 line', { lines: itemLines(1) }],
      ['50 lines', { lines: itemLines(50) }],
      ['a 1-character key', { lines: [itemLine({ key: 'k' })] }],
      ['a 1000-character key', { lines: [itemLine({ key: 'k'.repeat(1000) })] }],
      ['a 100-character id', { lines: [itemLine({ itemId: 'a'.repeat(100) })] }],
      ['qty 1', { lines: [itemLine({ qty: 1 })] }],
      ['qty 20', { lines: [itemLine({ qty: 20 })] }],
      ['unitPrice 0', { lines: [itemLine({ unitPrice: 0 })] }],
      ['unitPrice 100000', { lines: [itemLine({ unitPrice: 100_000 })] }],
      ['20 add-ons', { lines: [itemLine({ addonIds: ids(20) })] }],
      ['10 flavors', { lines: [itemLine({ flavors: flavors(10) })] }],
      ['a flavor count of 1', { lines: [itemLine({ flavors: { nutella: 1 } })] }],
      ['a flavor count of 20', { lines: [itemLine({ flavors: { nutella: 20 } })] }],
      ['1 meal pick', { lines: [mealLine({ picks: picks(1) })] }],
      ['10 meal picks', { lines: [mealLine({ picks: picks(10) })] }],
      ['a 1-character promo code', { promoCode: 'A' }],
      ['a 30-character promo code', { promoCode: 'A'.repeat(30) }],
    ])('should accept the payload when it has %s', (_, overrides) => {
      const data = payload(overrides);

      expect(isAccepted(data)).toBe(true);
    });
  });

  describe('limits one past the edge', () => {
    test.each([
      ['no lines', { lines: [] }],
      ['51 lines', { lines: itemLines(51) }],
      ['an empty key', { lines: [itemLine({ key: '' })] }],
      ['a 1001-character key', { lines: [itemLine({ key: 'k'.repeat(1001) })] }],
      ['an empty id', { lines: [itemLine({ itemId: '' })] }],
      ['a 101-character id', { lines: [itemLine({ itemId: 'a'.repeat(101) })] }],
      ['qty 0', { lines: [itemLine({ qty: 0 })] }],
      ['qty 21', { lines: [itemLine({ qty: 21 })] }],
      ['a fractional qty', { lines: [itemLine({ qty: 1.5 })] }],
      ['unitPrice -1', { lines: [itemLine({ unitPrice: -1 })] }],
      ['unitPrice 100001', { lines: [itemLine({ unitPrice: 100_001 })] }],
      ['21 add-ons', { lines: [itemLine({ addonIds: ids(21) })] }],
      ['11 flavors', { lines: [itemLine({ flavors: flavors(11) })] }],
      ['a flavor count of 0', { lines: [itemLine({ flavors: { nutella: 0 } })] }],
      ['a flavor count of 21', { lines: [itemLine({ flavors: { nutella: 21 } })] }],
      ['no meal picks', { lines: [mealLine({ picks: [] })] }],
      ['11 meal picks', { lines: [mealLine({ picks: picks(11) })] }],
      ['a 31-character promo code', { promoCode: 'A'.repeat(31) }],
    ])('should refuse the payload when it has %s', (_, overrides) => {
      const data = payload(overrides);

      expect(parseCartRequest(data)).toEqual({ ok: false });
    });
  });

  describe('refused payloads', () => {
    test('should refuse the payload when two lines share a key', () => {
      const data = payload({ lines: [itemLine({ key: 'same' }), mealLine({ key: 'same' })] });

      expect(parseCartRequest(data)).toEqual({ ok: false });
    });

    test('should refuse the payload when an add-on id is repeated', () => {
      const data = payload({ lines: [itemLine({ addonIds: ['extra-cheese', 'extra-cheese'] })] });

      expect(parseCartRequest(data)).toEqual({ ok: false });
    });

    test.each([
      ['the item id', [itemLine({ itemId: 'menu_items/pizza' })]],
      ['an add-on id', [itemLine({ addonIds: ['addons/cheese'] })]],
      ['a flavor id', [itemLine({ flavors: { 'flavors/nutella': 1 } })]],
      ['the meal id', [mealLine({ mealId: 'meals/family' })]],
      ['a meal pick item id', [mealLine({ picks: [{ itemId: 'menu_items/cola', size: null }] })]],
    ])('should refuse the payload when %s has a slash', (_, lines) => {
      const data = payload({ lines });

      expect(parseCartRequest(data)).toEqual({ ok: false });
    });

    test('should refuse the payload when a line type is unknown', () => {
      const data = payload({ lines: [itemLine({ type: 'offer' })] });

      expect(parseCartRequest(data)).toEqual({ ok: false });
    });

    test.each([
      ['an item line', [itemLine({ note: 'x' })]],
      ['a meal line', [mealLine({ itemId: 'pizza_ranch' })]],
      ['a meal pick', [mealLine({ picks: [{ itemId: 'cola', size: null, qty: 1 }] })]],
    ])('should refuse the payload when %s has an unknown key', (_, lines) => {
      const data = payload({ lines });

      expect(parseCartRequest(data)).toEqual({ ok: false });
    });

    test.each([
      ['an item line', [itemLine({ note: null })]],
      ['a meal line', [mealLine({ note: null })]],
    ])('should refuse the payload when %s has a null note', (_, lines) => {
      const data = payload({ lines });

      expect(parseCartRequest(data)).toEqual({ ok: false });
    });

    test('should refuse the payload when it has an unknown key', () => {
      const data = payload({ total: 0 });

      expect(parseCartRequest(data)).toEqual({ ok: false });
    });

    test.each([
      ['an item line has no size key', [itemLine({ size: undefined })]],
      ['an item line has no flavors key', [itemLine({ flavors: undefined })]],
      ['a meal pick has no size key', [mealLine({ picks: [{ itemId: 'cola' }] })]],
    ])('should refuse the payload when %s', (_, lines) => {
      const data = payload({ lines: lines.map((line) => JSON.parse(JSON.stringify(line)) as unknown) });

      expect(parseCartRequest(data)).toEqual({ ok: false });
    });

    test('should refuse the payload when a size is not small medium or large', () => {
      const data = payload({ lines: [itemLine({ size: 'xl' })] });

      expect(parseCartRequest(data)).toEqual({ ok: false });
    });

    test('should refuse the payload when useBalance is missing', () => {
      const data = payload();
      delete data.useBalance;

      expect(parseCartRequest(data)).toEqual({ ok: false });
    });
  });

  describe('promoCode', () => {
    test('should return a null code when promoCode is null', () => {
      const data = payload({ promoCode: null });

      const result = parseCartRequest(data);

      expect(result.ok && result.value.promoCode).toBeNull();
    });

    test('should return a null code when promoCode is absent', () => {
      const data = payload();
      delete data.promoCode;

      const result = parseCartRequest(data);

      expect(result.ok && result.value.promoCode).toBeNull();
    });

    test('should refuse the payload when promoCode is an empty string', () => {
      const data = payload({ promoCode: '' });

      expect(parseCartRequest(data)).toEqual({ ok: false });
    });
  });

  describe('areaId', () => {
    test('should return the area id when areaId is valid', () => {
      const data = payload({ areaId: 'kafr-shubra_1' });

      const result = parseCartRequest(data);

      expect(result.ok && result.value.areaId).toBe('kafr-shubra_1');
    });

    test('should return a null area when areaId is null', () => {
      const data = payload({ areaId: null });

      const result = parseCartRequest(data);

      expect(result.ok && result.value.areaId).toBeNull();
    });

    test('should return a null area when areaId is absent', () => {
      const data = payload();

      const result = parseCartRequest(data);

      expect(result.ok && result.value.areaId).toBeNull();
    });

    test.each([
      ['an empty string', ''],
      ['a string with a slash', 'delivery_areas/kafr-shubra'],
      ['a number', 7],
    ])('should refuse the payload when areaId is %s', (_, areaId) => {
      const data = payload({ areaId });

      expect(parseCartRequest(data)).toEqual({ ok: false });
    });
  });

  describe('non-object payloads', () => {
    test.each([null, undefined, 'cart', 42, true, [payload()]])(
      'should refuse the payload when it is %j',
      (data) => {
        expect(parseCartRequest(data)).toEqual({ ok: false });
      },
    );
  });
});

describe('parseLines', () => {
  describe('without notes', () => {
    test('should return the cart lines when no line has a note', () => {
      const result = parseLines([itemLine(), mealLine()]);

      expect(result?.map((line) => line.key)).toEqual(['item-1', 'meal-1']);
    });

    test('should refuse the lines when a line has a note', () => {
      expect(parseLines([itemLine({ note: 'بدون بصل' })])).toBeNull();
    });
  });

  describe('with notes', () => {
    test('should return the item line with its note when the note is set', () => {
      const result = parseLines([itemLine({ note: 'بدون بصل' })], true);

      expect(result).toEqual([
        {
          key: 'item-1',
          type: 'item',
          itemId: 'pizza_margherita',
          size: 'medium',
          addonIds: ['extra-cheese'],
          flavors: { nutella: 2 },
          qty: 2,
          unitPrice: 185,
          note: 'بدون بصل',
        },
      ]);
    });

    test('should return the meal line with its note when the note is set', () => {
      const result = parseLines([mealLine({ note: 'الكولا ساقعة' })], true);

      expect(result?.[0]).toEqual({ ...mealLine(), note: 'الكولا ساقعة' });
    });

    test('should return a null note when the note is null', () => {
      const result = parseLines([itemLine({ note: null })], true);

      expect(result?.[0]?.note).toBeNull();
    });

    test('should return the cleaned note when the note has extra spaces and hidden characters', () => {
      const result = parseLines([itemLine({ note: '  بدون\u200B   بصل \n' })], true);

      expect(result?.[0]?.note).toBe('بدون بصل');
    });

    test.each([
      ['empty', ''],
      ['spaces only', '   '],
      ['line breaks and hidden characters only', '\n\u200B\t'],
    ])('should return a null note when the note is %s', (_, note) => {
      const result = parseLines([itemLine({ note })], true);

      expect(result?.[0]?.note).toBeNull();
    });

    test('should accept the note when it has 500 characters', () => {
      const result = parseLines([itemLine({ note: 'ب'.repeat(500) })], true);

      expect(result?.[0]?.note).toHaveLength(500);
    });

    test('should accept the note when it has 500 characters once cleaned', () => {
      const result = parseLines([itemLine({ note: ` ${'ب'.repeat(500)} ` })], true);

      expect(result?.[0]?.note).toHaveLength(500);
    });

    test('should refuse the lines when the note has 501 characters', () => {
      expect(parseLines([itemLine({ note: 'ب'.repeat(501) })], true)).toBeNull();
    });

    test('should refuse the lines when the note has 251 emoji', () => {
      expect(parseLines([itemLine({ note: '🍕'.repeat(251) })], true)).toBeNull();
    });

    test('should refuse the lines when a line has no note key', () => {
      expect(parseLines([itemLine({ note: 'بدون بصل' }), mealLine()], true)).toBeNull();
    });

    test.each([
      ['a number', 7],
      ['a list', ['بدون بصل']],
    ])('should refuse the lines when the note is %s', (_, note) => {
      expect(parseLines([itemLine({ note })], true)).toBeNull();
    });

    test('should refuse the lines when a noted line has an unknown key', () => {
      expect(parseLines([itemLine({ note: null, comment: 'x' })], true)).toBeNull();
    });

    test('should refuse the lines when two noted lines share a key', () => {
      const lines = [itemLine({ key: 'same', note: null }), mealLine({ key: 'same', note: null })];

      expect(parseLines(lines, true)).toBeNull();
    });
  });
});
