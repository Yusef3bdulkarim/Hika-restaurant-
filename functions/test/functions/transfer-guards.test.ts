import { inspect } from 'node:util';

import { type DocumentData, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { logger } from 'firebase-functions';
import { HttpsError } from 'firebase-functions/https';
import { afterEach, beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';

import { handleCancelWaitingOrder } from '../../src/orders/cancel-waiting-order.js';
import { handleChangePayment } from '../../src/orders/change-payment.js';
import { endHolds } from '../../src/orders/end-holds.js';
import { handleStartReceiptUpload } from '../../src/orders/start-receipt-upload.js';
import { handleSubmitReceipt } from '../../src/orders/submit-receipt.js';
import { clearFirestore, clearStorage, initTestApp } from './test-env.js';

const auth = { uid: 'user-1' };

// A time of the evening of the order, in Cairo (winter, +2).
const at = (time: string) => new Date(`2026-12-18T${time}+02:00`);
const stamp = (time: string) => Timestamp.fromDate(at(time));

// The hold is over, and the job did not end it yet.
const now = at('22:00:30');

// The values the logs must never hold (R20). Made-up accounts and sender.
const vodafoneCash = { number: '01000000001', name: 'حساب تجربة' };
const instapay = { address: 'test-hika@instapay', name: 'حساب انستاباي', link: 'https://ipn.eg/S/test-hika/instapay/abc123' };
const sender = '01098765432';
const file = 'file-secret-1';

const payment = {
  method: 'vodafoneCash',
  to: vodafoneCash,
  holdUntil: stamp('22:00:00'),
  reviewMinutes: 10,
  uploadFile: file,
};

// Ordered at 21:00, held until 22:00.
const waiting = {
  uid: 'user-1',
  number: 1001,
  status: 'awaitingReceipt',
  createdAt: stamp('21:00:00'),
  type: 'pickup',
  time: { kind: 'asap', expectedAt: stamp('21:20:00') },
  bill: { itemsTotal: 300, balance: 17, total: 283 },
  code: 'HIKA10',
  payment,
};

const user = { name: 'احمد علي', phone: '01012345678' };
const redemption = { uid: 'user-1', code: 'HIKA10', orderId: 'order-1', at: stamp('21:00:00') };

// What the order took stays taken: 5 is what is left of the balance.
const taken = { user: { ...user, balance: 5 }, redemption };
// What the order took is back: the 17 once, and the code.
const givenBack = { user: { ...user, balance: 22 }, redemption: undefined };

// The docs as each ending leaves them.
const afterCancel = (by: 'customer' | 'hold') => ({
  order: { ...waiting, status: 'cancelled', cancel: { by, at: Timestamp.fromDate(now) } },
  ...givenBack,
});
const afterReceipt = {
  order: {
    ...waiting,
    status: 'underReview',
    payment: { ...payment, receipt: { file, sender, sentAt: Timestamp.fromDate(now), attempt: 1 } },
  },
  ...taken,
};
const afterCash = {
  order: {
    ...waiting,
    status: 'received',
    time: { kind: 'asap', expectedAt: stamp('22:20:30') },
    payment: { method: 'cash' },
  },
  ...taken,
};

const notWaiting = { code: 'failed-precondition', details: { reason: 'notWaiting' } };

const upload = (time = now) => handleStartReceiptUpload({ orderId: 'order-1' }, auth, time);
const submit = () => handleSubmitReceipt({ orderId: 'order-1', file, sender }, auth, now);
const change = (method: string) => handleChangePayment({ orderId: 'order-1', method }, auth, now);
const cancel = () => handleCancelWaitingOrder({ orderId: 'order-1' }, auth, now);
const runJob = () => endHolds(getFirestore(), now);

const orderRef = () => getFirestore().doc('orders/order-1');

async function read(path: string): Promise<DocumentData | undefined> {
  return (await getFirestore().doc(path).get()).data();
}

// Every doc the calls can write.
async function readAll() {
  return {
    order: await read('orders/order-1'),
    user: await read('users/user-1'),
    redemption: await read('promo_redemptions/user-1_HIKA10'),
  };
}

// Starts both calls at once, the second one first when [swapped], so each side gets its chance to
// win. The answers come in the order of the arguments.
async function race<A, B>(
  swapped: boolean,
  first: () => Promise<A>,
  second: () => Promise<B>,
): Promise<[PromiseSettledResult<A>, PromiseSettledResult<B>]> {
  if (!swapped) return Promise.allSettled([first(), second()]);
  const [b, a] = await Promise.allSettled([second(), first()]);
  return [a, b];
}

// The Emulator's simple locks can time a losing call out, which ends as `internal` with nothing
// written (as in place-order-guards.test.ts). A losing call is its planned answer or that failure;
// the stored docs are checked strictly either way.
function isLockTimeout(answer: PromiseSettledResult<unknown>): boolean {
  return answer.status === 'rejected' && answer.reason instanceof HttpsError && answer.reason.code === 'internal';
}

function expectLoser(answer: PromiseSettledResult<unknown>, planned: object): void {
  if (!isLockTimeout(answer)) expect(answer).toMatchObject(planned);
}

beforeAll(() => {
  initTestApp();
});

beforeEach(async () => {
  await clearFirestore();
  await clearStorage();
  const db = getFirestore();
  const batch = db.batch();
  batch.set(orderRef(), waiting);
  batch.set(db.doc('users/user-1'), taken.user);
  batch.set(db.doc('promo_redemptions/user-1_HIKA10'), redemption);
  await batch.commit();
});

afterEach(() => {
  vi.restoreAllMocks();
});

describe('transfer order guards', () => {
  describe('calls at the same time', () => {
    beforeEach(() => {
      vi.spyOn(logger, 'error').mockImplementation(() => undefined);
    });

    test.each([
      ['the receipt starts first', false],
      ['the job starts first', true],
    ])('should be under review or cancelled, never both, when a receipt and the job come at once and %s', async (_, swapped) => {
      const path = `receipts/user-1/order-1/${file}`;
      await getStorage().bucket().file(path).save('picture', { contentType: 'image/jpeg', resumable: false });

      const [sent, ended] = await race(swapped, submit, runJob);

      const isSent = sent.status === 'fulfilled';
      expect(await readAll()).toEqual(isSent ? afterReceipt : afterCancel('hold'));
      expect(ended).toEqual({ status: 'fulfilled', value: isSent ? 0 : 1 });
      if (!isSent) expectLoser(sent, { reason: notWaiting });
    });

    test.each([
      ['the customer starts first', false],
      ['the job starts first', true],
    ])('should give the balance and the code back once when the customer and the job cancel at once and %s', async (_, swapped) => {
      const [dropped, ended] = await race(swapped, cancel, runJob);

      const isEnded = ended.status === 'fulfilled' && ended.value === 1;
      expect(await readAll()).toEqual(afterCancel(isEnded ? 'hold' : 'customer'));
      // The customer gets the same answer when the job was first (R18).
      const answered = { status: 'fulfilled', value: {} };
      if (isEnded) {
        expectLoser(dropped, answered);
      } else {
        expect(dropped).toEqual(answered);
        expect(ended).toEqual({ status: 'fulfilled', value: 0 });
      }
    });

    test.each([
      ['the change starts first', false],
      ['the cancel starts first', true],
    ])('should let one win and match the balance to it when a change to cash and a cancel come at once and %s', async (_, swapped) => {
      const [changed, dropped] = await race(swapped, () => change('cash'), cancel);

      const isChanged = changed.status === 'fulfilled';
      expect(await readAll()).toEqual(isChanged ? afterCash : afterCancel('customer'));
      const [winner, loser] = isChanged ? [changed, dropped] : [dropped, changed];
      expect(winner).toEqual({ status: 'fulfilled', value: {} });
      expect(loser.status).toBe('rejected');
      expectLoser(loser, { reason: notWaiting });
    });

    test('should give the balance and the code back once when two runs of the job come at once', async () => {
      const counts = await Promise.all([runJob(), runJob()]);

      expect(counts.toSorted()).toEqual([0, 1]);
      expect(await readAll()).toEqual(afterCancel('hold'));
    });

    test('should extend the hold once and keep the name of one of them when two uploads start at once', async () => {
      const answers = await Promise.allSettled([upload(at('21:55:00')), upload(at('21:55:00'))]);

      const files = answers.flatMap((answer) => (answer.status === 'fulfilled' ? [answer.value.file] : []));
      expect(files.length).toBeGreaterThan(0);
      expect(answers.filter((answer) => answer.status === 'rejected' && !isLockTimeout(answer))).toEqual([]);
      const uploadFile: unknown = (await orderRef().get()).get('payment.uploadFile');
      expect(files).toContain(uploadFile);
      expect(await readAll()).toEqual({
        order: { ...waiting, payment: { ...payment, uploadFile, holdUntil: stamp('22:10:00'), holdExtended: true } },
        ...taken,
      });
    });
  });

  describe('logs', () => {
    const secrets = [sender, file, ...Object.values(vodafoneCash), ...Object.values(instapay)];

    // Everything logged from here on.
    function spyLogs(): () => unknown[][] {
      const spies = (['debug', 'info', 'log', 'warn', 'error', 'write'] as const).map((level) =>
        vi.spyOn(logger, level).mockImplementation(() => undefined),
      );
      return () => spies.flatMap((spy) => spy.mock.calls);
    }

    // inspect and not JSON, which leaves the message of an error out.
    function expectNoSecret(calls: unknown[][]): void {
      const logged = inspect(calls, { depth: null });
      for (const secret of secrets) expect(logged).not.toContain(secret);
    }

    const calls: [string, () => Promise<unknown>][] = [
      ['startReceiptUpload', () => upload(at('21:55:00'))],
      ['submitReceipt', submit],
      ['changePayment', () => change('instapay')],
      ['cancelWaitingOrder', cancel],
      ['endHolds', runJob],
    ];

    test.each(calls)('should log no sender, account or file when the order doc is bad in %s', async (_, call) => {
      await orderRef().update({ 'bill.balance': -1, 'payment.receipt': afterReceipt.order.payment.receipt });
      const logged = spyLogs();

      await call().catch(() => undefined);

      expect(logged()).toHaveLength(1);
      expectNoSecret(logged());
    });

    test.each(calls)('should log no sender, account or file when the error of %s holds them', async (_, call) => {
      const error = Object.assign(new Error(secrets.join(' ')), { code: 13, details: secrets.join(' ') });
      vi.spyOn(getFirestore(), 'runTransaction').mockRejectedValueOnce(error);
      const logged = spyLogs();

      await call().catch(() => undefined);

      expect(logged()).toHaveLength(1);
      expectNoSecret(logged());
    });

    test('should log no account when changePayment meets a bad payments config', async () => {
      await getFirestore()
        .doc('config/payments')
        .set({ vodafoneCash: { ...vodafoneCash, name: '' }, instapay: { ...instapay, link: 'x' }, holdMinutes: 60, reviewMinutes: 10 });
      const logged = spyLogs();

      await change('instapay').catch(() => undefined);

      expect(logged()).toHaveLength(1);
      expectNoSecret(logged());
    });
  });
});
