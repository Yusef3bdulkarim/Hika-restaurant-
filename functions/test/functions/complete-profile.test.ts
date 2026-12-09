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

const profile = { phone: '01012345678' };

function callerAuth(
  signInProvider: string,
  { email = 'ahmed@example.com', name }: { email?: string; name?: unknown } = {},
): CallerAuth {
  return { uid: 'user-1', token: { email, name, firebase: { sign_in_provider: signInProvider } } };
}

async function storedUser(): Promise<Record<string, unknown> | undefined> {
  return (await getFirestore().doc('users/user-1').get()).data();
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
  ])('should save both docs with provider %s → %s when the payload is valid', async (signIn, stored) => {
    const result = await handleCompleteProfile(profile, callerAuth(signIn, { name: 'احمد علي' }));

    expect(result).toEqual({ uid: 'user-1' });
    const user = await storedUser();
    expect(user).toMatchObject({
      name: 'احمد علي',
      email: 'ahmed@example.com',
      phone: '01012345678',
      provider: stored,
    });
    expect(user).not.toHaveProperty('firstName');
    expect(user).not.toHaveProperty('lastName');
    const phoneIndex = await getFirestore().doc('phone_index/01012345678').get();
    expect(phoneIndex.data()).toEqual({ uid: 'user-1' });
  });

  test('should save the profile with no name key when the token has no name claim', async () => {
    await handleCompleteProfile(profile, callerAuth('apple.com'));

    const user = await storedUser();
    expect(user).toMatchObject({ phone: '01012345678', provider: 'apple' });
    expect(user).not.toHaveProperty('name');
  });

  test.each([
    ['too short', 'ا'],
    ['not a string', 42],
  ])('should save the profile with no name key when the name claim is %s', async (_, name) => {
    await handleCompleteProfile(profile, callerAuth('google.com', { name }));

    const user = await storedUser();
    expect(user).toMatchObject({ phone: '01012345678' });
    expect(user).not.toHaveProperty('name');
  });

  test('should store the token name when the payload also sends a name', async () => {
    await handleCompleteProfile(
      { ...profile, name: 'attacker' },
      callerAuth('google.com', { name: 'احمد علي' }),
    );

    expect(await storedUser()).toMatchObject({ name: 'احمد علي' });
  });

  test('should fail with unauthenticated when there is no signed-in user', async () => {
    await expect(handleCompleteProfile(profile, undefined)).rejects.toMatchObject({
      code: 'unauthenticated',
    });

    expect(await docCount('users')).toBe(0);
  });

  test('should fail with phone when the phone is invalid', async () => {
    await expect(
      handleCompleteProfile({ phone: '123' }, callerAuth('google.com')),
    ).rejects.toMatchObject({
      code: 'invalid-argument',
      details: { fields: ['phone'] },
    });

    expect(await docCount('users')).toBe(0);
  });

  test.each(['password', 'anonymous'])(
    'should fail with failed-precondition when the sign-in provider is %s',
    async (signIn) => {
      await expect(handleCompleteProfile(profile, callerAuth(signIn))).rejects.toMatchObject({
        code: 'failed-precondition',
      });

      expect(await docCount('users')).toBe(0);
    },
  );

  test('should fail with failed-precondition when the token has no email', async () => {
    const auth: CallerAuth = { uid: 'user-1', token: { firebase: { sign_in_provider: 'apple.com' } } };

    await expect(handleCompleteProfile(profile, auth)).rejects.toMatchObject({
      code: 'failed-precondition',
    });

    expect(await docCount('users')).toBe(0);
  });

  test('should fail with failed-precondition when the token email is empty', async () => {
    await expect(
      handleCompleteProfile(profile, callerAuth('apple.com', { email: '' })),
    ).rejects.toMatchObject({ code: 'failed-precondition' });

    expect(await docCount('users')).toBe(0);
  });

  test('should fail with phone when the phone belongs to another user', async () => {
    await getFirestore().doc('phone_index/01012345678').set({ uid: 'someone' });

    await expect(handleCompleteProfile(profile, callerAuth('google.com'))).rejects.toMatchObject({
      code: 'already-exists',
      details: { fields: ['phone'] },
    });

    expect(await docCount('users')).toBe(0);
  });

  test('should fail with profile when the user already has a profile', async () => {
    const auth = callerAuth('google.com');
    await handleCompleteProfile(profile, auth);

    await expect(handleCompleteProfile({ phone: '01099999999' }, auth)).rejects.toMatchObject({
      code: 'already-exists',
      details: { fields: ['profile'] },
    });

    expect(await docCount('phone_index')).toBe(1);
  });

  test('should store the token email when the payload also sends an email', async () => {
    await handleCompleteProfile(
      { ...profile, email: 'attacker@example.com' },
      callerAuth('google.com'),
    );

    expect(await storedUser()).toMatchObject({ email: 'ahmed@example.com' });
  });

  test('should fail with internal when saving the profile fails unexpectedly', async () => {
    vi.mocked(saveProfileModule.saveProfile).mockRejectedValueOnce(new Error('boom'));

    await expect(handleCompleteProfile(profile, callerAuth('google.com'))).rejects.toMatchObject({
      code: 'internal',
      message: 'Internal error.',
    });
  });
});
