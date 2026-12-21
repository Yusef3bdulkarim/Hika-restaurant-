import type { LifecycleRule } from '@google-cloud/storage';
import { initializeApp } from 'firebase-admin/app';
import { getStorage, type Storage } from 'firebase-admin/storage';
import console from 'node:console';
import process from 'node:process';

// Storage deletes the receipt pictures by itself, 2 days after their upload (plan checkout_payment/03 P1). Soft delete is
// off, or Storage would keep every deleted picture for 7 more days: a file deleted by mistake cannot come back.
// Usage: npm run setup:storage -- --dev
// `--dev` writes to hika-dev with gcloud ADC, like seed-menu. Without it nothing runs: the Storage Emulator has no
// lifecycle rules. The project id is fixed to dev, so this script can never write prod.

// The Bucket that firebase-admin gives: the class of an ES import is another type.
type Bucket = ReturnType<Storage['bucket']>;

const receiptsPrefix = 'receipts/';

const receiptsRule: LifecycleRule = {
  action: { type: 'Delete' },
  condition: { age: 2, matchesPrefix: [receiptsPrefix] },
};

// A delete rule of receipts/ alone, whatever its age. One more condition or prefix makes it a rule of someone else.
const isReceiptsRule = ({ action, condition }: LifecycleRule): boolean =>
  action.type === 'Delete' &&
  condition.matchesPrefix?.length === 1 &&
  condition.matchesPrefix[0] === receiptsPrefix &&
  Object.keys(condition).every((key) => key === 'age' || key === 'matchesPrefix');

// A receipts/ rule with another age is removed: with two of them Storage follows the shorter one.
// The write replaces the whole list, so the rules that stay are sent again. Nothing is written when all is right.
export const setupStorage = async (
  bucket: Bucket,
): Promise<{
  added: LifecycleRule[];
  removed: LifecycleRule[];
  kept: LifecycleRule[];
  softDeleteTurnedOff: boolean;
}> => {
  const [exists] = await bucket.exists();
  if (!exists) throw new Error(`No bucket ${bucket.name}: switch Storage on in the Firebase console first`);

  const [metadata] = await bucket.getMetadata();
  const current = metadata.lifecycle?.rule ?? [];
  const right = current.find((rule) => isReceiptsRule(rule) && rule.condition.age === receiptsRule.condition.age);
  const removed = current.filter((rule) => isReceiptsRule(rule) && rule !== right);
  const kept = current.filter((rule) => !removed.includes(rule));
  const added = right === undefined ? [receiptsRule] : [];
  // The API gives the seconds as a string. A missing policy is written as off too.
  const softDeleteTurnedOff = Number(metadata.softDeletePolicy?.retentionDurationSeconds) !== 0;
  const rulesChanged = added.length > 0 || removed.length > 0;
  if (rulesChanged || softDeleteTurnedOff) {
    await bucket.setMetadata({
      ...(rulesChanged && { lifecycle: { rule: [...kept, ...added] } }),
      ...(softDeleteTurnedOff && { softDeletePolicy: { retentionDurationSeconds: 0 } }),
    });
  }
  return { added, removed, kept, softDeleteTurnedOff };
};

const fail = (message: string): never => {
  console.error(message);
  process.exit(1);
};

const texts = (rules: LifecycleRule[]): string =>
  rules.length > 0 ? rules.map((rule) => JSON.stringify(rule)).join(', ') : 'none';

// Only when run as a script: the test imports this file.
if (import.meta.main) {
  if (!process.argv.includes('--dev')) fail('Nothing done: the Storage Emulator has no lifecycle rules, pass --dev');

  const projectId = 'hika-dev-3fb2e';
  const app = initializeApp({ projectId, storageBucket: `${projectId}.firebasestorage.app` });
  const bucket = getStorage(app).bucket();
  try {
    const { added, removed, kept, softDeleteTurnedOff } = await setupStorage(bucket);
    console.log(`Lifecycle rules of ${bucket.name}:`);
    console.log(`  added: ${texts(added)}`);
    console.log(`  removed: ${texts(removed)}`);
    console.log(`  kept: ${texts(kept)}`);
    console.log(`Soft delete: ${softDeleteTurnedOff ? 'turned off' : 'off already'}`);
  } catch (error) {
    fail(`Storage setup failed: ${error instanceof Error ? error.message : String(error)}`);
  }
  process.exit(0);
}
