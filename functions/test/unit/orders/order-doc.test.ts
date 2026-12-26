import { Timestamp } from 'firebase-admin/firestore';
import { describe, expect, test } from 'vitest';

import type { Bill } from '../../../src/cart/bill.js';
import type { FullAddress } from '../../../src/core/address-doc.js';
import { cairoInstant } from '../../../src/core/cairo-time.js';
import { ConfigError } from '../../../src/core/errors.js';
import { buildOrder, type OrderInput } from '../../../src/orders/build-order.js';
import { readFullOrder, readOrder } from '../../../src/orders/order-doc.js';
import type { OrderLine } from '../../../src/orders/order-lines.js';
import type { PlaceOrderRequest } from '../../../src/orders/request.js';

// The orders of the buildOrder tests: Thursday 2026-01-15 at 21:00 in Cairo, open 11:00 → 3:00,
// 45 minutes to the area, 20 for a pickup, a transfer is held 60 minutes. Code HIKA50, balance 17.
// The lines: a pizza with an add-on and a note, a sauce with two flavors, a meal of two parts.
const NOW = cairo('21:00');
const SLOT_START = cairo('22:00');

const VODAFONE_CASH = { number: '01012345678', name: 'احمد محمد' };
const INSTAPAY = { address: 'hika@instapay', name: 'محمد علي', link: null };

const LINES: OrderLine[] = [
  {
    type: 'item',
    itemId: 'mix',
    name: 'بيتزا ميكس لحوم',
    imageUrl: 'https://example.com/mix.png',
    size: 'medium',
    addons: [{ id: 'cheese-fries', name: 'بطاطس بالجبن' }],
    flavors: [],
    note: 'بدون بصل',
    qty: 1,
    unitPrice: 180,
    offerSaving: 0,
  },
  {
    type: 'item',
    itemId: 'sauce',
    name: 'صوص',
    imageUrl: null,
    size: null,
    addons: [],
    flavors: [
      { id: 'ranch', name: 'رانش', count: 2 },
      { id: 'bbq', name: 'باربكيو', count: 1 },
    ],
    note: null,
    qty: 1,
    unitPrice: 30,
    offerSaving: 5,
  },
  {
    type: 'meal',
    mealId: 'duo',
    name: 'وجبة دويتو',
    imageUrl: null,
    picks: [
      { itemId: 'margherita', name: 'بيتزا مارجريتا', size: 'small' },
      { itemId: 'cola', name: 'كولا', size: null },
    ],
    note: null,
    qty: 1,
    unitPrice: 235,
  },
];

function cairo(clock: string): Date {
  const [hour, minute] = clock.split(':').map(Number);
  return cairoInstant('2026-01-15', hour * 60 + minute);
}

function bill(overrides: Partial<Bill> = {}): Bill {
  return {
    lines: [],
    subtotal: 445,
    code: { code: 'HIKA50', state: 'applied', discount: 50 },
    codeRule: { type: 'amount', value: 50, maxDiscount: null, minOrder: null, endsAt: '2027-01-01T00:00:00.000Z' },
    freeDelivery: null,
    balance: { available: 17, minUse: 10, applied: 17, left: 0 },
    points: { points: 40, value: 4 },
    earn: { rate: 1, pointsPerPound: 10 },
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
    lines: LINES,
    address: { id: 'home', label: 'home', name: null, areaId: 'center', description: 'شارع المدرسة', location: null },
    area: { id: 'center', name: 'وسط البلد', fee: 25, minutes: 45, open: true },
    user: { name: 'احمد محمد', balance: 17 },
    payments: {
      vodafoneCash: VODAFONE_CASH,
      instapay: INSTAPAY,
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

function expectBadFullOrder(data: unknown): void {
  expect(() => readFullOrder(data)).toThrow(ConfigError);
  expect(() => readFullOrder(data)).toThrow(expect.objectContaining({ doc: 'order' }));
}

type DocChange = (part: Record<string, unknown>) => Record<string, unknown>;

// [doc] with the map at [key] changed.
function withPart(doc: Record<string, unknown>, key: string, change: DocChange): Record<string, unknown> {
  return { ...doc, [key]: change(doc[key] as Record<string, unknown>) };
}

// The cash order with its line at [index] changed.
function withLine(index: number, change: DocChange): Record<string, unknown> {
  const doc = cashDoc();
  const lines = (doc.lines as Record<string, unknown>[]).map((line, at) => (at === index ? change(line) : line));
  return { ...doc, lines };
}

function cancelledDoc(cancel: unknown): Record<string, unknown> {
  return { ...transferDoc(), status: 'cancelled', cancel };
}

describe('readOrder', () => {
  describe('orders made by buildOrder', () => {
    test('should read every part when the order is paid in cash', () => {
      expect(readOrder(cashDoc())).toEqual({
        uid: 'user-1',
        status: 'received',
        createdAt: NOW,
        time: { kind: 'asap', expectedAt: cairo('21:45') },
        waitsForOpening: null,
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

  describe('waiting for the opening', () => {
    // The by phone order at 4:00 the same day, 7 hours before the opening.
    function waitingDoc(closedByHand: boolean): unknown {
      const waiting = input({
        now: cairo('04:00'),
        bill: bill({ deliveryFee: null, delivery: { areaId: 'farm', state: 'byPhone' }, total: 378 }),
        area: { id: 'farm', name: 'العزبة', fee: null, minutes: null, open: true },
        hours: { opens: 660, closes: 180, lastOrder: 150, closedByHand },
      });
      return stored(buildOrder(waiting));
    }

    test('should read the opening when a by phone order was sent while closed', () => {
      expect(readOrder(waitingDoc(false)).waitsForOpening).toEqual({ opensAt: cairo('11:00') });
    });

    test('should read a null opening when it was closed by hand', () => {
      expect(readOrder(waitingDoc(true)).waitsForOpening).toEqual({ opensAt: null });
    });

    test('should read null when the order is of before the field', () => {
      expect(readOrder(without(cashDoc(), 'waitsForOpening')).waitsForOpening).toBeNull();
    });

    test('should keep the opening when the whole order is read', () => {
      expect(readFullOrder(waitingDoc(false)).waitsForOpening).toEqual({ opensAt: cairo('11:00') });
    });

    test.each<[string, unknown]>([
      ['it is not a map', true],
      ['it is a timestamp', Timestamp.fromDate(cairo('11:00'))],
      ['it has no opensAt', {}],
      ['opensAt is not a timestamp', { opensAt: '11:00' }],
    ])('should throw a ConfigError when %s', (_, waitsForOpening) => {
      expectBadOrder(cashDoc({ waitsForOpening }));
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

describe('readFullOrder', () => {
  describe('orders made by buildOrder', () => {
    test('should read every part when the order is paid in cash', () => {
      expect(readFullOrder(cashDoc())).toEqual({
        uid: 'user-1',
        number: 1001,
        status: 'received',
        createdAt: NOW,
        type: 'delivery',
        address: {
          id: 'home',
          label: 'home',
          name: null,
          areaId: 'center',
          description: 'شارع المدرسة',
          location: null,
          areaName: 'وسط البلد',
        },
        contact: { name: 'احمد محمد', phone: '01098765432' },
        time: { kind: 'asap', expectedAt: cairo('21:45') },
        waitsForOpening: null,
        lines: LINES,
        bill: { subtotal: 445, discount: 50, deliveryFee: 25, deliveryFree: false, balance: 17, savings: 50, total: 403 },
        balanceUsed: 17,
        code: 'HIKA50',
        payment: { method: 'cash' },
        cancel: null,
      });
    });

    test('should read the account to pay when the order is paid by Vodafone Cash', () => {
      const order = readFullOrder(transferDoc());

      expect(order.status).toBe('awaitingReceipt');
      expect(order.payment).toEqual({
        method: 'vodafoneCash',
        to: VODAFONE_CASH,
        holdUntil: cairo('22:00'),
        reviewMinutes: 10,
        uploadFile: null,
        holdExtended: false,
        receipt: null,
      });
    });

    test('should read the account to pay when the order is paid by InstaPay', () => {
      const order = readFullOrder(stored(buildOrder(input({ request: request({ payment: 'instapay' }) }))));

      expect(order.payment).toMatchObject({ method: 'instapay', to: INSTAPAY });
    });

    test('should read no address and no fee when it is a pickup', () => {
      const pickup = input({
        request: request({ type: 'pickup', addressId: null }),
        bill: bill({ deliveryFee: null, delivery: null, total: 378 }),
        address: null,
        area: null,
        pickupMinutes: 20,
      });

      const order = readFullOrder(stored(buildOrder(pickup)));

      expect(order.type).toBe('pickup');
      expect(order.address).toBeNull();
      expect(order.bill).toMatchObject({ deliveryFee: null, total: 378 });
      expect(order.time).toEqual({ kind: 'asap', expectedAt: cairo('21:20') });
    });

    test('should read the slot when a time is set', () => {
      const time = { kind: 'slot', start: SLOT_START.toISOString() } as const;

      const order = readFullOrder(stored(buildOrder(input({ request: request({ time }) }))));

      expect(order.time).toEqual({ kind: 'slot', from: SLOT_START, to: cairo('22:30') });
    });

    test('should read no time and no fee when the fee is agreed by phone', () => {
      const byPhone = input({
        bill: bill({ deliveryFee: null, delivery: { areaId: 'farm', state: 'byPhone' }, total: 378 }),
        area: { id: 'farm', name: 'العزبة', fee: null, minutes: null, open: true },
      });

      const order = readFullOrder(stored(buildOrder(byPhone)));

      expect(order.time).toBeNull();
      expect(order.bill).toMatchObject({ deliveryFee: null, total: 378 });
      expect(order.address?.areaName).toBe('العزبة');
    });

    test('should read the meal parts and the flavors when the lines have them', () => {
      expect(readFullOrder(cashDoc()).lines).toEqual(LINES);
    });

    test('should read a null name when the profile has no name', () => {
      const order = readFullOrder(stored(buildOrder(input({ user: { balance: 17 } }))));

      expect(order.contact).toEqual({ name: null, phone: '01098765432' });
    });

    test('should read the location when it was shared', () => {
      const address: FullAddress = {
        id: 'home',
        label: 'home',
        name: null,
        areaId: 'center',
        description: 'شارع المدرسة',
        location: { lat: 30.1, lng: 31.2 },
      };

      const order = readFullOrder(stored(buildOrder(input({ address }))));

      expect(order.address?.location).toEqual({ lat: 30.1, lng: 31.2 });
    });

    test('should read a free delivery when the fee is 0 and marked free', () => {
      const free = bill({ deliveryFee: 0, delivery: { areaId: 'center', state: 'ok', fee: 25, free: true }, total: 378 });

      const order = readFullOrder(stored(buildOrder(input({ bill: free }))));

      expect(order.bill).toMatchObject({ deliveryFee: 0, deliveryFree: true });
    });
  });

  describe('later writes', () => {
    test('should read the upload and the receipt when the receipt was sent', () => {
      const doc = { ...transferDoc({ uploadFile: 'file-1', receipt: receipt() }), status: 'underReview' };

      const order = readFullOrder(doc);

      expect(order.payment).toEqual({
        method: 'vodafoneCash',
        to: VODAFONE_CASH,
        holdUntil: cairo('22:00'),
        reviewMinutes: 10,
        uploadFile: 'file-1',
        holdExtended: false,
        receipt: { file: 'file-1', sender: '01123456789', sentAt: cairo('21:30'), attempt: 1 },
      });
    });

    test('should read cash with no account when the payment was changed to cash', () => {
      const order = readFullOrder({ ...transferDoc(), status: 'received', payment: { method: 'cash' } });

      expect(order.payment).toEqual({ method: 'cash' });
    });

    test('should read the new account when the payment was changed to InstaPay', () => {
      const order = readFullOrder(transferDoc({ method: 'instapay', to: INSTAPAY }));

      expect(order.payment).toMatchObject({ method: 'instapay', to: INSTAPAY, holdUntil: cairo('22:00') });
    });

    test.each(['hold', 'customer'])('should read who cancelled and at what time when it was cancelled by %s', (by) => {
      const order = readFullOrder(cancelledDoc({ by, at: Timestamp.fromDate(cairo('22:00')) }));

      expect(order.status).toBe('cancelled');
      expect(order.cancel).toEqual({ by, at: cairo('22:00') });
    });
  });

  describe('bad docs', () => {
    test.each([undefined, null, 'order', []])('should throw a ConfigError when the doc is %j', (data) => {
      expectBadFullOrder(data);
    });

    test('should throw a ConfigError when a part readOrder reads is bad', () => {
      expectBadFullOrder(cashDoc({ status: 'expired' }));
    });

    test.each(['number', 'type', 'address', 'contact', 'lines', 'bill', 'payment'])(
      'should throw a ConfigError when %s is missing',
      (key) => {
        expectBadFullOrder(without(cashDoc(), key));
      },
    );

    test.each([
      ['the number is 0', { number: 0 }],
      ['the number is a fraction', { number: 1001.5 }],
      ['the type is unknown', { type: 'dineIn' }],
      ['a delivery has a null address', { address: null }],
      ['the address is not a map', { address: 'home' }],
      ['the contact is not a map', { contact: '01098765432' }],
      ['the lines are empty', { lines: [] }],
      ['the lines are not a list', { lines: {} }],
      ['a line is not a map', { lines: ['mix'] }],
    ])('should throw a ConfigError when %s', (_, overrides) => {
      expectBadFullOrder(cashDoc(overrides));
    });

    test('should throw a ConfigError when a pickup has an address', () => {
      expectBadFullOrder(cashDoc({ type: 'pickup' }));
    });
  });

  describe('bad address', () => {
    test.each<[string, DocChange]>([
      ['it has no id', (address) => without(address, 'id')],
      ['it has no area name', (address) => without(address, 'areaName')],
      ['the area name is blank', (address) => ({ ...address, areaName: ' ' })],
      ['it has no description', (address) => without(address, 'description')],
      ['the label is unknown', (address) => ({ ...address, label: 'farm' })],
      ['it has no location key', (address) => without(address, 'location')],
      ['the location is out of range', (address) => ({ ...address, location: { lat: 91, lng: 31 } })],
    ])('should throw a ConfigError when %s', (_, change) => {
      expectBadFullOrder(withPart(cashDoc(), 'address', change));
    });
  });

  describe('bad contact', () => {
    test.each<[string, DocChange]>([
      ['it has no name key', (contact) => without(contact, 'name')],
      ['the name is blank', (contact) => ({ ...contact, name: ' ' })],
      ['it has no phone', (contact) => without(contact, 'phone')],
      ['the phone is not a mobile number', (contact) => ({ ...contact, phone: '+201098765432' })],
    ])('should throw a ConfigError when %s', (_, change) => {
      expectBadFullOrder(withPart(cashDoc(), 'contact', change));
    });
  });

  describe('bad lines', () => {
    test.each<[string, number, DocChange]>([
      ['the line type is unknown', 0, (line) => ({ ...line, type: 'combo' })],
      ['an item has no item id', 0, (line) => without(line, 'itemId')],
      ['a line has no name', 0, (line) => without(line, 'name')],
      ['a line has no image key', 0, (line) => without(line, 'imageUrl')],
      ['the image is blank', 0, (line) => ({ ...line, imageUrl: '' })],
      ['a line has no note key', 0, (line) => without(line, 'note')],
      ['the note is blank', 0, (line) => ({ ...line, note: ' ' })],
      ['the qty is 0', 0, (line) => ({ ...line, qty: 0 })],
      ['the unit price is negative', 0, (line) => ({ ...line, unitPrice: -1 })],
      ['the unit price is a fraction', 0, (line) => ({ ...line, unitPrice: 180.5 })],
      ['an item has no offer saving', 0, (line) => without(line, 'offerSaving')],
      ['an item has no size key', 0, (line) => without(line, 'size')],
      ['the size is unknown', 0, (line) => ({ ...line, size: 'family' })],
      ['the add-ons are not a list', 0, (line) => ({ ...line, addons: {} })],
      ['an add-on has no name', 0, (line) => ({ ...line, addons: [{ id: 'cheese-fries' }] })],
      ['an item has no flavors', 1, (line) => without(line, 'flavors')],
      ['a flavor count is 0', 1, (line) => ({ ...line, flavors: [{ id: 'ranch', name: 'رانش', count: 0 }] })],
      ['a flavor has no id', 1, (line) => ({ ...line, flavors: [{ name: 'رانش', count: 1 }] })],
      ['a meal has no meal id', 2, (line) => without(line, 'mealId')],
      ['a meal has no picks', 2, (line) => without(line, 'picks')],
      ['a pick has no name', 2, (line) => ({ ...line, picks: [{ itemId: 'cola', size: null }] })],
      ['a pick has no size key', 2, (line) => ({ ...line, picks: [{ itemId: 'cola', name: 'كولا' }] })],
    ])('should throw a ConfigError when %s', (_, index, change) => {
      expectBadFullOrder(withLine(index, change));
    });
  });

  describe('bad bill', () => {
    test.each(['subtotal', 'discount', 'deliveryFee', 'deliveryFree', 'savings', 'total'])(
      'should throw a ConfigError when %s is missing',
      (key) => {
        expectBadFullOrder(withPart(cashDoc(), 'bill', (orderBill) => without(orderBill, key)));
      },
    );

    test.each<[string, Record<string, unknown>]>([
      ['the total is a fraction', { total: 403.5 }],
      ['the discount is negative', { discount: -50 }],
      ['the fee is negative', { deliveryFee: -25 }],
      ['deliveryFree is not a bool', { deliveryFree: 'no' }],
    ])('should throw a ConfigError when %s', (_, overrides) => {
      expectBadFullOrder(withPart(cashDoc(), 'bill', (orderBill) => ({ ...orderBill, ...overrides })));
    });
  });

  describe('bad account', () => {
    test('should throw a ConfigError when a transfer has no account', () => {
      const doc = transferDoc();

      expectBadFullOrder(withPart(doc, 'payment', (payment) => without(payment, 'to')));
    });

    test.each<[string, Record<string, unknown>]>([
      ['the account is not a map', { to: '01012345678' }],
      ['the Vodafone Cash number is not a mobile number', { to: { ...VODAFONE_CASH, number: '12345' } }],
      ['the Vodafone Cash account has no name', { to: { number: '01012345678' } }],
      ['Vodafone Cash has the InstaPay account', { to: INSTAPAY }],
      ['InstaPay has the Vodafone Cash account', { method: 'instapay', to: VODAFONE_CASH }],
      ['the InstaPay link is not https', { method: 'instapay', to: { ...INSTAPAY, link: 'http://ipn.eg/S/hika' } }],
      ['the InstaPay account has no link key', { method: 'instapay', to: without(INSTAPAY, 'link') }],
    ])('should throw a ConfigError when %s', (_, payment) => {
      expectBadFullOrder(transferDoc(payment));
    });
  });

  describe('bad cancel', () => {
    test.each<[string, unknown]>([
      ['a cancelled order has no cancel', undefined],
      ['the cancel is not a map', 'hold'],
      ['the cancel is by an unknown side', { by: 'restaurant', at: Timestamp.fromDate(cairo('22:00')) }],
      ['the cancel has no time', { by: 'hold' }],
    ])('should throw a ConfigError when %s', (_, cancel) => {
      expectBadFullOrder(cancelledDoc(cancel));
    });

    test('should throw a ConfigError when an order not cancelled has a cancel', () => {
      expectBadFullOrder({ ...transferDoc(), cancel: { by: 'hold', at: Timestamp.fromDate(cairo('22:00')) } });
    });
  });
});
