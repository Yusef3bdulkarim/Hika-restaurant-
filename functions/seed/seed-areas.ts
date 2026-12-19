import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import console from 'node:console';
import process from 'node:process';
import { parseArgs } from 'node:util';

import { defaultCenter, deliveryAreas, parseCenter } from './areas-data.ts';

// Usage: npm run seed:areas -- [--center="<lat>,<lng>"] [--dev]
// `--center` moves all the areas, to try the nearest one where the phone is. Never write a real place here.
// Emulator by default. `--dev` writes to hika-dev with gcloud ADC, like seed-menu.
// The project id is fixed to dev, so this script can never write prod.

const fail = (message: string): never => {
  console.error(message);
  process.exit(1);
};

const parsed = (() => {
  try {
    return parseArgs({
      options: {
        center: { type: 'string' },
        dev: { type: 'boolean', default: false },
      },
    }).values;
  } catch (error) {
    return fail(`Bad arguments: ${error instanceof Error ? error.message : String(error)}`);
  }
})();

const center =
  parsed.center === undefined
    ? defaultCenter
    : (parseCenter(parsed.center) ?? fail(`Bad --center: ${parsed.center} (<lat>,<lng> in range)`));
const toDev = parsed.dev;

const app = initializeApp({ projectId: 'hika-dev-3fb2e' });
const db = getFirestore(app);
if (!toDev) db.settings({ host: 'localhost:8080', ssl: false });

const areas = deliveryAreas(center);
const batch = db.batch();
for (const area of areas) batch.set(db.collection('delivery_areas').doc(area.id), area.data);
await batch.commit();

console.log(`Seeded ${String(areas.length)} delivery areas to ${toDev ? 'hika-dev-3fb2e' : 'the Emulator'}:`);
for (const area of areas) console.log(`  ${area.id}:`, area.data);
process.exit(0);
