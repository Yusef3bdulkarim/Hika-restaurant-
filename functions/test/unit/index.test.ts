import { describe, expect, test } from 'vitest';

import * as functions from '../../src/index.js';

describe('exported callables', () => {
  test('should export only completeProfile when deployed', () => {
    expect(Object.keys(functions)).toEqual(['completeProfile']);
  });

  test('should cap completeProfile at 10 instances when deployed', () => {
    expect(functions.completeProfile.__endpoint.maxInstances).toBe(10);
  });

  test('should deploy completeProfile to europe-west1 when deployed', () => {
    expect(functions.completeProfile.__endpoint.region).toEqual(['europe-west1']);
  });
});
