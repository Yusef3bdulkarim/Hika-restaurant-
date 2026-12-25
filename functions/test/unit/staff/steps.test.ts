import { describe, expect, test } from 'vitest';

import { cairoInstant } from '../../../src/core/cairo-time.js';
import type { FullOrder, FullTransfer, OrderReceipt, StoredTransfer } from '../../../src/orders/order-doc.js';
import type { OrderLine } from '../../../src/orders/order-lines.js';
import { cardKey, orderCard } from '../../../src/staff/order-card.js';
import { type StaffRecord, type Step, stepsFor } from '../../../src/staff/steps.js';

const NO_PICTURE = { hasPicture: false, cardGone: false, split: false };
const PICTURE = { hasPicture: true, cardGone: false, split: false };
const CARD_GONE = { hasPicture: false, cardGone: true, split: false };

function cairo(clock: string): Date {
  const [hour, minute] = clock.split(':').map(Number);
  return cairoInstant('2026-01-15', hour * 60 + minute);
}

function item(overrides: Partial<Extract<OrderLine, { type: 'item' }>> = {}): OrderLine {
  return {
    type: 'item',
    itemId: 'item',
    name: 'صنف',
    imageUrl: null,
    size: null,
    addons: [],
    flavors: [],
    note: null,
    qty: 1,
    unitPrice: 100,
    offerSaving: 0,
    ...overrides,
  };
}

function order(overrides: Partial<FullOrder> = {}): FullOrder {
  return {
    uid: 'user-1',
    status: 'received',
    createdAt: cairo('21:00'),
    time: { kind: 'asap', expectedAt: cairo('21:40') },
    waitsForOpening: null,
    balanceUsed: 0,
    code: null,
    payment: { method: 'cash' },
    number: 1024,
    type: 'pickup',
    address: null,
    contact: { name: 'أحمد', phone: '01123456789' },
    lines: [item()],
    bill: {
      subtotal: 100,
      discount: 0,
      deliveryFee: null,
      deliveryFree: false,
      balance: 0,
      savings: 0,
      total: 100,
    },
    cancel: null,
    ...overrides,
  };
}

function receipt(attempt: number): OrderReceipt {
  return { file: `receipt-${String(attempt)}.jpg`, sender: null, sentAt: cairo('21:10'), attempt };
}

function transferParts(overrides: Partial<Omit<StoredTransfer, 'method'>>): Omit<StoredTransfer, 'method'> {
  return { holdUntil: cairo('22:00'), reviewMinutes: 10, uploadFile: null, holdExtended: false, receipt: null, ...overrides };
}

function transfer(overrides: Partial<Omit<StoredTransfer, 'method'>> = {}): FullTransfer {
  return { ...transferParts(overrides), method: 'vodafoneCash', to: { number: '01000000000', name: 'هيكا' } };
}

const AWAITING = order({ status: 'awaitingReceipt', payment: transfer() });
const UNDER_REVIEW = order({
  status: 'underReview',
  payment: transfer({ uploadFile: 'receipt-1.jpg', receipt: receipt(1) }),
});
const HOLD_OVER = order({ status: 'cancelled', payment: transfer(), cancel: { by: 'hold', at: cairo('22:00') } });
const BY_PHONE = order({
  type: 'delivery',
  address: {
    id: 'home',
    label: 'home',
    name: null,
    areaId: 'd',
    areaName: 'قرية د',
    description: 'بجوار مسجد النور',
    location: null,
  },
  time: null,
});
const LONG_LINES = Array.from({ length: 50 }, (_, index) =>
  item({ name: `بيتزا ${String(index + 1)}`, note: 'ن'.repeat(500) }),
);

// The record as the sync writes it after it sent [shown] with nothing missing.
function seen(shown: FullOrder, overrides: Partial<StaffRecord> = {}): StaffRecord {
  const { payment } = shown;
  return {
    cardId: 7,
    cardKey: cardKey(shown),
    firstStatus: shown.status,
    itemsSent: orderCard(shown).items.length,
    receiptAttempt: payment.method !== 'cash' && payment.receipt !== null ? payment.receipt.attempt : 0,
    notices: [],
    ...overrides,
  };
}

// What the sync writes down after it sent [step] for [now].
function writeDown(record: StaffRecord | null, step: Step, now: FullOrder): StaffRecord {
  switch (step.kind) {
    case 'card':
      return {
        cardId: 8,
        cardKey: cardKey(now),
        firstStatus: record?.firstStatus ?? now.status,
        itemsSent: 0,
        receiptAttempt: record?.receiptAttempt ?? 0,
        notices: record?.notices ?? [],
      };
    case 'items':
      return { ...(record as StaffRecord), itemsSent: step.index + 1 };
    case 'edit':
      return { ...(record as StaffRecord), cardKey: cardKey(now) };
    case 'receipt':
      return { ...(record as StaffRecord), receiptAttempt: step.attempt };
    case 'notice':
      return { ...(record as StaffRecord), notices: [...(record as StaffRecord).notices, step.notice] };
  }
}

describe('stepsFor', () => {
  describe('when the group never saw the order', () => {
    test('should send the card with sound when the order is cash', () => {
      // Act
      const steps = stepsFor(order(), null, NO_PICTURE);

      // Assert
      expect(steps).toEqual([{ kind: 'card', silent: false }]);
    });

    test('should send the card without sound when the transfer is waiting', () => {
      const steps = stepsFor(AWAITING, null, NO_PICTURE);

      expect(steps).toEqual([{ kind: 'card', silent: true }]);
    });

    test('should send the card without sound then the picture when the receipt is under review', () => {
      const steps = stepsFor(UNDER_REVIEW, null, NO_PICTURE);

      expect(steps).toEqual([
        { kind: 'card', silent: true },
        { kind: 'receipt', attempt: 1 },
      ]);
    });

    test('should send the card only when the order is already cancelled with no picture', () => {
      const steps = stepsFor(HOLD_OVER, null, NO_PICTURE);

      expect(steps).toEqual([{ kind: 'card', silent: false }]);
    });

    test('should send the card then the cancel with sound when the order is already cancelled with a picture', () => {
      const steps = stepsFor(HOLD_OVER, null, PICTURE);

      expect(steps).toEqual([
        { kind: 'card', silent: false },
        { kind: 'notice', notice: 'cancelled', silent: false, hasPicture: true },
      ]);
    });

    test.each([
      ['the hours', cairo('11:00')],
      ['hand', null],
    ])('should send the card without sound when the order waits and it is closed by %s', (_, opensAt) => {
      const steps = stepsFor({ ...BY_PHONE, waitsForOpening: { opensAt } }, null, NO_PICTURE);

      expect(steps).toEqual([{ kind: 'card', silent: true }]);
    });

    test('should send the card with sound when the fee is by phone and the order does not wait', () => {
      const steps = stepsFor(BY_PHONE, null, NO_PICTURE);

      expect(steps).toEqual([{ kind: 'card', silent: false }]);
    });

    test('should send the card with sound when a set time order is sent at night', () => {
      const atNight = order({
        createdAt: cairo('04:00'),
        time: { kind: 'slot', from: cairo('18:00'), to: cairo('18:30') },
      });

      const steps = stepsFor(atNight, null, NO_PICTURE);

      expect(steps).toEqual([{ kind: 'card', silent: false }]);
    });

    test('should send the items silently under the card when the order is too long for one message', () => {
      const long = order({ lines: LONG_LINES });
      const count = orderCard(long).items.length;

      const steps = stepsFor(long, null, NO_PICTURE);

      expect(steps).toEqual([
        { kind: 'card', silent: false },
        ...Array.from({ length: count }, (_, index) => ({ kind: 'items', index })),
      ]);
    });
  });

  describe('when the group saw the order', () => {
    test('should edit the card then send the picture when the receipt was sent', () => {
      const steps = stepsFor(UNDER_REVIEW, seen(AWAITING), NO_PICTURE);

      expect(steps).toEqual([{ kind: 'edit' }, { kind: 'receipt', attempt: 1 }]);
    });

    test('should send the picture only when a second receipt does not change the card', () => {
      const second = order({
        status: 'underReview',
        payment: transfer({ uploadFile: 'receipt-2.jpg', receipt: receipt(2) }),
      });

      const steps = stepsFor(second, seen(UNDER_REVIEW), NO_PICTURE);

      expect(steps).toEqual([{ kind: 'receipt', attempt: 2 }]);
    });

    test('should edit the card then reply with sound when the transfer became cash', () => {
      const steps = stepsFor(order(), seen(AWAITING), NO_PICTURE);

      expect(steps).toEqual([{ kind: 'edit' }, { kind: 'notice', notice: 'cash' }]);
    });

    test('should edit the card and send no items when the items went out on their own and the order fits now', () => {
      const shown = { split: true };
      const sent = seen(AWAITING, { cardKey: cardKey(AWAITING, shown), itemsSent: orderCard(AWAITING, shown).items.length });

      const steps = stepsFor(order(), sent, { ...NO_PICTURE, split: true });

      expect(steps).toEqual([{ kind: 'edit' }, { kind: 'notice', notice: 'cash' }]);
    });

    test('should only edit the card when the transfer moved to the other method', () => {
      const instapay = order({
        status: 'awaitingReceipt',
        payment: { ...transferParts({}), method: 'instapay', to: { address: 'hika@instapay', name: 'هيكا', link: null } },
      });

      const steps = stepsFor(instapay, seen(AWAITING), NO_PICTURE);

      expect(steps).toEqual([{ kind: 'edit' }]);
    });

    test('should edit the card then reply without sound when the hold is over with no picture', () => {
      const steps = stepsFor(HOLD_OVER, seen(AWAITING), NO_PICTURE);

      expect(steps).toEqual([{ kind: 'edit' }, { kind: 'notice', notice: 'cancelled', silent: true, hasPicture: false }]);
    });

    test('should edit the card then reply with sound when the hold is over with a picture', () => {
      const steps = stepsFor(HOLD_OVER, seen(AWAITING), PICTURE);

      expect(steps).toEqual([{ kind: 'edit' }, { kind: 'notice', notice: 'cancelled', silent: false, hasPicture: true }]);
    });

    test('should edit the card then reply without sound when the customer cancelled with no picture', () => {
      const cancelled = order({ status: 'cancelled', payment: transfer(), cancel: { by: 'customer', at: cairo('21:20') } });

      const steps = stepsFor(cancelled, seen(AWAITING), NO_PICTURE);

      expect(steps).toEqual([{ kind: 'edit' }, { kind: 'notice', notice: 'cancelled', silent: true, hasPicture: false }]);
    });

    test('should edit the card then reply with sound when the customer cancelled with a picture', () => {
      const cancelled = order({
        status: 'cancelled',
        payment: transfer({ uploadFile: 'receipt-1.jpg' }),
        cancel: { by: 'customer', at: cairo('21:20') },
      });

      const steps = stepsFor(cancelled, seen(AWAITING), PICTURE);

      expect(steps).toEqual([{ kind: 'edit' }, { kind: 'notice', notice: 'cancelled', silent: false, hasPicture: true }]);
    });

    test('should send nothing when only the upload name changed', () => {
      const uploading = order({ status: 'awaitingReceipt', payment: transfer({ uploadFile: 'receipt-1.jpg' }) });

      const steps = stepsFor(uploading, seen(AWAITING), NO_PICTURE);

      expect(steps).toEqual([]);
    });

    test('should send nothing when only the hold was extended', () => {
      const extended = order({
        status: 'awaitingReceipt',
        payment: transfer({ holdUntil: cairo('22:30'), holdExtended: true }),
      });

      const steps = stepsFor(extended, seen(AWAITING), NO_PICTURE);

      expect(steps).toEqual([]);
    });

    test('should send nothing when everything was sent', () => {
      const steps = stepsFor(order(), seen(order(), { firstStatus: 'awaitingReceipt', notices: ['cash'] }), NO_PICTURE);

      expect(steps).toEqual([]);
    });

    test('should send nothing when a cancelled order was already told', () => {
      const steps = stepsFor(HOLD_OVER, seen(HOLD_OVER, { firstStatus: 'awaitingReceipt', notices: ['cancelled'] }), PICTURE);

      expect(steps).toEqual([]);
    });

    test('should not tell a cash order became cash when the group first saw it as cash', () => {
      const preparing = order({ status: 'preparing' });

      const steps = stepsFor(preparing, seen(order()), NO_PICTURE);

      expect(steps).toEqual([{ kind: 'edit' }]);
    });
  });

  describe('when the edit of the card was refused', () => {
    test('should send the card again without sound and keep what was sent under it', () => {
      const steps = stepsFor(UNDER_REVIEW, seen(AWAITING), CARD_GONE);

      expect(steps).toEqual([
        { kind: 'card', silent: true },
        { kind: 'receipt', attempt: 1 },
      ]);
    });

    test('should send the items again under the new card when the order is too long for one message', () => {
      const long = order({ lines: LONG_LINES, status: 'preparing' });
      const count = orderCard(long).items.length;

      const steps = stepsFor(long, seen(order({ lines: LONG_LINES })), CARD_GONE);

      expect(steps).toEqual([
        { kind: 'card', silent: true },
        ...Array.from({ length: count }, (_, index) => ({ kind: 'items', index })),
      ]);
    });
  });

  describe('when the sync stops after a step', () => {
    const lives: { name: string; now: FullOrder; record: StaffRecord | null; hasPicture: boolean }[] = [
      { name: 'a long cash order', now: order({ lines: LONG_LINES }), record: null, hasPicture: false },
      { name: 'an order first seen under review', now: UNDER_REVIEW, record: null, hasPicture: false },
      { name: 'an order first seen cancelled with a picture', now: HOLD_OVER, record: null, hasPicture: true },
      { name: 'an order first seen cancelled with no picture', now: HOLD_OVER, record: null, hasPicture: false },
      { name: 'a transfer that became cash', now: order(), record: seen(AWAITING), hasPicture: false },
      { name: 'a receipt then a hold over', now: { ...HOLD_OVER, payment: UNDER_REVIEW.payment }, record: seen(AWAITING), hasPicture: false },
    ];

    for (const { name, now, record, hasPicture } of lives) {
      test(`should give only the rest after each step when the order is ${name}`, () => {
        // Arrange
        const options = { hasPicture, cardGone: false, split: false };
        const all = stepsFor(now, record, options);
        let written = record;

        for (const [done, step] of all.entries()) {
          // Act
          written = writeDown(written, step, now);
          const rest = stepsFor(now, written, options);

          // Assert
          expect(rest).toEqual(all.slice(done + 1));
        }
      });
    }
  });
});
