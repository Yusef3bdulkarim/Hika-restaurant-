import { describe, expect, test } from 'vitest';

import {
  asDocMap,
  BadDoc,
  isPresent,
  readBool,
  readDoc,
  readInt,
  readNonEmptyString,
  toDate,
} from '../../../src/core/doc-fields.js';

describe('readDoc', () => {
  test('should return the read value when the doc is valid', () => {
    expect(readDoc({ order: 2 }, (doc) => readInt(doc, 'order'))).toBe(2);
  });

  test('should return null when a field is bad', () => {
    expect(readDoc({ order: 'two' }, (doc) => readInt(doc, 'order'))).toBeNull();
  });

  test.each([undefined, null, 'text', [[]]])('should return null when the data is %j', (data) => {
    expect(readDoc(data, () => 'read')).toBeNull();
  });

  test('should rethrow the error when it is not a BadDoc', () => {
    const error = new Error('boom');

    expect(() =>
      readDoc({}, () => {
        throw error;
      }),
    ).toThrow(error);
  });
});

describe('readInt', () => {
  test.each([0, -3, 130])('should return the number when it is %j', (value) => {
    expect(readInt({ price: value }, 'price')).toBe(value);
  });

  test.each([1.5, NaN, Infinity])('should throw BadDoc when the number is %s', (value) => {
    expect(() => readInt({ price: value }, 'price')).toThrow(BadDoc);
  });

  test.each(['130', true, null])('should throw BadDoc when the value is %j', (value) => {
    expect(() => readInt({ price: value }, 'price')).toThrow(BadDoc);
  });

  test('should throw BadDoc when the key is missing', () => {
    expect(() => readInt({}, 'price')).toThrow(BadDoc);
  });
});

describe('readBool', () => {
  test.each([true, false])('should return the bool when it is %j', (value) => {
    expect(readBool({ active: value }, 'active')).toBe(value);
  });

  test.each(['true', 1, null])('should throw BadDoc when the value is %j', (value) => {
    expect(() => readBool({ active: value }, 'active')).toThrow(BadDoc);
  });

  test('should throw BadDoc when the key is missing', () => {
    expect(() => readBool({}, 'active')).toThrow(BadDoc);
  });
});

describe('readNonEmptyString', () => {
  test('should return the text as it is when it is not empty', () => {
    expect(readNonEmptyString({ name: ' بيتزا ' }, 'name')).toBe(' بيتزا ');
  });

  test.each(['', '  ', 5, null])('should throw BadDoc when the value is %j', (value) => {
    expect(() => readNonEmptyString({ name: value }, 'name')).toThrow(BadDoc);
  });

  test('should throw BadDoc when the key is missing', () => {
    expect(() => readNonEmptyString({}, 'name')).toThrow(BadDoc);
  });
});

describe('asDocMap', () => {
  test('should return the same map when the value is a map', () => {
    const value = { a: 1 };

    expect(asDocMap(value)).toBe(value);
  });

  test.each([undefined, null, 'text', 5, [[]]])('should throw BadDoc when the value is %j', (value) => {
    expect(() => asDocMap(value)).toThrow(BadDoc);
  });
});

describe('isPresent', () => {
  test.each([0, '', false, {}])('should return true when the value is %j', (value) => {
    expect(isPresent(value)).toBe(true);
  });

  test.each([undefined, null])('should return false when the value is %j', (value) => {
    expect(isPresent(value)).toBe(false);
  });
});

describe('toDate', () => {
  test('should return the date when the value is a timestamp', () => {
    const date = new Date('2026-12-19T10:00:00Z');

    expect(toDate({ toDate: () => date })).toBe(date);
  });

  test.each([undefined, null, '2026-12-19', 5, {}, { toDate: 'text' }])(
    'should throw BadDoc when the value is %j',
    (value) => {
      expect(() => toDate(value)).toThrow(BadDoc);
    },
  );

  test('should throw BadDoc when the date is invalid', () => {
    expect(() => toDate({ toDate: () => new Date(NaN) })).toThrow(BadDoc);
  });

  test('should throw BadDoc when toDate does not return a Date', () => {
    expect(() => toDate({ toDate: () => '2026-12-19' })).toThrow(BadDoc);
  });
});
