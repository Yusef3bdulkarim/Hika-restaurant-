import { describe, expect, test } from 'vitest';

import { ConfigError } from '../../../src/core/errors.js';
import { serviceGateOf } from '../../../src/orders/service-gate.js';

function appDoc(extra: Record<string, unknown> = {}): Record<string, unknown> {
  return { minSupportedVersion: '1.2.0', latestVersion: '1.3.0', isUnderMaintenance: false, ...extra };
}

function configErrorDoc(read: () => unknown): string | undefined {
  try {
    read();
  } catch (error) {
    if (error instanceof ConfigError) return error.doc;
  }
  return undefined;
}

describe('serviceGateOf', () => {
  test('should return null when the app is the minimum version', () => {
    expect(serviceGateOf(appDoc(), '1.2.0')).toBeNull();
  });

  test('should return null when the app is newer than the minimum', () => {
    expect(serviceGateOf(appDoc(), '1.10.0')).toBeNull();
  });

  test('should return null when the app is the minimum with a missing part', () => {
    expect(serviceGateOf(appDoc(), '1.2')).toBeNull();
  });

  test('should return null when the app is older than the latest but not the minimum', () => {
    expect(serviceGateOf(appDoc({ latestVersion: '2.0.0' }), '1.2.0')).toBeNull();
  });

  test('should return update when the app is older than the minimum', () => {
    expect(serviceGateOf(appDoc({ minSupportedVersion: '1.10' }), '1.9')).toBe('update');
  });

  test('should return maintenance when the restaurant is under maintenance', () => {
    expect(serviceGateOf(appDoc({ isUnderMaintenance: true }), '1.2.0')).toBe('maintenance');
  });

  test('should return maintenance when under maintenance and the app is too old', () => {
    expect(serviceGateOf(appDoc({ isUnderMaintenance: true }), '1.0.0')).toBe('maintenance');
  });

  test.each([
    ['the doc is missing', undefined],
    ['the doc is not a map', 'app'],
    ['isUnderMaintenance is missing', appDoc({ isUnderMaintenance: undefined })],
    ['isUnderMaintenance is null', appDoc({ isUnderMaintenance: null })],
    ['isUnderMaintenance is not a bool', appDoc({ isUnderMaintenance: 'false' })],
    ['minSupportedVersion is missing', appDoc({ minSupportedVersion: undefined })],
    ['minSupportedVersion is null', appDoc({ minSupportedVersion: null })],
    ['minSupportedVersion is a number', appDoc({ minSupportedVersion: 1.2 })],
    ['minSupportedVersion is empty', appDoc({ minSupportedVersion: '' })],
    ['minSupportedVersion has a build number', appDoc({ minSupportedVersion: '1.2.0+3' })],
    ['minSupportedVersion is bad under maintenance', appDoc({ isUnderMaintenance: true, minSupportedVersion: 'x' })],
  ])('should throw a ConfigError of the app doc when %s', (_, appData) => {
    expect(configErrorDoc(() => serviceGateOf(appData, '1.2.0'))).toBe('app');
  });
});
