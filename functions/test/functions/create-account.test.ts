import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';

import { handleCreateAccount } from '../../src/auth/create-account.js';
import * as saveProfileModule from '../../src/auth/save-profile.js';
import { clearAuth, clearFirestore, initTestApp } from './test-env.js';

// Real saveProfile by default; one test seeds the phone right before it runs.
vi.mock('../../src/auth/save-profile.js', async (importOriginal) => {
  const actual = await importOriginal<typeof saveProfileModule>();
  return { ...actual, saveProfile: vi.fn(actual.saveProfile) };
});

const signup = {
  name: 'احمد علي',
  email: 'ahmed@example.com',
  phone: '01012345678',
  password: 'secret123',
};

async function authUserCount(): Promise<number> {
  return (await getAuth().listUsers()).users.length;
}

beforeAll(() => {
  initTestApp();
});

beforeEach(async () => {
  vi.mocked(saveProfileModule.saveProfile).mockClear();
  await Promise.all([clearFirestore(), clearAuth()]);
});

describe('handleCreateAccount', () => {
  test('should create the Auth user and both docs when the payload is valid', async () => {
    const { uid } = await handleCreateAccount(signup);

    const user = await getAuth().getUser(uid);
    expect(user.email).toBe('ahmed@example.com');
    expect(user.displayName).toBe('احمد علي');
    const db = getFirestore();
    const profile = await db.doc(`users/${uid}`).get();
    expect(profile.get('provider')).toBe('password');
    expect(profile.get('phone')).toBe('01012345678');
    expect((await db.doc('phone_index/01012345678').get()).data()).toEqual({ uid });
  });

  test('should fail with the bad fields and create no Auth user when the payload is invalid', async () => {
    await expect(handleCreateAccount({ ...signup, name: 'a', password: 'short' })).rejects.toMatchObject({
      code: 'invalid-argument',
      details: { fields: ['name', 'password'] },
    });

    expect(await authUserCount()).toBe(0);
  });

  test('should fail with email when the email is already used', async () => {
    await getAuth().createUser({ email: 'ahmed@example.com', password: 'other1234' });

    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
      code: 'already-exists',
      details: { field: 'email' },
    });

    expect(await authUserCount()).toBe(1);
    expect((await getFirestore().doc('phone_index/01012345678').get()).exists).toBe(false);
  });

  test('should fail with phone and create no Auth user when the phone is already used', async () => {
    await getFirestore().doc('phone_index/01012345678').set({ uid: 'someone' });

    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
      code: 'already-exists',
      details: { field: 'phone' },
    });

    // No Auth user was ever made: create + delete would also leave 0 users.
    expect(saveProfileModule.saveProfile).not.toHaveBeenCalled();
    expect(await authUserCount()).toBe(0);
  });

  test('should delete the new Auth user when the phone is taken after the pre-check', async () => {
    const actual = await vi.importActual<typeof saveProfileModule>('../../src/auth/save-profile.js');
    vi.mocked(saveProfileModule.saveProfile).mockImplementationOnce(async (uid, profile) => {
      await getFirestore().doc(`phone_index/${profile.phone}`).set({ uid: 'someone' });
      return actual.saveProfile(uid, profile);
    });

    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
      code: 'already-exists',
      details: { field: 'phone' },
    });

    expect(saveProfileModule.saveProfile).toHaveBeenCalledOnce();
    expect(await authUserCount()).toBe(0);
  });

  test('should fail with internal and delete the Auth user when saving the profile fails unexpectedly', async () => {
    vi.mocked(saveProfileModule.saveProfile).mockRejectedValueOnce(new Error('boom'));

    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
      code: 'internal',
      message: 'Internal error.',
    });

    expect(await authUserCount()).toBe(0);
  });
});
