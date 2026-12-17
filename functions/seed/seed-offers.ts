import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import console from 'node:console';
import process from 'node:process';

import { promoCodes } from './offers-data.ts';

// Emulator by default. `--dev` writes to hika-dev with gcloud ADC, like seed-menu.
// The project id is fixed to dev, so this script can never write prod.
const toDev = process.argv.includes('--dev');

const app = initializeApp({ projectId: 'hika-dev-3fb2e' });
const db = getFirestore(app);
if (!toDev) db.settings({ host: 'localhost:8080', ssl: false });

const batch = db.batch();
for (const code of promoCodes) batch.set(db.collection('promo_codes').doc(code.id), code.data);
await batch.commit();

console.log(
  `Seeded ${String(promoCodes.length)} promo codes to ${toDev ? 'hika-dev-3fb2e' : 'the Emulator'}`,
);
process.exit(0);
