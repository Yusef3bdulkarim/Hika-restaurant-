import {
  assertFails,
  assertSucceeds,
  type RulesTestEnvironment,
} from '@firebase/rules-unit-testing';
import { serverTimestamp } from 'firebase/firestore';
import { afterAll, beforeAll, beforeEach, describe, expect, test } from 'vitest';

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

  test('should deny list on config collection when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.collection('config').get());
  });

  test('should deny list on config collection when authenticated', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.collection('config').get());
  });

  test('should deny get on config/loyalty when unauthenticated', async () => {
    await seed('config/loyalty', { pointsPaused: false, pointsPerPound: 1 });
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc('config/loyalty').get());
  });

  test('should deny get on config/loyalty when authenticated', async () => {
    await seed('config/loyalty', { pointsPaused: false, pointsPerPound: 1 });
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('config/loyalty').get());
  });

  test('should deny get on config/payments when unauthenticated', async () => {
    await seed('config/payments', { holdMinutes: 60, reviewMinutes: 10 });
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc('config/payments').get());
  });

  test('should deny get on config/payments when authenticated', async () => {
    await seed('config/payments', { holdMinutes: 60, reviewMinutes: 10 });
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('config/payments').get());
  });

  test('should deny write on config/payments when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc('config/payments').set({ holdMinutes: 15 }));
  });

  test('should deny write on config/payments when authenticated', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('config/payments').set({ holdMinutes: 15 }));
  });
});

const aliceProfile = {
  name: 'Alice Smith',
  email: 'alice@example.com',
  phone: '01012345678',
  provider: 'google',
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

    await assertFails(db.doc('users/bob').set({ ...aliceProfile, name: 'Bob' }));
  });

  test('should deny update on own profile when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('users/alice').update({ phone: '01099999999' }));
  });

  test('should deny update of balance on own profile when signed in', async () => {
    await seed('users/alice', { ...aliceProfile, balance: 0 });
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('users/alice').update({ balance: 500 }));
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

    await assertFails(db.doc('users/alice/wallet_transactions/tx1').get());
  });
});

describe('firestore.rules (favorites)', () => {
  const favorite = 'users/alice/favorites/item1';
  const favoriteBody = () => ({ createdAt: serverTimestamp() });

  beforeEach(async () => {
    await seed(favorite, { createdAt: new Date() });
  });

  test('should allow get on own favorite when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertSucceeds(db.doc(favorite).get());
  });

  test('should allow list on own favorites when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertSucceeds(db.collection('users/alice/favorites').get());
  });

  test('should allow create on own favorite when the body is a server createdAt', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertSucceeds(db.doc('users/alice/favorites/item2').set(favoriteBody()));
  });

  test('should allow delete on own favorite when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertSucceeds(db.doc(favorite).delete());
  });

  test('should deny get on another user favorite when signed in', async () => {
    const db = testEnv.authenticatedContext('bob').firestore();

    await assertFails(db.doc(favorite).get());
  });

  test('should deny list on another user favorites when signed in', async () => {
    const db = testEnv.authenticatedContext('bob').firestore();

    await assertFails(db.collection('users/alice/favorites').get());
  });

  test('should deny create on another user favorite when signed in', async () => {
    const db = testEnv.authenticatedContext('bob').firestore();

    await assertFails(db.doc('users/alice/favorites/item2').set(favoriteBody()));
  });

  test('should deny delete on another user favorite when signed in', async () => {
    const db = testEnv.authenticatedContext('bob').firestore();

    await assertFails(db.doc(favorite).delete());
  });

  test('should deny get on a favorite when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc(favorite).get());
  });

  test('should deny list on favorites when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.collection('users/alice/favorites').get());
  });

  test('should deny create on a favorite when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc('users/alice/favorites/item2').set(favoriteBody()));
  });

  test('should deny delete on a favorite when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc(favorite).delete());
  });

  test('should deny create on own favorite when the body has an extra key', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(
      db.doc('users/alice/favorites/item2').set({ ...favoriteBody(), name: 'Pizza' }),
    );
  });

  test('should deny create on own favorite when createdAt is missing', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('users/alice/favorites/item2').set({}));
  });

  test('should deny create on own favorite when createdAt is a client time', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('users/alice/favorites/item2').set({ createdAt: new Date() }));
  });

  test('should deny update on own favorite when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc(favorite).set(favoriteBody()));
  });
});

describe('firestore.rules (addresses)', () => {
  const addresses = 'users/alice/addresses';
  const address = `${addresses}/address1`;
  const addressBody = {
    label: 'home',
    name: null,
    areaId: 'city-a',
    description: 'Next to the old mosque',
    location: { lat: 30.5, lng: 31.5 },
    createdAt: new Date(),
    updatedAt: new Date(),
  };

  beforeEach(async () => {
    await seed(address, addressBody);
  });

  test('should allow get on own address when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertSucceeds(db.doc(address).get());
  });

  test('should allow list on own addresses when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertSucceeds(db.collection(addresses).get());
  });

  test('should deny get on another user address when signed in', async () => {
    const db = testEnv.authenticatedContext('bob').firestore();

    await assertFails(db.doc(address).get());
  });

  test('should deny list on another user addresses when signed in', async () => {
    const db = testEnv.authenticatedContext('bob').firestore();

    await assertFails(db.collection(addresses).get());
  });

  test('should deny get on an address when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc(address).get());
  });

  test('should deny list on addresses when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.collection(addresses).get());
  });

  test('should deny create on own address when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc(`${addresses}/address2`).set(addressBody));
  });

  test('should deny update on own address when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc(address).update({ areaId: 'city-b' }));
  });

  test('should deny delete on own address when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc(address).delete());
  });

  test('should deny a collection group query on addresses when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.collectionGroup('addresses').get());
  });

  test('should deny a collection group query on addresses when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.collectionGroup('addresses').get());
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

describe('firestore.rules (promo_redemptions)', () => {
  const redemption = 'promo_redemptions/alice_OPEN10';
  const redemptionBody = { uid: 'alice', code: 'OPEN10', orderId: 'order1', createdAt: new Date() };

  beforeEach(async () => {
    await seed(redemption, redemptionBody);
  });

  test('should deny get on own redemption when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc(redemption).get());
  });

  test('should deny list on own redemptions when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.collection('promo_redemptions').where('uid', '==', 'alice').get());
  });

  test('should deny create on own redemption when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(
      db.doc('promo_redemptions/alice_VIP30').set({ ...redemptionBody, code: 'VIP30' }),
    );
  });
});

describe('firestore.rules (orders)', () => {
  const order = 'orders/order1';
  const orderBody = { uid: 'alice', number: 1001, status: 'received', createdAt: new Date() };

  beforeEach(async () => {
    await seed(order, orderBody);
    await seed('orders/order2', { ...orderBody, uid: 'bob', number: 1002 });
  });

  test('should allow get on own order when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertSucceeds(db.doc(order).get());
  });

  test('should return an empty snapshot for a missing order when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    const snapshot = await assertSucceeds(db.doc('orders/missing').get());

    expect(snapshot.exists).toBe(false);
  });

  test('should deny get on another user order when signed in', async () => {
    const db = testEnv.authenticatedContext('bob').firestore();

    await assertFails(db.doc(order).get());
  });

  test('should deny get on an order when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc(order).get());
  });

  test('should deny get on a missing order when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc('orders/missing').get());
  });

  test('should allow list of own orders when filtered on own uid', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    const snapshot = await assertSucceeds(
      db.collection('orders').where('uid', '==', 'alice').get(),
    );

    expect(snapshot.docs.map((doc) => doc.id)).toEqual(['order1']);
  });

  test('should deny list of orders without the uid filter when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.collection('orders').get());
  });

  test('should deny list of orders filtered on another uid when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.collection('orders').where('uid', '==', 'bob').get());
  });

  test('should deny list of orders when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.collection('orders').where('uid', '==', 'alice').get());
  });

  test('should deny create on own order when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('orders/order3').set({ ...orderBody, number: 1003 }));
  });

  test('should deny update on own order when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc(order).update({ status: 'delivered' }));
  });

  test('should deny delete on own order when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc(order).delete());
  });
});

describe('firestore.rules (counters)', () => {
  beforeEach(async () => {
    await seed('counters/orders', { last: 1000 });
  });

  test('should deny get on counters/orders when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('counters/orders').get());
  });

  test('should deny get on counters/orders when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc('counters/orders').get());
  });

  test('should deny update on counters/orders when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('counters/orders').update({ last: 999 }));
  });
});

describe('firestore.rules (staff_messages)', () => {
  const record = 'staff_messages/order1';
  const recordBody = {
    cardId: 10,
    cardKey: '0123456789abcdef',
    firstStatus: 'received',
    itemsSent: 0,
    receiptAttempt: 0,
    notices: [],
  };

  beforeEach(async () => {
    await seed('orders/order1', {
      uid: 'alice',
      number: 1001,
      status: 'received',
      createdAt: new Date(),
    });
    await seed(record, recordBody);
  });

  test('should deny get on the record of own order when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc(record).get());
  });

  test('should deny list on staff_messages when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.collection('staff_messages').get());
  });

  test('should deny write on the record of own order when signed in', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc(record).set({ ...recordBody, cardKey: 'ffffffffffffffff' }));
  });

  test('should deny get on a record when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc(record).get());
  });

  test('should deny write on a record when unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc(record).set({ ...recordBody, cardKey: 'ffffffffffffffff' }));
  });
});

const menuCollections = ['menu_categories', 'menu_items', 'combos'] as const;

const contexts = [
  { name: 'unauthenticated', firestore: () => testEnv.unauthenticatedContext().firestore() },
  { name: 'signed in', firestore: () => testEnv.authenticatedContext('alice').firestore() },
] as const;

describe('firestore.rules (menu)', () => {
  for (const collection of menuCollections) {
    describe(collection, () => {
      beforeEach(async () => {
        await seed(`${collection}/doc1`, { active: true });
      });

      for (const context of contexts) {
        test(`should allow get on a ${collection} doc when ${context.name}`, async () => {
          await assertSucceeds(context.firestore().doc(`${collection}/doc1`).get());
        });

        test(`should allow list on ${collection} when ${context.name}`, async () => {
          await assertSucceeds(
            context.firestore().collection(collection).where('active', '==', true).get(),
          );
        });

        test(`should deny create on ${collection} when ${context.name}`, async () => {
          await assertFails(context.firestore().doc(`${collection}/doc2`).set({ active: true }));
        });

        test(`should deny update on ${collection} when ${context.name}`, async () => {
          await assertFails(context.firestore().doc(`${collection}/doc1`).update({ active: false }));
        });

        test(`should deny delete on ${collection} when ${context.name}`, async () => {
          await assertFails(context.firestore().doc(`${collection}/doc1`).delete());
        });
      }
    });
  }
});

describe('firestore.rules (banners)', () => {
  beforeEach(async () => {
    await seed('banners/doc1', { active: true });
  });

  for (const context of contexts) {
    const banners = () => context.firestore().collection('banners');

    test(`should allow get on a banner when ${context.name}`, async () => {
      await assertSucceeds(banners().doc('doc1').get());
    });

    test(`should allow list of active banners when ${context.name}`, async () => {
      await assertSucceeds(banners().where('active', '==', true).get());
    });

    test(`should deny create on a banner when ${context.name}`, async () => {
      await assertFails(banners().doc('doc2').set({ active: true }));
    });

    test(`should deny update on a banner when ${context.name}`, async () => {
      await assertFails(banners().doc('doc1').update({ active: false }));
    });

    test(`should deny delete on a banner when ${context.name}`, async () => {
      await assertFails(banners().doc('doc1').delete());
    });
  }
});

describe('firestore.rules (delivery_areas)', () => {
  beforeEach(async () => {
    await seed('delivery_areas/doc1', { open: true });
  });

  for (const context of contexts) {
    const areas = () => context.firestore().collection('delivery_areas');

    test(`should allow get on an area when ${context.name}`, async () => {
      await assertSucceeds(areas().doc('doc1').get());
    });

    test(`should allow list of areas when ${context.name}`, async () => {
      await assertSucceeds(areas().get());
    });

    test(`should deny create on an area when ${context.name}`, async () => {
      await assertFails(areas().doc('doc2').set({ open: true }));
    });

    test(`should deny update on an area when ${context.name}`, async () => {
      await assertFails(areas().doc('doc1').update({ open: false }));
    });

    test(`should deny delete on an area when ${context.name}`, async () => {
      await assertFails(areas().doc('doc1').delete());
    });
  }
});

describe('firestore.rules (promo_codes)', () => {
  beforeEach(async () => {
    await seed('promo_codes/OPEN10', { public: true, active: true });
    await seed('promo_codes/VIP30', { public: false, active: true });
  });

  for (const context of contexts) {
    const codes = () => context.firestore().collection('promo_codes');

    test(`should allow list of public active codes when ${context.name}`, async () => {
      await assertSucceeds(
        codes().where('public', '==', true).where('active', '==', true).get(),
      );
    });

    test(`should allow get on a public code when ${context.name}`, async () => {
      await assertSucceeds(codes().doc('OPEN10').get());
    });

    test(`should deny get on a private code when ${context.name}`, async () => {
      await assertFails(codes().doc('VIP30').get());
    });

    test(`should deny get on a missing code when ${context.name}`, async () => {
      await assertFails(codes().doc('NOPE').get());
    });

    test(`should deny get on a code without the public field when ${context.name}`, async () => {
      await seed('promo_codes/DRAFT', { active: true });

      await assertFails(codes().doc('DRAFT').get());
    });

    test(`should deny list without the public filter when ${context.name}`, async () => {
      await assertFails(codes().where('active', '==', true).get());
    });

    test(`should deny list of private codes when ${context.name}`, async () => {
      await assertFails(codes().where('public', '==', false).get());
    });

    test(`should deny create on a code when ${context.name}`, async () => {
      await assertFails(codes().doc('NEW50').set({ public: true, active: true }));
    });

    test(`should deny update on a public code when ${context.name}`, async () => {
      await assertFails(codes().doc('OPEN10').update({ active: false }));
    });

    test(`should deny delete on a public code when ${context.name}`, async () => {
      await assertFails(codes().doc('OPEN10').delete());
    });
  }
});

describe('firestore.rules (deny-all)', () => {
  test('should deny read when user is unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc('unknown/any').get());
  });

  test('should deny read when user is authenticated', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('unknown/alice').get());
  });

  test('should deny write when user is authenticated', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.doc('unknown/alice').set({ name: 'Alice' }));
  });

  test('should deny write when user is unauthenticated', async () => {
    const db = testEnv.unauthenticatedContext().firestore();

    await assertFails(db.doc('unknown/alice').set({ name: 'Alice' }));
  });

  test('should deny list when user is authenticated', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();

    await assertFails(db.collection('unknown').get());
  });
});
