import { describe, expect, test } from 'vitest';

import { checkAddress, readMaxAddresses } from '../../../src/address/check-address.js';
import type { SaveAddressRequest } from '../../../src/address/request.js';
import { readStoredAddress, type StoredAddress } from '../../../src/core/address-doc.js';
import type { DeliveryArea } from '../../../src/core/delivery-area.js';
import { ConfigError } from '../../../src/core/errors.js';

type Check = Parameters<typeof checkAddress>[0];

const RESTORED_AT = 1_765_000_000_000;

function addressDoc(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    label: 'other',
    name: 'بيت العائلة',
    areaId: 'city_center',
    description: 'شارع البحر جنب المسجد الكبير',
    location: null,
    ...overrides,
  };
}

function without(doc: Record<string, unknown>, key: string): Record<string, unknown> {
  return Object.fromEntries(Object.entries(doc).filter(([field]) => field !== key));
}

function request(overrides: Partial<SaveAddressRequest> = {}): SaveAddressRequest {
  return {
    id: 'new',
    label: 'other',
    name: 'الورشة',
    areaId: 'city_center',
    description: 'شارع البحر جنب المسجد الكبير',
    location: null,
    restoreCreatedAt: null,
    ...overrides,
  };
}

function storedAddress(overrides: Partial<StoredAddress> = {}): StoredAddress {
  return { id: 'saved', label: 'other', name: 'بيت العائلة', areaId: 'city_center', ...overrides };
}

function areaOf(overrides: Partial<DeliveryArea> = {}): DeliveryArea {
  return { id: 'city_center', name: 'وسط البلد', fee: 25, minutes: 30, open: true, ...overrides };
}

const CLOSED = areaOf({ open: false });

// A new address in an open area, below the limit. `storedCount` and `exists` follow `stored`
// unless a test sets them.
function check(overrides: Partial<Check> = {}): ReturnType<typeof checkAddress> {
  const input = { request: request(), stored: [], area: areaOf(), maxAddresses: 5, ...overrides };
  return checkAddress({
    storedCount: input.stored.length,
    exists: input.stored.some((address) => address.id === input.request.id),
    ...input,
  });
}

// An edit of the stored address `saved`.
function checkEdit(edited: Partial<SaveAddressRequest>, overrides: Partial<Check> = {}): ReturnType<typeof checkAddress> {
  return check({ request: request({ id: 'saved', ...edited }), stored: [storedAddress()], ...overrides });
}

describe('readStoredAddress', () => {
  test('should keep only the fields the checks use when the label is other', () => {
    expect(readStoredAddress('a1', addressDoc())).toEqual({
      id: 'a1',
      label: 'other',
      name: 'بيت العائلة',
      areaId: 'city_center',
    });
  });

  test.each(['home', 'work'])('should read a null name when the label is %s', (label) => {
    expect(readStoredAddress('a1', addressDoc({ label, name: null }))).toEqual({
      id: 'a1',
      label,
      name: null,
      areaId: 'city_center',
    });
  });

  test.each([undefined, null, 'text', []])('should return null when the data is %j', (data) => {
    expect(readStoredAddress('a1', data)).toBeNull();
  });

  test.each(['label', 'name', 'areaId'])('should return null when %s is missing', (key) => {
    expect(readStoredAddress('a1', without(addressDoc(), key))).toBeNull();
  });

  test.each([
    ['the label is unknown', { label: 'office' }],
    ['the name of other is null', { name: null }],
    ['the name of other is blank', { name: '  ' }],
    ['the name of other is a number', { name: 5 }],
    ['home has a name', { label: 'home', name: 'الشقة' }],
    ['work has a name', { label: 'work', name: 'الورشة' }],
    ['areaId is empty', { areaId: '' }],
    ['areaId is a number', { areaId: 5 }],
  ])('should return null when %s', (_, overrides) => {
    expect(readStoredAddress('a1', addressDoc(overrides))).toBeNull();
  });
});

describe('readMaxAddresses', () => {
  test.each([1, 5])('should return the limit when it is %i', (maxAddresses) => {
    expect(readMaxAddresses({ maxAddresses })).toBe(maxAddresses);
  });

  test.each([
    ['the doc is missing', undefined],
    ['the key is missing', { latestVersion: '1.0.0' }],
    ['it is null', { maxAddresses: null }],
    ['it is 0', { maxAddresses: 0 }],
    ['it is negative', { maxAddresses: -1 }],
    ['it is a fraction', { maxAddresses: 2.5 }],
    ['it is a text', { maxAddresses: '5' }],
  ])('should throw a ConfigError of the app doc when %s', (_, appData) => {
    const read = (): number => readMaxAddresses(appData);

    expect(read).toThrow(ConfigError);
    expect(read).toThrow(expect.objectContaining({ doc: 'app' }));
  });
});

describe('checkAddress', () => {
  test('should accept the first address when nothing is stored', () => {
    expect(check()).toBeNull();
  });

  describe('limit', () => {
    test('should accept a new address when 4 of 5 are stored', () => {
      expect(check({ storedCount: 4 })).toBeNull();
    });

    test.each([5, 6])('should return limit when the address is new and %i of 5 are stored', (storedCount) => {
      expect(check({ storedCount })).toBe('limit');
    });

    test('should count a bad doc when it fills the limit', () => {
      expect(check({ stored: [storedAddress()], storedCount: 5 })).toBe('limit');
    });

    test('should accept an edit when 5 of 5 are stored', () => {
      expect(checkEdit({}, { storedCount: 5 })).toBeNull();
    });

    test('should accept an edit when the limit was lowered below the stored count', () => {
      expect(checkEdit({}, { storedCount: 5, maxAddresses: 3 })).toBeNull();
    });

    test('should return limit when an undo comes back to a full list', () => {
      expect(check({ request: request({ restoreCreatedAt: RESTORED_AT }), storedCount: 5 })).toBe('limit');
    });
  });

  describe('area', () => {
    test('should accept a new address when the area is by phone', () => {
      expect(check({ area: areaOf({ fee: null }) })).toBeNull();
    });

    test('should return areaClosed when the address is new and the area is closed', () => {
      expect(check({ area: CLOSED })).toBe('areaClosed');
    });

    test('should accept an edit when the area is closed and did not change', () => {
      expect(checkEdit({}, { area: CLOSED })).toBeNull();
    });

    test('should return areaClosed when an edit moves to another closed area', () => {
      const area = areaOf({ id: 'far', open: false });

      expect(checkEdit({ areaId: 'far' }, { area })).toBe('areaClosed');
    });

    test('should return areaClosed when an edit moves to the closed area of another address', () => {
      const stored = [storedAddress({ id: 'other', name: 'المصنع', areaId: 'far' }), storedAddress()];
      const area = areaOf({ id: 'far', open: false });

      expect(checkEdit({ areaId: 'far' }, { stored, area })).toBe('areaClosed');
    });

    test('should accept an edit when it moves to another open area', () => {
      expect(checkEdit({ areaId: 'far' }, { area: areaOf({ id: 'far' }) })).toBeNull();
    });

    test('should return areaClosed when only another address is in the same closed area', () => {
      expect(check({ stored: [storedAddress()], area: CLOSED })).toBe('areaClosed');
    });

    test('should accept an undo when the area is closed', () => {
      expect(check({ request: request({ restoreCreatedAt: RESTORED_AT }), area: CLOSED })).toBeNull();
    });

    test('should return areaMissing when the address is new and the area is missing', () => {
      expect(check({ area: null })).toBe('areaMissing');
    });

    test('should return areaMissing when an edit stays in an area that was removed', () => {
      expect(checkEdit({}, { area: null })).toBe('areaMissing');
    });

    test('should return areaMissing when the area of an undo is missing', () => {
      expect(check({ request: request({ restoreCreatedAt: RESTORED_AT }), area: null })).toBe('areaMissing');
    });
  });

  describe('name', () => {
    test.each(['home', 'work'] as const)('should return nameTaken when a second %s is added', (label) => {
      const stored = [storedAddress({ label, name: null })];

      expect(check({ request: request({ label, name: null }), stored })).toBe('nameTaken');
    });

    test('should accept work when only home is stored', () => {
      const stored = [storedAddress({ label: 'home', name: null })];

      expect(check({ request: request({ label: 'work', name: null }), stored })).toBeNull();
    });

    test('should accept an edit when home keeps its own label', () => {
      const stored = [storedAddress({ label: 'home', name: null })];

      expect(checkEdit({ label: 'home', name: null }, { stored })).toBeNull();
    });

    test.each([
      ['home', 'البيت'],
      ['work', 'العمل'],
    ] as const)('should return nameTaken when %s is stored and «%s» is typed', (label, name) => {
      const stored = [storedAddress({ label, name: null })];

      expect(check({ request: request({ name }), stored })).toBe('nameTaken');
    });

    test.each([
      ['home', 'البيت'],
      ['work', 'العمل'],
    ] as const)('should return nameTaken when %s is chosen and a typed «%s» is stored', (label, name) => {
      const stored = [storedAddress({ name })];

      expect(check({ request: request({ label, name: null }), stored })).toBe('nameTaken');
    });

    test.each([
      ['the same', 'بيت العائلة', 'بيت العائلة'],
      ['in small letters', 'GYM Club', 'gym club'],
      ['in capital letters', 'gym club', 'GYM CLUB'],
    ])('should return nameTaken when the typed name is %s', (_, saved, name) => {
      expect(check({ request: request({ name }), stored: [storedAddress({ name: saved })] })).toBe('nameTaken');
    });

    test('should accept a typed name when it equals the key of a label and not its shown name', () => {
      const stored = [storedAddress({ label: 'home', name: null })];

      expect(check({ request: request({ name: 'home' }), stored })).toBeNull();
    });

    test('should accept an edit when the name did not change', () => {
      expect(checkEdit({ name: 'بيت العائلة' })).toBeNull();
    });

    test('should return nameTaken when an edit takes the name of another address', () => {
      const stored = [storedAddress(), storedAddress({ id: 'other', name: 'المصنع' })];

      expect(checkEdit({ name: 'المصنع' }, { stored })).toBe('nameTaken');
    });

    test('should return nameTaken when the name of an undo was used again', () => {
      const undo = request({ name: 'بيت العائلة', restoreCreatedAt: RESTORED_AT });

      expect(check({ request: undo, stored: [storedAddress()] })).toBe('nameTaken');
    });
  });

  describe('order of the reasons', () => {
    const taken = { request: request({ name: 'بيت العائلة' }), stored: [storedAddress()] };

    test('should return limit when the area is missing and the name is taken too', () => {
      expect(check({ ...taken, storedCount: 5, area: null })).toBe('limit');
    });

    test('should return limit when the area is closed too', () => {
      expect(check({ ...taken, storedCount: 5, area: CLOSED })).toBe('limit');
    });

    test('should return areaMissing when the name is taken too', () => {
      expect(check({ ...taken, area: null })).toBe('areaMissing');
    });

    test('should return areaClosed when the name is taken too', () => {
      expect(check({ ...taken, area: CLOSED })).toBe('areaClosed');
    });
  });

  describe('edit of a bad stored doc', () => {
    const bad = { exists: true, storedCount: 5 };

    test('should accept it when the list is full', () => {
      expect(check(bad)).toBeNull();
    });

    test('should accept it when the area is closed', () => {
      expect(check({ ...bad, area: CLOSED })).toBeNull();
    });

    test('should return areaMissing when the area is missing', () => {
      expect(check({ ...bad, area: null })).toBe('areaMissing');
    });

    test('should return nameTaken when another address has the name', () => {
      const edit = { ...bad, request: request({ name: 'بيت العائلة' }), stored: [storedAddress()] };

      expect(check(edit)).toBe('nameTaken');
    });
  });
});
