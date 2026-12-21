// Dev config docs for the Emulator and hika-dev (plan checkout_payment/01 task 09). The seed writes
// only the top-level keys a doc does not have yet, so values typed by hand on hika-dev survive a re-run.
// Every account here is made up: never write a real number, address or link.

import type { SeedDoc } from './menu-data.ts';

export const appData = {
  minSupportedVersion: '1.0.0',
  latestVersion: '1.0.0',
  isUnderMaintenance: false,
  maintenanceMessage: null,
  maintenanceReturnTime: null,
  androidStoreUrl: null,
  iosStoreUrl: null,
  restaurantPhone: null,
  termsUrl: null,
  privacyUrl: null,
  openingHours: { opens: '11:00', closes: '03:00', lastOrder: '02:30' },
  kitchenBusy: false,
  closedNow: false,
  freeDelivery: { enabled: true, minOrder: 300 },
  maxAddresses: 5,
  pickupMinutes: 20,
  // A made-up place: the map point is the test center of the delivery areas, in the empty desert.
  branch: {
    name: 'هيكا للبيتزا والفطير',
    address: 'شارع المحطة بجوار مكتب البريد',
    mapsUrl: 'https://www.google.com/maps/search/?api=1&query=27,29',
  },
};

// Points and balance rules (plan cart/01 Firestore). Only bronze is read until E9.
export const loyaltyData = {
  pointsPaused: false,
  pointsPerPound: 20,
  minBalanceUse: 15,
  tiers: [{ key: 'bronze', rate: 3 }],
};

// Server only. Test accounts: an all-zero wallet number and a reserved example.com link.
export const paymentsData = {
  vodafoneCash: { number: '01000000000', name: 'حساب تجريبي' },
  instapay: { address: 'hika.test@instapay', name: 'حساب تجريبي', link: 'https://example.com/instapay/hika-test' },
  holdMinutes: 60,
  reviewMinutes: 10,
};

export const configDocs: SeedDoc[] = [
  { id: 'app', data: appData },
  { id: 'loyalty', data: loyaltyData },
  { id: 'payments', data: paymentsData },
];

// The top-level keys of [data] that [current] does not have. A key that exists stays as it is,
// `null` and a partial map too. A missing doc ([current] undefined) gets everything.
export function missingKeys(
  current: Record<string, unknown> | undefined,
  data: Record<string, unknown>,
): Record<string, unknown> {
  return Object.fromEntries(
    Object.entries(data).filter(([key]) => current === undefined || !Object.hasOwn(current, key)),
  );
}

// The order counter (plan checkout_payment/02 W14): the first order takes 1001.
export const counterData = { last: 1000 };

// The counter to write: all of it when the doc is missing ([current] undefined), nothing when it exists,
// whatever it holds. A count that runs is never lowered or merged into.
export function counterToCreate(current: Record<string, unknown> | undefined): Record<string, unknown> | null {
  return current === undefined ? counterData : null;
}
