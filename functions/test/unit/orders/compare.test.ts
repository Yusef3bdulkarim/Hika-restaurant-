import { describe, expect, test } from 'vitest';

import type { Bill, BillLine } from '../../../src/cart/bill.js';
import type { Payments, TransferMethod } from '../../../src/checkout/payments.js';
import { cairoInstant } from '../../../src/core/cairo-time.js';
import type { DeliveryArea } from '../../../src/core/delivery-area.js';
import { ConfigError } from '../../../src/core/errors.js';
import type { OpeningHours } from '../../../src/core/opening-hours.js';
import { type CompareInput, changesOf, type TimeChange } from '../../../src/orders/compare.js';
import type { OrderTime, PlaceOrderRequest } from '../../../src/orders/request.js';

// January is winter in Cairo. Hours of the restaurant: 11:00 → 3:00, last order 2:30. The night
// of Thursday 2026-01-15 runs to 3:00 on Friday 2026-01-16. The area takes 45 minutes, pickup 20.
// The bill of the design example: 2 feteer at 145 and a meal at 155 = 445, code 50, fee 25,
// balance 17, total 403.
const HOURS: OpeningHours = { opens: 660, closes: 180, lastOrder: 150, closedByHand: false };
const THURSDAY = '2026-01-15';
const FRIDAY = '2026-01-16';
const PICKUP_MINUTES = 20;
const CLOSED_BY_HAND: OpeningHours = { ...HOURS, closedByHand: true };
// After the closing, before the next opening.
const NIGHT = cairo(FRIDAY, '4:00');

const CENTER: DeliveryArea = { id: 'center', name: 'وسط البلد', fee: 25, minutes: 45, open: true };
const BY_PHONE: DeliveryArea = { id: 'farm', name: 'العزبة', fee: null, minutes: null, open: true };

const PAYMENTS: Pick<Payments, TransferMethod> = {
  vodafoneCash: { number: '01012345678', name: 'احمد محمد' },
  instapay: { address: 'hika@instapay', name: 'احمد محمد', link: null },
};

function cairo(date: string, clock: string): Date {
  const [hour, minute] = clock.split(':').map(Number);
  return cairoInstant(date, hour * 60 + minute);
}

function slotAt(date: string, clock: string): OrderTime {
  return { kind: 'slot', start: cairo(date, clock).toISOString() };
}

function okLine(key: string, unitPrice: number, overrides: Partial<BillLine> = {}): BillLine {
  return { key, status: 'ok', unitPrice, oldUnitPrice: null, outItemId: null, ...overrides };
}

function bill(overrides: Partial<Bill> = {}): Bill {
  return {
    lines: [okLine('line-1', 145), okLine('line-2', 155)],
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

// The bill of a by phone area: no fee, nothing added to the total.
function byPhoneBill(overrides: Partial<Bill> = {}): Bill {
  return bill({ deliveryFee: null, delivery: { areaId: 'farm', state: 'byPhone' }, total: 378, ...overrides });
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

// A by phone order as the app sends it: no fee seen, as soon as possible.
function byPhoneRequest(overrides: Partial<PlaceOrderRequest> = {}): PlaceOrderRequest {
  return request({ seen: { discount: 50, deliveryFee: null, balance: 17 }, ...overrides });
}

function input(overrides: Partial<CompareInput> = {}): CompareInput {
  return {
    request: request(),
    bill: bill(),
    area: CENTER,
    payments: PAYMENTS,
    hours: HOURS,
    pickupMinutes: PICKUP_MINUTES,
    now: cairo(THURSDAY, '20:00'),
    ...overrides,
  };
}

// A by phone order with nothing changed.
function byPhoneInput(overrides: Partial<CompareInput> = {}): CompareInput {
  return input({ request: byPhoneRequest(), bill: byPhoneBill(), area: BY_PHONE, ...overrides });
}

// Only the bill changed.
function billOnly(changed: Bill) {
  return { bill: changed, time: null, transferOff: null };
}

// Only the time changed.
function timeOnly(time: TimeChange) {
  return { bill: bill(), time, transferOff: null };
}

describe('changesOf', () => {
  describe('nothing changed', () => {
    test('should be null when the bill, the time and the payment are as the customer saw them', () => {
      expect(changesOf(input())).toBeNull();
    });

    test('should be null when only the points changed', () => {
      expect(changesOf(input({ bill: bill({ points: { points: 90, value: 9 } }) }))).toBeNull();
    });

    test('should be null when the chosen slot is still given', () => {
      expect(changesOf(input({ request: request({ time: slotAt(THURSDAY, '22:00') }) }))).toBeNull();
    });

    test('should be null when the chosen slot is on the second day', () => {
      expect(changesOf(input({ request: request({ time: slotAt(FRIDAY, '12:00') }) }))).toBeNull();
    });

    test('should be null when a transfer still has time and its method is on', () => {
      expect(changesOf(input({ request: request({ payment: 'vodafoneCash' }) }))).toBeNull();
    });

    test('should be null when a pickup slot is given with the pickup minutes', () => {
      const pickup = request({
        type: 'pickup',
        addressId: null,
        time: slotAt(THURSDAY, '20:30'),
        seen: { discount: 50, deliveryFee: null, balance: 17 },
      });

      const pickupBill = bill({ deliveryFee: null, delivery: null });

      expect(changesOf(input({ request: pickup, bill: pickupBill, area: null }))).toBeNull();
    });

    test('should be null when a delivery comes with no pickup minutes', () => {
      expect(changesOf(input({ pickupMinutes: null }))).toBeNull();
    });

    test('should be null when a by phone order is as the customer saw it', () => {
      expect(changesOf(input({ request: byPhoneRequest(), bill: byPhoneBill(), area: BY_PHONE }))).toBeNull();
    });
  });

  describe('lines', () => {
    test('should be changed when a price went up', () => {
      const changed = bill({
        lines: [okLine('line-1', 150, { status: 'priceChanged', oldUnitPrice: 145 }), okLine('line-2', 155)],
      });

      expect(changesOf(input({ bill: changed }))).toEqual(billOnly(changed));
    });

    test('should be changed when a price went down', () => {
      const changed = bill({
        lines: [okLine('line-1', 140, { status: 'priceChanged', oldUnitPrice: 145 }), okLine('line-2', 155)],
      });

      expect(changesOf(input({ bill: changed }))).toEqual(billOnly(changed));
    });

    test('should be changed when a line is sold out', () => {
      const changed = bill({
        lines: [okLine('line-1', 145, { status: 'soldOut' }), okLine('line-2', 155)],
      });

      expect(changesOf(input({ bill: changed }))).toEqual(billOnly(changed));
    });

    test('should be changed when a part of a meal is out', () => {
      const changed = bill({
        lines: [okLine('line-1', 145), okLine('line-2', 155, { status: 'mealPartOut', outItemId: 'cola' })],
      });

      expect(changesOf(input({ bill: changed }))).toEqual(billOnly(changed));
    });

    test('should be changed when a line is removed', () => {
      const changed = bill({
        lines: [okLine('line-1', 145), okLine('line-2', 155, { status: 'removed', unitPrice: null })],
      });

      expect(changesOf(input({ bill: changed }))).toEqual(billOnly(changed));
    });
  });

  describe('delivery fee', () => {
    test('should be changed when the fee went up', () => {
      const changed = bill({ deliveryFee: 30, delivery: { areaId: 'center', state: 'ok', fee: 30, free: false } });

      expect(changesOf(input({ bill: changed, area: { ...CENTER, fee: 30 } }))).toEqual(billOnly(changed));
    });

    test('should be changed when the fee went down', () => {
      const changed = bill({ deliveryFee: 20, delivery: { areaId: 'center', state: 'ok', fee: 20, free: false } });

      expect(changesOf(input({ bill: changed, area: { ...CENTER, fee: 20 } }))).toEqual(billOnly(changed));
    });

    test('should be changed when the delivery is free now', () => {
      const changed = bill({ deliveryFee: 0, delivery: { areaId: 'center', state: 'ok', fee: 25, free: true } });

      expect(changesOf(input({ bill: changed }))).toEqual(billOnly(changed));
    });

    test('should be changed when the area is by phone now', () => {
      const changed = byPhoneBill({ delivery: { areaId: 'center', state: 'byPhone' } });

      expect(changesOf(input({ bill: changed, area: { ...CENTER, fee: null, minutes: null } }))).toEqual(
        billOnly(changed),
      );
    });
  });

  describe('code and balance', () => {
    test('should be changed when the code is gone', () => {
      const changed = bill({ code: { code: 'HIKA50', state: 'used' } });

      expect(changesOf(input({ bill: changed }))).toEqual(billOnly(changed));
    });

    test('should be changed when the discount is smaller', () => {
      const changed = bill({ code: { code: 'HIKA50', state: 'applied', discount: 30 } });

      expect(changesOf(input({ bill: changed }))).toEqual(billOnly(changed));
    });

    test('should be changed when the balance used is lower', () => {
      const changed = bill({ balance: { available: 10, minUse: 10, applied: 10, left: 0 } });

      expect(changesOf(input({ bill: changed }))).toEqual(billOnly(changed));
    });
  });

  describe('area', () => {
    test('should be changed when the area is closed', () => {
      const changed = byPhoneBill({ delivery: { areaId: 'farm', state: 'closed' } });
      const closed = { ...BY_PHONE, open: false };

      expect(changesOf(input({ request: byPhoneRequest(), bill: changed, area: closed }))).toEqual(billOnly(changed));
    });

    test('should be changed when the area is missing', () => {
      const changed = byPhoneBill({ delivery: { areaId: 'farm', state: 'missing' } });

      expect(changesOf(input({ request: byPhoneRequest(), bill: changed, area: null }))).toEqual(billOnly(changed));
    });

    test('should be slot gone when the area of a set time is closed', () => {
      const changed = bill({ deliveryFee: null, delivery: { areaId: 'center', state: 'closed' } });
      const slot = request({ time: slotAt(THURSDAY, '22:00') });

      expect(changesOf(input({ request: slot, bill: changed, area: { ...CENTER, open: false } }))).toEqual({
        bill: changed,
        time: 'slotGone',
        transferOff: null,
      });
    });
  });

  describe('time', () => {
    test('should be ended when as soon as possible passes the closing', () => {
      expect(changesOf(input({ now: cairo(FRIDAY, '2:16') }))).toEqual(timeOnly('ended'));
    });

    test('should be closed when as soon as possible is after the last order', () => {
      expect(changesOf(input({ now: cairo(FRIDAY, '2:30') }))).toEqual(timeOnly('closed'));
    });

    test('should be slot gone when the slot has passed', () => {
      const slot = request({ time: slotAt(THURSDAY, '21:00') });

      expect(changesOf(input({ request: slot, now: cairo(THURSDAY, '20:30') }))).toEqual(timeOnly('slotGone'));
    });

    test('should be slot gone when the slot never existed', () => {
      const slot = request({ time: slotAt(THURSDAY, '22:10') });

      expect(changesOf(input({ request: slot }))).toEqual(timeOnly('slotGone'));
    });

    test('should be slot gone when a by phone order has a set time', () => {
      const slot = byPhoneRequest({ time: slotAt(THURSDAY, '22:00') });

      expect(changesOf(input({ request: slot, bill: byPhoneBill(), area: BY_PHONE }))).toEqual({
        bill: byPhoneBill(),
        time: 'slotGone',
        transferOff: null,
      });
    });

    test('should be closed when as soon as possible is closed by hand', () => {
      expect(changesOf(input({ hours: CLOSED_BY_HAND }))).toEqual(timeOnly('closed'));
    });
  });

  describe('by phone while closed', () => {
    test('should be null when a by phone order comes after the last order', () => {
      expect(changesOf(byPhoneInput({ now: cairo(FRIDAY, '2:30') }))).toBeNull();
    });

    test('should be null when a by phone order comes after the closing', () => {
      expect(changesOf(byPhoneInput({ now: NIGHT }))).toBeNull();
    });

    test('should be null when a by phone order comes while closed by hand', () => {
      expect(changesOf(byPhoneInput({ hours: CLOSED_BY_HAND }))).toBeNull();
    });

    test('should hold only the bill when a price changed', () => {
      const changed = byPhoneBill({
        lines: [okLine('line-1', 150, { status: 'priceChanged', oldUnitPrice: 145 }), okLine('line-2', 155)],
      });

      expect(changesOf(byPhoneInput({ bill: changed, now: NIGHT }))).toEqual(billOnly(changed));
    });

    test('should hold only the fee change when the area turned by phone', () => {
      const changed = byPhoneBill({ delivery: { areaId: 'center', state: 'byPhone' } });
      const turned = { ...CENTER, fee: null, minutes: null };

      expect(changesOf(input({ bill: changed, area: turned, now: NIGHT }))).toEqual(billOnly(changed));
    });

    test('should be by phone when the order pays by transfer', () => {
      const transfer = byPhoneRequest({ payment: 'vodafoneCash' });

      expect(changesOf(byPhoneInput({ request: transfer, now: NIGHT }))).toEqual({
        bill: byPhoneBill(),
        time: null,
        transferOff: 'byPhone',
      });
    });

    test('should be slot gone when the order has a set time', () => {
      const slot = byPhoneRequest({ time: slotAt(FRIDAY, '12:00') });

      expect(changesOf(byPhoneInput({ request: slot, now: NIGHT }))).toEqual({
        bill: byPhoneBill(),
        time: 'slotGone',
        transferOff: null,
      });
    });

    test('should be closed when the area has a fixed fee', () => {
      expect(changesOf(input({ now: NIGHT }))).toEqual(timeOnly('closed'));
    });

    test('should keep the area change when the area is closed', () => {
      const changed = byPhoneBill({ delivery: { areaId: 'farm', state: 'closed' } });

      expect(changesOf(byPhoneInput({ bill: changed, area: { ...BY_PHONE, open: false }, now: NIGHT }))).toEqual({
        bill: changed,
        time: 'closed',
        transferOff: null,
      });
    });

    test('should keep the area change when the area is missing', () => {
      const changed = byPhoneBill({ delivery: { areaId: 'farm', state: 'missing' } });

      expect(changesOf(byPhoneInput({ bill: changed, area: null, now: NIGHT }))).toEqual({
        bill: changed,
        time: 'closed',
        transferOff: null,
      });
    });
  });

  describe('transfer', () => {
    test('should be time when as soon as possible leaves 14 minutes to send the transfer', () => {
      const transfer = request({ payment: 'vodafoneCash' });

      expect(changesOf(input({ request: transfer, now: cairo(FRIDAY, '2:01') }))).toEqual({
        bill: bill(),
        time: null,
        transferOff: 'time',
      });
    });

    test('should be time when the slot leaves 14 minutes to send the transfer', () => {
      const transfer = request({ payment: 'instapay', time: slotAt(THURSDAY, '22:00') });

      expect(changesOf(input({ request: transfer, now: cairo(THURSDAY, '21:01') }))).toEqual({
        bill: bill(),
        time: null,
        transferOff: 'time',
      });
    });

    test('should be by phone when a transfer is sent for a by phone area', () => {
      const transfer = byPhoneRequest({ payment: 'vodafoneCash' });

      expect(changesOf(input({ request: transfer, bill: byPhoneBill(), area: BY_PHONE }))).toEqual({
        bill: byPhoneBill(),
        time: null,
        transferOff: 'byPhone',
      });
    });

    test('should be method off when the chosen method is off', () => {
      const transfer = request({ payment: 'vodafoneCash' });

      expect(changesOf(input({ request: transfer, payments: { ...PAYMENTS, vodafoneCash: null } }))).toEqual({
        bill: bill(),
        time: null,
        transferOff: 'methodOff',
      });
    });

    test('should be null when cash leaves 14 minutes', () => {
      expect(changesOf(input({ now: cairo(FRIDAY, '2:01') }))).toBeNull();
    });

    test('should be null when cash is sent and both methods are off', () => {
      expect(changesOf(input({ payments: { vodafoneCash: null, instapay: null } }))).toBeNull();
    });

    test('should be by phone before method off when both are true', () => {
      const transfer = byPhoneRequest({ payment: 'instapay' });
      const payments = { ...PAYMENTS, instapay: null };

      expect(changesOf(input({ request: transfer, bill: byPhoneBill(), area: BY_PHONE, payments }))).toEqual({
        bill: byPhoneBill(),
        time: null,
        transferOff: 'byPhone',
      });
    });

    test('should be time before method off when both are true', () => {
      const transfer = request({ payment: 'instapay' });

      expect(
        changesOf(input({ request: transfer, payments: { ...PAYMENTS, instapay: null }, now: cairo(FRIDAY, '2:01') })),
      ).toEqual({ bill: bill(), time: null, transferOff: 'time' });
    });

    test('should leave the time reason out when the chosen time is gone', () => {
      const transfer = request({ payment: 'vodafoneCash' });

      expect(changesOf(input({ request: transfer, now: cairo(FRIDAY, '2:16') }))).toEqual({
        bill: bill(),
        time: 'ended',
        transferOff: null,
      });
    });
  });

  describe('pickup minutes', () => {
    test('should throw a ConfigError when a pickup comes with no pickup minutes', () => {
      const seen = { discount: 50, deliveryFee: null, balance: 17 };
      const pickup = request({ type: 'pickup', addressId: null, seen });
      const pickupBill = bill({ deliveryFee: null, delivery: null });

      expect(() => changesOf(input({ request: pickup, bill: pickupBill, area: null, pickupMinutes: null }))).toThrow(
        ConfigError,
      );
    });
  });

  describe('more than one change', () => {
    test('should hold the bill and the time when both changed', () => {
      const changed = bill({ code: { code: 'HIKA50', state: 'used' } });
      const slot = request({ time: slotAt(THURSDAY, '21:00') });

      expect(changesOf(input({ request: slot, bill: changed, now: cairo(THURSDAY, '20:30') }))).toEqual({
        bill: changed,
        time: 'slotGone',
        transferOff: null,
      });
    });

    test('should hold the bill, the time and the transfer when all three changed', () => {
      const changed = bill({ deliveryFee: 30, delivery: { areaId: 'center', state: 'ok', fee: 30, free: false } });
      const transfer = request({ payment: 'vodafoneCash' });

      expect(
        changesOf(
          input({
            request: transfer,
            bill: changed,
            area: { ...CENTER, fee: 30 },
            payments: { ...PAYMENTS, vodafoneCash: null },
            now: cairo(FRIDAY, '2:16'),
          }),
        ),
      ).toEqual({ bill: changed, time: 'ended', transferOff: 'methodOff' });
    });
  });
});
