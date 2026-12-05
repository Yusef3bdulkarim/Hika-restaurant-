import { describe, expect, test } from 'vitest';

import { completeProfile, createAccount } from '../../src/index.js';

const callables = [
  ['createAccount', createAccount],
  ['completeProfile', completeProfile],
] as const;

describe('exported callables', () => {
  test.each(callables)('should cap %s at 10 instances when deployed', (_, fn) => {
    expect(fn.__endpoint.maxInstances).toBe(10);
  });

  test.each(callables)('should deploy %s to europe-west1 when deployed', (_, fn) => {
    expect(fn.__endpoint.region).toEqual(['europe-west1']);
  });
});
