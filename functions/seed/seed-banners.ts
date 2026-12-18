import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import console from 'node:console';
import process from 'node:process';

import { homeBanners } from './banners-data.ts';

// Emulator by default. `--dev` writes to hika-dev with gcloud ADC, like seed-menu.
// The project id is fixed to dev, so this script can never write prod.
const toDev = process.argv.includes('--dev');

const app = initializeApp({ projectId: 'hika-dev-3fb2e' });
const db = getFirestore(app);
if (!toDev) db.settings({ host: 'localhost:8080', ssl: false });

const batch = db.batch();
for (const banner of homeBanners) batch.set(db.collection('banners').doc(banner.id), banner.data);
await batch.commit();

console.log(
  `Seeded ${String(homeBanners.length)} banners to ${toDev ? 'hika-dev-3fb2e' : 'the Emulator'}`,
);
process.exit(0);
