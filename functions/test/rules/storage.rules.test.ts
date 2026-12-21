import {
  assertFails,
  assertSucceeds,
  type RulesTestContext,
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
  await clearPictures();
});

afterAll(async () => {
  await testEnv.cleanup();
});

const maxBytes = 5 * 1024 * 1024;

type StorageReference = ReturnType<ReturnType<RulesTestContext['storage']>['ref']>;

// null = no content type sent.
interface Picture {
  contentType?: string | null;
  bytes?: number;
}

async function upload(
  context: RulesTestContext,
  path: string,
  { contentType = 'image/jpeg', bytes = 10 }: Picture = {},
): Promise<void> {
  // UploadTask is thenable, not a Promise.
  await context
    .storage()
    .ref(path)
    .put(new Uint8Array(bytes), contentType === null ? undefined : { contentType });
}

async function seedOrder(id: string, data: Record<string, unknown>): Promise<void> {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await context.firestore().doc(`orders/${id}`).set(data);
  });
}

async function seedPicture(path: string): Promise<void> {
  await testEnv.withSecurityRulesDisabled((context) => upload(context, path));
}

// testEnv.clearStorage() deletes the files at the root only and leaves those in folders.
async function clearPictures(): Promise<void> {
  await testEnv.withSecurityRulesDisabled((context) => deleteFolder(context.storage().ref()));
}

async function deleteFolder(folder: StorageReference): Promise<void> {
  const { items, prefixes } = await folder.listAll();
  await Promise.all([...items.map((item) => item.delete()), ...prefixes.map(deleteFolder)]);
}

describe('storage.rules (receipts)', () => {
  const folder = 'receipts/alice/order1';
  const picture = `${folder}/file1`;
  const waitingOrder = {
    uid: 'alice',
    status: 'awaitingReceipt',
    payment: { method: 'instapay', uploadFile: 'file1' },
  };

  beforeEach(async () => {
    await seedOrder('order1', waitingOrder);
  });

  describe('create', () => {
    test('should allow a JPEG when the own order waits for that file', async () => {
      const alice = testEnv.authenticatedContext('alice');

      await assertSucceeds(upload(alice, picture, { contentType: 'image/jpeg' }));
    });

    test('should allow a PNG when the own order waits for that file', async () => {
      const alice = testEnv.authenticatedContext('alice');

      await assertSucceeds(upload(alice, picture, { contentType: 'image/png' }));
    });

    test('should deny upload when the file has another name', async () => {
      const alice = testEnv.authenticatedContext('alice');

      await assertFails(upload(alice, `${folder}/file2`));
    });

    test('should deny upload when the order has no uploadFile yet', async () => {
      await seedOrder('order1', { ...waitingOrder, payment: { method: 'instapay' } });
      const alice = testEnv.authenticatedContext('alice');

      await assertFails(upload(alice, picture));
    });

    test('should deny upload when the folder is of another user', async () => {
      const bob = testEnv.authenticatedContext('bob');

      await assertFails(upload(bob, picture));
    });

    test('should deny upload in the own folder when the order is of another user', async () => {
      const bob = testEnv.authenticatedContext('bob');

      await assertFails(upload(bob, 'receipts/bob/order1/file1'));
    });

    test('should deny upload when unauthenticated', async () => {
      const guest = testEnv.unauthenticatedContext();

      await assertFails(upload(guest, picture));
    });

    test('should deny upload when the order is missing', async () => {
      const alice = testEnv.authenticatedContext('alice');

      await assertFails(upload(alice, 'receipts/alice/missing/file1'));
    });

    test('should deny upload when the receipt was sent', async () => {
      await seedOrder('order1', { ...waitingOrder, status: 'underReview' });
      const alice = testEnv.authenticatedContext('alice');

      await assertFails(upload(alice, picture));
    });

    test('should deny upload when the order is cancelled', async () => {
      await seedOrder('order1', { ...waitingOrder, status: 'cancelled' });
      const alice = testEnv.authenticatedContext('alice');

      await assertFails(upload(alice, picture));
    });

    test('should deny upload when the order is cash', async () => {
      await seedOrder('order1', {
        ...waitingOrder,
        status: 'received',
        payment: { method: 'cash' },
      });
      const alice = testEnv.authenticatedContext('alice');

      await assertFails(upload(alice, picture));
    });

    test('should deny upload when the file is a PDF', async () => {
      const alice = testEnv.authenticatedContext('alice');

      await assertFails(upload(alice, picture, { contentType: 'application/pdf' }));
    });

    test('should deny upload when no content type is sent', async () => {
      const alice = testEnv.authenticatedContext('alice');

      await assertFails(upload(alice, picture, { contentType: null }));
    });

    test('should allow upload when the picture is exactly 5 MB', async () => {
      const alice = testEnv.authenticatedContext('alice');

      await assertSucceeds(upload(alice, picture, { bytes: maxBytes }));
    });

    test('should deny upload when the picture is one byte over 5 MB', async () => {
      const alice = testEnv.authenticatedContext('alice');

      await assertFails(upload(alice, picture, { bytes: maxBytes + 1 }));
    });
  });

  describe('an uploaded picture', () => {
    beforeEach(async () => {
      await seedPicture(picture);
    });

    test('should deny overwrite when the order still waits for that file', async () => {
      const alice = testEnv.authenticatedContext('alice');

      await assertFails(upload(alice, picture));
    });

    test('should deny metadata update when signed in as the owner', async () => {
      const storage = testEnv.authenticatedContext('alice').storage();

      await assertFails(storage.ref(picture).updateMetadata({ contentType: 'image/png' }));
    });

    test('should deny read when signed in as the owner', async () => {
      const storage = testEnv.authenticatedContext('alice').storage();

      await assertFails(storage.ref(picture).getDownloadURL());
    });

    test('should deny read when unauthenticated', async () => {
      const storage = testEnv.unauthenticatedContext().storage();

      await assertFails(storage.ref(picture).getDownloadURL());
    });

    test('should deny list when signed in as the owner', async () => {
      const storage = testEnv.authenticatedContext('alice').storage();

      await assertFails(storage.ref(folder).listAll());
    });

    test('should deny delete when signed in as the owner', async () => {
      const storage = testEnv.authenticatedContext('alice').storage();

      await assertFails(storage.ref(picture).delete());
    });
  });
});

describe('storage.rules (deny-all)', () => {
  const other = 'other/alice/picture.jpg';

  test('should deny upload on another path when user is authenticated', async () => {
    const alice = testEnv.authenticatedContext('alice');

    await assertFails(upload(alice, other));
  });

  test('should deny upload on another path when user is unauthenticated', async () => {
    const guest = testEnv.unauthenticatedContext();

    await assertFails(upload(guest, other));
  });

  test('should deny read on another path when user is authenticated', async () => {
    await seedPicture(other);
    const storage = testEnv.authenticatedContext('alice').storage();

    await assertFails(storage.ref(other).getDownloadURL());
  });

  test('should deny read on another path when user is unauthenticated', async () => {
    await seedPicture(other);
    const storage = testEnv.unauthenticatedContext().storage();

    await assertFails(storage.ref(other).getDownloadURL());
  });
});
