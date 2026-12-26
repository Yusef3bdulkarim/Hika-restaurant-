import { describe, expect, test } from 'vitest';

import { appData, configDocs, counterData, counterToCreate, missingKeys, paymentsData } from '../../../seed/config-data.js';
import { readPayments, readPickupMinutes } from '../../../src/checkout/payments.js';
import { readConfigDoc } from '../../../src/core/config-doc.js';
import { readInt } from '../../../src/core/doc-fields.js';
import { readOpeningHours } from '../../../src/core/opening-hours.js';

describe('missingKeys', () => {
  test.each(configDocs)('should return every key when config/$id does not exist', ({ data }) => {
    expect(missingKeys(undefined, data)).toEqual(data);
  });

  test.each(configDocs)('should return every key when config/$id is empty', ({ data }) => {
    expect(missingKeys({}, data)).toEqual(data);
  });

  test('should keep a key that exists when it holds a value typed by hand', () => {
    const missing = missingKeys({ restaurantPhone: '01011112222' }, appData);

    expect(missing).not.toHaveProperty('restaurantPhone');
  });

  test('should keep a key that exists when it is null', () => {
    const missing = missingKeys({ vodafoneCash: null }, paymentsData);

    expect(missing).not.toHaveProperty('vodafoneCash');
  });

  test('should keep a map as it is when only some of its keys exist', () => {
    const missing = missingKeys({ openingHours: { opens: '10:00', closes: '02:00' } }, appData);

    expect(missing).not.toHaveProperty('openingHours');
  });

  test('should return only the absent keys when the doc has some of them', () => {
    const { pickupMinutes, branch, ...current } = appData;

    expect(missingKeys(current, appData)).toEqual({ pickupMinutes, branch });
  });

  test('should never return a key the seed does not hold when the doc has extra keys', () => {
    const missing = missingKeys({ handTyped: true }, paymentsData);

    expect(Object.keys(missing).sort()).toEqual(Object.keys(paymentsData).sort());
  });
});

describe('counterToCreate', () => {
  test('should create the counter at 1000 when counters/orders does not exist', () => {
    expect(counterToCreate(undefined)).toEqual({ last: 1000 });
  });

  test('should write nothing when counters/orders holds a running count', () => {
    expect(counterToCreate({ last: 1042 })).toBeNull();
  });

  test('should write nothing when counters/orders holds a count below the seed', () => {
    expect(counterToCreate({ last: 5 })).toBeNull();
  });

  test('should write nothing when counters/orders exists without a count', () => {
    expect(counterToCreate({})).toBeNull();
  });
});

describe('seeded config', () => {
  test('should pass the opening hours reader when config/app is seeded', () => {
    expect(readOpeningHours(appData)).toEqual({ opens: 660, closes: 180, lastOrder: 150, closedByHand: false });
  });

  test('should pass the pickup reader when config/app is seeded', () => {
    expect(readPickupMinutes(appData)).toBe(20);
  });

  test('should pass the payments reader with no problems when config/payments is seeded', () => {
    expect(readPayments(paymentsData).problems).toEqual([]);
  });

  test('should turn both transfer methods on when config/payments is seeded', () => {
    const { vodafoneCash, instapay } = readPayments(paymentsData);

    expect(vodafoneCash).not.toBeNull();
    expect(instapay).not.toBeNull();
  });

  test('should pass the counter reader at 1000 when counters/orders is seeded', () => {
    expect(readConfigDoc('counter', counterData, (doc) => readInt(doc, 'last'))).toBe(1000);
  });

  test('should hold only made-up accounts when config/payments is seeded', () => {
    expect(paymentsData.vodafoneCash.number).toBe('01000000000');
    expect(paymentsData.instapay.address).toBe('hika.test@instapay');
    expect(new URL(paymentsData.instapay.link).hostname).toBe('example.com');
  });
});
