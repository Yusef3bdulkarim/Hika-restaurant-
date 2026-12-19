import { describe, expect, test } from 'vitest';

import { readBalance, readFreeDelivery, readLoyalty } from '../../../src/cart/config-docs.js';
import { ConfigError, type ConfigDocName } from '../../../src/core/errors.js';

function loyaltyDoc(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    pointsPaused: false,
    pointsPerPound: 20,
    minBalanceUse: 50,
    tiers: [
      { key: 'bronze', rate: 3 },
      { key: 'silver', rate: 5 },
      { key: 'gold', rate: 8 },
    ],
    ...overrides,
  };
}

function appDoc(freeDelivery: unknown): Record<string, unknown> {
  return { minSupportedVersion: '1.0.0', latestVersion: '1.0.0', isUnderMaintenance: false, freeDelivery };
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

describe('ConfigError', () => {
  test('should be an Error named ConfigError when made', () => {
    const error = new ConfigError('app', 'Missing doc');

    expect(error).toBeInstanceOf(Error);
    expect(error.name).toBe('ConfigError');
    expect(error.doc).toBe('app');
  });
});

describe('readLoyalty', () => {
  test('should read every field and the bronze rate when the doc is valid', () => {
    expect(readLoyalty(loyaltyDoc())).toEqual({
      pointsPaused: false,
      pointsPerPound: 20,
      minBalanceUse: 50,
      bronzeRate: 3,
    });
  });

  test('should read the bronze rate when it is not the first tier', () => {
    const doc = loyaltyDoc({ tiers: [{ key: 'gold', rate: 8 }, { key: 'bronze', rate: 4 }] });

    expect(readLoyalty(doc).bronzeRate).toBe(4);
  });

  test('should read pointsPaused true when points are paused', () => {
    expect(readLoyalty(loyaltyDoc({ pointsPaused: true })).pointsPaused).toBe(true);
  });

  test('should accept a whole double when a number is stored as 20.0', () => {
    expect(readLoyalty(loyaltyDoc({ pointsPerPound: 20.0 })).pointsPerPound).toBe(20);
  });

  test('should accept minBalanceUse 0 when there is no minimum', () => {
    expect(readLoyalty(loyaltyDoc({ minBalanceUse: 0 })).minBalanceUse).toBe(0);
  });

  test.each([
    ['rate 1', 1],
    ['rate 100', 100],
  ])('should accept a tier when it has %s', (_, rate) => {
    const doc = loyaltyDoc({ tiers: [{ key: 'bronze', rate }] });

    expect(readLoyalty(doc).bronzeRate).toBe(rate);
  });

  test.each([
    ['the doc is missing', undefined],
    ['the doc is null', null],
    ['the doc is not a map', 'loyalty'],
    ['pointsPaused is missing', loyaltyDoc({ pointsPaused: undefined })],
    ['pointsPaused is not a bool', loyaltyDoc({ pointsPaused: 'false' })],
    ['pointsPerPound is missing', loyaltyDoc({ pointsPerPound: undefined })],
    ['pointsPerPound is a string', loyaltyDoc({ pointsPerPound: '20' })],
    ['pointsPerPound is a fraction', loyaltyDoc({ pointsPerPound: 20.5 })],
    ['pointsPerPound is 0', loyaltyDoc({ pointsPerPound: 0 })],
    ['minBalanceUse is missing', loyaltyDoc({ minBalanceUse: undefined })],
    ['minBalanceUse is a string', loyaltyDoc({ minBalanceUse: '50' })],
    ['minBalanceUse is a fraction', loyaltyDoc({ minBalanceUse: 50.5 })],
    ['minBalanceUse is negative', loyaltyDoc({ minBalanceUse: -1 })],
    ['tiers is missing', loyaltyDoc({ tiers: undefined })],
    ['tiers is not a list', loyaltyDoc({ tiers: { key: 'bronze', rate: 3 } })],
    ['tiers is empty', loyaltyDoc({ tiers: [] })],
    ['there is no bronze tier', loyaltyDoc({ tiers: [{ key: 'silver', rate: 5 }] })],
    ['a tier is not a map', loyaltyDoc({ tiers: [{ key: 'bronze', rate: 3 }, 'gold'] })],
    ['a tier key is missing', loyaltyDoc({ tiers: [{ key: 'bronze', rate: 3 }, { rate: 5 }] })],
    ['a tier key is unknown', loyaltyDoc({ tiers: [{ key: 'bronze', rate: 3 }, { key: 'platinum', rate: 9 }] })],
    ['a tier key repeats', loyaltyDoc({ tiers: [{ key: 'bronze', rate: 3 }, { key: 'bronze', rate: 4 }] })],
    ['a tier rate is missing', loyaltyDoc({ tiers: [{ key: 'bronze' }] })],
    ['a tier rate is a string', loyaltyDoc({ tiers: [{ key: 'bronze', rate: '3' }] })],
    ['a tier rate is a fraction', loyaltyDoc({ tiers: [{ key: 'bronze', rate: 3.5 }] })],
    ['a tier rate is 0', loyaltyDoc({ tiers: [{ key: 'bronze', rate: 0 }] })],
    ['a tier rate is 101', loyaltyDoc({ tiers: [{ key: 'bronze', rate: 101 }] })],
    ['another tier rate is 101', loyaltyDoc({ tiers: [{ key: 'bronze', rate: 3 }, { key: 'gold', rate: 101 }] })],
  ])('should throw a loyalty ConfigError when %s', (_, data) => {
    expect(configErrorOf(() => readLoyalty(data))).toBe('loyalty');
  });
});

describe('readFreeDelivery', () => {
  test('should return the minOrder when free delivery is on', () => {
    expect(readFreeDelivery(appDoc({ enabled: true, minOrder: 300 }))).toEqual({ minOrder: 300 });
  });

  test('should accept a whole double when minOrder is stored as 300.0', () => {
    expect(readFreeDelivery(appDoc({ enabled: true, minOrder: 300.0 }))).toEqual({ minOrder: 300 });
  });

  test('should accept minOrder 1 when it is the smallest value', () => {
    expect(readFreeDelivery(appDoc({ enabled: true, minOrder: 1 }))).toEqual({ minOrder: 1 });
  });

  test('should return null when the freeDelivery map is missing', () => {
    expect(readFreeDelivery(appDoc(undefined))).toBeNull();
  });

  test('should return null when the freeDelivery map is null', () => {
    expect(readFreeDelivery(appDoc(null))).toBeNull();
  });

  test('should return null when free delivery is off', () => {
    expect(readFreeDelivery(appDoc({ enabled: false, minOrder: 300 }))).toBeNull();
  });

  test.each([
    ['missing', undefined],
    ['a string', '300'],
    ['0', 0],
    ['a fraction', 300.5],
  ])('should return null when free delivery is off and minOrder is %s', (_, minOrder) => {
    expect(readFreeDelivery(appDoc({ enabled: false, minOrder }))).toBeNull();
  });

  test.each([
    ['the doc is missing', undefined],
    ['the doc is null', null],
    ['the doc is not a map', ['app']],
    ['freeDelivery is not a map', appDoc(true)],
    ['enabled is missing', appDoc({ minOrder: 300 })],
    ['enabled is not a bool', appDoc({ enabled: 'true', minOrder: 300 })],
    ['minOrder is missing', appDoc({ enabled: true })],
    ['minOrder is a string', appDoc({ enabled: true, minOrder: '300' })],
    ['minOrder is a fraction', appDoc({ enabled: true, minOrder: 300.5 })],
    ['minOrder is 0', appDoc({ enabled: true, minOrder: 0 })],
    ['minOrder is negative', appDoc({ enabled: true, minOrder: -300 })],
  ])('should throw an app ConfigError when %s', (_, data) => {
    expect(configErrorOf(() => readFreeDelivery(data))).toBe('app');
  });
});

describe('readBalance', () => {
  test('should return the balance when it is a whole number', () => {
    expect(readBalance({ name: 'أحمد', balance: 120 })).toBe(120);
  });

  test('should return 0 when the balance is 0', () => {
    expect(readBalance({ balance: 0 })).toBe(0);
  });

  test('should accept a whole double when the balance is stored as 120.0', () => {
    expect(readBalance({ balance: 120.0 })).toBe(120);
  });

  test('should return 0 when the balance field is missing', () => {
    expect(readBalance({ name: 'أحمد' })).toBe(0);
  });

  test('should return 0 when the balance field is null', () => {
    expect(readBalance({ balance: null })).toBe(0);
  });

  test.each([
    ['the doc is missing', undefined],
    ['the doc is null', null],
    ['the doc is not a map', 120],
    ['the balance is negative', { balance: -1 }],
    ['the balance is a fraction', { balance: 12.5 }],
    ['the balance is a string', { balance: '120' }],
    ['the balance is NaN', { balance: Number.NaN }],
  ])('should throw a user ConfigError when %s', (_, data) => {
    expect(configErrorOf(() => readBalance(data))).toBe('user');
  });
});
