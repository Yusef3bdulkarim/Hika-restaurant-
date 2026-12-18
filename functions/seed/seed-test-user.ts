import { initializeApp } from 'firebase-admin/app';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import console from 'node:console';
import process from 'node:process';
import { parseArgs } from 'node:util';

import { promoCodes } from './offers-data.ts';

// Gives an existing test user a balance and a used FETEER15, for the bill states of plan cart/01-10.
// Usage: npm run seed:test-user -- --uid <uid> [--balance 100] [--dev]
// Emulator by default. `--dev` writes to hika-dev with gcloud ADC, like seed-menu.
// The project id is fixed to dev, so this script can never write prod.

const USED_CODE = 'FETEER15';
// Firebase Auth uids are letters and digits; the shape also keeps the doc paths safe.
const UID_SHAPE = /^[A-Za-z0-9]{1,128}$/;
const INT_SHAPE = /^\d+$/;

const fail = (message: string): never => {
  console.error(message);
  process.exit(1);
};

const parsed = (() => {
  try {
    return parseArgs({
      options: {
        uid: { type: 'string' },
        balance: { type: 'string', default: '100' },
        dev: { type: 'boolean', default: false },
      },
    }).values;
  } catch (error) {
    return fail(`Bad arguments: ${error instanceof Error ? error.message : String(error)}`);
  }
})();

const uid = parsed.uid ?? fail('Missing --uid <uid>');
if (!UID_SHAPE.test(uid)) fail(`Bad --uid: ${uid}`);
if (!INT_SHAPE.test(parsed.balance)) fail(`Bad --balance: ${parsed.balance} (a whole number 0 or more)`);
const balance = Number(parsed.balance);
if (!Number.isSafeInteger(balance)) fail(`Bad --balance: ${parsed.balance} (too large)`);
if (!promoCodes.some((code) => code.id === USED_CODE)) fail(`${USED_CODE} is not in offers-data.ts`);
const toDev = parsed.dev;

const app = initializeApp({ projectId: 'hika-dev-3fb2e' });
const db = getFirestore(app);
if (!toDev) db.settings({ host: 'localhost:8080', ssl: false });

const userPath = `users/${uid}`;
const redemptionPath = `promo_redemptions/${uid}_${USED_CODE}`;
const redemption = { uid, code: USED_CODE, orderId: 'seed' };

// One transaction: nothing is written when the user doc is missing.
const userExists = await db.runTransaction(async (tx) => {
  const user = await tx.get(db.doc(userPath));
  if (!user.exists) return false;
  tx.set(db.doc(userPath), { balance }, { merge: true });
  tx.set(db.doc(redemptionPath), { ...redemption, createdAt: FieldValue.serverTimestamp() });
  return true;
});
if (!userExists) fail(`No ${userPath} in ${toDev ? 'hika-dev-3fb2e' : 'the Emulator'}: sign in once first`);

console.log(`Seeded the test user in ${toDev ? 'hika-dev-3fb2e' : 'the Emulator'}:`);
console.log(`  ${userPath}: { balance: ${String(balance)} } (merge)`);
console.log(`  ${redemptionPath}:`, { ...redemption, createdAt: 'server time' });
process.exit(0);
