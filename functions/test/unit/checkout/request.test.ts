import { describe, expect, test } from 'vitest';

import { parseCheckoutOptions } from '../../../src/checkout/request.js';

describe('parseCheckoutOptions', () => {
  describe('valid payloads', () => {
    test('should return pickup when the type is pickup', () => {
      expect(parseCheckoutOptions({ type: 'pickup' })).toEqual({ ok: true, value: { type: 'pickup' } });
    });

    test('should return delivery with the area when the area id is valid', () => {
      expect(parseCheckoutOptions({ type: 'delivery', areaId: 'kafr_shubra-1' })).toEqual({
        ok: true,
        value: { type: 'delivery', areaId: 'kafr_shubra-1' },
      });
    });

    test('should return delivery with no area when the area id is null', () => {
      expect(parseCheckoutOptions({ type: 'delivery', areaId: null })).toEqual({
        ok: true,
        value: { type: 'delivery', areaId: null },
      });
    });
  });

  describe('refused payloads', () => {
    test.each([
      ['null', null],
      ['a string', 'pickup'],
      ['a list', [{ type: 'pickup' }]],
      ['an empty map', {}],
    ])('should refuse the payload when it is %s', (_, data) => {
      expect(parseCheckoutOptions(data)).toEqual({ ok: false });
    });

    test.each([
      ['unknown', 'dineIn'],
      ['not a string', 1],
      ['null', null],
    ])('should refuse the payload when the type is %s', (_, type) => {
      expect(parseCheckoutOptions({ type, areaId: null })).toEqual({ ok: false });
    });

    test('should refuse pickup when it has an unknown key', () => {
      expect(parseCheckoutOptions({ type: 'pickup', note: 'x' })).toEqual({ ok: false });
    });

    test.each([
      ['an area id', 'village-1'],
      ['a null area id', null],
    ])('should refuse pickup when it has %s', (_, areaId) => {
      expect(parseCheckoutOptions({ type: 'pickup', areaId })).toEqual({ ok: false });
    });

    test('should refuse delivery when the area id is missing', () => {
      expect(parseCheckoutOptions({ type: 'delivery' })).toEqual({ ok: false });
    });

    test('should refuse delivery when it has an unknown key', () => {
      expect(parseCheckoutOptions({ type: 'delivery', areaId: 'village-1', note: 'x' })).toEqual({ ok: false });
    });

    test.each([
      ['empty', ''],
      ['a path', 'delivery_areas/village-1'],
      ['over 100 characters', 'a'.repeat(101)],
      ['not a string', 7],
    ])('should refuse delivery when the area id is %s', (_, areaId) => {
      expect(parseCheckoutOptions({ type: 'delivery', areaId })).toEqual({ ok: false });
    });
  });
});
