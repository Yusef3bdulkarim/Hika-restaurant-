import { type DocumentData, Firestore, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { afterEach, beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';

import { handleSaveAddress } from '../../src/address/save-address.js';
import { clearFirestore, initTestApp } from './test-env.js';

const now = new Date('2026-12-18T12:00:00.000Z');
const auth = { uid: 'user-1' };
const firstSaved = Timestamp.fromDate(new Date('2026-11-01T09:30:00.125Z'));
const lastEdited = Timestamp.fromDate(new Date('2026-11-20T18:00:00.000Z'));
const addresses = 'users/user-1/addresses';

const openArea = {
  name: 'كفر شبرا',
  group: 'village',
  fee: 25,
  minutes: 40,
  minOrder: 100,
  open: true,
  center: { lat: 30.5, lng: 31.2 },
};

const baseDocs: Record<string, DocumentData> = {
  'users/user-1': { name: 'احمد علي', phone: '01012345678' },
  'config/app': { maxAddresses: 5 },
  'delivery_areas/area-open': openArea,
  'delivery_areas/area-other': openArea,
  'delivery_areas/area-closed': { ...openArea, open: false },
};

const homeRequest = {
  id: 'address-1',
  label: 'home',
  name: null,
  areaId: 'area-open',
  description: 'شارع المدرسة بجوار المسجد الكبير',
  location: { lat: 30.51, lng: 31.21 },
};

const storedHome = {
  label: 'home',
  name: null,
  areaId: 'area-open',
  description: 'شارع البحر خلف الصيدلية',
  location: { lat: 30.4, lng: 31.1 },
  createdAt: firstSaved,
  updatedAt: lastEdited,
};

const storedOther = (name: string) => ({ ...storedHome, label: 'other', name });

// [count] addresses with different names and the ids `saved-1`, `saved-2`…
function savedAddresses(count: number): Record<string, DocumentData> {
  return Object.fromEntries(
    Array.from({ length: count }, (_, index) => [
      `${addresses}/saved-${String(index + 1)}`,
      storedOther(`عنوان ${String(index + 1)}`),
    ]),
  );
}

async function writeDocs(docs: Record<string, DocumentData>): Promise<void> {
  const db = getFirestore();
  await Promise.all(Object.entries(docs).map(([path, doc]) => db.doc(path).set(doc)));
}

async function readData(path: string): Promise<DocumentData | undefined> {
  return (await getFirestore().doc(path).get()).data();
}

async function addressIds(): Promise<string[]> {
  return (await getFirestore().collection(addresses).get()).docs.map((doc) => doc.id);
}

beforeAll(() => {
  initTestApp();
});

beforeEach(async () => {
  await clearFirestore();
  await writeDocs(baseDocs);
});

afterEach(() => {
  vi.restoreAllMocks();
});

describe('handleSaveAddress', () => {
  describe('refused requests', () => {
    test('should fail with unauthenticated when there is no signed-in user', async () => {
      await expect(handleSaveAddress(homeRequest, undefined, now)).rejects.toMatchObject({
        code: 'unauthenticated',
      });
    });

    test('should fail with invalid-argument and no details when the payload is bad', async () => {
      await expect(
        handleSaveAddress({ ...homeRequest, uid: 'user-2' }, auth, now),
      ).rejects.toMatchObject({ code: 'invalid-argument', details: undefined });
    });

    test('should name the description in fields when it is too short', async () => {
      await expect(
        handleSaveAddress({ ...homeRequest, description: 'شارع' }, auth, now),
      ).rejects.toMatchObject({ code: 'invalid-argument', details: { fields: ['description'] } });
    });

    test('should fail with profile and save nothing when the user has no profile', async () => {
      await getFirestore().doc('users/user-1').delete();

      await expect(handleSaveAddress(homeRequest, auth, now)).rejects.toMatchObject({
        code: 'failed-precondition',
        details: { reason: 'profile' },
      });

      expect(await addressIds()).toEqual([]);
    });

    test.each([
      ['limit', savedAddresses(5), homeRequest],
      ['areaMissing', {}, { ...homeRequest, areaId: 'area-removed' }],
      ['areaClosed', {}, { ...homeRequest, areaId: 'area-closed' }],
      ['nameTaken', { [`${addresses}/saved-home`]: storedHome }, homeRequest],
    ])('should fail with %s and save nothing when that rule is broken', async (reason, docs, request) => {
      await writeDocs(docs);

      await expect(handleSaveAddress(request, auth, now)).rejects.toMatchObject({
        code: 'failed-precondition',
        details: { reason },
      });

      expect(await readData(`${addresses}/address-1`)).toBeUndefined();
    });

    test('should fail with areaMissing when the area doc is bad', async () => {
      await writeDocs({ 'delivery_areas/area-open': { ...openArea, fee: 0 } });

      await expect(handleSaveAddress(homeRequest, auth, now)).rejects.toMatchObject({
        details: { reason: 'areaMissing' },
      });
    });

    test('should fail with limit when one of the 5 stored docs is bad', async () => {
      await writeDocs({ ...savedAddresses(4), [`${addresses}/saved-5`]: { label: 'garage' } });

      await expect(handleSaveAddress(homeRequest, auth, now)).rejects.toMatchObject({
        details: { reason: 'limit' },
      });
    });

    test('should leave the stored address as it was when an edit is refused', async () => {
      await writeDocs({ [`${addresses}/address-1`]: storedHome });

      await expect(
        handleSaveAddress({ ...homeRequest, areaId: 'area-closed' }, auth, now),
      ).rejects.toMatchObject({ details: { reason: 'areaClosed' } });

      expect(await readData(`${addresses}/address-1`)).toEqual(storedHome);
    });
  });

  describe('new address', () => {
    test('should store exactly the schema fields, cleaned, when the address is new', async () => {
      const result = await handleSaveAddress(
        {
          ...homeRequest,
          label: 'other',
          name: ' بيت  العائلة ',
          description: 'شارع المدرسة\nبجوار  المسجد',
        },
        auth,
        now,
      );

      expect(result).toEqual({});
      expect(await readData(`${addresses}/address-1`)).toEqual({
        label: 'other',
        name: 'بيت العائلة',
        areaId: 'area-open',
        description: 'شارع المدرسة بجوار المسجد',
        location: { lat: 30.51, lng: 31.21 },
        createdAt: expect.any(Timestamp) as Timestamp,
        updatedAt: expect.any(Timestamp) as Timestamp,
      });
    });

    test('should set createdAt and updatedAt to the same server time when the address is new', async () => {
      const before = Date.now();

      await handleSaveAddress(homeRequest, auth, now);

      const doc = await readData(`${addresses}/address-1`);
      const createdAt = doc?.createdAt as Timestamp;
      expect(doc?.updatedAt).toEqual(createdAt);
      expect(Math.abs(createdAt.toMillis() - before)).toBeLessThan(60_000);
    });

    test('should keep one unchanged doc and succeed when the same request comes twice', async () => {
      await handleSaveAddress(homeRequest, auth, now);
      const first = await readData(`${addresses}/address-1`);

      const result = await handleSaveAddress(homeRequest, auth, now);

      expect(result).toEqual({});
      expect(await addressIds()).toEqual(['address-1']);
      const second = await readData(`${addresses}/address-1`);
      expect({ ...second, updatedAt: null }).toEqual({ ...first, updatedAt: null });
    });

    test('should save one and refuse one with limit when two come at once with 4 stored', async () => {
      await writeDocs(savedAddresses(4));

      const results = await Promise.allSettled([
        handleSaveAddress(homeRequest, auth, now),
        handleSaveAddress({ ...homeRequest, id: 'address-2', label: 'work' }, auth, now),
      ]);

      expect(results.filter((result) => result.status === 'fulfilled')).toHaveLength(1);
      expect(results.find((result) => result.status === 'rejected')?.reason).toMatchObject({
        code: 'failed-precondition',
        details: { reason: 'limit' },
      });
      expect(await addressIds()).toHaveLength(5);
    });

    test('should leave the address of another user as it was when it has the same id', async () => {
      await writeDocs({ 'users/user-2/addresses/address-1': storedHome });

      await handleSaveAddress(homeRequest, auth, now);

      expect(await readData('users/user-2/addresses/address-1')).toEqual(storedHome);
      expect(await addressIds()).toEqual(['address-1']);
    });
  });

  describe('edit', () => {
    test('should replace the fields, keep createdAt and move updatedAt when the address is stored', async () => {
      await writeDocs({ [`${addresses}/address-1`]: { ...storedHome, floor: 3 } });

      await handleSaveAddress(
        { ...homeRequest, label: 'work', areaId: 'area-other', location: null },
        auth,
        now,
      );

      const doc = await readData(`${addresses}/address-1`);
      expect(doc).toEqual({
        label: 'work',
        name: null,
        areaId: 'area-other',
        description: 'شارع المدرسة بجوار المسجد الكبير',
        location: null,
        createdAt: firstSaved,
        updatedAt: expect.any(Timestamp) as Timestamp,
      });
      expect((doc?.updatedAt as Timestamp).toMillis()).toBeGreaterThan(lastEdited.toMillis());
    });

    test('should keep a valid createdAt when the rest of the stored doc is bad', async () => {
      await writeDocs({ [`${addresses}/address-1`]: { label: 'garage', createdAt: firstSaved } });

      await handleSaveAddress(homeRequest, auth, now);

      expect(await readData(`${addresses}/address-1`)).toMatchObject({
        label: 'home',
        createdAt: firstSaved,
      });
    });

    test('should repair a bad stored address when the limit is already reached', async () => {
      await writeDocs({ ...savedAddresses(4), [`${addresses}/address-1`]: { label: 'garage' } });

      await handleSaveAddress(homeRequest, auth, now);

      expect(await readData(`${addresses}/address-1`)).toMatchObject({ label: 'home' });
    });

    test.each([
      ['missing', { label: 'garage' }],
      ['not a timestamp', { ...storedHome, createdAt: '2026-11-01' }],
    ])('should save with the server time when the stored createdAt is %s', async (_, stored) => {
      await writeDocs({ [`${addresses}/address-1`]: stored });

      await handleSaveAddress(homeRequest, auth, now);

      const doc = await readData(`${addresses}/address-1`);
      expect(doc?.createdAt).toBeInstanceOf(Timestamp);
      expect(doc?.createdAt).toEqual(doc?.updatedAt);
    });
  });

  describe('undo of a delete', () => {
    const undo = { ...homeRequest, restoreCreatedAt: firstSaved.toMillis() };

    test.each(['area-open', 'area-closed'])(
      'should bring back the address with its id and createdAt when its area is %s',
      async (areaId) => {
        await handleSaveAddress({ ...undo, areaId }, auth, now);

        expect(await readData(`${addresses}/address-1`)).toEqual({
          label: 'home',
          name: null,
          areaId,
          description: homeRequest.description,
          location: homeRequest.location,
          createdAt: firstSaved,
          updatedAt: expect.any(Timestamp) as Timestamp,
        });
      },
    );

    test('should keep the stored createdAt when the address still exists', async () => {
      await writeDocs({ [`${addresses}/address-1`]: storedHome });

      await handleSaveAddress({ ...undo, restoreCreatedAt: 1 }, auth, now);

      expect(await readData(`${addresses}/address-1`)).toMatchObject({ createdAt: firstSaved });
    });
  });

  describe('internal errors', () => {
    test('should fail with internal and log the doc name only when maxAddresses is missing', async () => {
      await writeDocs({ 'config/app': { freeDelivery: { enabled: false } } });
      const logSpy = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await expect(handleSaveAddress(homeRequest, auth, now)).rejects.toMatchObject({
        code: 'internal',
        message: 'Internal error.',
      });

      expect(logSpy.mock.calls).toEqual([['saveAddress failed', { uid: 'user-1', code: 'config-app' }]]);
      expect(await addressIds()).toEqual([]);
    });

    test('should keep the address out of the log and the error when Firestore fails', async () => {
      const failure = Object.assign(new Error(`Bad doc: ${homeRequest.description} 30.51`), { code: 13 });
      vi.spyOn(Firestore.prototype, 'runTransaction').mockRejectedValueOnce(failure);
      const logSpy = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await expect(handleSaveAddress(homeRequest, auth, now)).rejects.toMatchObject({
        code: 'internal',
        message: 'Internal error.',
        details: undefined,
      });

      expect(logSpy.mock.calls).toEqual([['saveAddress failed', { uid: 'user-1', code: '13' }]]);
    });
  });
});
