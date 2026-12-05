import { initializeApp } from 'firebase-admin/app';
import { setGlobalOptions } from 'firebase-functions';
import { onCall } from 'firebase-functions/https';

import { handleCompleteProfile } from './auth/complete-profile.js';
import { handleCreateAccount } from './auth/create-account.js';

// Admin SDK for all functions. Functions are exported from here as epics add them.
initializeApp();

// Every function: region = Firestore location (plan auth/02, B1) and at most 10 instances,
// so a script calling an unauthenticated callable in a loop cannot scale cost without limit (B6).
// Must run before any function is defined: options are read when the function is created.
setGlobalOptions({ region: 'europe-west1', maxInstances: 10 });

export const createAccount = onCall((request) => handleCreateAccount(request.data));

export const completeProfile = onCall((request) =>
  handleCompleteProfile(request.data, request.auth),
);
