import { getApps, initializeApp } from 'firebase-admin/app';
import { getStorage } from 'firebase-admin/storage';

// Both set by `firebase emulators:exec` (npm run test:functions).
const projectId = process.env.GCLOUD_PROJECT;
const firestoreHost = process.env.FIRESTORE_EMULATOR_HOST;

// The default Admin app, as `src/index.ts` makes it in production, where the default bucket comes
// from the environment.
// The Admin SDK talks to the emulators because of the *_EMULATOR_HOST variables.
export function initTestApp(): void {
  if (projectId === undefined || firestoreHost === undefined) {
    throw new Error('Emulator env missing — run via `npm run test:functions`.');
  }
  if (getApps().length === 0) {
    initializeApp({ projectId, storageBucket: `${projectId}.firebasestorage.app` });
  }
}

export async function clearFirestore(): Promise<void> {
  const url =
    `http://${String(firestoreHost)}/emulator/v1/projects/${String(projectId)}` +
    '/databases/(default)/documents';
  const response = await fetch(url, { method: 'DELETE' });
  if (!response.ok) {
    throw new Error(`Could not clear Firestore: ${String(response.status)}`);
  }
}

export async function clearAuth(): Promise<void> {
  const authHost = process.env.FIREBASE_AUTH_EMULATOR_HOST;
  if (authHost === undefined) {
    throw new Error('Auth emulator env missing — run via `npm run test:functions`.');
  }
  const url = `http://${authHost}/emulator/v1/projects/${String(projectId)}/accounts`;
  const response = await fetch(url, { method: 'DELETE' });
  if (!response.ok) {
    throw new Error(`Could not clear Auth: ${String(response.status)}`);
  }
}

// Every file of the test bucket, in folders too. The env check comes first: without the emulator
// this would delete the pictures of the real bucket.
export async function clearStorage(): Promise<void> {
  if (process.env.FIREBASE_STORAGE_EMULATOR_HOST === undefined) {
    throw new Error('Storage emulator env missing — run via `npm run test:functions`.');
  }
  await getStorage().bucket().deleteFiles();
}
