import { getFirestore, Timestamp } from 'firebase-admin/firestore';
import { beforeAll, beforeEach, describe, expect, test } from 'vitest';

import { saveProfile, type ProfileData } from '../../src/auth/save-profile.js';
import { clearFirestore, initTestApp } from './test-env.js';

const profile: ProfileData = {
  name: 'احمد علي',
  email: 'ahmed@example.com',
  phone: '01012345678',
  provider: 'google',
};

beforeAll(() => {
  initTestApp();
});

beforeEach(async () => {
  await clearFirestore();
});

describe('saveProfile', () => {
  test('should write the user and the phone index when the phone and profile are new', async () => {
    await saveProfile('alice', profile);

    const db = getFirestore();
    const user = await db.doc('users/alice').get();
    const phone = await db.doc('phone_index/01012345678').get();
    const { createdAt, ...fields } = user.data() ?? {};
    expect(fields).toEqual(profile);
    expect(createdAt).toBeInstanceOf(Timestamp);
    expect(phone.data()).toEqual({ uid: 'alice' });
  });

  test('should write no name key when the profile has no name', async () => {
    await saveProfile('alice', { ...profile, name: undefined });

    const user = await getFirestore().doc('users/alice').get();
    expect(user.data()).not.toHaveProperty('name');
    expect(user.get('phone')).toBe('01012345678');
  });

  test('should fail with phone and write nothing when another user has the phone', async () => {
    await saveProfile('alice', profile);

    await expect(saveProfile('bob', { ...profile, email: 'bob@example.com' })).rejects.toMatchObject({
      code: 'already-exists',
      details: { fields: ['phone'] },
    });

    const db = getFirestore();
    expect((await db.doc('users/bob').get()).exists).toBe(false);
    expect((await db.doc('phone_index/01012345678').get()).data()).toEqual({ uid: 'alice' });
  });

  test('should fail with profile and write nothing when the user already has a profile', async () => {
    await saveProfile('alice', profile);

    await expect(saveProfile('alice', { ...profile, phone: '01198765432' })).rejects.toMatchObject({
      code: 'already-exists',
      details: { fields: ['profile'] },
    });

    const db = getFirestore();
    expect((await db.doc('phone_index/01198765432').get()).exists).toBe(false);
    expect((await db.doc('users/alice').get()).get('phone')).toBe('01012345678');
  });

  test('should fail with profile not phone when the same user sends the same phone again', async () => {
    await saveProfile('alice', profile);

    await expect(saveProfile('alice', profile)).rejects.toMatchObject({
      code: 'already-exists',
      details: { fields: ['profile'] },
    });
  });
});
