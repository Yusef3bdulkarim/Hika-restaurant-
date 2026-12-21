import { describe, expect, test } from 'vitest';

import { compareVersions, isVersion } from '../../../src/core/version.js';

describe('isVersion', () => {
  test.each(['1', '1.2', '1.2.3', '1.10.3', '123456789.0.0'])('should accept the version when it is %j', (value) => {
    expect(isVersion(value)).toBe(true);
  });

  test.each([
    ['is empty', ''],
    ['ends with a dot', '1.0.'],
    ['starts with a dot', '.1'],
    ['has two dots in a row', '1..2'],
    ['has a build number', '1.0.0+3'],
    ['has a pre-release tag', '1.0.0-beta'],
    ['starts with v', 'v1.0.0'],
    ['has a part of 10 digits', '1234567890.0'],
    ['has a space', ' 1.0.0'],
  ])('should refuse the version when it %s', (_, value) => {
    expect(isVersion(value)).toBe(false);
  });

  test.each([undefined, null, 1, ['1.0.0']])('should refuse the version when it is %j', (value) => {
    expect(isVersion(value)).toBe(false);
  });
});

describe('compareVersions', () => {
  test('should return 0 when the versions are the same', () => {
    expect(compareVersions('1.2.3', '1.2.3')).toBe(0);
  });

  test('should return 0 when a missing part is 0', () => {
    expect(compareVersions('1.2', '1.2.0')).toBe(0);
  });

  test('should return 0 when a part has a leading zero', () => {
    expect(compareVersions('1.02', '1.2')).toBe(0);
  });

  test('should compare the parts as numbers when one has more digits', () => {
    expect(compareVersions('1.10', '1.9')).toBeGreaterThan(0);
  });

  test('should return below 0 when the first is older', () => {
    expect(compareVersions('1.9', '1.10')).toBeLessThan(0);
  });

  test('should return above 0 when the first has a later extra part', () => {
    expect(compareVersions('1.2.1', '1.2')).toBeGreaterThan(0);
  });

  test('should decide by the first part that differs', () => {
    expect(compareVersions('2.0.0', '1.99.99')).toBeGreaterThan(0);
  });

  test('should return the difference of the first part that differs, as the app', () => {
    expect(compareVersions('1.2.7', '1.5.0')).toBe(-3);
  });
});
