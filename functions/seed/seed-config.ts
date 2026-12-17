import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import console from 'node:console';
import process from 'node:process';

const app = initializeApp({ projectId: 'hika-dev-3fb2e' });
const db = getFirestore(app);
db.settings({ host: 'localhost:8080', ssl: false });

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
};

await db.doc('config/app').set(configData);
console.log('Seeded config/app:', configData);
process.exit(0);
