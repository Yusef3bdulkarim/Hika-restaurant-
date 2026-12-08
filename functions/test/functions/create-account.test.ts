import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { afterEach, beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';

import { handleCreateAccount } from '../../src/auth/create-account.js';
import * as saveProfileModule from '../../src/auth/save-profile.js';
import { clearAuth, clearFirestore, initTestApp } from './test-env.js';

// Real saveProfile by default; one test seeds the phone right before it runs.
vi.mock('../../src/auth/save-profile.js', async (importOriginal) => {
  const actual = await importOriginal<typeof saveProfileModule>();
  return { ...actual, saveProfile: vi.fn(actual.saveProfile) };
});

const signup = {
  firstName: 'احمد',
  lastName: 'علي',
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

// Only vi.spyOn mocks are restored: the saveProfile vi.fn stays in place.
afterEach(() => {
  vi.restoreAllMocks();
});

// An error with a code, as the Admin SDK throws.
function codedError(code: string): Error {
  return Object.assign(new Error('raw text'), { code });
}

describe('handleCreateAccount', () => {
  test('should create the Auth user and both docs when the payload is valid', async () => {
    const { uid } = await handleCreateAccount(signup);

    const user = await getAuth().getUser(uid);
    expect(user.email).toBe('ahmed@example.com');
    expect(user.displayName).toBe('احمد علي');
    const db = getFirestore();
    const profile = await db.doc(`users/${uid}`).get();
    expect(profile.get('firstName')).toBe('احمد');
    expect(profile.get('lastName')).toBe('علي');
    expect(profile.get('name')).toBeUndefined();
    expect(profile.get('email')).toBe('ahmed@example.com');
    expect(profile.get('provider')).toBe('password');
    expect(profile.get('phone')).toBe('01012345678');
    expect((await db.doc('phone_index/01012345678').get()).data()).toEqual({ uid });
  });

  test('should fail with the bad fields and create no Auth user when the payload is invalid', async () => {
    await expect(handleCreateAccount({ ...signup, lastName: 'a', password: 'short' })).rejects.toMatchObject({
      code: 'invalid-argument',
      details: { fields: ['lastName', 'password'] },
    });

    expect(await authUserCount()).toBe(0);
  });

  test('should fail with email and never call createUser when only the email is already used', async () => {
    await getAuth().createUser({ email: 'ahmed@example.com', password: 'other1234' });
    const createSpy = vi.spyOn(getAuth(), 'createUser');

    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
      code: 'already-exists',
      details: { fields: ['email'] },
    });

    expect(createSpy).not.toHaveBeenCalled();
    expect(await authUserCount()).toBe(1);
    expect((await getFirestore().doc('phone_index/01012345678').get()).exists).toBe(false);
  });

  test('should fail with email then phone and create no Auth user when both are already used', async () => {
    await getAuth().createUser({ email: 'ahmed@example.com', password: 'other1234' });
    await getFirestore().doc('phone_index/01012345678').set({ uid: 'someone' });
    const createSpy = vi.spyOn(getAuth(), 'createUser');

    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
      code: 'already-exists',
      details: { fields: ['email', 'phone'] },
    });

    expect(createSpy).not.toHaveBeenCalled();
    expect(saveProfileModule.saveProfile).not.toHaveBeenCalled();
    expect(await authUserCount()).toBe(1);
  });

  test('should fail with internal and create no Auth user when the email lookup fails', async () => {
    const logSpy = vi.spyOn(logger, 'error').mockImplementation(() => undefined);
    vi.spyOn(getAuth(), 'getUserByEmail').mockRejectedValueOnce(codedError('auth/internal-error'));

    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
      code: 'internal',
      message: 'Internal error.',
    });

    expect(await authUserCount()).toBe(0);
    expect(logSpy).toHaveBeenCalledWith('createAccount failed', { uid: undefined, code: 'auth/internal-error' });
  });

  test('should fail with email when the email is taken after the pre-check', async () => {
    await getAuth().createUser({ email: 'ahmed@example.com', password: 'other1234' });
    vi.spyOn(getAuth(), 'getUserByEmail').mockRejectedValueOnce(codedError('auth/user-not-found'));

    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
      code: 'already-exists',
      details: { fields: ['email'] },
    });

    expect(await authUserCount()).toBe(1);
  });

  test('should fail with email as invalid when the email lookup rejects the email', async () => {
    vi.spyOn(getAuth(), 'getUserByEmail').mockRejectedValueOnce(codedError('auth/invalid-email'));
    vi.spyOn(getAuth(), 'createUser').mockRejectedValueOnce(codedError('auth/invalid-email'));

    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
      code: 'invalid-argument',
      details: { fields: ['email'] },
    });

    expect(await authUserCount()).toBe(0);
  });

  test('should fail with email and create no Auth user when Auth rejects the email', async () => {
    vi.spyOn(getAuth(), 'createUser').mockRejectedValueOnce(codedError('auth/invalid-email'));

    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
      code: 'invalid-argument',
      details: { fields: ['email'] },
    });

    expect(await authUserCount()).toBe(0);
  });

  test.each(['auth/invalid-password', 'auth/password-does-not-meet-requirements'])(
    'should fail with password and create no Auth user when Auth rejects the password with %s',
    async (code) => {
      vi.spyOn(getAuth(), 'createUser').mockRejectedValueOnce(codedError(code));

      await expect(handleCreateAccount(signup)).rejects.toMatchObject({
        code: 'invalid-argument',
        details: { fields: ['password'] },
      });

      expect(await authUserCount()).toBe(0);
    },
  );

  test('should fail with phone and create no Auth user when only the phone is already used', async () => {
    await getFirestore().doc('phone_index/01012345678').set({ uid: 'someone' });

    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
      code: 'already-exists',
      details: { fields: ['phone'] },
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
      details: { fields: ['phone'] },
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

  test('should store the email trimmed and lower-cased when it has capitals and spaces', async () => {
    const { uid } = await handleCreateAccount({ ...signup, email: '  Ahmed@Example.COM ' });

    expect((await getAuth().getUser(uid)).email).toBe('ahmed@example.com');
    expect((await getFirestore().doc(`users/${uid}`).get()).get('email')).toBe('ahmed@example.com');
  });

  test('should return the uid and keep the Auth user when the profile is saved but the save still throws', async () => {
    const actual = await vi.importActual<typeof saveProfileModule>('../../src/auth/save-profile.js');
    vi.mocked(saveProfileModule.saveProfile).mockImplementationOnce(async (uid, profile) => {
      await actual.saveProfile(uid, profile);
      throw new Error('lost response');
    });

    const { uid } = await handleCreateAccount(signup);

    expect((await getAuth().getUser(uid)).email).toBe('ahmed@example.com');
    expect((await getFirestore().doc(`users/${uid}`).get()).exists).toBe(true);
  });

  test('should log the uid when saving the profile fails after the Auth user exists', async () => {
    const logSpy = vi.spyOn(logger, 'error').mockImplementation(() => undefined);
    let savedUid = '';
    vi.mocked(saveProfileModule.saveProfile).mockImplementationOnce((uid) => {
      savedUid = uid;
      return Promise.reject(codedError('aborted'));
    });

    await expect(handleCreateAccount(signup)).rejects.toMatchObject({ code: 'internal' });

    expect(logSpy).toHaveBeenCalledWith('createAccount failed', { uid: savedUid, code: 'aborted' });
  });

  test('should rethrow the original error when deleting the Auth user fails', async () => {
    const logSpy = vi.spyOn(logger, 'error').mockImplementation(() => undefined);
    vi.spyOn(getAuth(), 'deleteUser').mockRejectedValueOnce(codedError('auth/internal-error'));
    vi.mocked(saveProfileModule.saveProfile).mockRejectedValueOnce(codedError('aborted'));

    await expect(handleCreateAccount(signup)).rejects.toMatchObject({
      code: 'internal',
      message: 'Internal error.',
    });

    const { users } = await getAuth().listUsers();
    expect(users).toHaveLength(1);
    expect(logSpy).toHaveBeenCalledWith('createAccount: could not delete Auth user', {
      uid: users[0].uid,
      code: 'auth/internal-error',
    });
  });
});
