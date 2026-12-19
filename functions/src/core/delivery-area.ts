// Delivery area reader (plan address/01 task 03): a raw `delivery_areas` doc becomes a typed
// area with the same rules as the app, or null for a bad doc: the area does not exist then
// (G1). Fields the server does not use are checked but not kept, so a doc the app drops is
// dropped here too.

import {
  asDocMap,
  BadDoc,
  type DocMap,
  isPresent,
  readBool,
  readDoc,
  readInt,
  readNonEmptyString,
} from './doc-fields.js';

// `fee: null` = the fee is agreed by phone.
export interface DeliveryArea {
  id: string;
  fee: number | null;
  minOrder: number;
  open: boolean;
}

const AREA_GROUPS: readonly unknown[] = ['city', 'village'];
const LAT_MAX = 90;
const LNG_MAX = 180;

export function readDeliveryArea(id: string, data: unknown): DeliveryArea | null {
  return readDoc(data, (doc) => {
    const fee = readFee(doc);
    const minOrder = readInt(doc, 'minOrder');
    if (minOrder < 0) throw new BadDoc('Negative minOrder');

    readNonEmptyString(doc, 'name');
    if (!AREA_GROUPS.includes(doc.group)) throw new BadDoc('Unknown group');
    // Only a by phone area may have no minutes (G2).
    if (fee !== null || isPresent(doc.minutes)) readPositiveInt(doc, 'minutes');
    checkCenter(doc);
    checkLimitKm(doc);
    return { id, fee, minOrder, open: readBool(doc, 'open') };
  });
}

// Only an explicit null means by phone: a missing key is a bad doc, so a typing mistake in the
// key never turns a price into by phone (G1).
function readFee(doc: DocMap): number | null {
  return doc.fee === null ? null : readPositiveInt(doc, 'fee');
}

function readPositiveInt(doc: DocMap, key: string): number {
  const value = readInt(doc, key);
  if (value < 1) throw new BadDoc(`Below 1: ${key}`);
  return value;
}

function checkCenter(doc: DocMap): void {
  const center = asDocMap(doc.center);
  checkCoordinate(center, 'lat', LAT_MAX);
  checkCoordinate(center, 'lng', LNG_MAX);
}

function checkCoordinate(center: DocMap, key: string, max: number): void {
  const value = center[key];
  // NaN fails the comparison, so it is refused too.
  if (typeof value !== 'number' || !(Math.abs(value) <= max)) throw new BadDoc(`Bad center ${key}`);
}

function checkLimitKm(doc: DocMap): void {
  const value = doc.limitKm;
  if (!isPresent(value)) return;
  if (typeof value !== 'number' || !Number.isFinite(value) || value <= 0) throw new BadDoc('Bad limitKm');
}
