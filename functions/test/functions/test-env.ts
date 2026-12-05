import { getApps, initializeApp } from 'firebase-admin/app';

// Both set by `firebase emulators:exec` (npm run test:functions).
const projectId = process.env.GCLOUD_PROJECT;
const firestoreHost = process.env.FIRESTORE_EMULATOR_HOST;

// The default Admin app, as `src/index.ts` makes it in production.
// The Admin SDK talks to the emulators because of the *_EMULATOR_HOST variables.
export function initTestApp(): void {
  if (projectId === undefined || firestoreHost === undefined) {
    throw new Error('Emulator env missing — run via `npm run test:functions`.');
  }
  if (getApps().length === 0) {
    initializeApp({ projectId });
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
