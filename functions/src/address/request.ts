// Payload checks for saveAddress and deleteAddress (plan address/01 task 07). A payload the app
// can never send is refused as a whole (`fields` empty); a description or name the customer
// typed too short or too long is named in `fields`. Text is cleaned, not refused (G10).
// Lengths are UTF-16 units (String.length, the same in Dart): one Arabic letter = 1, most
// emoji = 2. Raw limits are checked before cleaning.

import { asRecord, hasOnlyKeys, isDocId } from '../core/payload.js';

export type AddressLabel = 'home' | 'work' | 'other';

export type AddressField = 'description' | 'name';

export interface SaveAddressRequest {
  id: string;
  label: AddressLabel;
  // The typed name of `other`; null for `home` and `work`.
  name: string | null;
  areaId: string;
  description: string;
  location: { lat: number; lng: number } | null;
  // The old createdAt in ms, sent by «تراجع» only.
  restoreCreatedAt: number | null;
}

export interface DeleteAddressRequest {
  id: string;
}

export type SaveAddressResult =
  | { ok: true; value: SaveAddressRequest }
  | { ok: false; fields: AddressField[] };

export type DeleteAddressResult = { ok: true; value: DeleteAddressRequest } | { ok: false };

const RAW_DESCRIPTION_MAX = 1000;
const RAW_NAME_MAX = 100;
const DESCRIPTION_MIN = 10;
const DESCRIPTION_MAX = 200;
const NAME_MIN = 1;
const NAME_MAX = 20;
const LAT_MAX = 90;
const LNG_MAX = 180;
export const ADDRESS_LABELS: readonly AddressLabel[] = ['home', 'work', 'other'];

const SAVE_KEYS = ['id', 'label', 'name', 'areaId', 'description', 'location', 'restoreCreatedAt'];
const LOCATION_KEYS = ['lat', 'lng'];
const DELETE_KEYS = ['id'];

// Control and format characters (zero-width, bidi marks, joiners, BOM), except the control
// characters that break a line or space the text: tab to carriage return, and U+0085.
// Without its joiners a family emoji splits into its parts; normal Arabic has none.
const HIDDEN_CHARS_PATTERN = /(?![\t-\r\u0085])[\p{Cc}\p{Cf}]/gu;
// \s has every other line break and space, but not U+0085.
const WHITESPACE_PATTERN = /[\s\u0085]+/gu;

// The hidden characters go first, so a space on each side of one becomes a single space and a
// letter split from its mark by one is still composed.
export function cleanText(raw: string): string {
  return raw
    .replace(HIDDEN_CHARS_PATTERN, '')
    .normalize('NFC')
    .replace(WHITESPACE_PATTERN, ' ')
    .trim();
}

export function parseSaveAddress(data: unknown, now: Date): SaveAddressResult {
  const payload = asRecord(data);
  if (payload === null || !hasOnlyKeys(payload, SAVE_KEYS)) return badPayload();

  const { id, areaId } = payload;
  const label = ADDRESS_LABELS.find((known) => known === payload.label);
  const description = parseText(payload.description, RAW_DESCRIPTION_MAX);
  const location = parseLocation(payload.location);
  const restoreCreatedAt = parseRestoreCreatedAt(payload.restoreCreatedAt, now);
  if (
    !isDocId(id) ||
    !isDocId(areaId) ||
    label === undefined ||
    description === null ||
    location === undefined ||
    restoreCreatedAt === undefined
  ) {
    return badPayload();
  }
  const name = parseName(payload.name, label);
  if (name === undefined) return badPayload();

  const fields: AddressField[] = [];
  if (!hasLength(description, DESCRIPTION_MIN, DESCRIPTION_MAX)) fields.push('description');
  if (label === 'other' && !hasLength(name ?? '', NAME_MIN, NAME_MAX)) fields.push('name');
  if (fields.length > 0) return { ok: false, fields };
  return { ok: true, value: { id, label, name, areaId, description, location, restoreCreatedAt } };
}

export function parseDeleteAddress(data: unknown): DeleteAddressResult {
  const payload = asRecord(data);
  if (payload === null || !hasOnlyKeys(payload, DELETE_KEYS) || !isDocId(payload.id)) {
    return { ok: false };
  }
  return { ok: true, value: { id: payload.id } };
}

function badPayload(): SaveAddressResult {
  return { ok: false, fields: [] };
}

// The cleaned text; null = refused (not a string, or over the raw limit).
function parseText(value: unknown, rawMax: number): string | null {
  return typeof value === 'string' && value.length <= rawMax ? cleanText(value) : null;
}

// undefined = refused: a missing key, a name on `home` or `work`, a bad raw name.
// null on `other` = no name typed, a field error like a blank one.
function parseName(value: unknown, label: AddressLabel): string | null | undefined {
  if (value === null) return null;
  if (label !== 'other') return undefined;
  return parseText(value, RAW_NAME_MAX) ?? undefined;
}

// undefined = refused; null = no location.
function parseLocation(value: unknown): { lat: number; lng: number } | null | undefined {
  if (value === null) return null;
  const location = asRecord(value);
  if (location === null || !hasOnlyKeys(location, LOCATION_KEYS)) return undefined;
  const { lat, lng } = location;
  return isWithin(lat, LAT_MAX) && isWithin(lng, LNG_MAX) ? { lat, lng } : undefined;
}

// undefined = refused; absent or null = not an undo.
function parseRestoreCreatedAt(value: unknown, now: Date): number | null | undefined {
  if (value === undefined || value === null) return null;
  if (typeof value !== 'number' || !Number.isInteger(value)) return undefined;
  return value >= 1 && value <= now.getTime() ? value : undefined;
}

function hasLength(text: string, min: number, max: number): boolean {
  return text.length >= min && text.length <= max;
}

// NaN and the infinities fail the comparison.
function isWithin(value: unknown, limit: number): value is number {
  return typeof value === 'number' && value >= -limit && value <= limit;
}
