import { describe, expect, test } from 'vitest';

import { parseDeleteAddress, parseSaveAddress } from '../../../src/address/request.js';

const NOW = new Date('2026-12-19T12:00:00Z');
const BAD_PAYLOAD = { ok: false, fields: [] };

function payload(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    id: 'addr_1',
    label: 'other',
    name: 'بيت العائلة',
    areaId: 'city_center',
    description: 'شارع البحر جنب المسجد الكبير',
    location: { lat: 30.5, lng: 31.25 },
    restoreCreatedAt: null,
    ...overrides,
  };
}

function without(key: string): Record<string, unknown> {
  return Object.fromEntries(Object.entries(payload()).filter(([name]) => name !== key));
}

function parse(data: unknown): ReturnType<typeof parseSaveAddress> {
  return parseSaveAddress(data, NOW);
}

describe('parseSaveAddress', () => {
  describe('valid payloads', () => {
    test('should return the typed request when every key is valid', () => {
      expect(parse(payload())).toEqual({
        ok: true,
        value: {
          id: 'addr_1',
          label: 'other',
          name: 'بيت العائلة',
          areaId: 'city_center',
          description: 'شارع البحر جنب المسجد الكبير',
          location: { lat: 30.5, lng: 31.25 },
          restoreCreatedAt: null,
        },
      });
    });

    test.each(['home', 'work'])('should return a null name when the label is %s', (label) => {
      expect(parse(payload({ label, name: null }))).toMatchObject({
        ok: true,
        value: { label, name: null },
      });
    });

    test('should return the cleaned texts when they have hidden characters and extra spaces', () => {
      const data = payload({ name: ' بيت\u200F  خالي ', description: ' شارع البحر\n\nالدور\u200B الثاني ' });

      expect(parse(data)).toMatchObject({
        ok: true,
        value: { name: 'بيت خالي', description: 'شارع البحر الدور الثاني' },
      });
    });
  });

  describe('payload shape', () => {
    test.each([
      ['undefined', undefined],
      ['null', null],
      ['a string', 'addr_1'],
      ['a list', [payload()]],
      ['empty', {}],
    ])('should refuse the payload when it is %s', (_, data) => {
      expect(parse(data)).toEqual(BAD_PAYLOAD);
    });

    test('should refuse the payload when it has an unknown key', () => {
      expect(parse(payload({ createdAt: 1 }))).toEqual(BAD_PAYLOAD);
    });

    test.each(['id', 'label', 'name', 'areaId', 'description', 'location'])(
      'should refuse the payload when %s is missing',
      (key) => {
        expect(parse(without(key))).toEqual(BAD_PAYLOAD);
      },
    );

    test.each([
      ['id is empty', { id: '' }],
      ['id has a slash', { id: 'a/b' }],
      ['id is null', { id: null }],
      ['areaId is empty', { areaId: '' }],
      ['areaId has a slash', { areaId: 'a/b' }],
      ['areaId is null', { areaId: null }],
      ['label is unknown', { label: 'office' }],
      ['label is null', { label: null }],
      ['name is a number', { name: 5 }],
      ['description is a number', { description: 5 }],
      ['description is null', { description: null }],
    ])('should refuse the payload when %s', (_, overrides) => {
      expect(parse(payload(overrides))).toEqual(BAD_PAYLOAD);
    });

    test('should refuse the payload without fields when a text is too short too', () => {
      expect(parse(payload({ id: 'a/b', description: 'قصير' }))).toEqual(BAD_PAYLOAD);
    });
  });

  describe('name', () => {
    test.each([
      ['home', 'البيت'],
      ['home', ''],
      ['work', 'الشغل'],
    ])('should refuse the payload when %s has the name "%s"', (label, name) => {
      expect(parse(payload({ label, name }))).toEqual(BAD_PAYLOAD);
    });

    test.each([
      ['null', null],
      ['empty', ''],
      ['blank', '   '],
      ['hidden characters only', '\u200B\u200F'],
      ['21 characters', 'ب'.repeat(21)],
    ])('should return the name field when the name of other is %s', (_, name) => {
      expect(parse(payload({ name }))).toEqual({ ok: false, fields: ['name'] });
    });

    test.each([1, 20])('should accept the name when it has %i characters', (length) => {
      expect(parse(payload({ name: 'ب'.repeat(length) })).ok).toBe(true);
    });

    test('should count the name after cleaning when the raw one has 100 characters', () => {
      const name = `${'ب'.repeat(20)}${' '.repeat(80)}`;

      expect(parse(payload({ name }))).toMatchObject({ ok: true, value: { name: 'ب'.repeat(20) } });
    });

    test('should refuse the payload when the raw name has 101 characters', () => {
      const name = `${'ب'.repeat(20)}${' '.repeat(81)}`;

      expect(parse(payload({ name }))).toEqual(BAD_PAYLOAD);
    });
  });

  describe('description', () => {
    test.each([
      ['empty', ''],
      ['9 characters', 'ش'.repeat(9)],
      ['10 spaces', ' '.repeat(10)],
      ['9 characters after cleaning', ` ${'ش'.repeat(9)}\u200B\n`],
      ['201 characters', 'ش'.repeat(201)],
    ])('should return the description field when it is %s', (_, description) => {
      expect(parse(payload({ description }))).toEqual({ ok: false, fields: ['description'] });
    });

    test.each([10, 200])('should accept the description when it has %i characters', (length) => {
      expect(parse(payload({ description: 'ش'.repeat(length) })).ok).toBe(true);
    });

    test('should count the description after cleaning when the raw one has 1000 characters', () => {
      const description = `${'ش'.repeat(200)}${'\n'.repeat(800)}`;

      expect(parse(payload({ description }))).toMatchObject({
        ok: true,
        value: { description: 'ش'.repeat(200) },
      });
    });

    test('should refuse the payload when the raw description has 1001 characters', () => {
      const description = `${'ش'.repeat(200)}${'\n'.repeat(801)}`;

      expect(parse(payload({ description }))).toEqual(BAD_PAYLOAD);
    });

    test('should return both fields when the description and the name are bad', () => {
      expect(parse(payload({ description: 'قصير', name: '' }))).toEqual({
        ok: false,
        fields: ['description', 'name'],
      });
    });
  });

  describe('location', () => {
    test.each([
      ['null', null],
      ['zero', { lat: 0, lng: 0 }],
      ['the upper edges', { lat: 90, lng: 180 }],
      ['the lower edges', { lat: -90, lng: -180 }],
    ])('should keep the location when it is %s', (_, location) => {
      expect(parse(payload({ location }))).toMatchObject({ ok: true, value: { location } });
    });

    test.each([
      ['lat above 90', { lat: 90.0001, lng: 31 }],
      ['lat under -90', { lat: -90.0001, lng: 31 }],
      ['lng above 180', { lat: 30, lng: 180.0001 }],
      ['lng under -180', { lat: 30, lng: -180.0001 }],
      ['a NaN lat', { lat: NaN, lng: 31 }],
      ['a NaN lng', { lat: 30, lng: NaN }],
      ['an infinite lat', { lat: Infinity, lng: 31 }],
      ['a text lat', { lat: '30', lng: 31 }],
      ['no lng', { lat: 30 }],
      ['an extra key', { lat: 30, lng: 31, accuracy: 5 }],
      ['a list', [30, 31]],
    ])('should refuse the payload when the location has %s', (_, location) => {
      expect(parse(payload({ location }))).toEqual(BAD_PAYLOAD);
    });
  });

  describe('restoreCreatedAt', () => {
    test('should return null when it is absent', () => {
      expect(parse(without('restoreCreatedAt'))).toMatchObject({
        ok: true,
        value: { restoreCreatedAt: null },
      });
    });

    test.each([
      ['1', 1],
      ['in the past', NOW.getTime() - 5000],
      ['now', NOW.getTime()],
    ])('should keep the time when it is %s', (_, restoreCreatedAt) => {
      expect(parse(payload({ restoreCreatedAt }))).toMatchObject({
        ok: true,
        value: { restoreCreatedAt },
      });
    });

    test.each([
      ['in the future', NOW.getTime() + 1],
      ['zero', 0],
      ['negative', -1],
      ['a fraction', 1000.5],
      ['NaN', NaN],
      ['a text', '1000'],
    ])('should refuse the payload when it is %s', (_, restoreCreatedAt) => {
      expect(parse(payload({ restoreCreatedAt }))).toEqual(BAD_PAYLOAD);
    });
  });
});

describe('parseDeleteAddress', () => {
  test('should return the id when the payload is valid', () => {
    expect(parseDeleteAddress({ id: 'addr_1' })).toEqual({ ok: true, value: { id: 'addr_1' } });
  });

  test.each([
    ['null', null],
    ['a string', 'addr_1'],
    ['empty', {}],
    ['an id with a slash', { id: 'a/b' }],
    ['a number id', { id: 5 }],
    ['an unknown key', { id: 'addr_1', uid: 'user_1' }],
  ])('should refuse the payload when it is %s', (_, data) => {
    expect(parseDeleteAddress(data)).toEqual({ ok: false });
  });
});
