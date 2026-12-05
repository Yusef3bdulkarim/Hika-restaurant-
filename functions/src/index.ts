import { initializeApp } from 'firebase-admin/app';
import { onCall } from 'firebase-functions/https';

import { handleCreateAccount } from './auth/create-account.js';

// Admin SDK for all functions. Functions are exported from here as epics add them.
initializeApp();

// Region = Firestore location (plan auth/02, B1).
export const createAccount = onCall({ region: 'europe-west1' }, (request) =>
  handleCreateAccount(request.data),
);
