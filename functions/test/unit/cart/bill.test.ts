import { readFileSync } from 'node:fs';

import { describe, expect, test } from 'vitest';

import { billedSubtotal, buildBill } from '../../../src/cart/bill.js';
import type { Bill, BillCodeRule, BillInput, PricedLine } from '../../../src/cart/bill.js';
import type { Loyalty } from '../../../src/cart/config-docs.js';
import { checkCode, type CodeCheck, type PromoRule } from '../../../src/cart/promo.js';
import type { DeliveryArea } from '../../../src/core/delivery-area.js';

const loyalty: Loyalty = { pointsPaused: false, pointsPerPound: 20, minBalanceUse: 50, bronzeRate: 3 };

function item(key: string, unitPrice: number, qty = 1, offerSaving = 0): PricedLine {
  return { key, qty, type: 'item', price: { status: 'ok', unitPrice, oldUnitPrice: null, offerSaving } };
}

function meal(key: string, unitPrice: number, qty = 1): PricedLine {
  return { key, qty, type: 'meal', price: { status: 'ok', unitPrice, oldUnitPrice: null, outItemId: null } };
}

// 20 % with no limits, to the end of the year.
const percentRule: PromoRule = {
  value: { type: 'percent', percent: 20, maxDiscount: null },
  minOrder: null,
  endsAt: new Date('2026-12-31T00:00:00Z'),
};

function applied(discount: number, rule: PromoRule = percentRule): CodeCheck {
  return { code: 'HIKA', state: 'applied', discount, rule };
}

function belowMin(minOrder: number, left: number): CodeCheck {
  return { code: 'HIKA', state: 'belowMin', minOrder, left, rule: { ...percentRule, minOrder } };
}

function input(overrides: Partial<BillInput> = {}): BillInput {
  return {
    lines: [item('a', 445)],
    code: null,
    freeDelivery: null,
    loyalty,
    balance: 0,
    useBalance: false,
    delivery: null,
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

// One case of the file the app runs too (test/features/cart/domain/utils/local_bill_test.dart).
interface BillCase {
  name: string;
  input: {
    now: string;
    lines: PricedLine[];
    // `rule` is null when there is no such code.
    code: { code: string; rule: BillCodeRule | null; used: boolean } | null;
    freeDeliveryMinOrder: number | null;
    loyalty: Loyalty;
    balance: number;
    useBalance: boolean;
    // `area` is null when it is no longer there.
    delivery: { areaId: string; area: Pick<DeliveryArea, 'open' | 'fee'> | null } | null;
  };
  bill: Bill;
}

const billCases = JSON.parse(
  readFileSync(new URL('../../fixtures/bill-cases.json', import.meta.url), 'utf8'),
) as BillCase[];

// The bill as the handler makes it: the code is checked on the billed subtotal.
function billOf({ now, lines, code, freeDeliveryMinOrder, delivery, ...rest }: BillCase['input']): Bill {
  return buildBill({
    ...rest,
    lines,
    code:
      code === null
        ? null
        : checkCode({
            code: code.code,
            doc: code.rule === null ? undefined : codeDoc(code.rule),
            redeemed: code.used,
            subtotal: billedSubtotal(lines),
            now: new Date(now),
          }),
    freeDelivery: freeDeliveryMinOrder === null ? null : { minOrder: freeDeliveryMinOrder },
    delivery:
      delivery === null
        ? null
        : {
            areaId: delivery.areaId,
            area: delivery.area === null ? null : { id: delivery.areaId, name: 'وسط البلد', minutes: 30, ...delivery.area },
          },
  });
}

function codeDoc({ endsAt, ...rule }: BillCodeRule): object {
  return { ...rule, public: true, active: true, endsAt: { toDate: () => new Date(endsAt) } };
}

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
  describe('the cases shared with the app', () => {
    test.each(billCases)('should give the bill of the file when the case is: $name', ({ input: caseInput, bill }) => {
      expect(billOf(caseInput)).toStrictEqual(bill);
    });
  });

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
      const code = applied(100);

      expect(buildBill(input({ code })).points).toEqual({ points: 260, value: 13 });
    });
  });

  describe('earn', () => {
    test('should give the bronze rate and the points of a pound when points are on', () => {
      expect(buildBill(input()).earn).toEqual({ rate: 3, pointsPerPound: 20 });
    });

    test('should be null when points are paused', () => {
      expect(buildBill(input({ loyalty: { ...loyalty, pointsPaused: true } })).earn).toBeNull();
    });

    test('should still give the rate when the points round down to none', () => {
      expect(buildBill(input({ lines: [item('a', 33)] })).earn).toEqual({ rate: 3, pointsPerPound: 20 });
    });
  });

  describe('code', () => {
    test('should be null when no code was sent', () => {
      expect(buildBill(input()).code).toBeNull();
    });

    test('should take the discount off the total when the code is applied', () => {
      const bill = buildBill(input({ code: applied(45) }));

      expect([bill.code, bill.total]).toEqual([{ code: 'HIKA', state: 'applied', discount: 45 }, 400]);
    });

    test('should take nothing off and leave the code out of savings when the code is below its minimum', () => {
      const lines = [item('a', 200, 1, 30)];

      const bill = buildBill(input({ lines, code: belowMin(300, 100) }));

      expect([bill.code, bill.total, bill.savings]).toEqual([
        { code: 'HIKA', state: 'belowMin', minOrder: 300, left: 100 },
        200,
        30,
      ]);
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

  describe('codeRule', () => {
    test('should give the percent and both limits when a percent code has them', () => {
      const code = applied(45, {
        ...percentRule,
        value: { type: 'percent', percent: 20, maxDiscount: 45 },
        minOrder: 200,
      });

      expect(buildBill(input({ code })).codeRule).toEqual({
        type: 'percent',
        value: 20,
        maxDiscount: 45,
        minOrder: 200,
        endsAt: '2026-12-31T00:00:00.000Z',
      });
    });

    test('should give null limits when a percent code has none', () => {
      expect(buildBill(input({ code: applied(89) })).codeRule).toEqual({
        type: 'percent',
        value: 20,
        maxDiscount: null,
        minOrder: null,
        endsAt: '2026-12-31T00:00:00.000Z',
      });
    });

    test('should give the amount and no maxDiscount when the code is an amount off', () => {
      const code = applied(50, { ...percentRule, value: { type: 'amount', amount: 50 }, minOrder: 200 });

      expect(buildBill(input({ code })).codeRule).toEqual({
        type: 'amount',
        value: 50,
        maxDiscount: null,
        minOrder: 200,
        endsAt: '2026-12-31T00:00:00.000Z',
      });
    });

    test('should give the rule when the code is below its minimum', () => {
      expect(buildBill(input({ code: belowMin(500, 55) })).codeRule).toEqual({
        type: 'percent',
        value: 20,
        maxDiscount: null,
        minOrder: 500,
        endsAt: '2026-12-31T00:00:00.000Z',
      });
    });

    test.each<[string, CodeCheck | null]>([
      ['not sent', null],
      ['not found', { code: 'HIKA', state: 'notFound' }],
      ['expired', { code: 'HIKA', state: 'expired', endsAt: new Date('2026-12-01T00:00:00Z') }],
      ['used', { code: 'HIKA', state: 'used' }],
    ])('should be null when the code is %s', (_, code) => {
      expect(buildBill(input({ code })).codeRule).toBeNull();
    });
  });

  describe('freeDelivery', () => {
    test('should be null when free delivery is off', () => {
      expect(buildBill(input()).freeDelivery).toBeNull();
    });

    test('should give what is left after the code when the order is below the minimum', () => {
      const code = applied(50);

      const bill = buildBill(input({ lines: [item('a', 300)], code, freeDelivery: { minOrder: 300 } }));

      expect(bill.freeDelivery).toEqual({ minOrder: 300, left: 50 });
    });

    test('should give 0 left when the order after the code reaches the minimum', () => {
      const code = applied(45);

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
      const code = applied(20);

      const bill = buildBill(input({ lines: [item('a', 80)], code, balance: 100, useBalance: true }));

      expect([bill.balance, bill.total]).toEqual([{ available: 100, minUse: 50, applied: 60, left: 40 }, 0]);
    });
  });

  describe('savings', () => {
    test('should add the code discount and the billed item offers when there are both', () => {
      const code = applied(25);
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
      const code = applied(45);

      expect(buildBill(input({ code, balance: 100, useBalance: true })).total).toBe(300);
    });

    test('should never go below 0 when the discount is more than the subtotal', () => {
      const code = applied(500);

      const bill = buildBill(input({ code, balance: 100, useBalance: true }));

      expect([bill.total, bill.balance?.applied]).toEqual([0, 0]);
    });

    test('should leave the delivery fee null', () => {
      expect(buildBill(input()).deliveryFee).toBeNull();
    });
  });

  describe('delivery', () => {
    // The design numbers: free delivery from 470, code 50, balance 17.
    const code = applied(50);
    const area: DeliveryArea = { id: 'area-1', name: 'وسط البلد', fee: 25, minutes: 30, open: true };

    function designBill(subtotal: number, chosen: DeliveryArea | null, overrides: Partial<BillInput> = {}): Bill {
      return buildBill(
        input({
          lines: [item('a', subtotal)],
          code,
          freeDelivery: { minOrder: 470 },
          loyalty: { ...loyalty, minBalanceUse: 10 },
          balance: 17,
          useBalance: true,
          delivery: { areaId: 'area-1', area: chosen },
          ...overrides,
        }),
      );
    }

    test.each([
      [25, 403],
      [35, 413],
    ])('should add the fee to the total when the items are 445 and the fee is %i', (fee, total) => {
      const bill = designBill(445, { ...area, fee });

      expect(bill).toMatchObject({
        deliveryFee: fee,
        delivery: { areaId: 'area-1', state: 'ok', fee, free: false },
        freeDelivery: { minOrder: 470, left: 75 },
        savings: 50,
        total,
      });
    });

    test('should waive the fee and add it to the savings when the items are 565', () => {
      const bill = designBill(565, area);

      expect(bill).toMatchObject({
        deliveryFee: 0,
        delivery: { areaId: 'area-1', state: 'ok', fee: 25, free: true },
        freeDelivery: { minOrder: 470, left: 0 },
        savings: 75,
        total: 498,
      });
    });

    test.each([
      [519, 25],
      [520, 0],
    ])('should compare the items after the code with the offer minimum when they are %i', (subtotal, deliveryFee) => {
      expect(designBill(subtotal, area).deliveryFee).toBe(deliveryFee);
    });

    test.each([
      [445, 378],
      [565, 498],
    ])('should have no fee and no free delivery when the area is by phone and the items are %i', (subtotal, total) => {
      const bill = designBill(subtotal, { ...area, fee: null });

      expect(bill).toMatchObject({
        deliveryFee: null,
        delivery: { areaId: 'area-1', state: 'byPhone' },
        freeDelivery: null,
        savings: 50,
        total,
      });
    });

    test('should add the fee and ask for no minimum order when the items are only 80', () => {
      const bill = designBill(80, area, { code: null, balance: 0 });

      expect(bill.delivery).toEqual({ areaId: 'area-1', state: 'ok', fee: 25, free: false });
      expect(bill).toMatchObject({ deliveryFee: 25, total: 105 });
    });

    test.each([
      ['closed', { ...area, open: false }],
      ['missing', null],
    ])('should have no fee and keep freeDelivery when the area is %s', (state, chosen) => {
      const bill = designBill(445, chosen);

      expect(bill.delivery).toEqual({ areaId: 'area-1', state });
      expect(bill).toMatchObject({
        deliveryFee: null,
        freeDelivery: { minOrder: 470, left: 75 },
        savings: 50,
        total: 378,
      });
    });

    test('should add the fee when the free delivery offer is off', () => {
      const bill = designBill(565, area, { freeDelivery: null });

      expect(bill).toMatchObject({
        deliveryFee: 25,
        delivery: { free: false },
        freeDelivery: null,
        savings: 50,
        total: 523,
      });
    });

    test('should give the bill without delivery when no area was sent', () => {
      const bill = designBill(565, null, { delivery: null });

      expect(bill).toEqual({
        lines: [{ key: 'a', status: 'ok', unitPrice: 565, oldUnitPrice: null, outItemId: null }],
        subtotal: 565,
        code: { code: 'HIKA', state: 'applied', discount: 50 },
        codeRule: {
          type: 'percent',
          value: 20,
          maxDiscount: null,
          minOrder: null,
          endsAt: '2026-12-31T00:00:00.000Z',
        },
        freeDelivery: { minOrder: 470, left: 0 },
        balance: { available: 17, minUse: 10, applied: 17, left: 0 },
        points: { points: 320, value: 16 },
        earn: { rate: 3, pointsPerPound: 20 },
        deliveryFee: null,
        delivery: null,
        savings: 50,
        total: 498,
      });
    });

    test('should leave the fee to pay when the balance is more than the items after the code', () => {
      const bill = designBill(80, area, { balance: 100 });

      expect(bill.balance).toEqual({ available: 100, minUse: 10, applied: 30, left: 70 });
      expect(bill.total).toBe(25);
    });

    test('should not count the fee in the points when there is a fee', () => {
      // 3 % of 80 is 2, of 105 is 3.
      expect(designBill(80, area).points).toEqual({ points: 40, value: 2 });
    });

    test('should be the fee only when no line is billed', () => {
      const bill = designBill(0, area, { lines: mixedLines.slice(2), code: null });

      expect(bill).toMatchObject({ subtotal: 0, deliveryFee: 25, total: 25 });
    });
  });

  describe('shape', () => {
    const responseKeys = [
      'balance',
      'code',
      'codeRule',
      'delivery',
      'deliveryFee',
      'earn',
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
      expect([
        bill.code,
        bill.codeRule,
        bill.freeDelivery,
        bill.balance,
        bill.points,
        bill.earn,
        bill.deliveryFee,
        bill.delivery,
      ]).toEqual([null, null, null, null, null, null, null, null]);
    });

    test('should have every field of every nested object when everything is on', () => {
      const bill = buildBill(
        input({
          lines: mixedLines,
          code: applied(10),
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
      expect(sortedKeys(bill.codeRule ?? {})).toEqual(['endsAt', 'maxDiscount', 'minOrder', 'type', 'value']);
      expect(sortedKeys(bill.freeDelivery ?? {})).toEqual(['left', 'minOrder']);
      expect(sortedKeys(bill.balance ?? {})).toEqual(['applied', 'available', 'left', 'minUse']);
      expect(sortedKeys(bill.points ?? {})).toEqual(['points', 'value']);
      expect(sortedKeys(bill.earn ?? {})).toEqual(['pointsPerPound', 'rate']);
    });

    test('should leave the input lines unchanged when the bill is built', () => {
      const lines = structuredClone(mixedLines);

      buildBill(input({ lines, balance: 100, useBalance: true }));

      expect(lines).toEqual(mixedLines);
    });
  });
});
