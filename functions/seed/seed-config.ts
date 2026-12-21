import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import console from 'node:console';
import process from 'node:process';

import { configDocs, counterData, counterToCreate, missingKeys } from './config-data.ts';

// Emulator by default. `--dev` writes to hika-dev with gcloud ADC, like seed-menu.
// The project id is fixed to dev, so this script can never write prod.
// Only the keys a doc does not have yet are written: hand edits on hika-dev stay (known issue cart 01 nit 4).
// counters/orders is created only when missing: a count that runs is never written (plan checkout_payment/02 W14).
// Key names are printed, never values: config/payments holds account numbers.
const toDev = process.argv.includes('--dev');

const app = initializeApp({ projectId: 'hika-dev-3fb2e' });
const db = getFirestore(app);
if (!toDev) db.settings({ host: 'localhost:8080', ssl: false });

const refs = configDocs.map(({ id }) => db.collection('config').doc(id));
const counterRef = db.doc('counters/orders');

const report = await db.runTransaction(async (transaction) => {
  const [counterSnapshot, ...snapshots] = await transaction.getAll(counterRef, ...refs);
  const config = configDocs.map(({ id, data }, index) => {
    const missing = missingKeys(snapshots[index].data(), data);
    const added = Object.keys(missing);
    if (added.length > 0) transaction.set(refs[index], missing, { merge: true });
    return { path: `config/${id}`, added, kept: Object.keys(data).filter((key) => !added.includes(key)) };
  });
  const counter = counterToCreate(counterSnapshot.data());
  if (counter !== null) transaction.create(counterRef, counter);
  const counterKeys = Object.keys(counterData);
  return [
    ...config,
    { path: counterRef.path, added: counter === null ? [] : counterKeys, kept: counter === null ? counterKeys : [] },
  ];
});

const names = (keys: string[]): string => (keys.length > 0 ? keys.join(', ') : 'none');

console.log(`Seeded config to ${toDev ? 'hika-dev-3fb2e' : 'the Emulator'}:`);
for (const { path, added, kept } of report) {
  console.log(`  ${path}`);
  console.log(`    added: ${names(added)}`);
  console.log(`    kept: ${names(kept)}`);
}
process.exit(0);
