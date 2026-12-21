import { describe, expect, test } from 'vitest';

import { readFullAddress } from '../../../src/core/address-doc.js';

function addressDoc(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    label: 'home',
    name: null,
    areaId: 'city_center',
    description: 'شارع البحر جنب المسجد الكبير',
    location: { lat: 30.5, lng: 31.2 },
    createdAt: { seconds: 1 },
    updatedAt: { seconds: 1 },
    ...overrides,
  };
}

function without(doc: Record<string, unknown>, key: string): Record<string, unknown> {
  return Object.fromEntries(Object.entries(doc).filter(([field]) => field !== key));
}

function isAddress(data: unknown): boolean {
  return readFullAddress('a1', data) !== null;
}

describe('readFullAddress', () => {
  test('should keep the address fields when the label is home', () => {
    expect(readFullAddress('a1', addressDoc())).toEqual({
      id: 'a1',
      label: 'home',
      name: null,
      areaId: 'city_center',
      description: 'شارع البحر جنب المسجد الكبير',
      location: { lat: 30.5, lng: 31.2 },
    });
  });

  test('should read a null name when the label is work', () => {
    const address = readFullAddress('a1', addressDoc({ label: 'work' }));

    expect(address).toMatchObject({ label: 'work', name: null });
  });

  test('should keep the typed name when the label is other', () => {
    const address = readFullAddress('a1', addressDoc({ label: 'other', name: 'بيت العائلة' }));

    expect(address).toMatchObject({ label: 'other', name: 'بيت العائلة' });
  });

  test('should read a null location when the location is null', () => {
    expect(readFullAddress('a1', addressDoc({ location: null }))?.location).toBeNull();
  });

  test('should keep only lat and lng when the location has another key', () => {
    const address = readFullAddress('a1', addressDoc({ location: { lat: 30.5, lng: 31.2, accuracy: 5 } }));

    expect(address?.location).toEqual({ lat: 30.5, lng: 31.2 });
  });

  test.each([
    { lat: 90, lng: 180 },
    { lat: -90, lng: -180 },
  ])('should read the address when the location is at the limit %j', (location) => {
    expect(isAddress(addressDoc({ location }))).toBe(true);
  });

  test.each([undefined, null, 'text', []])('should return null when the data is %j', (data) => {
    expect(isAddress(data)).toBe(false);
  });

  test.each(['label', 'name', 'areaId', 'description', 'location'])('should return null when %s is missing', (key) => {
    expect(isAddress(without(addressDoc(), key))).toBe(false);
  });

  test.each(['', '   ', 5, null])('should return null when the description is %j', (description) => {
    expect(isAddress(addressDoc({ description }))).toBe(false);
  });

  test.each([
    ['a list', [30.5, 31.2]],
    ['text', 'here'],
    ['without lat', { lng: 31.2 }],
    ['without lng', { lat: 30.5 }],
    ['a text lat', { lat: '30.5', lng: 31.2 }],
    ['above lat 90', { lat: 90.1, lng: 31.2 }],
    ['below lat -90', { lat: -90.1, lng: 31.2 }],
    ['above lng 180', { lat: 30.5, lng: 180.1 }],
    ['below lng -180', { lat: 30.5, lng: -180.1 }],
    ['NaN', { lat: NaN, lng: 31.2 }],
  ])('should return null when the location is %s', (_, location) => {
    expect(isAddress(addressDoc({ location }))).toBe(false);
  });

  test.each([
    ['an unknown label', { label: 'office' }],
    ['a name on home', { name: 'البيت' }],
    ['other without a name', { label: 'other', name: null }],
    ['a blank areaId', { areaId: ' ' }],
  ])('should return null when the doc has %s', (_, overrides) => {
    expect(isAddress(addressDoc(overrides))).toBe(false);
  });
});
