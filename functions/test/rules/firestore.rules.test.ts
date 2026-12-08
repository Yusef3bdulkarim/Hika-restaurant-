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

const aliceProfile = {
  firstName: 'Alice',
  lastName: 'Smith',
  email: 'alice@example.com',
  phone: '01012345678',
  provider: 'password',
};

async function seed(path: string, data: Record<string, unknown>): Promise<void> {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await context.firestore().doc(path).set(data);
  });
}

describe('firestore.rules (users)', () => {
  beforeEach(async () => {
    await seed('users/alice', aliceProfile);
  });

  test('should allow get on own profile when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertSucceeds(db.doc('users/alice').get());
  });

  test('should deny get on another user profile when signed in', async () => {
    const db = testEnv.authenticatedContext('bob').firestore();

    await assertFails(db.doc('users/alice').get());
  });

  test('should deny get on a profile when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc('users/alice').get());
  });

  test('should deny create on own profile when signed in', async () => {
    const db = testEnv.authenticatedContext('bob').firestore();

    await assertFails(db.doc('users/bob').set({ ...aliceProfile, firstName: 'Bob' }));
  });

  test('should deny update on own profile when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('users/alice').update({ phone: '01099999999' }));
  });

  test('should deny delete on own profile when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('users/alice').delete());
  });

  test('should deny list on users collection when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.collection('users').get());
  });

  test('should deny a query on users when it is limited to own profile id', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.collection('users').where('__name__', '==', 'alice').get());
  });

  test('should deny get on a sub-collection of own profile when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('users/alice/addresses/home').get());
  });
});

describe('firestore.rules (phone_index)', () => {
  beforeEach(async () => {
    await seed(`phone_index/${aliceProfile.phone}`, { uid: 'alice' });
  });

  test('should deny get on own phone entry when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc(`phone_index/${aliceProfile.phone}`).get());
  });

  test('should deny get on a phone entry when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc(`phone_index/${aliceProfile.phone}`).get());
  });

  test('should deny write on own phone entry when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc(`phone_index/${aliceProfile.phone}`).set({ uid: 'alice' }));
  });

  test('should deny write on a phone entry when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc('phone_index/01099999999').set({ uid: 'mallory' }));
  });

  test('should deny list on phone_index when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.collection('phone_index').get());
  });
});

describe('firestore.rules (deny-all)', () => {
  test('should deny read when user is unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc('menu_items/any').get());
  });

  test('should deny read when user is authenticated', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('orders/alice').get());
  });

  test('should deny write when user is authenticated', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('orders/alice').set({ name: 'Alice' }));
  });

  test('should deny write when user is unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc('orders/alice').set({ name: 'Alice' }));
  });

  test('should deny list when user is authenticated', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.collection('menu_items').get());
  });
});
