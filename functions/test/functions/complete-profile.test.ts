import { getFirestore } from 'firebase-admin/firestore';
import { beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';

import { type CallerAuth, handleCompleteProfile } from '../../src/auth/complete-profile.js';
import * as saveProfileModule from '../../src/auth/save-profile.js';
import { clearFirestore, initTestApp } from './test-env.js';

// Real saveProfile by default; one test makes it fail with a non-HttpsError.
vi.mock('../../src/auth/save-profile.js', async (importOriginal) => {
  const actual = await importOriginal<typeof saveProfileModule>();
  return { ...actual, saveProfile: vi.fn(actual.saveProfile) };
});

const profile = { firstName: 'احمد', lastName: 'علي', phone: '01012345678' };

function callerAuth(signInProvider: string, email?: string): CallerAuth {
  return { uid: 'user-1', token: { email, firebase: { sign_in_provider: signInProvider } } };
}

async function docCount(collection: string): Promise<number> {
  return (await getFirestore().collection(collection).get()).size;
}

beforeAll(() => {
  initTestApp();
});

beforeEach(async () => {
  vi.mocked(saveProfileModule.saveProfile).mockClear();
  await clearFirestore();
});

describe('handleCompleteProfile', () => {
  test.each([
    ['google.com', 'google'],
    ['apple.com', 'apple'],
    ['password', 'password'],
  ])('should save both docs with provider %s → %s when the payload is valid', async (signIn, stored) => {
    const result = await handleCompleteProfile(profile, callerAuth(signIn, 'ahmed@example.com'));

    expect(result).toEqual({ uid: 'user-1' });
    const db = getFirestore();
    const user = await db.doc('users/user-1').get();
    expect(user.get('firstName')).toBe('احمد');
    expect(user.get('lastName')).toBe('علي');
    expect(user.get('name')).toBeUndefined();
    expect(user.get('email')).toBe('ahmed@example.com');
    expect(user.get('phone')).toBe('01012345678');
    expect(user.get('provider')).toBe(stored);
    expect((await db.doc('phone_index/01012345678').get()).data()).toEqual({ uid: 'user-1' });
  });

  test('should fail with unauthenticated when there is no signed-in user', async () => {
    await expect(handleCompleteProfile(profile, undefined)).rejects.toMatchObject({
      code: 'unauthenticated',
    });

    expect(await docCount('users')).toBe(0);
  });

  test('should fail with the bad fields when the payload is invalid', async () => {
    await expect(
      handleCompleteProfile({ firstName: 'a', lastName: 'علي', phone: '123' }, callerAuth('google.com', 'ahmed@example.com')),
    ).rejects.toMatchObject({
      code: 'invalid-argument',
      details: { fields: ['firstName', 'phone'] },
    });

    expect(await docCount('users')).toBe(0);
  });

  test('should fail with failed-precondition when the sign-in provider is unknown', async () => {
    await expect(
      handleCompleteProfile(profile, callerAuth('anonymous', 'ahmed@example.com')),
    ).rejects.toMatchObject({ code: 'failed-precondition' });

    expect(await docCount('users')).toBe(0);
  });

  test('should fail with failed-precondition when the token has no email', async () => {
    await expect(handleCompleteProfile(profile, callerAuth('apple.com'))).rejects.toMatchObject({
      code: 'failed-precondition',
    });

    expect(await docCount('users')).toBe(0);
  });

  test('should fail with failed-precondition when the token email is empty', async () => {
    await expect(handleCompleteProfile(profile, callerAuth('apple.com', ''))).rejects.toMatchObject({
      code: 'failed-precondition',
    });

    expect(await docCount('users')).toBe(0);
  });

  test('should fail with phone when the phone belongs to another user', async () => {
    await getFirestore().doc('phone_index/01012345678').set({ uid: 'someone' });

    await expect(
      handleCompleteProfile(profile, callerAuth('google.com', 'ahmed@example.com')),
    ).rejects.toMatchObject({ code: 'already-exists', details: { fields: ['phone'] } });

    expect(await docCount('users')).toBe(0);
  });

  test('should fail with profile when the user already has a profile', async () => {
    const auth = callerAuth('google.com', 'ahmed@example.com');
    await handleCompleteProfile(profile, auth);

    await expect(
      handleCompleteProfile({ ...profile, phone: '01099999999' }, auth),
    ).rejects.toMatchObject({ code: 'already-exists', details: { fields: ['profile'] } });

    expect(await docCount('phone_index')).toBe(1);
  });

  test('should store the token email when the payload also sends an email', async () => {
    await handleCompleteProfile(
      { ...profile, email: 'attacker@example.com' },
      callerAuth('google.com', 'ahmed@example.com'),
    );

    const user = await getFirestore().doc('users/user-1').get();
    expect(user.get('email')).toBe('ahmed@example.com');
  });

  test('should fail with internal when saving the profile fails unexpectedly', async () => {
    vi.mocked(saveProfileModule.saveProfile).mockRejectedValueOnce(new Error('boom'));

    await expect(
      handleCompleteProfile(profile, callerAuth('google.com', 'ahmed@example.com')),
    ).rejects.toMatchObject({ code: 'internal', message: 'Internal error.' });
  });
});
