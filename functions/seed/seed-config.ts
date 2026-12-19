import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import console from 'node:console';
import process from 'node:process';

// Emulator by default. `--dev` writes to hika-dev with gcloud ADC, like seed-menu.
// The project id is fixed to dev, so this script can never write prod.
const toDev = process.argv.includes('--dev');

const app = initializeApp({ projectId: 'hika-dev-3fb2e' });
const db = getFirestore(app);
if (!toDev) db.settings({ host: 'localhost:8080', ssl: false });

const configData = {
  minSupportedVersion: '1.0.0',
  latestVersion: '1.0.0',
  isUnderMaintenance: false,
  maintenanceMessage: null,
  maintenanceReturnTime: null,
  androidStoreUrl: null,
  iosStoreUrl: null,
  restaurantPhone: null,
  termsUrl: null,
  privacyUrl: null,
  openingHours: { opens: '11:00', closes: '03:00', lastOrder: '02:30' },
  kitchenBusy: false,
  closedNow: false,
  freeDelivery: { enabled: true, minOrder: 300 },
  maxAddresses: 5,
};

// Points and balance rules (plan cart/01 Firestore). Only bronze is read until E9.
const loyaltyData = {
  pointsPaused: false,
  pointsPerPound: 20,
  minBalanceUse: 15,
  tiers: [{ key: 'bronze', rate: 3 }],
};

const batch = db.batch();
batch.set(db.doc('config/app'), configData);
batch.set(db.doc('config/loyalty'), loyaltyData);
await batch.commit();

console.log(`Seeded config to ${toDev ? 'hika-dev-3fb2e' : 'the Emulator'}:`);
console.log('  config/app:', configData);
console.log('  config/loyalty:', loyaltyData);
process.exit(0);
