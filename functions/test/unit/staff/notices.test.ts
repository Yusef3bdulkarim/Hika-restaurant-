import { describe, expect, test } from 'vitest';

import { ConfigError } from '../../../src/core/errors.js';
import type { FullOrder, FullPayment, OrderReceipt } from '../../../src/orders/order-doc.js';
import { CAPTION_MAX, cancelNotice, cashNotice, receiptCaption } from '../../../src/staff/notices.js';

// The design example of the plan: order 1024, 403 to pay.
const NBSP = '\u00A0';
const EGP = `${NBSP}ج.م`;
const PICTURE_LINES = ['رفع العميل صورة ولم يرسلها · اتصل به قبل أي شيء', '+201123456789'];

function order(overrides: Partial<FullOrder> = {}): FullOrder {
  return {
    uid: 'user-1',
    status: 'received',
    createdAt: new Date('2026-01-15T19:00:00Z'),
    time: { kind: 'asap', expectedAt: new Date('2026-01-15T19:40:00Z') },
    waitsForOpening: null,
    balanceUsed: 0,
    code: null,
    payment: { method: 'cash' },
    number: 1024,
    type: 'pickup',
    address: null,
    contact: { name: 'أحمد', phone: '01123456789' },
    lines: [
      {
        type: 'item',
        itemId: 'item',
        name: 'صاروخ فراخ',
        imageUrl: null,
        size: null,
        addons: [],
        flavors: [],
        note: null,
        qty: 1,
        unitPrice: 403,
        offerSaving: 0,
      },
    ],
    bill: {
      subtotal: 403,
      discount: 0,
      deliveryFee: null,
      deliveryFree: false,
      balance: 0,
      savings: 0,
      total: 403,
    },
    cancel: null,
    ...overrides,
  };
}

function receipt(overrides: Partial<OrderReceipt> = {}): OrderReceipt {
  return {
    file: 'receipt-1.jpg',
    sender: '01123456789',
    sentAt: new Date('2026-01-15T19:05:00Z'),
    attempt: 1,
    ...overrides,
  };
}

function transfer(
  method: 'vodafoneCash' | 'instapay',
  sent: OrderReceipt | null = receipt(),
  address = 'hika@instapay',
): FullPayment {
  const common = {
    holdUntil: new Date('2026-01-15T19:20:00Z'),
    reviewMinutes: 10,
    uploadFile: sent === null ? null : sent.file,
    holdExtended: false,
    receipt: sent,
  };
  return method === 'vodafoneCash'
    ? { ...common, method, to: { number: '01000000000', name: 'هيكا' } }
    : { ...common, method, to: { address, name: 'هيكا', link: null } };
}

function sentOrder(payment: FullPayment): FullOrder {
  return order({ status: 'underReview', payment });
}

function cancelled(by: 'hold' | 'customer'): FullOrder {
  return order({
    status: 'cancelled',
    payment: transfer('vodafoneCash', null),
    cancel: { by, at: new Date('2026-01-15T19:20:00Z') },
  });
}

describe('receiptCaption', () => {
  test('should write the amount our number and the sender number when the receipt is Vodafone Cash', () => {
    // Arrange
    const input = sentOrder(transfer('vodafoneCash'));

    // Act
    const result = receiptCaption(input);

    // Assert
    expect(result).toBe(
      ['إيصال طلب 1024', `403${EGP} على Vodafone Cash`, 'حسابنا 01000000000', 'محول من 01123456789', 'المحاولة 1'].join(
        '\n',
      ),
    );
  });

  test('should write our address and the sender name when the receipt is InstaPay with a name', () => {
    const input = sentOrder(transfer('instapay', receipt({ sender: 'محمد علي', attempt: 2 })));

    const result = receiptCaption(input);

    expect(result).toBe(
      ['إيصال طلب 1024', `403${EGP} على InstaPay`, 'حسابنا hika@instapay', 'محول من محمد علي', 'المحاولة 2'].join('\n'),
    );
  });

  test('should say the customer gave no name when the InstaPay sender is null', () => {
    const input = sentOrder(transfer('instapay', receipt({ sender: null })));

    const result = receiptCaption(input);

    expect(result.split('\n')[3]).toBe('لم يكتب العميل اسم المحول');
  });

  test('should keep the whole name and escape it when the sender name is 60 characters of HTML', () => {
    const name = '<b>'.repeat(20);
    const input = sentOrder(transfer('instapay', receipt({ sender: name })));

    const result = receiptCaption(input);

    expect(result.split('\n')[3]).toBe(`محول من ${'&lt;b&gt;'.repeat(20)}`);
  });

  test('should stay within the caption limit when the name is 60 characters that all escape', () => {
    const input = order({
      status: 'underReview',
      payment: transfer('instapay', receipt({ sender: '&'.repeat(60), attempt: 999_999 })),
      bill: { ...order().bill, total: 9_999_999 },
    });

    const result = receiptCaption(input);

    expect(result.length).toBeLessThanOrEqual(CAPTION_MAX);
  });

  test('should throw a ConfigError when the caption is over the limit', () => {
    const input = sentOrder(transfer('instapay', receipt(), 'a'.repeat(CAPTION_MAX)));

    expect(() => receiptCaption(input)).toThrow(ConfigError);
  });

  test('should throw a ConfigError when the order is cash', () => {
    expect(() => receiptCaption(order())).toThrow(ConfigError);
  });

  test('should throw a ConfigError when the receipt is not sent yet', () => {
    const input = order({
      status: 'awaitingReceipt',
      payment: transfer('vodafoneCash', null),
    });

    expect(() => receiptCaption(input)).toThrow(ConfigError);
  });
});

describe('cashNotice', () => {
  test('should say the kitchen can start when the order changed to cash', () => {
    const result = cashNotice(order());

    expect(result).toBe('طلب 1024 أصبح نقدا · يمكن بدء التحضير');
  });

  test('should throw a ConfigError when the order is still a transfer', () => {
    expect(() => cashNotice(sentOrder(transfer('instapay')))).toThrow(ConfigError);
  });
});

describe('cancelNotice', () => {
  test('should say the transfer time is over when the hold ended without a picture', () => {
    const result = cancelNotice(cancelled('hold'), false);

    expect(result).toBe('طلب 1024 ملغي · انتهى وقت التحويل');
  });

  test('should add the call line and the phone when the hold ended with a picture', () => {
    const result = cancelNotice(cancelled('hold'), true);

    expect(result).toBe(['طلب 1024 ملغي · انتهى وقت التحويل', ...PICTURE_LINES].join('\n'));
  });

  test('should say the customer cancelled when there is no picture', () => {
    const result = cancelNotice(cancelled('customer'), false);

    expect(result).toBe('طلب 1024 ملغي · ألغاه العميل');
  });

  test('should add the call line and the phone when the customer cancelled with a picture', () => {
    const result = cancelNotice(cancelled('customer'), true);

    expect(result).toBe(['طلب 1024 ملغي · ألغاه العميل', ...PICTURE_LINES].join('\n'));
  });

  test('should stay within the caption limit when it goes under the picture', () => {
    const result = cancelNotice(cancelled('customer'), true);

    expect(result.length).toBeLessThanOrEqual(CAPTION_MAX);
  });

  test('should throw a ConfigError when the order is not cancelled', () => {
    expect(() => cancelNotice(order(), false)).toThrow(ConfigError);
  });
});
