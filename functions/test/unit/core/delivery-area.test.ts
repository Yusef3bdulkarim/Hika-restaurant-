import { describe, expect, test } from 'vitest';

import { readDeliveryArea } from '../../../src/core/delivery-area.js';

function areaDoc(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    name: 'وسط البلد',
    group: 'city',
    fee: 25,
    minutes: 30,
    open: true,
    center: { lat: 30.5, lng: 31.2 },
    limitKm: 2,
    ...overrides,
  };
}

function byPhoneDoc(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return areaDoc({ group: 'village', fee: null, minutes: null, ...overrides });
}

function without(doc: Record<string, unknown>, key: string): Record<string, unknown> {
  return Object.fromEntries(Object.entries(doc).filter(([field]) => field !== key));
}

function isArea(data: unknown): boolean {
  return readDeliveryArea('downtown', data) !== null;
}

describe('readDeliveryArea', () => {
  test('should keep only the fields the server uses when the fee is fixed', () => {
    expect(readDeliveryArea('downtown', areaDoc())).toEqual({ id: 'downtown', name: 'وسط البلد', fee: 25, minutes: 30, open: true });
  });

  test('should read a null fee and null minutes when the area is by phone with null minutes', () => {
    expect(readDeliveryArea('far', byPhoneDoc())).toEqual({ id: 'far', name: 'وسط البلد', fee: null, minutes: null, open: true });
  });

  test('should read a closed area when open is false', () => {
    expect(readDeliveryArea('downtown', areaDoc({ open: false }))?.open).toBe(false);
  });

  test('should read the area when the fee and the minutes are the smallest allowed', () => {
    const area = readDeliveryArea('downtown', areaDoc({ fee: 1, minutes: 1 }));

    expect(area).toEqual({ id: 'downtown', name: 'وسط البلد', fee: 1, minutes: 1, open: true });
  });

  test.each(['city', 'village'])('should read the area when the group is %s', (group) => {
    expect(isArea(areaDoc({ group }))).toBe(true);
  });

  test.each([undefined, null, 'text', []])('should return null when the data is %j', (data) => {
    expect(isArea(data)).toBe(false);
  });

  test.each(['name', 'group', 'fee', 'minutes', 'open', 'center'])(
    'should return null when %s is missing',
    (key) => {
      expect(isArea(without(areaDoc(), key))).toBe(false);
    },
  );

  test('should return null when the fee key is missing and the rest is by phone', () => {
    expect(isArea(without(byPhoneDoc(), 'fee'))).toBe(false);
  });

  test.each([0, -5, 12.5, '25'])('should return null when the fee is %j', (fee) => {
    expect(isArea(areaDoc({ fee }))).toBe(false);
  });

  test.each([null, 0, -30, 2.5, '30'])('should return null when the fee is fixed and the minutes are %j', (minutes) => {
    expect(isArea(areaDoc({ minutes }))).toBe(false);
  });

  test('should read null minutes when it is by phone and the minutes key is missing', () => {
    expect(readDeliveryArea('far', without(byPhoneDoc(), 'minutes'))?.minutes).toBeNull();
  });

  test('should keep the minutes when it is by phone and has minutes', () => {
    expect(readDeliveryArea('far', byPhoneDoc({ minutes: 45 }))?.minutes).toBe(45);
  });

  test.each([0, 2.5, '45'])('should return null when it is by phone and the minutes are %j', (minutes) => {
    expect(isArea(byPhoneDoc({ minutes }))).toBe(false);
  });

  test.each([100, null, -1, 99.5, '100'])('should read the same area when the doc has the old minOrder key as %j', (minOrder) => {
    expect(readDeliveryArea('downtown', areaDoc({ minOrder }))).toEqual({ id: 'downtown', name: 'وسط البلد', fee: 25, minutes: 30, open: true });
  });

  test.each(['', '  ', 5, null])('should return null when the name is %j', (name) => {
    expect(isArea(areaDoc({ name }))).toBe(false);
  });

  test.each(['town', 'City', null])('should return null when the group is %j', (group) => {
    expect(isArea(areaDoc({ group }))).toBe(false);
  });

  test.each([null, 'true', 1])('should return null when open is %j', (open) => {
    expect(isArea(areaDoc({ open }))).toBe(false);
  });

  test.each([
    { lat: 90, lng: 180 },
    { lat: -90, lng: -180 },
  ])('should read the area when the center is at the limit %j', (center) => {
    expect(isArea(areaDoc({ center }))).toBe(true);
  });

  test.each([
    ['null', null],
    ['a list', [30.5, 31.2]],
    ['without lat', { lng: 31.2 }],
    ['without lng', { lat: 30.5 }],
    ['text', { lat: '30.5', lng: 31.2 }],
    ['above lat 90', { lat: 90.1, lng: 31.2 }],
    ['below lat -90', { lat: -90.1, lng: 31.2 }],
    ['above lng 180', { lat: 30.5, lng: 180.1 }],
    ['below lng -180', { lat: 30.5, lng: -180.1 }],
    ['NaN', { lat: NaN, lng: 31.2 }],
  ])('should return null when the center is %s', (_, center) => {
    expect(isArea(areaDoc({ center }))).toBe(false);
  });

  test('should read the area when limitKm is missing', () => {
    expect(isArea(without(areaDoc(), 'limitKm'))).toBe(true);
  });

  test.each([null, 0.5])('should read the area when limitKm is %j', (limitKm) => {
    expect(isArea(areaDoc({ limitKm }))).toBe(true);
  });

  test.each([0, -1, NaN, Infinity, '2'])('should return null when limitKm is %s', (limitKm) => {
    expect(isArea(areaDoc({ limitKm }))).toBe(false);
  });
});
