import {
  assertFails,
  assertSucceeds,
  type RulesTestEnvironment,
} from '@firebase/rules-unit-testing';
import { afterAll, beforeAll, beforeEach, describe, test } from 'vitest';

import { createTestEnv } from './test-env.js';

let testEnv: RulesTestEnvironment;

beforeAll(async () => {
  testEnv = await createTestEnv();
});

beforeEach(async () => {
  await testEnv.clearFirestore();
});

afterAll(async () => {
  await testEnv.cleanup();
});

describe('firestore.rules (config)', () => {
  test('should allow read on config/app when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertSucceeds(db.doc('config/app').get());
  });

  test('should allow read on config/app when authenticated', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertSucceeds(db.doc('config/app').get());
  });

  test('should deny write on config/app when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc('config/app').set({ isUnderMaintenance: true }));
  });

  test('should deny write on config/app when authenticated', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('config/app').set({ isUnderMaintenance: true }));
  });

  test('should allow list on config collection when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertSucceeds(db.collection('config').get());
  });
});

describe('firestore.rules (deny-all)', () => {
  test('should deny read when user is unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc('menu_items/any').get());
  });

  test('should deny read when user is authenticated', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('users/alice').get());
  });

  test('should deny write when user is authenticated', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('users/alice').set({ name: 'Alice' }));
  });

  test('should deny write when user is unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc('users/alice').set({ name: 'Alice' }));
  });

  test('should deny list when user is authenticated', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.collection('menu_items').get());
  });
});
