import type { BucketMetadata, LifecycleRule } from '@google-cloud/storage';
import { describe, expect, test, vi } from 'vitest';

import { setupStorage } from '../../../seed/setup-storage.js';

const receiptsRule: LifecycleRule = { action: { type: 'Delete' }, condition: { age: 2, matchesPrefix: ['receipts/'] } };

const receiptsRuleOfAge = (age: number): LifecycleRule => ({
  ...receiptsRule,
  condition: { ...receiptsRule.condition, age },
});

// Like the real bucket: a write replaces the whole lifecycle, and what is read back is a copy.
const fakeBucket = ({ exists = true, lifecycle }: { exists?: boolean; lifecycle?: BucketMetadata['lifecycle'] } = {}) => {
  let metadata: BucketMetadata = { lifecycle };
  const setMetadata = vi.fn((change: BucketMetadata) => {
    metadata = { ...metadata, ...change };
    return Promise.resolve([metadata]);
  });
  const bucket = {
    name: 'test-bucket',
    exists: () => Promise.resolve([exists]),
    getMetadata: () => Promise.resolve([structuredClone(metadata)]),
    setMetadata,
  } as unknown as Parameters<typeof setupStorage>[0];
  return { bucket, setMetadata, rules: () => metadata.lifecycle?.rule };
};

describe('setupStorage', () => {
  test.each([
    { state: 'has no lifecycle', lifecycle: undefined },
    { state: 'has a null lifecycle', lifecycle: null },
    { state: 'has an empty lifecycle', lifecycle: {} },
  ])('should add the receipts rule when the bucket $state', async ({ lifecycle }) => {
    const { bucket, rules } = fakeBucket({ lifecycle });

    const report = await setupStorage(bucket);

    expect(rules()).toEqual([receiptsRule]);
    expect(report).toEqual({ added: [receiptsRule], removed: [], kept: [] });
  });

  test('should write nothing when it runs a second time', async () => {
    const { bucket, setMetadata, rules } = fakeBucket();
    await setupStorage(bucket);

    const report = await setupStorage(bucket);

    expect(setMetadata).toHaveBeenCalledTimes(1);
    expect(rules()).toEqual([receiptsRule]);
    expect(report).toEqual({ added: [], removed: [], kept: [receiptsRule] });
  });

  test.each<{ name: string; other: LifecycleRule }>([
    {
      name: 'deletes another folder',
      other: { action: { type: 'Delete' }, condition: { age: 30, matchesPrefix: ['exports/'] } },
    },
    {
      name: 'deletes receipts/ with another folder',
      other: { action: { type: 'Delete' }, condition: { age: 30, matchesPrefix: ['receipts/', 'exports/'] } },
    },
    {
      name: 'deletes receipts/ on one more condition',
      other: { action: { type: 'Delete' }, condition: { age: 2, matchesPrefix: ['receipts/'], isLive: false } },
    },
    { name: 'deletes with no prefix', other: { action: { type: 'Delete' }, condition: { age: 365 } } },
    {
      name: 'does not delete',
      other: {
        action: { type: 'SetStorageClass', storageClass: 'NEARLINE' },
        condition: { age: 2, matchesPrefix: ['receipts/'] },
      },
    },
  ])('should keep a rule when it $name', async ({ other }) => {
    const { bucket, rules } = fakeBucket({ lifecycle: { rule: [other] } });

    const report = await setupStorage(bucket);

    expect(rules()).toEqual([other, receiptsRule]);
    expect(report).toEqual({ added: [receiptsRule], removed: [], kept: [other] });
  });

  test('should replace the receipts rule when it has another age', async () => {
    const { bucket, rules } = fakeBucket({ lifecycle: { rule: [receiptsRuleOfAge(30)] } });

    const report = await setupStorage(bucket);

    expect(rules()).toEqual([receiptsRule]);
    expect(report).toEqual({ added: [receiptsRule], removed: [receiptsRuleOfAge(30)], kept: [] });
  });

  test('should remove only the other age when the right rule is there too', async () => {
    const { bucket, rules } = fakeBucket({ lifecycle: { rule: [receiptsRuleOfAge(1), receiptsRule] } });

    const report = await setupStorage(bucket);

    expect(rules()).toEqual([receiptsRule]);
    expect(report).toEqual({ added: [], removed: [receiptsRuleOfAge(1)], kept: [receiptsRule] });
  });

  test('should fail and write nothing when the bucket does not exist', async () => {
    const { bucket, setMetadata } = fakeBucket({ exists: false });

    await expect(setupStorage(bucket)).rejects.toThrow('No bucket test-bucket');
    expect(setMetadata).not.toHaveBeenCalled();
  });
});
