import {
  type DocumentData,
  DocumentReference,
  getFirestore,
  Timestamp,
} from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { afterEach, beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';

import { handleDeleteAddress } from '../../src/address/delete-address.js';
import { handleSaveAddress } from '../../src/address/save-address.js';
import { clearFirestore, initTestApp } from './test-env.js';

const now = new Date('2026-12-18T12:00:00.000Z');
const auth = { uid: 'user-1' };
const firstSaved = Timestamp.fromDate(new Date('2026-11-01T09:30:00.125Z'));
const lastEdited = Timestamp.fromDate(new Date('2026-11-20T18:00:00.000Z'));
const addresses = 'users/user-1/addresses';

const storedHome = {
  label: 'home',
  name: null,
  areaId: 'area-open',
  description: 'شارع البحر خلف الصيدلية',
  location: { lat: 30.4, lng: 31.1 },
  createdAt: firstSaved,
  updatedAt: lastEdited,
};

const storedFamily = { ...storedHome, label: 'other', name: 'بيت العائلة' };

async function writeDocs(docs: Record<string, DocumentData>): Promise<void> {
  const db = getFirestore();
  await Promise.all(Object.entries(docs).map(([path, doc]) => db.doc(path).set(doc)));
}

async function readData(path: string): Promise<DocumentData | undefined> {
  return (await getFirestore().doc(path).get()).data();
}

beforeAll(() => {
  initTestApp();
});

beforeEach(async () => {
  await clearFirestore();
  await writeDocs({
    'users/user-1': { name: 'احمد علي', phone: '01012345678' },
    [`${addresses}/address-1`]: storedHome,
    [`${addresses}/address-2`]: storedFamily,
  });
});

afterEach(() => {
  vi.restoreAllMocks();
});

describe('handleDeleteAddress', () => {
  describe('refused requests', () => {
    test('should fail with unauthenticated when there is no signed-in user', async () => {
      await expect(handleDeleteAddress({ id: 'address-1' }, undefined)).rejects.toMatchObject({
        code: 'unauthenticated',
      });
    });

    test.each([
      ['the id has a slash', { id: 'address-1/private/doc' }],
      ['the payload has an unknown key', { id: 'address-1', uid: 'user-2' }],
    ])('should fail with invalid-argument and delete nothing when %s', async (_, payload) => {
      await expect(handleDeleteAddress(payload, auth)).rejects.toMatchObject({
        code: 'invalid-argument',
        details: undefined,
      });

      expect(await readData(`${addresses}/address-1`)).toEqual(storedHome);
    });
  });

  describe('delete', () => {
    test('should delete the address and keep the others when it is stored', async () => {
      const result = await handleDeleteAddress({ id: 'address-1' }, auth);

      expect(result).toEqual({});
      expect(await readData(`${addresses}/address-1`)).toBeUndefined();
      expect(await readData(`${addresses}/address-2`)).toEqual(storedFamily);
    });

    test('should succeed and keep the others when the address is missing', async () => {
      const result = await handleDeleteAddress({ id: 'address-removed' }, auth);

      expect(result).toEqual({});
      expect(await readData(`${addresses}/address-1`)).toEqual(storedHome);
      expect(await readData(`${addresses}/address-2`)).toEqual(storedFamily);
    });

    test('should keep the address of another user when it has the same id', async () => {
      await writeDocs({ 'users/user-2/addresses/address-1': storedHome });

      await handleDeleteAddress({ id: 'address-1' }, auth);

      expect(await readData('users/user-2/addresses/address-1')).toEqual(storedHome);
    });
  });

  describe('undo', () => {
    test('should bring back the same doc except updatedAt when the address is saved again', async () => {
      await writeDocs({
        'config/app': { maxAddresses: 5 },
        'delivery_areas/area-open': {
          name: 'كفر شبرا',
          group: 'village',
          fee: 25,
          minutes: 40,
          minOrder: 100,
          open: true,
          center: { lat: 30.5, lng: 31.2 },
        },
      });
      const { label, name, areaId, description, location } = storedFamily;

      await handleDeleteAddress({ id: 'address-2' }, auth);
      await handleSaveAddress(
        {
          id: 'address-2',
          label,
          name,
          areaId,
          description,
          location,
          restoreCreatedAt: firstSaved.toMillis(),
        },
        auth,
        now,
      );

      const restored = await readData(`${addresses}/address-2`);
      expect(restored).toEqual({ ...storedFamily, updatedAt: expect.any(Timestamp) as Timestamp });
      expect(restored?.updatedAt).not.toEqual(lastEdited);
    });
  });

  describe('internal errors', () => {
    test('should keep the address out of the log and the error when Firestore fails', async () => {
      const failure = Object.assign(new Error(`Bad doc: ${storedHome.description} 30.4`), { code: 13 });
      vi.spyOn(DocumentReference.prototype, 'delete').mockRejectedValueOnce(failure);
      const logSpy = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await expect(handleDeleteAddress({ id: 'address-1' }, auth)).rejects.toMatchObject({
        code: 'internal',
        message: 'Internal error.',
        details: undefined,
      });

      expect(logSpy.mock.calls).toEqual([['deleteAddress failed', { uid: 'user-1', code: '13' }]]);
    });
  });
});
