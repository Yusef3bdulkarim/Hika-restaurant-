import { describe, expect, test } from 'vitest';

import { readPayments, readPickupMinutes, transfersOf } from '../../../src/checkout/payments.js';
import { type ConfigDocName, ConfigError } from '../../../src/core/errors.js';

const VODAFONE_CASH = { number: '01012345678', name: 'Hika' };
const INSTAPAY = { address: 'hika@instapay', name: 'Hika', link: 'https://ipn.eg/S/hika/instapay/abc' };

function paymentsDoc(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return { vodafoneCash: VODAFONE_CASH, instapay: INSTAPAY, holdMinutes: 60, reviewMinutes: 10, ...overrides };
}

function appDoc(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return { minSupportedVersion: '1.0.0', isUnderMaintenance: false, pickupMinutes: 20, ...overrides };
}

function configErrorOf(read: () => unknown): ConfigDocName {
  try {
    read();
  } catch (error) {
    if (error instanceof ConfigError) return error.doc;
    throw error;
  }
  throw new Error('Expected a ConfigError');
}

describe('readPayments', () => {
  test('should read both methods and the minutes with no problem when the doc is valid', () => {
    expect(readPayments(paymentsDoc())).toEqual({
      vodafoneCash: VODAFONE_CASH,
      instapay: INSTAPAY,
      holdMinutes: 60,
      reviewMinutes: 10,
      problems: [],
    });
  });

  test('should keep Vodafone Cash with no problem when an unknown key is there', () => {
    const payments = readPayments(paymentsDoc({ vodafoneCash: { ...VODAFONE_CASH, note: 'x' }, extra: true }));

    expect(payments.vodafoneCash).toEqual(VODAFONE_CASH);
    expect(payments.problems).toEqual([]);
  });

  test('should read a null link when InstaPay has no link', () => {
    const payments = readPayments(paymentsDoc({ instapay: { ...INSTAPAY, link: null } }));

    expect(payments.instapay).toEqual({ ...INSTAPAY, link: null });
    expect(payments.problems).toEqual([]);
  });

  test('should turn Vodafone Cash off with no problem when it is null', () => {
    const payments = readPayments(paymentsDoc({ vodafoneCash: null }));

    expect(payments.vodafoneCash).toBeNull();
    expect(payments.instapay).toEqual(INSTAPAY);
    expect(payments.problems).toEqual([]);
  });

  test('should turn InstaPay off with no problem when it is null', () => {
    const payments = readPayments(paymentsDoc({ instapay: null }));

    expect(payments.instapay).toBeNull();
    expect(payments.vodafoneCash).toEqual(VODAFONE_CASH);
    expect(payments.problems).toEqual([]);
  });

  test.each([
    ['too short', '0101234567'],
    ['not starting with 01', '02012345678'],
    ['with a space', '010 1234567'],
    ['a number', 1012345678],
  ])('should turn only Vodafone Cash off with one problem when the number is %s', (_, number) => {
    const payments = readPayments(paymentsDoc({ vodafoneCash: { ...VODAFONE_CASH, number } }));

    expect(payments.vodafoneCash).toBeNull();
    expect(payments.instapay).toEqual(INSTAPAY);
    expect(payments.problems).toEqual(['vodafoneCash']);
  });

  test.each([
    ['empty', ''],
    ['whitespace only', '   '],
    ['missing', undefined],
  ])('should turn only Vodafone Cash off with one problem when the name is %s', (_, name) => {
    const payments = readPayments(paymentsDoc({ vodafoneCash: { number: VODAFONE_CASH.number, name } }));

    expect(payments.vodafoneCash).toBeNull();
    expect(payments.instapay).toEqual(INSTAPAY);
    expect(payments.problems).toEqual(['vodafoneCash']);
  });

  test('should turn only InstaPay off with one problem when the name is blank', () => {
    const payments = readPayments(paymentsDoc({ instapay: { ...INSTAPAY, name: ' ' } }));

    expect(payments.instapay).toBeNull();
    expect(payments.vodafoneCash).toEqual(VODAFONE_CASH);
    expect(payments.problems).toEqual(['instapay']);
  });

  test('should turn only InstaPay off with one problem when the address is blank', () => {
    const payments = readPayments(paymentsDoc({ instapay: { ...INSTAPAY, address: '' } }));

    expect(payments.instapay).toBeNull();
    expect(payments.vodafoneCash).toEqual(VODAFONE_CASH);
    expect(payments.problems).toEqual(['instapay']);
  });

  test.each([
    ['http', 'http://ipn.eg/S/hika'],
    ['not a url', 'ipn.eg/S/hika'],
    ['missing', undefined],
  ])('should turn only InstaPay off with one problem when the link is %s', (_, link) => {
    const payments = readPayments(paymentsDoc({ instapay: { ...INSTAPAY, link } }));

    expect(payments.instapay).toBeNull();
    expect(payments.vodafoneCash).toEqual(VODAFONE_CASH);
    expect(payments.problems).toEqual(['instapay']);
  });

  test('should turn a method off with one problem when it is missing', () => {
    const doc = paymentsDoc();
    delete doc.instapay;

    const payments = readPayments(doc);

    expect(payments.instapay).toBeNull();
    expect(payments.vodafoneCash).toEqual(VODAFONE_CASH);
    expect(payments.problems).toEqual(['instapay']);
  });

  test('should turn a method off with one problem when it is not a map', () => {
    const payments = readPayments(paymentsDoc({ vodafoneCash: '01012345678' }));

    expect(payments.vodafoneCash).toBeNull();
    expect(payments.instapay).toEqual(INSTAPAY);
    expect(payments.problems).toEqual(['vodafoneCash']);
  });

  test('should name both methods when both are bad', () => {
    const payments = readPayments(paymentsDoc({ vodafoneCash: {}, instapay: {} }));

    expect(payments.problems).toEqual(['vodafoneCash', 'instapay']);
  });

  test('should never put a bad value in the problems when a method is bad', () => {
    const payments = readPayments(paymentsDoc({ vodafoneCash: { number: '0109999', name: 'Secret Name' } }));

    expect(payments.problems.join()).not.toContain('0109999');
    expect(payments.problems.join()).not.toContain('Secret Name');
  });

  test.each([undefined, null, 'payments', []])('should turn both methods off when the doc is %s', (data) => {
    expect(readPayments(data)).toEqual({
      vodafoneCash: null,
      instapay: null,
      holdMinutes: null,
      reviewMinutes: null,
      problems: ['payments'],
    });
  });

  test.each([
    ['14', 14],
    ['a fraction', 60.5],
    ['missing', undefined],
    ['a string', '60'],
  ])('should turn both methods off when holdMinutes is %s', (_, holdMinutes) => {
    const payments = readPayments(paymentsDoc({ holdMinutes }));

    expect(payments).toEqual({
      vodafoneCash: null,
      instapay: null,
      holdMinutes: null,
      reviewMinutes: 10,
      problems: ['holdMinutes'],
    });
  });

  test('should read holdMinutes when it is 15', () => {
    expect(readPayments(paymentsDoc({ holdMinutes: 15 })).holdMinutes).toBe(15);
  });

  test.each([
    ['0', 0],
    ['a fraction', 1.5],
    ['missing', undefined],
  ])('should turn both methods off when reviewMinutes is %s', (_, reviewMinutes) => {
    const payments = readPayments(paymentsDoc({ reviewMinutes }));

    expect(payments).toEqual({
      vodafoneCash: null,
      instapay: null,
      holdMinutes: 60,
      reviewMinutes: null,
      problems: ['reviewMinutes'],
    });
  });

  test('should name every bad field when the minutes and a method are bad', () => {
    const payments = readPayments(paymentsDoc({ vodafoneCash: {}, holdMinutes: 0, reviewMinutes: 0 }));

    expect(payments.problems).toEqual(['vodafoneCash', 'holdMinutes', 'reviewMinutes']);
  });
});

describe('transfersOf', () => {
  test('should list Vodafone Cash then InstaPay when both are on', () => {
    expect(transfersOf(readPayments(paymentsDoc()))).toEqual(['vodafoneCash', 'instapay']);
  });

  test('should list only InstaPay when Vodafone Cash is off', () => {
    expect(transfersOf(readPayments(paymentsDoc({ vodafoneCash: null })))).toEqual(['instapay']);
  });

  test('should list only Vodafone Cash when InstaPay is off', () => {
    expect(transfersOf(readPayments(paymentsDoc({ instapay: null })))).toEqual(['vodafoneCash']);
  });

  test('should list nothing when the doc is missing', () => {
    expect(transfersOf(readPayments(undefined))).toEqual([]);
  });
});

describe('readPickupMinutes', () => {
  test('should read pickupMinutes when it is a whole number of at least 1', () => {
    expect(readPickupMinutes(appDoc())).toBe(20);
  });

  test('should read pickupMinutes when it is 1', () => {
    expect(readPickupMinutes(appDoc({ pickupMinutes: 1 }))).toBe(1);
  });

  test.each([
    ['missing', undefined],
    ['0', 0],
    ['a fraction', 20.5],
    ['a string', '20'],
  ])('should throw a ConfigError for app when pickupMinutes is %s', (_, pickupMinutes) => {
    expect(configErrorOf(() => readPickupMinutes(appDoc({ pickupMinutes })))).toBe('app');
  });

  test('should throw a ConfigError for app when the doc is missing', () => {
    expect(configErrorOf(() => readPickupMinutes(undefined))).toBe('app');
  });
});
