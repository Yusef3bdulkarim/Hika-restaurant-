import { describe, expect, test } from 'vitest';

import { checkCode, normalizeCode, readPromoCode } from '../../../src/cart/promo.js';
import type { CodeCheckInput, PromoRule } from '../../../src/cart/promo.js';

const now = new Date('2026-12-18T12:00:00Z');
const endsAt = new Date('2026-12-31T00:00:00Z');

function timestamp(date: Date): { toDate(): Date } {
  return { toDate: () => date };
}

function percentDoc(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return { public: true, active: true, type: 'percent', value: 20, endsAt: timestamp(endsAt), ...overrides };
}

function amountDoc(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return percentDoc({ type: 'amount', value: 50, ...overrides });
}

function without(doc: Record<string, unknown>, key: string): Record<string, unknown> {
  return Object.fromEntries(Object.entries(doc).filter(([field]) => field !== key));
}

// The rules of `percentDoc` and `amountDoc` as they are.
const percentRule: PromoRule = { value: { type: 'percent', percent: 20, maxDiscount: null }, minOrder: null, endsAt };
const amountRule: PromoRule = { value: { type: 'amount', amount: 50 }, minOrder: null, endsAt };

function input(overrides: Partial<CodeCheckInput> = {}): CodeCheckInput {
  return { code: 'HIKA20', doc: percentDoc(), redeemed: false, subtotal: 400, now, ...overrides };
}

describe('normalizeCode', () => {
  test('should trim and upper-case when the code has spaces and lower case', () => {
    expect(normalizeCode(' hika20 ')).toBe('HIKA20');
  });

  test('should accept the code when it is 3 characters', () => {
    expect(normalizeCode('ab1')).toBe('AB1');
  });

  test('should accept the code when it is 20 characters', () => {
    expect(normalizeCode('a'.repeat(20))).toBe('A'.repeat(20));
  });

  test.each([
    ['2 characters', 'HI'],
    ['21 characters', 'A'.repeat(21)],
    ['Arabic letters', 'هيكا20'],
    ['a slash', 'HIKA/20'],
    ['a space inside', 'HIKA 20'],
    ['a dash', 'HIKA-20'],
    ['only spaces', '   '],
    ['a non-ASCII letter that upper-cases to ASCII', 'hıka20'],
  ])('should return null when the code has %s', (_, raw) => {
    expect(normalizeCode(raw)).toBeNull();
  });
});

describe('readPromoCode', () => {
  test('should read every field when a percent doc is full', () => {
    expect(readPromoCode(percentDoc({ maxDiscount: 50, minOrder: 200 }))).toEqual({
      active: true,
      value: { type: 'percent', percent: 20, maxDiscount: 50 },
      minOrder: 200,
      endsAt,
    });
  });

  test('should read an amount off when the type is amount', () => {
    expect(readPromoCode(amountDoc())).toEqual({
      active: true,
      value: { type: 'amount', amount: 50 },
      minOrder: null,
      endsAt,
    });
  });

  test('should leave the limits null when they are absent', () => {
    expect(readPromoCode(percentDoc())?.value).toEqual({ type: 'percent', percent: 20, maxDiscount: null });
  });

  test('should leave the limits null when they are null', () => {
    const promo = readPromoCode(percentDoc({ maxDiscount: null, minOrder: null }));

    expect([promo?.value, promo?.minOrder]).toEqual([{ type: 'percent', percent: 20, maxDiscount: null }, null]);
  });

  test('should read a private inactive code when its fields are valid', () => {
    expect(readPromoCode(percentDoc({ public: false, active: false }))?.active).toBe(false);
  });

  test('should ignore maxDiscount when the type is amount', () => {
    expect(readPromoCode(amountDoc({ maxDiscount: 'bad' }))?.value).toEqual({ type: 'amount', amount: 50 });
  });

  test.each([1, 99])('should accept the percent when it is %i', (percent) => {
    expect(readPromoCode(percentDoc({ value: percent }))?.value).toEqual({
      type: 'percent',
      percent,
      maxDiscount: null,
    });
  });

  test('should accept a whole double when the value is 20.0', () => {
    expect(readPromoCode(percentDoc({ value: 20.0 }))).not.toBeNull();
  });

  test('should accept amounts of 1 when they are the lowest allowed', () => {
    const promo = readPromoCode(amountDoc({ value: 1, minOrder: 1 }));

    expect([promo?.value, promo?.minOrder]).toEqual([{ type: 'amount', amount: 1 }, 1]);
  });

  test.each([
    ['the type is unknown', percentDoc({ type: 'gift' })],
    ['the type is missing', without(percentDoc(), 'type')],
    ['the percent is 0', percentDoc({ value: 0 })],
    ['the percent is 100', percentDoc({ value: 100 })],
    ['the percent is negative', percentDoc({ value: -5 })],
    ['the percent is a fraction', percentDoc({ value: 12.5 })],
    ['the amount is 0', amountDoc({ value: 0 })],
    ['the amount is negative', amountDoc({ value: -50 })],
    ['the amount is a fraction', amountDoc({ value: 50.5 })],
    ['value is missing', without(percentDoc(), 'value')],
    ['value is a string', percentDoc({ value: '20' })],
    ['maxDiscount is 0', percentDoc({ maxDiscount: 0 })],
    ['maxDiscount is negative', percentDoc({ maxDiscount: -1 })],
    ['maxDiscount is a fraction', percentDoc({ maxDiscount: 50.5 })],
    ['minOrder is 0', percentDoc({ minOrder: 0 })],
    ['minOrder is negative', percentDoc({ minOrder: -1 })],
    ['minOrder is a fraction', percentDoc({ minOrder: 200.5 })],
    ['minOrder is a string', percentDoc({ minOrder: '200' })],
    ['endsAt is missing', without(percentDoc(), 'endsAt')],
    ['endsAt is a string', percentDoc({ endsAt: '2026-12-31' })],
    ['endsAt is an invalid date', percentDoc({ endsAt: timestamp(new Date(Number.NaN)) })],
    ['active is missing', without(percentDoc(), 'active')],
    ['active is a string', percentDoc({ active: 'true' })],
    ['public is missing', without(percentDoc(), 'public')],
    ['public is a number', percentDoc({ public: 1 })],
    ['the doc is not a map', ['HIKA20']],
    ['the doc is null', null],
  ])('should return null when %s', (_, data) => {
    expect(readPromoCode(data)).toBeNull();
  });
});

describe('checkCode', () => {
  test('should return notFound when the doc is missing', () => {
    expect(checkCode(input({ doc: undefined }))).toEqual({ code: 'HIKA20', state: 'notFound' });
  });

  test('should return notFound when the code is not active', () => {
    expect(checkCode(input({ doc: percentDoc({ active: false }) }))).toEqual({ code: 'HIKA20', state: 'notFound' });
  });

  test('should return notFound when the doc is bad', () => {
    expect(checkCode(input({ doc: percentDoc({ value: 100 }) }))).toEqual({ code: 'HIKA20', state: 'notFound' });
  });

  test('should apply a private code when it is active', () => {
    expect(checkCode(input({ doc: percentDoc({ public: false }) }))).toEqual({
      code: 'HIKA20',
      state: 'applied',
      discount: 80,
      rule: percentRule,
    });
  });

  test('should return expired when now is exactly endsAt', () => {
    expect(checkCode(input({ now: endsAt }))).toEqual({ code: 'HIKA20', state: 'expired', endsAt });
  });

  test('should apply the code when now is 1 ms before endsAt', () => {
    expect(checkCode(input({ now: new Date(endsAt.getTime() - 1) })).state).toBe('applied');
  });

  test('should return used when the code was redeemed', () => {
    expect(checkCode(input({ redeemed: true }))).toEqual({ code: 'HIKA20', state: 'used' });
  });

  test('should return belowMin with what is left when the subtotal is below minOrder', () => {
    expect(checkCode(input({ doc: percentDoc({ minOrder: 200 }), subtotal: 150 }))).toEqual({
      code: 'HIKA20',
      state: 'belowMin',
      minOrder: 200,
      left: 50,
      rule: { ...percentRule, minOrder: 200 },
    });
  });

  test('should return belowMin with 1 left when the subtotal is 1 below minOrder', () => {
    expect(checkCode(input({ doc: percentDoc({ minOrder: 200 }), subtotal: 199 }))).toEqual({
      code: 'HIKA20',
      state: 'belowMin',
      minOrder: 200,
      left: 1,
      rule: { ...percentRule, minOrder: 200 },
    });
  });

  test('should keep both limits in the rule when the doc has maxDiscount and minOrder', () => {
    expect(checkCode(input({ doc: percentDoc({ maxDiscount: 50, minOrder: 200 }) }))).toMatchObject({
      state: 'applied',
      rule: { value: { type: 'percent', percent: 20, maxDiscount: 50 }, minOrder: 200, endsAt },
    });
  });

  test('should apply the code when the subtotal is exactly minOrder', () => {
    expect(checkCode(input({ doc: percentDoc({ minOrder: 200 }), subtotal: 200 }))).toEqual({
      code: 'HIKA20',
      state: 'applied',
      discount: 40,
      rule: { ...percentRule, minOrder: 200 },
    });
  });

  test('should return expired when the code is both expired and used', () => {
    expect(checkCode(input({ redeemed: true, now: endsAt })).state).toBe('expired');
  });

  test('should return used when the code is both used and below min', () => {
    expect(checkCode(input({ doc: percentDoc({ minOrder: 500 }), redeemed: true })).state).toBe('used');
  });

  test('should return notFound when the code is both inactive and expired', () => {
    expect(checkCode(input({ doc: percentDoc({ active: false }), now: endsAt })).state).toBe('notFound');
  });

  test('should apply a discount of 0 when the subtotal is 0 and there is no min', () => {
    expect(checkCode(input({ subtotal: 0 }))).toEqual({
      code: 'HIKA20',
      state: 'applied',
      discount: 0,
      rule: percentRule,
    });
  });

  describe('percent discount', () => {
    test('should take the percent of the subtotal when there is no cap', () => {
      expect(checkCode(input({ subtotal: 400 }))).toEqual({
        code: 'HIKA20',
        state: 'applied',
        discount: 80,
        rule: percentRule,
      });
    });

    // 333 × 15 % = 49.95: round and ceil give 50.
    test('should round down when the percent gives a fraction above .5', () => {
      expect(checkCode(input({ doc: percentDoc({ value: 15 }), subtotal: 333 }))).toEqual({
        code: 'HIKA20',
        state: 'applied',
        discount: 49,
        rule: { ...percentRule, value: { type: 'percent', percent: 15, maxDiscount: null } },
      });
    });

    // 101 × 20 % = 20.2: ceil gives 21.
    test('should round down when the percent gives a fraction below .5', () => {
      expect(checkCode(input({ subtotal: 101 }))).toEqual({
        code: 'HIKA20',
        state: 'applied',
        discount: 20,
        rule: percentRule,
      });
    });

    test('should cap the discount when the percent is above maxDiscount', () => {
      expect(checkCode(input({ doc: percentDoc({ maxDiscount: 50 }), subtotal: 400 }))).toEqual({
        code: 'HIKA20',
        state: 'applied',
        discount: 50,
        rule: { ...percentRule, value: { type: 'percent', percent: 20, maxDiscount: 50 } },
      });
    });

    test('should keep the percent when it is below maxDiscount', () => {
      expect(checkCode(input({ doc: percentDoc({ maxDiscount: 81 }), subtotal: 400 }))).toEqual({
        code: 'HIKA20',
        state: 'applied',
        discount: 80,
        rule: { ...percentRule, value: { type: 'percent', percent: 20, maxDiscount: 81 } },
      });
    });

    test('should take the cap when the percent equals maxDiscount', () => {
      expect(checkCode(input({ doc: percentDoc({ maxDiscount: 80 }), subtotal: 400 }))).toEqual({
        code: 'HIKA20',
        state: 'applied',
        discount: 80,
        rule: { ...percentRule, value: { type: 'percent', percent: 20, maxDiscount: 80 } },
      });
    });
  });

  describe('amount discount', () => {
    test('should take the amount when the subtotal is larger', () => {
      expect(checkCode(input({ doc: amountDoc(), subtotal: 80 }))).toEqual({
        code: 'HIKA20',
        state: 'applied',
        discount: 50,
        rule: amountRule,
      });
    });

    test('should take the subtotal when the amount is larger', () => {
      expect(checkCode(input({ doc: amountDoc(), subtotal: 30 }))).toEqual({
        code: 'HIKA20',
        state: 'applied',
        discount: 30,
        rule: amountRule,
      });
    });

    test('should take the amount when it equals the subtotal', () => {
      expect(checkCode(input({ doc: amountDoc(), subtotal: 50 }))).toEqual({
        code: 'HIKA20',
        state: 'applied',
        discount: 50,
        rule: amountRule,
      });
    });
  });
});
