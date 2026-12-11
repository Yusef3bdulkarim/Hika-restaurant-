import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import console from 'node:console';
import process from 'node:process';

import { combos, menuCategories, menuItems } from './menu-data.ts';

// Emulator by default. `--dev` writes to hika-dev with gcloud ADC (plan menu/01, E3).
// The project id is fixed to dev, so this script can never write prod.
const toDev = process.argv.includes('--dev');

const app = initializeApp({ projectId: 'hika-dev-3fb2e' });
const db = getFirestore(app);
if (!toDev) db.settings({ host: 'localhost:8080', ssl: false });

const collections = [
  ['menu_categories', menuCategories],
  ['menu_items', menuItems],
  ['combos', combos],
] as const;

const batch = db.batch();
for (const [name, docs] of collections) {
  for (const doc of docs) batch.set(db.collection(name).doc(doc.id), doc.data);
}
await batch.commit();

console.log(`Seeded the menu to ${toDev ? 'hika-dev-3fb2e' : 'the Emulator'}:`);
for (const [name, docs] of collections) console.log(`  ${name}: ${String(docs.length)}`);
process.exit(0);
