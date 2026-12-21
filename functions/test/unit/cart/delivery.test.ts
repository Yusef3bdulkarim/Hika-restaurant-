import { describe, expect, test } from 'vitest';

import { deliveryOf } from '../../../src/cart/delivery.js';
import type { DeliveryInput } from '../../../src/cart/delivery.js';
import type { DeliveryArea } from '../../../src/core/delivery-area.js';

const openArea: DeliveryArea = { id: 'area-1', name: 'وسط البلد', fee: 25, minutes: 30, open: true };

function input(overrides: Partial<DeliveryInput> = {}): DeliveryInput {
  return { areaId: 'area-1', area: openArea, freeReached: false, ...overrides };
}

describe('deliveryOf', () => {
  test('should be ok with the area fee when the area is open and has a fee', () => {
    expect(deliveryOf(input())).toEqual({
      areaId: 'area-1',
      state: 'ok',
      fee: 25,
      free: false,
    });
  });

  test('should be free and keep the area fee when the free delivery minimum is reached', () => {
    expect(deliveryOf(input({ freeReached: true }))).toEqual({
      areaId: 'area-1',
      state: 'ok',
      fee: 25,
      free: true,
    });
  });

  test('should be byPhone with no fee and not free when the area has no fee', () => {
    const area = { ...openArea, fee: null };

    expect(deliveryOf(input({ area, freeReached: true }))).toEqual({ areaId: 'area-1', state: 'byPhone' });
  });

  test.each([[25], [null]])('should be closed with no fee when the area is closed and its fee is %s', (fee) => {
    const area = { ...openArea, fee, open: false };

    expect(deliveryOf(input({ area }))).toEqual({ areaId: 'area-1', state: 'closed' });
  });

  test('should be missing with no fee when there is no area', () => {
    expect(deliveryOf(input({ area: null }))).toEqual({ areaId: 'area-1', state: 'missing' });
  });
});
