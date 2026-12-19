import { describe, expect, test } from 'vitest';

import { deliveryOf } from '../../../src/cart/delivery.js';
import type { DeliveryInput } from '../../../src/cart/delivery.js';
import type { DeliveryArea } from '../../../src/core/delivery-area.js';

const openArea: DeliveryArea = { id: 'area-1', fee: 25, minOrder: 100, open: true };

function input(overrides: Partial<DeliveryInput> = {}): DeliveryInput {
  return { areaId: 'area-1', area: openArea, subtotal: 445, freeReached: false, ...overrides };
}

describe('deliveryOf', () => {
  test('should be ok with the area fee when the area is open and has a fee', () => {
    expect(deliveryOf(input())).toEqual({
      areaId: 'area-1',
      state: 'ok',
      fee: 25,
      free: false,
      minOrder: 100,
      left: 0,
    });
  });

  test('should be free and keep the area fee when the free delivery minimum is reached', () => {
    expect(deliveryOf(input({ freeReached: true }))).toEqual({
      areaId: 'area-1',
      state: 'ok',
      fee: 25,
      free: true,
      minOrder: 100,
      left: 0,
    });
  });

  test.each([
    [80, 20],
    [99, 1],
    [100, 0],
    [101, 0],
  ])('should compare the subtotal with the area minimum when the subtotal is %i', (subtotal, left) => {
    expect(deliveryOf(input({ subtotal }))).toMatchObject({ minOrder: 100, left });
  });

  test('should be byPhone with no fee and not free when the area has no fee', () => {
    const area = { ...openArea, fee: null };

    expect(deliveryOf(input({ area, freeReached: true }))).toEqual({
      areaId: 'area-1',
      state: 'byPhone',
      minOrder: 100,
      left: 0,
    });
  });

  test('should give what is left when a by phone area is below its minimum', () => {
    const area = { ...openArea, fee: null };

    expect(deliveryOf(input({ area, subtotal: 80 }))).toEqual({
      areaId: 'area-1',
      state: 'byPhone',
      minOrder: 100,
      left: 20,
    });
  });

  test.each([[25], [null]])('should be closed with no minimum when the area is closed and its fee is %s', (fee) => {
    const area = { ...openArea, fee, open: false };

    expect(deliveryOf(input({ area, subtotal: 80 }))).toEqual({ areaId: 'area-1', state: 'closed' });
  });

  test('should be missing with no minimum when there is no area', () => {
    expect(deliveryOf(input({ area: null, subtotal: 80 }))).toEqual({ areaId: 'area-1', state: 'missing' });
  });
});
