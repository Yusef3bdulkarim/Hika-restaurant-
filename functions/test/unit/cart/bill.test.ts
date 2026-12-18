import { describe, expect, test } from 'vitest';

import { billedSubtotal, buildBill } from '../../../src/cart/bill.js';
import type { BillInput, PricedLine } from '../../../src/cart/bill.js';
import type { Loyalty } from '../../../src/cart/config-docs.js';

const loyalty: Loyalty = { pointsPaused: false, pointsPerPound: 20, minBalanceUse: 50, bronzeRate: 3 };

function item(key: string, unitPrice: number, qty = 1, offerSaving = 0): PricedLine {
  return { key, qty, type: 'item', price: { status: 'ok', unitPrice, oldUnitPrice: null, offerSaving } };
}

function meal(key: string, unitPrice: number, qty = 1): PricedLine {
  return { key, qty, type: 'meal', price: { status: 'ok', unitPrice, oldUnitPrice: null, outItemId: null } };
}

function input(overrides: Partial<BillInput> = {}): BillInput {
  return {
    lines: [item('a', 445)],
    code: null,
    freeDelivery: null,
    loyalty,
    balance: 0,
    useBalance: false,
    ...overrides,
  };
}

// One line of each status, billed: 100 × 2 + 50 = 250.
const mixedLines: PricedLine[] = [
  { key: 'ok', qty: 2, type: 'item', price: { status: 'ok', unitPrice: 100, oldUnitPrice: null, offerSaving: 20 } },
  {
    key: 'changed',
    qty: 1,
    type: 'meal',
    price: { status: 'priceChanged', unitPrice: 50, oldUnitPrice: 45, outItemId: null },
  },
  { key: 'soldOut', qty: 3, type: 'item', price: { status: 'soldOut', unitPrice: 70, oldUnitPrice: null, offerSaving: 15 } },
  {
    key: 'partOut',
    qty: 1,
    type: 'meal',
    price: { status: 'mealPartOut', unitPrice: 60, oldUnitPrice: null, outItemId: 'cola' },
  },
  { key: 'removed', qty: 1, type: 'item', price: { status: 'removed', unitPrice: null, oldUnitPrice: null, offerSaving: 0 } },
];

const sortedKeys = (value: object): string[] => Object.keys(value).sort();

describe('billedSubtotal', () => {
  test('should sum unit price times qty of ok and priceChanged lines only when every status is in the cart', () => {
    expect(billedSubtotal(mixedLines)).toBe(250);
  });

  test('should be 0 when no line is billed', () => {
    expect(billedSubtotal(mixedLines.slice(2))).toBe(0);
  });
});

describe('buildBill', () => {
  describe('lines', () => {
    test('should bill only ok and priceChanged lines when every status is in the cart', () => {
      expect(buildBill(input({ lines: mixedLines })).subtotal).toBe(250);
    });

    test('should return every line in the request order with its status fields when every status is in the cart', () => {
      expect(buildBill(input({ lines: mixedLines })).lines).toEqual([
        { key: 'ok', status: 'ok', unitPrice: 100, oldUnitPrice: null, outItemId: null },
        { key: 'changed', status: 'priceChanged', unitPrice: 50, oldUnitPrice: 45, outItemId: null },
        { key: 'soldOut', status: 'soldOut', unitPrice: 70, oldUnitPrice: null, outItemId: null },
        { key: 'partOut', status: 'mealPartOut', unitPrice: 60, oldUnitPrice: null, outItemId: 'cola' },
        { key: 'removed', status: 'removed', unitPrice: null, oldUnitPrice: null, outItemId: null },
      ]);
    });

    test('should give a zero bill when the cart has no lines', () => {
      const bill = buildBill(input({ lines: [] }));

      expect([bill.lines, bill.subtotal, bill.points, bill.total]).toEqual([[], 0, null, 0]);
    });
  });

  describe('points', () => {
    test.each([
      [445, 260, 13],
      [80, 40, 2],
      [240, 140, 7],
      [985, 580, 29],
    ])('should give the design numbers when the subtotal is %i', (subtotal, points, value) => {
      expect(buildBill(input({ lines: [item('a', subtotal)] })).points).toEqual({ points, value });
    });

    test('should be null when points are paused', () => {
      expect(buildBill(input({ loyalty: { ...loyalty, pointsPaused: true } })).points).toBeNull();
    });

    test('should be null when the value rounds down to 0', () => {
      expect(buildBill(input({ lines: [item('a', 33)] })).points).toBeNull();
    });

    test('should use the subtotal before the code when a code is applied', () => {
      const code = { code: 'HIKA', state: 'applied', discount: 100 } as const;

      expect(buildBill(input({ code })).points).toEqual({ points: 260, value: 13 });
    });
  });

  describe('code', () => {
    test('should be null when no code was sent', () => {
      expect(buildBill(input()).code).toBeNull();
    });

    test('should take the discount off the total when the code is applied', () => {
      const bill = buildBill(input({ code: { code: 'HIKA', state: 'applied', discount: 45 } }));

      expect([bill.code, bill.total]).toEqual([{ code: 'HIKA', state: 'applied', discount: 45 }, 400]);
    });

    test('should take nothing off and leave the code out of savings when the code is below its minimum', () => {
      const lines = [item('a', 200, 1, 30)];
      const code = { code: 'HIKA', state: 'belowMin', minOrder: 300, left: 100 } as const;

      const bill = buildBill(input({ lines, code }));

      expect([bill.code, bill.total, bill.savings]).toEqual([code, 200, 30]);
    });

    test('should return endsAt as an ISO 8601 string when the code is expired', () => {
      const code = { code: 'HIKA', state: 'expired', endsAt: new Date('2026-12-31T00:00:00Z') } as const;

      expect(buildBill(input({ code })).code).toEqual({
        code: 'HIKA',
        state: 'expired',
        endsAt: '2026-12-31T00:00:00.000Z',
      });
    });

    test.each([['notFound'], ['used']] as const)('should pass the code through when it is %s', (state) => {
      const bill = buildBill(input({ code: { code: 'HIKA', state } }));

      expect([bill.code, bill.total]).toEqual([{ code: 'HIKA', state }, 445]);
    });
  });

  describe('freeDelivery', () => {
    test('should be null when free delivery is off', () => {
      expect(buildBill(input()).freeDelivery).toBeNull();
    });

    test('should give what is left after the code when the order is below the minimum', () => {
      const code = { code: 'HIKA', state: 'applied', discount: 50 } as const;

      const bill = buildBill(input({ lines: [item('a', 300)], code, freeDelivery: { minOrder: 300 } }));

      expect(bill.freeDelivery).toEqual({ minOrder: 300, left: 50 });
    });

    test('should give 0 left when the order after the code reaches the minimum', () => {
      const code = { code: 'HIKA', state: 'applied', discount: 45 } as const;

      expect(buildBill(input({ code, freeDelivery: { minOrder: 400 } })).freeDelivery).toEqual({
        minOrder: 400,
        left: 0,
      });
    });
  });

  describe('balance', () => {
    test('should be null when the user has no balance', () => {
      expect(buildBill(input({ balance: 0, useBalance: true })).balance).toBeNull();
    });

    test('should apply nothing when the switch is off', () => {
      const bill = buildBill(input({ balance: 100 }));

      expect([bill.balance, bill.total]).toEqual([{ available: 100, minUse: 50, applied: 0, left: 100 }, 445]);
    });

    test('should apply nothing when the balance is below the minimum', () => {
      const bill = buildBill(input({ balance: 49, useBalance: true }));

      expect([bill.balance, bill.total]).toEqual([{ available: 49, minUse: 50, applied: 0, left: 49 }, 445]);
    });

    test('should apply all of it when the balance is exactly the minimum', () => {
      const bill = buildBill(input({ balance: 50, useBalance: true }));

      expect([bill.balance, bill.total]).toEqual([{ available: 50, minUse: 50, applied: 50, left: 0 }, 395]);
    });

    test('should cap it at the items after the code when the balance is more', () => {
      const code = { code: 'HIKA', state: 'applied', discount: 20 } as const;

      const bill = buildBill(input({ lines: [item('a', 80)], code, balance: 100, useBalance: true }));

      expect([bill.balance, bill.total]).toEqual([{ available: 100, minUse: 50, applied: 60, left: 40 }, 0]);
    });
  });

  describe('savings', () => {
    test('should add the code discount and the billed item offers when there are both', () => {
      const code = { code: 'HIKA', state: 'applied', discount: 25 } as const;
      const changed: PricedLine = {
        key: 'b',
        qty: 1,
        type: 'item',
        price: { status: 'priceChanged', unitPrice: 90, oldUnitPrice: 100, offerSaving: 10 },
      };

      expect(buildBill(input({ lines: [...mixedLines, changed], code })).savings).toBe(25 + 20 * 2 + 10);
    });

    test('should add nothing for a meal when the cart has only meals', () => {
      expect(buildBill(input({ lines: [meal('a', 200, 2)] })).savings).toBe(0);
    });

    test('should not count the balance when the balance is applied', () => {
      const bill = buildBill(input({ lines: [item('a', 200, 1, 30)], balance: 100, useBalance: true }));

      expect([bill.savings, bill.total]).toEqual([30, 100]);
    });
  });

  describe('total', () => {
    test('should be the subtotal minus the code and the balance when both apply', () => {
      const code = { code: 'HIKA', state: 'applied', discount: 45 } as const;

      expect(buildBill(input({ code, balance: 100, useBalance: true })).total).toBe(300);
    });

    test('should never go below 0 when the discount is more than the subtotal', () => {
      const code = { code: 'HIKA', state: 'applied', discount: 500 } as const;

      const bill = buildBill(input({ code, balance: 100, useBalance: true }));

      expect([bill.total, bill.balance?.applied]).toEqual([0, 0]);
    });

    test('should leave the delivery fee null', () => {
      expect(buildBill(input()).deliveryFee).toBeNull();
    });
  });

  describe('shape', () => {
    const responseKeys = [
      'balance',
      'code',
      'deliveryFee',
      'freeDelivery',
      'lines',
      'points',
      'savings',
      'subtotal',
      'total',
    ];

    test('should have every field as null when nothing is on', () => {
      const bill = buildBill(input({ lines: [item('a', 10)], loyalty: { ...loyalty, pointsPaused: true } }));

      expect(sortedKeys(bill)).toEqual(responseKeys);
      expect([bill.code, bill.freeDelivery, bill.balance, bill.points, bill.deliveryFee]).toEqual([
        null,
        null,
        null,
        null,
        null,
      ]);
    });

    test('should have every field of every nested object when everything is on', () => {
      const bill = buildBill(
        input({
          lines: mixedLines,
          code: { code: 'HIKA', state: 'applied', discount: 10 },
          freeDelivery: { minOrder: 300 },
          balance: 100,
          useBalance: true,
        }),
      );

      expect(sortedKeys(bill)).toEqual(responseKeys);
      for (const line of bill.lines) {
        expect(sortedKeys(line)).toEqual(['key', 'oldUnitPrice', 'outItemId', 'status', 'unitPrice']);
      }
      expect(sortedKeys(bill.code ?? {})).toEqual(['code', 'discount', 'state']);
      expect(sortedKeys(bill.freeDelivery ?? {})).toEqual(['left', 'minOrder']);
      expect(sortedKeys(bill.balance ?? {})).toEqual(['applied', 'available', 'left', 'minUse']);
      expect(sortedKeys(bill.points ?? {})).toEqual(['points', 'value']);
    });

    test('should leave the input lines unchanged when the bill is built', () => {
      const lines = structuredClone(mixedLines);

      buildBill(input({ lines, balance: 100, useBalance: true }));

      expect(lines).toEqual(mixedLines);
    });
  });
});
