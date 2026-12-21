import { describe, expect, test } from 'vitest';

import {
  checkSender,
  parseCancelWaitingOrder,
  parseChangePayment,
  parseStartReceiptUpload,
  parseSubmitReceipt,
} from '../../../src/orders/transfer-request.js';

const REFUSED = { ok: false };
const ORDER_ID = 'Xk3pQ9vT2mLw8RbN5cYd';

const BAD_IDS: [string, unknown][] = [
  ['empty', ''],
  ['a path', `orders/${ORDER_ID}`],
  ['101 characters', 'a'.repeat(101)],
  ['a number', 7],
  ['null', null],
];

const NOT_OBJECTS = [null, undefined, 'order', 42, true, [{ orderId: ORDER_ID }]];

describe.each([
  ['parseStartReceiptUpload', parseStartReceiptUpload],
  ['parseCancelWaitingOrder', parseCancelWaitingOrder],
])('%s', (_, parse) => {
  test('should return the typed request when the payload is valid', () => {
    expect(parse({ orderId: ORDER_ID })).toEqual({ ok: true, value: { orderId: ORDER_ID } });
  });

  test('should refuse the payload when orderId is missing', () => {
    expect(parse({})).toEqual(REFUSED);
  });

  test.each(BAD_IDS)('should refuse the payload when the order id is %s', (_name, orderId) => {
    expect(parse({ orderId })).toEqual(REFUSED);
  });

  test('should refuse the payload when it has an unknown key', () => {
    expect(parse({ orderId: ORDER_ID, uid: 'user_1' })).toEqual(REFUSED);
  });

  test.each(NOT_OBJECTS)('should refuse the payload when it is %j', (data) => {
    expect(parse(data)).toEqual(REFUSED);
  });
});

describe('parseSubmitReceipt', () => {
  function payload(overrides: Record<string, unknown> = {}): Record<string, unknown> {
    return { orderId: ORDER_ID, file: 'receipt_1', sender: '01012345678', ...overrides };
  }

  test('should return the typed request when the payload is valid', () => {
    expect(parseSubmitReceipt(payload())).toEqual({
      ok: true,
      value: { orderId: ORDER_ID, file: 'receipt_1', sender: '01012345678' },
    });
  });

  test('should return a null sender when the sender is null', () => {
    const result = parseSubmitReceipt(payload({ sender: null }));

    expect(result.ok && result.value.sender).toBeNull();
  });

  test('should keep the sender as sent when it has spaces around it', () => {
    const result = parseSubmitReceipt(payload({ sender: ' أحمد ' }));

    expect(result.ok && result.value.sender).toBe(' أحمد ');
  });

  test.each([
    ['one character', 'a'],
    ['a name with an extension', 'receipt-1.jpg'],
    ['100 characters', 'a'.repeat(100)],
  ])('should accept the file when it is %s', (_, file) => {
    expect(parseSubmitReceipt(payload({ file })).ok).toBe(true);
  });

  test.each(['orderId', 'file', 'sender'])('should refuse the payload when %s is missing', (key) => {
    const data = Object.fromEntries(Object.entries(payload()).filter(([name]) => name !== key));

    expect(parseSubmitReceipt(data)).toEqual(REFUSED);
  });

  test.each(BAD_IDS)('should refuse the payload when the order id is %s', (_, orderId) => {
    expect(parseSubmitReceipt(payload({ orderId }))).toEqual(REFUSED);
  });

  test.each([
    ['empty', ''],
    ['a path', 'other/receipt_1'],
    ['one dot', '.'],
    ['two dots', '..'],
    ['a name with a space', 'receipt 1'],
    ['a name with a line break at the end', 'receipt_1\n'],
    ['101 characters', 'a'.repeat(101)],
    ['a number', 1],
    ['null', null],
  ])('should refuse the payload when the file is %s', (_, file) => {
    expect(parseSubmitReceipt(payload({ file }))).toEqual(REFUSED);
  });

  test.each([
    ['a number', 1012345678],
    ['a map', { number: '01012345678' }],
    ['a boolean', false],
  ])('should refuse the payload when the sender is %s', (_, sender) => {
    expect(parseSubmitReceipt(payload({ sender }))).toEqual(REFUSED);
  });

  test('should refuse the payload when it has an unknown key', () => {
    expect(parseSubmitReceipt(payload({ method: 'instapay' }))).toEqual(REFUSED);
  });

  test.each(NOT_OBJECTS)('should refuse the payload when it is %j', (data) => {
    expect(parseSubmitReceipt(data)).toEqual(REFUSED);
  });
});

describe('parseChangePayment', () => {
  test.each(['cash', 'vodafoneCash', 'instapay'])('should return the method when it is %s', (method) => {
    expect(parseChangePayment({ orderId: ORDER_ID, method })).toEqual({
      ok: true,
      value: { orderId: ORDER_ID, method },
    });
  });

  test('should refuse the payload when orderId is missing', () => {
    expect(parseChangePayment({ method: 'cash' })).toEqual(REFUSED);
  });

  test('should refuse the payload when method is missing', () => {
    expect(parseChangePayment({ orderId: ORDER_ID })).toEqual(REFUSED);
  });

  test.each(BAD_IDS)('should refuse the payload when the order id is %s', (_, orderId) => {
    expect(parseChangePayment({ orderId, method: 'cash' })).toEqual(REFUSED);
  });

  test.each([
    ['unknown', 'card'],
    ['empty', ''],
    ['in another case', 'Cash'],
    ['a number', 1],
    ['null', null],
  ])('should refuse the payload when the method is %s', (_, method) => {
    expect(parseChangePayment({ orderId: ORDER_ID, method })).toEqual(REFUSED);
  });

  test('should refuse the payload when it has an unknown key', () => {
    expect(parseChangePayment({ orderId: ORDER_ID, method: 'cash', sender: null })).toEqual(REFUSED);
  });

  test.each(NOT_OBJECTS)('should refuse the payload when it is %j', (data) => {
    expect(parseChangePayment(data)).toEqual(REFUSED);
  });
});

describe('checkSender', () => {
  describe('Vodafone Cash', () => {
    test('should return the number when it is an Egyptian mobile number', () => {
      expect(checkSender('vodafoneCash', '01012345678')).toEqual({ ok: true, value: '01012345678' });
    });

    test.each([
      ['null', null],
      ['empty', ''],
      ['10 digits', '0101234567'],
      ['12 digits', '010123456789'],
      ['not starting with 01', '02012345678'],
      ['in Arabic-Indic digits', '٠١٠١٢٣٤٥٦٧٨'],
      ['with a space', '010 12345678'],
      ['a name', 'أحمد محمد'],
    ])('should refuse the sender when it is %s', (_, raw) => {
      expect(checkSender('vodafoneCash', raw)).toEqual(REFUSED);
    });
  });

  describe('InstaPay', () => {
    test.each([
      ['null', null],
      ['empty', ''],
      ['blank', ' \n '],
      ['hidden characters only', '\u200f\u200b'],
    ])('should return a null sender when it is %s', (_, raw) => {
      expect(checkSender('instapay', raw)).toEqual({ ok: true, value: null });
    });

    test('should return the cleaned sender when it has extra spaces and hidden characters', () => {
      expect(checkSender('instapay', '  أحمد \n \u200fمحمد ')).toEqual({ ok: true, value: 'أحمد محمد' });
    });

    test('should return the address as sent when it is an InstaPay address', () => {
      expect(checkSender('instapay', 'ahmed@instapay')).toEqual({ ok: true, value: 'ahmed@instapay' });
    });

    test('should return the sender when it has 60 characters', () => {
      expect(checkSender('instapay', 'ب'.repeat(60))).toEqual({ ok: true, value: 'ب'.repeat(60) });
    });

    test('should refuse the sender when it has 61 characters', () => {
      expect(checkSender('instapay', 'ب'.repeat(61))).toEqual(REFUSED);
    });

    test('should return the sender when it has 60 characters after cleaning', () => {
      expect(checkSender('instapay', ` ${'ب'.repeat(60)} `)).toEqual({ ok: true, value: 'ب'.repeat(60) });
    });
  });
});
