// A stored address doc (`users/{uid}/addresses/{id}`), read by the address and order callables.

import { asDocMap, BadDoc, type DocMap, readDoc, readNonEmptyString } from './doc-fields.js';

export type AddressLabel = 'home' | 'work' | 'other';

export const ADDRESS_LABELS: readonly AddressLabel[] = ['home', 'work', 'other'];

export interface StoredAddress {
  id: string;
  label: AddressLabel;
  // The typed name of `other`; null for `home` and `work`.
  name: string | null;
  areaId: string;
}

// The address as the order copies it (plan checkout_payment/02 W17). `location: null` = not shared.
export interface FullAddress extends StoredAddress {
  description: string;
  location: { lat: number; lng: number } | null;
}

const LAT_MAX = 90;
const LNG_MAX = 180;

// null = a bad doc. It still counts in the limit, but has no name to compare.
export function readStoredAddress(id: string, data: unknown): StoredAddress | null {
  return readDoc(data, (doc) => {
    const label = ADDRESS_LABELS.find((known) => known === doc.label);
    if (label === undefined) throw new BadDoc('Unknown label');
    if (label !== 'other' && doc.name !== null) throw new BadDoc(`Name on ${label}`);
    const name = label === 'other' ? readNonEmptyString(doc, 'name') : null;
    return { id, label, name, areaId: readNonEmptyString(doc, 'areaId') };
  });
}

// null = a bad doc, with the same rules as the app's `addressFromJson`: the order is never made
// with an address the app cannot show.
export function readFullAddress(id: string, data: unknown): FullAddress | null {
  return readDoc(data, (doc) => {
    const stored = readStoredAddress(id, doc);
    if (stored === null) throw new BadDoc('Bad stored address');
    return { ...stored, description: readNonEmptyString(doc, 'description'), location: readLocation(doc) };
  });
}

// Only an explicit null means not shared: a missing key is a bad doc.
function readLocation(doc: DocMap): { lat: number; lng: number } | null {
  if (doc.location === null) return null;
  const location = asDocMap(doc.location);
  return { lat: readDegrees(location, 'lat', LAT_MAX), lng: readDegrees(location, 'lng', LNG_MAX) };
}

function readDegrees(location: DocMap, key: string, max: number): number {
  const value = location[key];
  // NaN fails the comparison, so it is refused too.
  if (typeof value !== 'number' || !(Math.abs(value) <= max)) throw new BadDoc(`Bad location ${key}`);
  return value;
}
