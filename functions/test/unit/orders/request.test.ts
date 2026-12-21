import { describe, expect, test } from 'vitest';

import { parsePlaceOrder } from '../../../src/orders/request.js';

const REFUSED = { ok: false };

function itemLine(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    key: 'item-1',
    type: 'item',
    itemId: 'pizza_margherita',
    size: 'medium',
    addonIds: [],
    flavors: {},
    qty: 2,
    unitPrice: 185,
    note: null,
    ...overrides,
  };
}

function payload(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    id: 'Xk3pQ9vT2mLw8RbN5cYd',
    lines: [itemLine()],
    promoCode: 'HIKA10',
    useBalance: true,
    type: 'delivery',
    addressId: 'addr_1',
    time: { kind: 'asap' },
    phone: '01012345678',
    payment: 'cash',
    seen: { discount: 50, deliveryFee: 25, balance: 17 },
    appVersion: '1.0.0',
    ...overrides,
  };
}

function without(key: string): Record<string, unknown> {
  return Object.fromEntries(Object.entries(payload()).filter(([name]) => name !== key));
}

function isAccepted(data: unknown): boolean {
  return parsePlaceOrder(data).ok;
}

describe('parsePlaceOrder', () => {
  describe('valid payloads', () => {
    test('should return the typed request when a delivery payload is valid', () => {
      const result = parsePlaceOrder(payload());

      expect(result).toEqual({
        ok: true,
        value: {
          id: 'Xk3pQ9vT2mLw8RbN5cYd',
          lines: [
            {
              key: 'item-1',
              type: 'item',
              itemId: 'pizza_margherita',
              size: 'medium',
              addonIds: [],
              flavors: {},
              qty: 2,
              unitPrice: 185,
              note: null,
            },
          ],
          promoCode: 'HIKA10',
          useBalance: true,
          type: 'delivery',
          addressId: 'addr_1',
          time: { kind: 'asap' },
          phone: '01012345678',
          payment: 'cash',
          seen: { discount: 50, deliveryFee: 25, balance: 17 },
          appVersion: '1.0.0',
        },
      });
    });

    test('should return pickup with no address when the type is pickup and the address id is null', () => {
      const result = parsePlaceOrder(payload({ type: 'pickup', addressId: null }));

      expect(result.ok && [result.value.type, result.value.addressId]).toEqual(['pickup', null]);
    });

    test('should return the slot with its start when the time is a slot', () => {
      const time = { kind: 'slot', start: '2026-12-21T17:30:00.000Z' };

      const result = parsePlaceOrder(payload({ time }));

      expect(result.ok && result.value.time).toEqual({ kind: 'slot', start: '2026-12-21T17:30:00.000Z' });
    });

    test.each(['cash', 'vodafoneCash', 'instapay'])('should return the payment when it is %s', (payment) => {
      const result = parsePlaceOrder(payload({ payment }));

      expect(result.ok && result.value.payment).toBe(payment);
    });

    test('should return a null code when promoCode is null', () => {
      const result = parsePlaceOrder(payload({ promoCode: null }));

      expect(result.ok && result.value.promoCode).toBeNull();
    });

    test('should keep the promo code as sent when it has spaces and lower case', () => {
      const result = parsePlaceOrder(payload({ promoCode: ' hika10 ' }));

      expect(result.ok && result.value.promoCode).toBe(' hika10 ');
    });

    test('should return a null seen fee when the seen delivery fee is null', () => {
      const result = parsePlaceOrder(payload({ seen: { discount: 0, deliveryFee: null, balance: 0 } }));

      expect(result.ok && result.value.seen).toEqual({ discount: 0, deliveryFee: null, balance: 0 });
    });

    test('should return the cleaned note when a line has a note', () => {
      const result = parsePlaceOrder(payload({ lines: [itemLine({ note: '  بدون   بصل ' })] }));

      expect(result.ok && result.value.lines[0]?.note).toBe('بدون بصل');
    });

    test.each(['1', '1.2', '1.10.3', '123456789.0.0'])('should accept the app version when it is %s', (appVersion) => {
      expect(isAccepted(payload({ appVersion }))).toBe(true);
    });
  });

  describe('missing keys', () => {
    test.each([
      'id',
      'lines',
      'promoCode',
      'useBalance',
      'type',
      'addressId',
      'time',
      'phone',
      'payment',
      'seen',
      'appVersion',
    ])('should refuse the payload when %s is missing', (key) => {
      expect(parsePlaceOrder(without(key))).toEqual(REFUSED);
    });

    test('should refuse the payload when the slot has no start', () => {
      expect(parsePlaceOrder(payload({ time: { kind: 'slot' } }))).toEqual(REFUSED);
    });

    test('should refuse the payload when the time has no kind', () => {
      expect(parsePlaceOrder(payload({ time: { start: '2026-12-21T17:30:00.000Z' } }))).toEqual(REFUSED);
    });

    test.each(['discount', 'deliveryFee', 'balance'])('should refuse the payload when seen has no %s', (key) => {
      const seen = Object.fromEntries(
        Object.entries({ discount: 50, deliveryFee: 25, balance: 17 }).filter(([name]) => name !== key),
      );

      expect(parsePlaceOrder(payload({ seen }))).toEqual(REFUSED);
    });

    test('should refuse the payload when a line has no note key', () => {
      const line = itemLine();
      delete line.note;

      expect(parsePlaceOrder(payload({ lines: [line] }))).toEqual(REFUSED);
    });
  });

  describe('wrong values', () => {
    test.each([
      ['the id is empty', { id: '' }],
      ['the id has a slash', { id: 'orders/Xk3pQ9vT2mLw8RbN5cYd' }],
      ['the id is a number', { id: 7 }],
      ['the id has 101 characters', { id: 'a'.repeat(101) }],
      ['the lines are empty', { lines: [] }],
      ['the lines are not a list', { lines: itemLine() }],
      ['a line is bad', { lines: [itemLine({ qty: 0 })] }],
      ['the promo code is empty', { promoCode: '' }],
      ['the promo code has 31 characters', { promoCode: 'A'.repeat(31) }],
      ['the promo code is a number', { promoCode: 10 }],
      ['useBalance is a string', { useBalance: 'true' }],
      ['useBalance is null', { useBalance: null }],
      ['the type is unknown', { type: 'dineIn' }],
      ['the type is null', { type: null }],
      ['the address id has a slash', { addressId: 'addresses/addr_1' }],
      ['the time is not a map', { time: 'asap' }],
      ['the time kind is unknown', { time: { kind: 'later' } }],
      ['the payment is unknown', { payment: 'card' }],
      ['the payment is null', { payment: null }],
      ['seen is not a map', { seen: 0 }],
      ['the app version is empty', { appVersion: '' }],
      ['the app version is a number', { appVersion: 1 }],
      ['the app version has a build number', { appVersion: '1.0.0+3' }],
      ['the app version has a part of 10 digits', { appVersion: '1234567890.0' }],
      ['the app version ends with a dot', { appVersion: '1.0.' }],
    ])('should refuse the payload when %s', (_, overrides) => {
      expect(parsePlaceOrder(payload(overrides))).toEqual(REFUSED);
    });
  });

  describe('unknown keys', () => {
    test('should refuse the payload when it has an unknown key', () => {
      expect(parsePlaceOrder(payload({ total: 403 }))).toEqual(REFUSED);
    });

    test('should refuse the payload when as soon as possible has a start', () => {
      expect(parsePlaceOrder(payload({ time: { kind: 'asap', start: '2026-12-21T17:30:00.000Z' } }))).toEqual(
        REFUSED,
      );
    });

    test('should refuse the payload when the slot has an unknown key', () => {
      const time = { kind: 'slot', start: '2026-12-21T17:30:00.000Z', end: '2026-12-21T18:00:00.000Z' };

      expect(parsePlaceOrder(payload({ time }))).toEqual(REFUSED);
    });

    test('should refuse the payload when seen has an unknown key', () => {
      const seen = { discount: 50, deliveryFee: 25, balance: 17, points: 10 };

      expect(parsePlaceOrder(payload({ seen }))).toEqual(REFUSED);
    });

    test('should refuse the payload when a line has an unknown key', () => {
      expect(parsePlaceOrder(payload({ lines: [itemLine({ name: 'مارجريتا' })] }))).toEqual(REFUSED);
    });
  });

  describe('type and address', () => {
    test('should refuse the payload when delivery has a null address id', () => {
      expect(parsePlaceOrder(payload({ type: 'delivery', addressId: null }))).toEqual(REFUSED);
    });

    test('should refuse the payload when pickup has an address id', () => {
      expect(parsePlaceOrder(payload({ type: 'pickup', addressId: 'addr_1' }))).toEqual(REFUSED);
    });
  });

  describe('phone', () => {
    test.each([
      ['empty', ''],
      ['10 digits', '0101234567'],
      ['12 digits', '010123456789'],
      ['not starting with 01', '02012345678'],
      ['with the country code', '+201012345678'],
      ['in Arabic-Indic digits', '٠١٠١٢٣٤٥٦٧٨'],
      ['with a space', '010 12345678'],
      ['a number', 1012345678],
      ['null', null],
    ])('should refuse the payload when the phone is %s', (_, phone) => {
      expect(parsePlaceOrder(payload({ phone }))).toEqual(REFUSED);
    });
  });

  describe('slot start', () => {
    test.each([
      ['a date only', '2026-12-21'],
      ['without milliseconds', '2026-12-21T17:30:00Z'],
      ['with a Cairo offset', '2026-12-21T19:30:00.000+02:00'],
      ['without a zone', '2026-12-21T17:30:00.000'],
      ['a day that does not exist', '2026-02-30T17:30:00.000Z'],
      ['an hour that does not exist', '2026-12-21T24:30:00.000Z'],
      ['a date in words', 'Mon, 21 Dec 2026 17:30:00 GMT'],
      ['not a date', 'soon'],
      ['empty', ''],
      ['a number of milliseconds', 1798392600000],
      ['null', null],
    ])('should refuse the payload when the start is %s', (_, start) => {
      expect(parsePlaceOrder(payload({ time: { kind: 'slot', start } }))).toEqual(REFUSED);
    });
  });

  describe('seen', () => {
    test.each([
      ['the discount is negative', { discount: -1, deliveryFee: 25, balance: 17 }],
      ['the delivery fee is negative', { discount: 50, deliveryFee: -1, balance: 17 }],
      ['the balance is negative', { discount: 50, deliveryFee: 25, balance: -1 }],
      ['the discount is a fraction', { discount: 12.5, deliveryFee: 25, balance: 17 }],
      ['the delivery fee is a fraction', { discount: 50, deliveryFee: 25.5, balance: 17 }],
      ['the balance is a fraction', { discount: 50, deliveryFee: 25, balance: 0.5 }],
      ['the discount is null', { discount: null, deliveryFee: 25, balance: 17 }],
      ['the balance is null', { discount: 50, deliveryFee: 25, balance: null }],
      ['the discount is a string', { discount: '50', deliveryFee: 25, balance: 17 }],
      ['the balance is not a safe integer', { discount: 50, deliveryFee: 25, balance: 2 ** 53 }],
    ])('should refuse the payload when %s', (_, seen) => {
      expect(parsePlaceOrder(payload({ seen }))).toEqual(REFUSED);
    });
  });

  describe('note', () => {
    test('should return a null note when the note is blank', () => {
      const result = parsePlaceOrder(payload({ lines: [itemLine({ note: ' \n ' })] }));

      expect(result.ok && result.value.lines[0]?.note).toBeNull();
    });

    test('should refuse the payload when a note has 501 characters', () => {
      expect(parsePlaceOrder(payload({ lines: [itemLine({ note: 'ب'.repeat(501) })] }))).toEqual(REFUSED);
    });
  });

  describe('non-object payloads', () => {
    test.each([null, undefined, 'order', 42, true, [payload()]])('should refuse the payload when it is %j', (data) => {
      expect(parsePlaceOrder(data)).toEqual(REFUSED);
    });
  });
});
