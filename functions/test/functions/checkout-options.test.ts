import { DocumentReference, Firestore, getFirestore } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { afterEach, beforeAll, beforeEach, describe, expect, test, vi } from 'vitest';

import { handleCheckoutOptions } from '../../src/checkout/checkout-options.js';
import { clearFirestore, initTestApp } from './test-env.js';

// 21:00 in Cairo (winter, +2).
const now = new Date('2026-12-18T19:00:00.000Z');
// 5:00 in Cairo, between the closing and the opening.
const earlyMorning = new Date('2026-12-19T03:00:00.000Z');
const auth = { uid: 'user-1' };

const app = {
  openingHours: { opens: '11:00', closes: '03:00', lastOrder: '02:30' },
  pickupMinutes: 20,
};

// Made-up accounts.
const vodafoneCash = { number: '01000000001', name: 'حساب تجربة' };
const instapay = { address: 'test@instapay', name: 'حساب انستا', link: 'https://ipn.eg/S/test/instapay/1' };
const payments = { vodafoneCash, instapay, holdMinutes: 60, reviewMinutes: 10 };

const area = (overrides: Record<string, unknown> = {}) => ({
  name: 'كفر شبرا',
  group: 'village',
  fee: 25,
  minutes: 45,
  open: true,
  center: { lat: 30.5, lng: 31.2 },
  ...overrides,
});

const baseDocs: Record<string, Record<string, unknown>> = {
  'config/app': app,
  'config/payments': payments,
  'delivery_areas/village-1': area(),
  'delivery_areas/by-phone': area({ fee: null, minutes: null }),
  'delivery_areas/closed': area({ open: false }),
  'delivery_areas/bad': area({ group: 'town' }),
};

const delivery = (areaId: string | null) => ({ type: 'delivery', areaId });
const pickup = { type: 'pickup' };

async function writeDocs(docs: Record<string, Record<string, unknown>>): Promise<void> {
  const db = getFirestore();
  const batch = db.batch();
  for (const [path, data] of Object.entries(docs)) batch.set(db.doc(path), data);
  await batch.commit();
}

function docsWithout(path: string): Record<string, Record<string, unknown>> {
  return Object.fromEntries(Object.entries(baseDocs).filter(([docPath]) => docPath !== path));
}

// The doc paths passed to every getAll call.
function readPaths(getAllSpy: { mock: { calls: unknown[][] } }): string[] {
  return getAllSpy.mock.calls.flat().flatMap((arg) => (arg instanceof DocumentReference ? [arg.path] : []));
}

beforeAll(() => {
  initTestApp();
});

beforeEach(async () => {
  await clearFirestore();
});

afterEach(() => {
  vi.restoreAllMocks();
});

describe('handleCheckoutOptions', () => {
  describe('errors', () => {
    test('should fail with unauthenticated when there is no signed-in user', async () => {
      await expect(handleCheckoutOptions(pickup, undefined, now)).rejects.toMatchObject({
        code: 'unauthenticated',
      });
    });

    test.each([
      ['the type is wrong', { type: 'dineIn' }],
      ['a key is unknown', { type: 'pickup', note: 'x' }],
      ['delivery has no areaId', { type: 'delivery' }],
      ['pickup has an areaId', { type: 'pickup', areaId: 'village-1' }],
      ['the area id is bad', delivery('delivery_areas/village-1')],
    ])('should fail with invalid-argument and no details when %s', async (_, data) => {
      await writeDocs(baseDocs);

      const error: unknown = await handleCheckoutOptions(data, auth, now).catch((caught: unknown) => caught);

      expect(error).toMatchObject({ code: 'invalid-argument', details: undefined });
    });

    test.each([
      ['config/app is missing', docsWithout('config/app')],
      ['the opening hours are missing', { ...baseDocs, 'config/app': { pickupMinutes: 20 } }],
      [
        'the opening hours are bad',
        { ...baseDocs, 'config/app': { ...app, openingHours: { opens: '11:00', closes: '11:00' } } },
      ],
    ])('should fail with internal and log only the uid and config-app when %s', async (_, docs) => {
      await writeDocs(docs);
      const logSpy = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await expect(handleCheckoutOptions(delivery('village-1'), auth, now)).rejects.toMatchObject({
        code: 'internal',
        message: 'Internal error.',
      });

      expect(logSpy.mock.calls).toEqual([['checkoutOptions failed', { uid: 'user-1', code: 'config-app' }]]);
    });

    test('should fail with internal and log config-app when pickupMinutes is bad on pickup', async () => {
      await writeDocs({ ...baseDocs, 'config/app': { ...app, pickupMinutes: 0 } });
      const logSpy = vi.spyOn(logger, 'error').mockImplementation(() => undefined);

      await expect(handleCheckoutOptions(pickup, auth, now)).rejects.toMatchObject({ code: 'internal' });

      expect(logSpy.mock.calls).toEqual([['checkoutOptions failed', { uid: 'user-1', code: 'config-app' }]]);
    });
  });

  describe('pickup', () => {
    test('should return place ok with the pickup minutes and two days of slots when it is open', async () => {
      await writeDocs(baseDocs);

      const options = await handleCheckoutOptions(pickup, auth, now);

      expect(options.place).toBe('ok');
      expect(options.asap).toEqual({ state: 'ok', minutes: 20, transfer: true });
      expect(options.days.map(({ day, date, slots }) => [day, date, slots.length])).toEqual([
        ['today', '2026-12-18', 11],
        ['tomorrow', '2026-12-19', 31],
      ]);
      // Its transfer must come by 21:10, 10 minutes from now.
      expect(options.days[0]?.slots[0]).toEqual({
        start: '2026-12-18T19:30:00.000Z',
        from: 1290,
        to: 1320,
        transfer: false,
      });
      expect(options.transfers).toEqual(['vodafoneCash', 'instapay']);
    });

    test('should read only config/app and config/payments in one getAll when it is pickup', async () => {
      await writeDocs(baseDocs);
      const getAllSpy = vi.spyOn(Firestore.prototype, 'getAll');

      await handleCheckoutOptions(pickup, auth, now);

      expect(getAllSpy).toHaveBeenCalledTimes(1);
      expect(readPaths(getAllSpy)).toEqual(['config/app', 'config/payments']);
    });
  });

  describe('delivery', () => {
    test('should return place ok with the area minutes and two days of slots when the area is open', async () => {
      await writeDocs(baseDocs);

      const options = await handleCheckoutOptions(delivery('village-1'), auth, now);

      expect(options.place).toBe('ok');
      expect(options.asap).toEqual({ state: 'ok', minutes: 45, transfer: true });
      expect(options.days.map(({ day, date, slots }) => [day, date, slots.length])).toEqual([
        ['today', '2026-12-18', 10],
        ['tomorrow', '2026-12-19', 30],
      ]);
      expect(options.days[0]?.slots[0]).toEqual({
        start: '2026-12-18T20:00:00.000Z',
        from: 1320,
        to: 1350,
        transfer: true,
      });
    });

    test('should read the two configs and the area in one getAll when an area is sent', async () => {
      await writeDocs(baseDocs);
      const getAllSpy = vi.spyOn(Firestore.prototype, 'getAll');

      await handleCheckoutOptions(delivery('village-1'), auth, now);

      expect(getAllSpy).toHaveBeenCalledTimes(1);
      expect(readPaths(getAllSpy)).toEqual(['config/app', 'config/payments', 'delivery_areas/village-1']);
    });

    test('should return place none with no minutes, a transfer and no days when no area is sent', async () => {
      await writeDocs(baseDocs);

      const options = await handleCheckoutOptions(delivery(null), auth, now);

      expect(options).toEqual({
        place: 'none',
        asap: { state: 'ok', minutes: null, transfer: true },
        days: [],
        transfers: ['vodafoneCash', 'instapay'],
      });
    });

    test('should read no area doc when no area is sent', async () => {
      await writeDocs(baseDocs);
      const getAllSpy = vi.spyOn(Firestore.prototype, 'getAll');

      await handleCheckoutOptions(delivery(null), auth, now);

      expect(readPaths(getAllSpy)).toEqual(['config/app', 'config/payments']);
    });

    test('should return place byPhone with no minutes, no transfer and no days when the area is by phone', async () => {
      await writeDocs(baseDocs);

      const options = await handleCheckoutOptions(delivery('by-phone'), auth, now);

      expect(options).toMatchObject({
        place: 'byPhone',
        asap: { state: 'ok', minutes: null, transfer: false },
        days: [],
      });
    });

    test('should return asap closed with the opening when the area is by phone and the restaurant is closed', async () => {
      await writeDocs(baseDocs);

      const options = await handleCheckoutOptions(delivery('by-phone'), auth, earlyMorning);

      expect(options).toMatchObject({ place: 'byPhone', asap: { state: 'closed', opensAt: 660 }, days: [] });
    });

    test.each([
      ['closed', 'closed', 'closed'],
      ['missing', 'not there', 'nowhere'],
      ['missing', 'a bad doc', 'bad'],
    ])('should return place %s with no minutes, a transfer and no days when the area is %s', async (place, _, areaId) => {
      await writeDocs(baseDocs);

      const options = await handleCheckoutOptions(delivery(areaId), auth, now);

      expect(options).toMatchObject({ place, asap: { state: 'ok', minutes: null, transfer: true }, days: [] });
    });
  });

  describe('payments', () => {
    test('should answer without the bad method and log its field name only once when a method is bad', async () => {
      await writeDocs({
        ...baseDocs,
        'config/payments': { ...payments, vodafoneCash: { ...vodafoneCash, number: '123' } },
      });
      const warnSpy = vi.spyOn(logger, 'warn').mockImplementation(() => undefined);

      const options = await handleCheckoutOptions(delivery('village-1'), auth, now);

      expect(options.transfers).toEqual(['instapay']);
      expect(warnSpy.mock.calls).toEqual([['checkoutOptions bad payments config', { problems: ['vodafoneCash'] }]]);
    });

    test('should answer with no transfer and log the doc name when config/payments is missing', async () => {
      await writeDocs(docsWithout('config/payments'));
      const warnSpy = vi.spyOn(logger, 'warn').mockImplementation(() => undefined);

      const options = await handleCheckoutOptions(pickup, auth, now);

      expect(options.transfers).toEqual([]);
      expect(warnSpy.mock.calls).toEqual([['checkoutOptions bad payments config', { problems: ['payments'] }]]);
    });

    test('should answer without the method and log nothing when the owner switched it off', async () => {
      await writeDocs({ ...baseDocs, 'config/payments': { ...payments, instapay: null } });
      const warnSpy = vi.spyOn(logger, 'warn').mockImplementation(() => undefined);

      const options = await handleCheckoutOptions(pickup, auth, now);

      expect(options.transfers).toEqual(['vodafoneCash']);
      expect(warnSpy).not.toHaveBeenCalled();
    });

    test('should hold no account number, name, address or link when both methods are on', async () => {
      await writeDocs(baseDocs);

      const options = await handleCheckoutOptions(delivery('village-1'), auth, now);

      const answer = JSON.stringify(options);
      for (const value of [vodafoneCash.number, vodafoneCash.name, instapay.address, instapay.name, instapay.link]) {
        expect(answer).not.toContain(value);
      }
    });
  });
});
