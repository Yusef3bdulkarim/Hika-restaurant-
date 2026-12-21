import { Timestamp } from 'firebase-admin/firestore';
import { describe, expect, test } from 'vitest';

import type { Bill } from '../../../src/cart/bill.js';
import { cairoInstant } from '../../../src/core/cairo-time.js';
import { ConfigError } from '../../../src/core/errors.js';
import { buildOrder, type OrderInput } from '../../../src/orders/build-order.js';
import { readOrder } from '../../../src/orders/order-doc.js';
import type { PlaceOrderRequest } from '../../../src/orders/request.js';

// The orders of the buildOrder tests: Thursday 2026-01-15 at 21:00 in Cairo, open 11:00 → 3:00,
// 45 minutes to the area, 20 for a pickup, a transfer is held 60 minutes. Code HIKA50, balance 17.
const NOW = cairo('21:00');
const SLOT_START = cairo('22:00');

function cairo(clock: string): Date {
  const [hour, minute] = clock.split(':').map(Number);
  return cairoInstant('2026-01-15', hour * 60 + minute);
}

function bill(overrides: Partial<Bill> = {}): Bill {
  return {
    lines: [],
    subtotal: 445,
    code: { code: 'HIKA50', state: 'applied', discount: 50 },
    freeDelivery: null,
    balance: { available: 17, minUse: 10, applied: 17, left: 0 },
    points: { points: 40, value: 4 },
    deliveryFee: 25,
    delivery: { areaId: 'center', state: 'ok', fee: 25, free: false },
    savings: 50,
    total: 403,
    ...overrides,
  };
}

function request(overrides: Partial<PlaceOrderRequest> = {}): PlaceOrderRequest {
  return {
    id: 'order-1',
    lines: [],
    promoCode: 'HIKA50',
    useBalance: true,
    type: 'delivery',
    addressId: 'home',
    time: { kind: 'asap' },
    phone: '01098765432',
    payment: 'cash',
    seen: { discount: 50, deliveryFee: 25, balance: 17 },
    appVersion: '1.0.0',
    ...overrides,
  };
}

function input(overrides: Partial<OrderInput> = {}): OrderInput {
  return {
    uid: 'user-1',
    number: 1001,
    now: NOW,
    request: request(),
    bill: bill(),
    lines: [],
    address: { id: 'home', label: 'home', name: null, areaId: 'center', description: 'شارع المدرسة', location: null },
    area: { id: 'center', name: 'وسط البلد', fee: 25, minutes: 45, open: true },
    user: { name: 'احمد محمد', balance: 17 },
    payments: {
      vodafoneCash: { number: '01012345678', name: 'احمد محمد' },
      instapay: { address: 'hika@instapay', name: 'محمد علي', link: null },
      holdMinutes: 60,
      reviewMinutes: 10,
      problems: [],
    },
    hours: { opens: 660, closes: 180, lastOrder: 150, closedByHand: false },
    pickupMinutes: null,
    ...overrides,
  };
}

// As Firestore gives it back: every Date is a Timestamp.
function stored(value: unknown): unknown {
  if (value instanceof Date) return Timestamp.fromDate(value);
  if (Array.isArray(value)) return value.map(stored);
  if (typeof value !== 'object' || value === null) return value;
  return Object.fromEntries(Object.entries(value).map(([key, field]) => [key, stored(field)]));
}

function cashDoc(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return { ...(stored(buildOrder(input())) as Record<string, unknown>), ...overrides };
}

function transferDoc(payment: Record<string, unknown> = {}): Record<string, unknown> {
  const doc = stored(buildOrder(input({ request: request({ payment: 'vodafoneCash' }) }))) as Record<string, unknown>;
  return { ...doc, payment: { ...(doc.payment as Record<string, unknown>), ...payment } };
}

function receipt(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return { file: 'file-1', sender: '01123456789', sentAt: Timestamp.fromDate(cairo('21:30')), attempt: 1, ...overrides };
}

function without(doc: Record<string, unknown>, key: string): Record<string, unknown> {
  return Object.fromEntries(Object.entries(doc).filter(([field]) => field !== key));
}

function expectBadOrder(data: unknown): void {
  expect(() => readOrder(data)).toThrow(ConfigError);
  expect(() => readOrder(data)).toThrow(expect.objectContaining({ doc: 'order' }));
}

describe('readOrder', () => {
  describe('orders made by buildOrder', () => {
    test('should read every part when the order is paid in cash', () => {
      expect(readOrder(cashDoc())).toEqual({
        uid: 'user-1',
        status: 'received',
        createdAt: NOW,
        time: { kind: 'asap', expectedAt: cairo('21:45') },
        balanceUsed: 17,
        code: 'HIKA50',
        payment: { method: 'cash' },
      });
    });

    test.each(['vodafoneCash', 'instapay'] as const)(
      'should read the hold with nothing uploaded when a new order is paid by %s',
      (method) => {
        const order = readOrder(stored(buildOrder(input({ request: request({ payment: method }) }))));

        expect(order.status).toBe('awaitingReceipt');
        expect(order.payment).toEqual({
          method,
          holdUntil: cairo('22:00'),
          reviewMinutes: 10,
          uploadFile: null,
          holdExtended: false,
          receipt: null,
        });
      },
    );

    test('should read the slot when a time is set', () => {
      const time = { kind: 'slot', start: SLOT_START.toISOString() } as const;

      const order = readOrder(stored(buildOrder(input({ request: request({ time }) }))));

      expect(order.time).toEqual({ kind: 'slot', from: SLOT_START, to: cairo('22:30') });
    });

    test('should read the expected time when it is a pickup', () => {
      const pickup = input({
        request: request({ type: 'pickup', addressId: null }),
        bill: bill({ deliveryFee: null, delivery: null, total: 378 }),
        address: null,
        area: null,
        pickupMinutes: 20,
      });

      const order = readOrder(stored(buildOrder(pickup)));

      expect(order.time).toEqual({ kind: 'asap', expectedAt: cairo('21:20') });
    });

    test('should read no time when the fee is agreed by phone', () => {
      const byPhone = input({
        bill: bill({ deliveryFee: null, delivery: { areaId: 'farm', state: 'byPhone' }, total: 378 }),
        area: { id: 'farm', name: 'العزبة', fee: null, minutes: null, open: true },
      });

      expect(readOrder(stored(buildOrder(byPhone))).time).toBeNull();
    });

    test('should read no code and a balance of 0 when none was used', () => {
      const order = readOrder(stored(buildOrder(input({ bill: bill({ code: null, balance: null, total: 420 }) }))));

      expect(order.code).toBeNull();
      expect(order.balanceUsed).toBe(0);
    });
  });

  describe('status', () => {
    test.each([
      'received',
      'awaitingReceipt',
      'underReview',
      'receiptRejected',
      'preparing',
      'onTheWay',
      'ready',
      'delivered',
      'cancelled',
    ])('should read the status when it is %s', (status) => {
      expect(readOrder(cashDoc({ status })).status).toBe(status);
    });

    test.each(['expired', '', null, 1])('should throw a ConfigError when the status is %j', (status) => {
      expectBadOrder(cashDoc({ status }));
    });
  });

  describe('upload and receipt', () => {
    test('should read the upload when a file name was given and the hold was extended', () => {
      const order = readOrder(transferDoc({ uploadFile: 'file-1', holdExtended: true }));

      expect(order.payment).toMatchObject({ uploadFile: 'file-1', holdExtended: true, receipt: null });
    });

    test('should read the receipt when it was sent', () => {
      const order = readOrder(transferDoc({ uploadFile: 'file-1', receipt: receipt() }));

      expect(order.payment).toMatchObject({
        receipt: { file: 'file-1', sender: '01123456789', sentAt: cairo('21:30'), attempt: 1 },
      });
    });

    test('should read a null sender when the customer gave none', () => {
      const order = readOrder(transferDoc({ receipt: receipt({ sender: null }) }));

      expect(order.payment).toMatchObject({ receipt: { sender: null } });
    });

    test.each([
      ['uploadFile is null', { uploadFile: null }],
      ['uploadFile is blank', { uploadFile: ' ' }],
      ['holdExtended is false', { holdExtended: false }],
      ['holdExtended is null', { holdExtended: null }],
      ['the receipt is null', { receipt: null }],
      ['the receipt has no file', { receipt: without(receipt(), 'file') }],
      ['the receipt has no sender key', { receipt: without(receipt(), 'sender') }],
      ['the sender is blank', { receipt: receipt({ sender: '' }) }],
      ['sentAt is not a timestamp', { receipt: receipt({ sentAt: '2026-01-15' }) }],
      ['the attempt is 0', { receipt: receipt({ attempt: 0 }) }],
    ])('should throw a ConfigError when %s', (_, payment) => {
      expectBadOrder(transferDoc(payment));
    });
  });

  describe('bad docs', () => {
    test.each([undefined, null, 'order', []])('should throw a ConfigError when the doc is %j', (data) => {
      expectBadOrder(data);
    });

    test.each(['uid', 'status', 'createdAt', 'time', 'bill', 'code', 'payment'])(
      'should throw a ConfigError when %s is missing',
      (key) => {
        expectBadOrder(without(cashDoc(), key));
      },
    );

    test.each([
      ['the uid is blank', { uid: ' ' }],
      ['createdAt is not a timestamp', { createdAt: NOW.toISOString() }],
      ['the time kind is unknown', { time: { kind: 'later' } }],
      ['an asap time has no expectedAt', { time: { kind: 'asap' } }],
      ['a slot has no end', { time: { kind: 'slot', from: Timestamp.fromDate(SLOT_START) } }],
      ['the balance is missing', { bill: {} }],
      ['the balance is negative', { bill: { balance: -1 } }],
      ['the balance is a fraction', { bill: { balance: 1.5 } }],
      ['the code is not a string', { code: 50 }],
      ['the code is not normalized', { code: 'hika50' }],
      ['the code has a slash', { code: 'HIKA/50' }],
      ['the payment method is unknown', { payment: { method: 'card' } }],
    ])('should throw a ConfigError when %s', (_, overrides) => {
      expectBadOrder(cashDoc(overrides));
    });

    test.each(['holdUntil', 'reviewMinutes'])('should throw a ConfigError when a transfer has no %s', (key) => {
      const doc = transferDoc();

      expectBadOrder({ ...doc, payment: without(doc.payment as Record<string, unknown>, key) });
    });

    test('should throw a ConfigError when the review minutes are 0', () => {
      expectBadOrder(transferDoc({ reviewMinutes: 0 }));
    });
  });
});
