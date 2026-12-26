import { describe, expect, test } from 'vitest';

import { cairoInstant } from '../../../src/core/cairo-time.js';
import { ConfigError } from '../../../src/core/errors.js';
import type { FullOrder, FullTransfer } from '../../../src/orders/order-doc.js';
import type { OrderLine } from '../../../src/orders/order-lines.js';
import { cardKey, MESSAGE_MAX, orderCard } from '../../../src/staff/order-card.js';

// The design example of the plan: order 1024, Thursday 2026-01-15, to arrive at 21:40 in Cairo.
const NBSP = '\u00A0';
const EGP = `${NBSP}ج.م`;
const MAP = '<a href="https://maps.google.com/?q=30.1,31.2">الموقع على الخريطة</a>';

const LINES: OrderLine[] = [
  item({
    name: 'بيتزا ميكس لحوم',
    size: 'medium',
    addons: [{ id: 'cheese-fries', name: 'بطاطس بالجبن' }],
    note: 'بدون بصل',
  }),
  item({ name: 'صاروخ فراخ' }),
  item({ name: 'صوص رانش', qty: 2 }),
];

const ITEMS = ['1× بيتزا ميكس لحوم · متوسط', '   بطاطس بالجبن', '   ملاحظة · بدون بصل', '1× صاروخ فراخ', '2× صوص رانش'];
const CUSTOMER = ['أحمد', '+201123456789', 'منطقة ج', 'بجوار مسجد النور', MAP];

function item(overrides: Partial<Extract<OrderLine, { type: 'item' }>>): OrderLine {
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

function cairo(date: string, clock: string): Date {
  const [hour, minute] = clock.split(':').map(Number);
  return cairoInstant(date, hour * 60 + minute);
}

function order(overrides: Partial<FullOrder> = {}): FullOrder {
  return {
    uid: 'user-1',
    status: 'received',
    createdAt: cairo('2026-01-15', '21:00'),
    time: { kind: 'asap', expectedAt: cairo('2026-01-15', '21:40') },
    waitsForOpening: null,
    balanceUsed: 17,
    code: 'HIKA50',
    payment: { method: 'cash' },
    number: 1024,
    type: 'delivery',
    address: {
      id: 'home',
      label: 'home',
      name: null,
      areaId: 'c',
      areaName: 'منطقة ج',
      description: 'بجوار مسجد النور',
      location: { lat: 30.1, lng: 31.2 },
    },
    contact: { name: 'أحمد', phone: '01123456789' },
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
    cancel: null,
    ...overrides,
  };
}

function transfer(method: 'vodafoneCash' | 'instapay'): FullTransfer {
  const common = {
    holdUntil: cairo('2026-01-15', '22:00'),
    reviewMinutes: 10,
    uploadFile: null,
    holdExtended: false,
    receipt: null,
  };
  return method === 'vodafoneCash'
    ? { ...common, method, to: { number: '01000000000', name: 'هيكا' } }
    : { ...common, method, to: { address: 'hika@instapay', name: 'هيكا', link: null } };
}

function text(...parts: string[][]): string {
  return parts.map((lines) => lines.join('\n')).join('\n\n');
}

function bill(fee: string, total = `الإجمالي 403${EGP}`): string[] {
  return [
    `المجموع 445${EGP}`,
    `كود HIKA50 · خصم 50${EGP}`,
    ...(fee === '' ? [] : [fee]),
    `الرصيد المستخدم 17${EGP}`,
    total,
  ];
}

const HEAD = ['طلب 1024 · توصيل', `الوصول 9:40${NBSP}م`];
const BILL = bill(`التوصيل 25${EGP}`);

describe('orderCard', () => {
  test('should write the design example when the order is a cash delivery as soon as possible', () => {
    // Act
    const result = orderCard(order());

    // Assert
    expect(result).toEqual({ card: text([...HEAD, 'الدفع نقدا'], ITEMS, BILL, CUSTOMER), items: [] });
  });

  test('should say not to start when the transfer is waiting', () => {
    const result = orderCard(order({ status: 'awaitingReceipt', payment: transfer('vodafoneCash') }));

    expect(result.card).toBe(
      text([...HEAD, 'في انتظار التحويل · لا تبدأ التحضير', 'الدفع Vodafone Cash'], ITEMS, BILL, CUSTOMER),
    );
  });

  test('should say the receipt is under review when the receipt was sent', () => {
    const result = orderCard(order({ status: 'underReview', payment: transfer('instapay') }));

    expect(result.card).toBe(
      text([...HEAD, 'الإيصال قيد المراجعة · لا تبدأ التحضير', 'الدفع InstaPay'], ITEMS, BILL, CUSTOMER),
    );
  });

  test('should say the transfer time ended when the hold cancelled it', () => {
    const result = orderCard(
      order({
        status: 'cancelled',
        payment: transfer('vodafoneCash'),
        cancel: { by: 'hold', at: cairo('2026-01-15', '22:00') },
      }),
    );

    expect(result.card).toBe(text([...HEAD, 'ملغي · انتهى وقت التحويل', 'الدفع Vodafone Cash'], ITEMS, BILL, CUSTOMER));
  });

  test('should say the customer cancelled when the customer cancelled it', () => {
    const result = orderCard(
      order({
        status: 'cancelled',
        payment: transfer('instapay'),
        cancel: { by: 'customer', at: cairo('2026-01-15', '21:10') },
      }),
    );

    expect(result.card).toBe(text([...HEAD, 'ملغي · ألغاه العميل', 'الدفع InstaPay'], ITEMS, BILL, CUSTOMER));
  });

  test('should write the pickup time and leave out the fee and the place when it is a pickup', () => {
    const result = orderCard(
      order({
        type: 'pickup',
        address: null,
        time: { kind: 'asap', expectedAt: cairo('2026-01-15', '21:20') },
        bill: { ...order().bill, deliveryFee: null, total: 378 },
      }),
    );

    expect(result.card).toBe(
      text(
        ['طلب 1024 · استلام من الفرع', `الاستلام 9:20${NBSP}م`, 'الدفع نقدا'],
        ITEMS,
        bill('', `الإجمالي 378${EGP}`),
        ['أحمد', '+201123456789'],
      ),
    );
  });

  test('should write the day and the slot when it is for a set time', () => {
    const result = orderCard(
      order({ time: { kind: 'slot', from: cairo('2026-10-22', '18:00'), to: cairo('2026-10-22', '18:30') } }),
    );

    expect(result.card).toBe(
      text(
        ['طلب 1024 · توصيل', `الخميس 22${NBSP}أكتوبر · 6:00${NBSP}م إلى 6:30${NBSP}م`, 'الدفع نقدا'],
        ITEMS,
        BILL,
        CUSTOMER,
      ),
    );
  });

  test('should ask to call the customer and total without the delivery when the fee is by phone', () => {
    const result = orderCard(order({ time: null, bill: { ...order().bill, deliveryFee: null, total: 378 } }));

    expect(result.card).toBe(
      text(
        ['طلب 1024 · توصيل', 'اتصل بالعميل لتحديد الرسوم', 'الدفع نقدا'],
        ITEMS,
        bill('التوصيل يحدد بالتليفون', `الإجمالي من غير التوصيل 378${EGP}`),
        CUSTOMER,
      ),
    );
  });

  test('should ask to call the customer when the fee is by phone and a time is there too', () => {
    const result = orderCard(order({ bill: { ...order().bill, deliveryFee: null, total: 378 } }));

    expect(result.card.split('\n')[1]).toBe('اتصل بالعميل لتحديد الرسوم');
  });

  test.each([
    ['with the hour', 'the hours', cairo('2026-01-16', '11:00'), `اتصل بالعميل بعد الفتح الساعة 11:00${NBSP}ص لتحديد الرسوم`],
    ['with no hour', 'hand', null, 'اتصل بالعميل بعد الفتح لتحديد الرسوم'],
  ])('should ask to call after the opening %s when the order waits and it is closed by %s', (_, __, opensAt, call) => {
    const result = orderCard(
      order({ time: null, waitsForOpening: { opensAt }, bill: { ...order().bill, deliveryFee: null, total: 378 } }),
    );

    expect(result.card).toBe(
      text(
        ['طلب 1024 · توصيل', call, 'الدفع نقدا'],
        ITEMS,
        bill('التوصيل يحدد بالتليفون', `الإجمالي من غير التوصيل 378${EGP}`),
        CUSTOMER,
      ),
    );
  });

  test('should say the delivery is free when the delivery is free', () => {
    const result = orderCard(order({ bill: { ...order().bill, deliveryFee: 0, deliveryFree: true, total: 378 } }));

    expect(result.card).toBe(
      text([...HEAD, 'الدفع نقدا'], ITEMS, bill('التوصيل مجاني', `الإجمالي 378${EGP}`), CUSTOMER),
    );
  });

  test('should leave out the code line when there is no code', () => {
    const result = orderCard(order({ code: null, bill: { ...order().bill, discount: 0, total: 453 } }));

    expect(result.card).toBe(
      text(
        [...HEAD, 'الدفع نقدا'],
        ITEMS,
        [`المجموع 445${EGP}`, `التوصيل 25${EGP}`, `الرصيد المستخدم 17${EGP}`, `الإجمالي 453${EGP}`],
        CUSTOMER,
      ),
    );
  });

  test('should leave out the balance line when no balance was used', () => {
    const result = orderCard(order({ balanceUsed: 0, bill: { ...order().bill, balance: 0, total: 420 } }));

    expect(result.card).toBe(
      text(
        [...HEAD, 'الدفع نقدا'],
        ITEMS,
        [`المجموع 445${EGP}`, `كود HIKA50 · خصم 50${EGP}`, `التوصيل 25${EGP}`, `الإجمالي 420${EGP}`],
        CUSTOMER,
      ),
    );
  });

  test('should leave out the name line when the customer has no name', () => {
    const result = orderCard(order({ contact: { name: null, phone: '01123456789' } }));

    expect(result.card).toBe(text([...HEAD, 'الدفع نقدا'], ITEMS, BILL, CUSTOMER.slice(1)));
  });

  test('should leave out the map line when the location was not shared', () => {
    const base = order();
    const result = orderCard(order({ address: base.address && { ...base.address, location: null } }));

    expect(result.card).toBe(text([...HEAD, 'الدفع نقدا'], ITEMS, BILL, CUSTOMER.slice(0, -1)));
  });

  test('should write each part of a meal with its size and a flavor taken twice with its count', () => {
    const lines: OrderLine[] = [
      {
        type: 'meal',
        mealId: 'duo',
        name: 'وجبة دويتو',
        imageUrl: null,
        picks: [
          { itemId: 'margherita', name: 'بيتزا مارجريتا', size: 'small' },
          { itemId: 'cola', name: 'كولا', size: null },
        ],
        note: 'كولا ساقعة',
        qty: 1,
        unitPrice: 235,
      },
      item({
        name: 'صوص',
        flavors: [
          { id: 'ranch', name: 'رانش', count: 2 },
          { id: 'bbq', name: 'باربكيو', count: 1 },
        ],
      }),
    ];

    const result = orderCard(order({ lines }));

    expect(result.card).toBe(
      text(
        [...HEAD, 'الدفع نقدا'],
        [
          '1× وجبة دويتو',
          '   بيتزا مارجريتا · صغير',
          '   كولا',
          '   ملاحظة · كولا ساقعة',
          '1× صوص',
          '   رانش 2×',
          '   باربكيو',
        ],
        BILL,
        CUSTOMER,
      ),
    );
  });

  test('should write the customer text as plain words when it holds HTML', () => {
    const result = orderCard(
      order({
        contact: { name: '<b>أحمد</b>', phone: '01123456789' },
        lines: [item({ name: 'صاروخ فراخ', note: '<a href="x">هنا</a> & بسرعة' })],
      }),
    );

    expect(result.card).toBe(
      text(
        [...HEAD, 'الدفع نقدا'],
        ['1× صاروخ فراخ', '   ملاحظة · &lt;a href="x"&gt;هنا&lt;/a&gt; &amp; بسرعة'],
        BILL,
        ['&lt;b&gt;أحمد&lt;/b&gt;', ...CUSTOMER.slice(1)],
      ),
    );
  });

  describe('when the order is too long for one message', () => {
    const lines = Array.from({ length: 50 }, (_, index) =>
      item({ name: `بيتزا ${String(index + 1)}`, size: 'large', note: 'ن'.repeat(500) }),
    );
    const HEADING = 'أصناف طلب 1024\n\n';
    const blocks = lines.map((_, index) => `1× بيتزا ${String(index + 1)} · كبير\n   ملاحظة · ${'ن'.repeat(500)}`);

    test('should keep everything but the items in the card', () => {
      const result = orderCard(order({ lines }));

      expect(result.card).toBe(text([...HEAD, 'الدفع نقدا'], BILL, CUSTOMER));
    });

    test('should send the items in more than one message of 4096 at most', () => {
      const result = orderCard(order({ lines }));

      expect(result.items.length).toBeGreaterThan(1);
      for (const message of result.items) expect(message.length).toBeLessThanOrEqual(MESSAGE_MAX);
    });

    test('should head each message of items with its order number', () => {
      const result = orderCard(order({ lines }));

      for (const message of result.items) expect(message.startsWith(HEADING)).toBe(true);
    });

    test('should send every item line in order when the items are split', () => {
      const result = orderCard(order({ lines }));

      const bodies = result.items.map((message) => message.slice(HEADING.length));
      expect(bodies.join('\n')).toBe(blocks.join('\n'));
    });

    test('should keep each item whole in one message when the items are split', () => {
      const result = orderCard(order({ lines }));

      for (const block of blocks) expect(result.items.filter((message) => message.includes(block))).toHaveLength(1);
    });
  });

  test('should keep the items out of the card when split is asked and the order fits in one message', () => {
    const result = orderCard(order(), { split: true });

    expect(result).toEqual({
      card: text([...HEAD, 'الدفع نقدا'], BILL, CUSTOMER),
      items: [`أصناف طلب 1024\n\n${ITEMS.join('\n')}`],
    });
  });

  test.each([
    ['receiptRejected', 'delivery', 'الإيصال اترفض'],
    ['preparing', 'delivery', 'قيد التحضير'],
    ['onTheWay', 'delivery', 'في الطريق'],
    ['ready', 'pickup', 'جاهز للاستلام'],
    ['delivered', 'delivery', 'تم التوصيل'],
    ['delivered', 'pickup', 'تم الاستلام'],
  ] as const)('should name the state when the status is %s on a %s', (status, type, name) => {
    const result = orderCard(
      order({
        status,
        type,
        address: type === 'pickup' ? null : order().address,
        bill: type === 'pickup' ? { ...order().bill, deliveryFee: null } : order().bill,
      }),
    );

    expect(result.card.split('\n')[2]).toBe(name);
  });

  test('should throw ConfigError when a cancelled order has no cancel', () => {
    expect(() => orderCard(order({ status: 'cancelled', cancel: null }))).toThrow(ConfigError);
  });

  test('should throw ConfigError when a delivery with its fee has no time', () => {
    expect(() => orderCard(order({ time: null }))).toThrow(ConfigError);
  });

  test('should throw ConfigError when one item is longer than a message', () => {
    const lines = [item({ name: 'بيتزا', note: '&'.repeat(1000) })];

    expect(() => orderCard(order({ lines }))).toThrow(ConfigError);
  });
});

describe('cardKey', () => {
  test('should give the same key when the order is the same', () => {
    expect(cardKey(order())).toBe(cardKey(order()));
  });

  test('should give another key when the items are split out of the card', () => {
    expect(cardKey(order(), { split: true })).not.toBe(cardKey(order(), { split: false }));
  });

  test('should give another key when the status changes', () => {
    expect(cardKey(order({ status: 'underReview', payment: transfer('instapay') }))).not.toBe(
      cardKey(order({ status: 'awaitingReceipt', payment: transfer('instapay') })),
    );
  });

  test('should give another key when the transfer method changes', () => {
    const status = 'awaitingReceipt';

    expect(cardKey(order({ status, payment: transfer('instapay') }))).not.toBe(
      cardKey(order({ status, payment: transfer('vodafoneCash') })),
    );
  });

  test('should give another key when the cancel reason differs', () => {
    const cancelled = (by: 'hold' | 'customer'): FullOrder =>
      order({ status: 'cancelled', payment: transfer('instapay'), cancel: { by, at: cairo('2026-01-15', '22:00') } });

    expect(cardKey(cancelled('hold'))).not.toBe(cardKey(cancelled('customer')));
  });

  test('should keep the key when only the hold or the upload changes', () => {
    const payment = transfer('instapay');

    expect(
      cardKey(order({ status: 'awaitingReceipt', payment: { ...payment, uploadFile: 'a.jpg', holdExtended: true } })),
    ).toBe(cardKey(order({ status: 'awaitingReceipt', payment })));
  });
});
