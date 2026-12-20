import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import console from 'node:console';
import process from 'node:process';

import { configDocs, missingKeys } from './config-data.ts';

// Emulator by default. `--dev` writes to hika-dev with gcloud ADC, like seed-menu.
// The project id is fixed to dev, so this script can never write prod.
// Only the keys a doc does not have yet are written: hand edits on hika-dev stay (known issue cart 01 nit 4).
// Key names are printed, never values: config/payments holds account numbers.
const toDev = process.argv.includes('--dev');

const app = initializeApp({ projectId: 'hika-dev-3fb2e' });
const db = getFirestore(app);
if (!toDev) db.settings({ host: 'localhost:8080', ssl: false });

const refs = configDocs.map(({ id }) => db.collection('config').doc(id));

const report = await db.runTransaction(async (transaction) => {
  const snapshots = await transaction.getAll(...refs);
  return configDocs.map(({ id, data }, index) => {
    const missing = missingKeys(snapshots[index].data(), data);
    const added = Object.keys(missing);
    if (added.length > 0) transaction.set(refs[index], missing, { merge: true });
    return { id, added, kept: Object.keys(data).filter((key) => !added.includes(key)) };
  });
});

const names = (keys: string[]): string => (keys.length > 0 ? keys.join(', ') : 'none');

console.log(`Seeded config to ${toDev ? 'hika-dev-3fb2e' : 'the Emulator'}:`);
for (const { id, added, kept } of report) {
  console.log(`  config/${id}`);
  console.log(`    added: ${names(added)}`);
  console.log(`    kept: ${names(kept)}`);
}
process.exit(0);
