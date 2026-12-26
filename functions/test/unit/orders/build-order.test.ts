import { describe, expect, test } from 'vitest';

import type { Bill } from '../../../src/cart/bill.js';
import type { Payments } from '../../../src/checkout/payments.js';
import type { FullAddress } from '../../../src/core/address-doc.js';
import { cairoInstant } from '../../../src/core/cairo-time.js';
import type { DeliveryArea } from '../../../src/core/delivery-area.js';
import { ConfigError } from '../../../src/core/errors.js';
import type { OpeningHours } from '../../../src/core/opening-hours.js';
import { buildOrder, type OrderInput } from '../../../src/orders/build-order.js';
import type { OrderLine } from '../../../src/orders/order-lines.js';
import type { PlaceOrderRequest } from '../../../src/orders/request.js';

// January is winter in Cairo. Hours of the restaurant: 11:00 → 3:00, last order 2:30. The night
// of Thursday 2026-01-15 runs to 3:00 on Friday 2026-01-16. The area takes 45 minutes, pickup 20.
// The bill of the design example: 2 feteer at 145 and a meal at 155 = 445, code 50, fee 25,
// balance 17, total 403. A transfer is held 60 minutes.
const HOURS: OpeningHours = { opens: 660, closes: 180, lastOrder: 150, closedByHand: false };
const THURSDAY = '2026-01-15';
const FRIDAY = '2026-01-16';
const PICKUP_MINUTES = 20;

const CENTER: DeliveryArea = { id: 'center', name: 'وسط البلد', fee: 25, minutes: 45, open: true };
const BY_PHONE: DeliveryArea = { id: 'farm', name: 'العزبة', fee: null, minutes: null, open: true };

const HOME: FullAddress = {
  id: 'home',
  label: 'home',
  name: null,
  areaId: 'center',
  description: 'شارع المدرسة بجوار الجامع',
  location: { lat: 30.1, lng: 31.2 },
};

const VODAFONE_CASH = { number: '01012345678', name: 'احمد محمد' };
const INSTAPAY = { address: 'hika@instapay', name: 'محمد علي', link: 'https://ipn.eg/S/hika' };

const PAYMENTS: Payments = {
  vodafoneCash: VODAFONE_CASH,
  instapay: INSTAPAY,
  holdMinutes: 60,
  reviewMinutes: 10,
  problems: [],
};

const LINES: OrderLine[] = [
  {
    type: 'item',
    itemId: 'feteer',
    name: 'فطير مشكل',
    imageUrl: null,
    size: null,
    addons: [],
    flavors: [],
    note: null,
    qty: 2,
    unitPrice: 145,
    offerSaving: 0,
  },
  {
    type: 'meal',
    mealId: 'duo',
    name: 'وجبة دويتو',
    imageUrl: null,
    picks: [],
    note: null,
    qty: 1,
    unitPrice: 155,
  },
];

function cairo(date: string, clock: string): Date {
  const [hour, minute] = clock.split(':').map(Number);
  return cairoInstant(date, hour * 60 + minute);
}

function bill(overrides: Partial<Bill> = {}): Bill {
  return {
    lines: [
      { key: 'line-1', status: 'ok', unitPrice: 145, oldUnitPrice: null, outItemId: null },
      { key: 'line-2', status: 'ok', unitPrice: 155, oldUnitPrice: null, outItemId: null },
    ],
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
    lines: [
      {
        key: 'line-1',
        type: 'item',
        itemId: 'feteer',
        size: null,
        addonIds: [],
        flavors: {},
        qty: 2,
        unitPrice: 145,
        note: null,
      },
      { key: 'line-2', type: 'meal', mealId: 'duo', picks: [], qty: 1, unitPrice: 155, note: null },
    ],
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
    now: cairo(THURSDAY, '21:00'),
    request: request(),
    bill: bill(),
    lines: LINES,
    address: HOME,
    area: CENTER,
    user: { name: 'احمد محمد', phone: '01011112222', balance: 17 },
    payments: PAYMENTS,
    hours: HOURS,
    pickupMinutes: null,
    ...overrides,
  };
}

// A pickup of the same cart: no address, no area, no fee.
function pickupInput(overrides: Partial<OrderInput> = {}): OrderInput {
  return input({
    request: request({ type: 'pickup', addressId: null, seen: { discount: 50, deliveryFee: null, balance: 17 } }),
    bill: bill({ deliveryFee: null, delivery: null, total: 378 }),
    address: null,
    area: null,
    pickupMinutes: PICKUP_MINUTES,
    ...overrides,
  });
}

// A by phone area: no fee, no minutes.
function byPhoneInput(overrides: Partial<OrderInput> = {}): OrderInput {
  return input({
    request: request({ seen: { discount: 50, deliveryFee: null, balance: 17 } }),
    bill: bill({ deliveryFee: null, delivery: { areaId: 'farm', state: 'byPhone' }, total: 378 }),
    address: { ...HOME, areaId: 'farm' },
    area: BY_PHONE,
    ...overrides,
  });
}

function transferInput(overrides: Partial<OrderInput> = {}): OrderInput {
  return input({ request: request({ payment: 'vodafoneCash' }), ...overrides });
}

describe('buildOrder', () => {
  describe('order', () => {
    test('should build the received delivery order when it is paid in cash', () => {
      const now = cairo(THURSDAY, '21:00');

      const order = buildOrder(input({ now }));

      expect(order).toEqual({
        uid: 'user-1',
        number: 1001,
        status: 'received',
        createdAt: now,
        type: 'delivery',
        address: { ...HOME, areaName: 'وسط البلد' },
        contact: { name: 'احمد محمد', phone: '01098765432' },
        time: { kind: 'asap', expectedAt: cairo(THURSDAY, '21:45') },
        waitsForOpening: null,
        lines: LINES,
        bill: {
          subtotal: 445,
          discount: 50,
          deliveryFee: 25,
          deliveryFree: false,
          balance: 17,
          savings: 50,
          total: 403,
        },
        code: 'HIKA50',
        points: { points: 40, value: 4 },
        payment: { method: 'cash' },
      });
    });

    test('should await the receipt with the account, hold and review minutes when paid by transfer', () => {
      const order = buildOrder(transferInput());

      expect(order.status).toBe('awaitingReceipt');
      expect(order.payment).toEqual({
        method: 'vodafoneCash',
        to: VODAFONE_CASH,
        holdUntil: cairo(THURSDAY, '22:00'),
        reviewMinutes: 10,
      });
    });

    test('should have no address and no fee when it is a pickup', () => {
      const order = buildOrder(pickupInput());

      expect(order.type).toBe('pickup');
      expect(order.address).toBeNull();
      expect(order.bill).toEqual({
        subtotal: 445,
        discount: 50,
        deliveryFee: null,
        deliveryFree: false,
        balance: 17,
        savings: 50,
        total: 378,
      });
    });

    test('should expect a pickup after the pickup minutes when it is as soon as possible', () => {
      const order = buildOrder(pickupInput());

      expect(order.time).toEqual({ kind: 'asap', expectedAt: cairo(THURSDAY, '21:20') });
    });

    test('should keep the half hour of the slot when a time is set', () => {
      const time = { kind: 'slot', start: cairo(THURSDAY, '22:00').toISOString() } as const;

      const order = buildOrder(input({ request: request({ time }) }));

      expect(order.time).toEqual({ kind: 'slot', from: cairo(THURSDAY, '22:00'), to: cairo(THURSDAY, '22:30') });
    });

    test('should have no time and no fee when the fee is agreed by phone', () => {
      const order = buildOrder(byPhoneInput());

      expect(order.time).toBeNull();
      expect(order.bill.deliveryFee).toBeNull();
      expect(order.bill.total).toBe(378);
      expect(order.address?.areaName).toBe('العزبة');
    });
  });

  describe('waiting for the opening', () => {
    const CLOSED_BY_HAND: OpeningHours = { ...HOURS, closedByHand: true };

    test.each([
      ['4:00, after the closing', '04:00'],
      ['10:59, before the opening', '10:59'],
      ['2:30, the last order', '02:30'],
    ])('should wait for 11:00 of the same date when a by phone order comes at %s', (_, clock) => {
      const order = buildOrder(byPhoneInput({ now: cairo(FRIDAY, clock) }));

      expect(order.waitsForOpening).toEqual({ opensAt: cairo(FRIDAY, '11:00') });
    });

    test('should stay received with no time when it waits', () => {
      const order = buildOrder(byPhoneInput({ now: cairo(FRIDAY, '04:00') }));

      expect(order).toMatchObject({ status: 'received', time: null });
    });

    test.each([
      ['inside the hours', cairo(THURSDAY, '21:00')],
      ['outside the hours', cairo(FRIDAY, '04:00')],
    ])('should wait with no opening when the restaurant is closed by hand %s', (_, now) => {
      const order = buildOrder(byPhoneInput({ now, hours: CLOSED_BY_HAND }));

      expect(order.waitsForOpening).toEqual({ opensAt: null });
    });

    test.each([
      ['at 11:00, the opening', cairo(FRIDAY, '11:00')],
      ['at 21:00', cairo(THURSDAY, '21:00')],
      ['a minute before the last order', cairo(FRIDAY, '02:29')],
    ])('should not wait when a by phone order comes while open, %s', (_, now) => {
      expect(buildOrder(byPhoneInput({ now })).waitsForOpening).toBeNull();
    });

    test('should not wait when a set time of a fixed fee area is sent while closed', () => {
      const time = { kind: 'slot', start: cairo(FRIDAY, '13:00').toISOString() } as const;

      const order = buildOrder(input({ now: cairo(FRIDAY, '04:00'), request: request({ time }) }));

      expect(order.waitsForOpening).toBeNull();
    });

    // changesOf refuses these two while closed, so they never get here; the field still stays null.
    test.each([
      ['a fixed fee area', input({ now: cairo(FRIDAY, '04:00') })],
      ['a pickup', pickupInput({ now: cairo(FRIDAY, '04:00') })],
    ])('should not wait when it is %s', (_, closedInput) => {
      expect(buildOrder(closedInput).waitsForOpening).toBeNull();
    });
  });

  describe('contact', () => {
    test('should have a null name when the profile has no name', () => {
      const order = buildOrder(input({ user: { phone: '01011112222' } }));

      expect(order.contact).toEqual({ name: null, phone: '01098765432' });
    });

    test('should throw a ConfigError when the profile name is blank', () => {
      expect(() => buildOrder(input({ user: { name: ' ' } }))).toThrow(ConfigError);
    });
  });

  describe('bill', () => {
    test('should add up to the total when it has a code, a fee and a balance', () => {
      const { bill: orderBill } = buildOrder(input());

      expect(orderBill.subtotal - orderBill.discount + (orderBill.deliveryFee ?? 0) - orderBill.balance).toBe(403);
      expect(orderBill.total).toBe(403);
    });

    test('should have a fee of 0 marked free when the delivery is free', () => {
      const freeBill = bill({
        deliveryFee: 0,
        delivery: { areaId: 'center', state: 'ok', fee: 25, free: true },
        savings: 75,
        total: 378,
      });

      const order = buildOrder(input({ bill: freeBill }));

      expect(order.bill).toMatchObject({ deliveryFee: 0, deliveryFree: true, savings: 75, total: 378 });
    });

    test('should have no code and no discount when the code does not count', () => {
      const belowMin = bill({ code: { code: 'HIKA50', state: 'belowMin', minOrder: 500, left: 55 } });

      const order = buildOrder(input({ bill: belowMin }));

      expect(order.code).toBeNull();
      expect(order.bill.discount).toBe(0);
    });

    test('should have no points when the bill gives none', () => {
      const order = buildOrder(input({ bill: bill({ points: null }) }));

      expect(order.points).toBeNull();
    });
  });

  describe('hold', () => {
    test('should hold for the hold minutes when the closing is far', () => {
      const order = buildOrder(transferInput({ now: cairo(THURSDAY, '21:00') }));

      expect(order.payment).toMatchObject({ holdUntil: cairo(THURSDAY, '22:00') });
    });

    test('should hold until the closing less the minutes when it comes first', () => {
      const order = buildOrder(transferInput({ now: cairo(FRIDAY, '02:00') }));

      expect(order.payment).toMatchObject({ holdUntil: cairo(FRIDAY, '02:15') });
    });

    test('should hold until the slot less the minutes when it comes first', () => {
      const slot = { kind: 'slot', start: cairo(THURSDAY, '22:00').toISOString() } as const;

      const order = buildOrder(
        transferInput({ now: cairo(THURSDAY, '21:00'), request: request({ payment: 'vodafoneCash', time: slot }) }),
      );

      expect(order.payment).toMatchObject({ holdUntil: cairo(THURSDAY, '21:15') });
    });
  });

  describe('account', () => {
    test('should copy only the InstaPay account when InstaPay is chosen', () => {
      const order = buildOrder(input({ request: request({ payment: 'instapay' }) }));

      expect(order.payment).toEqual({
        method: 'instapay',
        to: INSTAPAY,
        holdUntil: cairo(THURSDAY, '22:00'),
        reviewMinutes: 10,
      });
    });

    test('should keep its own copy of the account when the config changes later', () => {
      const account = { ...VODAFONE_CASH };
      const order = buildOrder(transferInput({ payments: { ...PAYMENTS, vodafoneCash: account } }));

      account.number = '01099999999';

      expect(order.payment).toMatchObject({ to: { number: '01012345678' } });
    });
  });

  describe('programming errors', () => {
    test('should throw when a delivery has no area', () => {
      expect(() => buildOrder(input({ area: null }))).toThrow('No area for a delivery');
    });

    test('should throw when the chosen transfer method is off', () => {
      expect(() => buildOrder(transferInput({ payments: { ...PAYMENTS, vodafoneCash: null } }))).toThrow(
        'Transfer method off: vodafoneCash',
      );
    });
  });
});
