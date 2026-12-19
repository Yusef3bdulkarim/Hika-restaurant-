import { describe, expect, test } from 'vitest';

import { asRecord, hasOnlyKeys, isDocId } from '../../../src/core/payload.js';

describe('isDocId', () => {
  test.each(['a', 'Ab9_-', 'x'.repeat(100)])('should accept the id when it is %j', (value) => {
    expect(isDocId(value)).toBe(true);
  });

  test.each(['', 'x'.repeat(101), 'users/u1', '..', 'a b', 'بيت', 'a\n'])(
    'should refuse the id when it is %j',
    (value) => {
      expect(isDocId(value)).toBe(false);
    },
  );

  test.each([undefined, null, 5, ['a']])('should refuse the id when it is not a string: %j', (value) => {
    expect(isDocId(value)).toBe(false);
  });
});

describe('asRecord', () => {
  test('should return the same map when the value is a map', () => {
    const value = { a: 1 };

    expect(asRecord(value)).toBe(value);
  });

  test.each([undefined, null, 'text', 5, true, [[]]])('should return null when the value is %j', (value) => {
    expect(asRecord(value)).toBeNull();
  });
});

describe('hasOnlyKeys', () => {
  test('should return true when every key is allowed', () => {
    expect(hasOnlyKeys({ a: 1, b: 2 }, ['a', 'b'])).toBe(true);
  });

  test('should return true when an allowed key is missing', () => {
    expect(hasOnlyKeys({ a: 1 }, ['a', 'b'])).toBe(true);
  });

  test('should return false when a key is unknown', () => {
    expect(hasOnlyKeys({ a: 1, c: 3 }, ['a', 'b'])).toBe(false);
  });

  test('should return false when an unknown key is undefined', () => {
    expect(hasOnlyKeys({ a: 1, c: undefined }, ['a', 'b'])).toBe(false);
  });
});
