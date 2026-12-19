// Strict field readers for Firestore docs: every reader throws `BadDoc` on a bad value, and
// `readDoc` turns it into null, so a bad doc is left out as a whole.

export type DocMap = Record<string, unknown>;

// Thrown by the field readers on a bad value; `readDoc` turns it into null.
export class BadDoc extends Error {}

export function readDoc<T>(data: unknown, read: (doc: DocMap) => T): T | null {
  try {
    return read(asDocMap(data));
  } catch (error) {
    if (error instanceof BadDoc) return null;
    throw error;
  }
}

// A whole number; `130.0` is the same number as `130` in JS. A fraction, NaN or Infinity throws.
export function readInt(doc: DocMap, key: string): number {
  const value = doc[key];
  if (typeof value !== 'number' || !Number.isInteger(value)) throw new BadDoc(`Not a whole number: ${key}`);
  return value;
}

export function readBool(doc: DocMap, key: string): boolean {
  const value = doc[key];
  if (typeof value !== 'boolean') throw new BadDoc(`Not a bool: ${key}`);
  return value;
}

export function readNonEmptyString(doc: DocMap, key: string): string {
  const value = doc[key];
  if (typeof value !== 'string' || value.trim() === '') throw new BadDoc(`Empty ${key}`);
  return value;
}

export function asDocMap(value: unknown): DocMap {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) throw new BadDoc('Not a map');
  return value as DocMap;
}

// Present = neither absent nor null, as the app's `!= null`.
export function isPresent(value: unknown): boolean {
  return value !== undefined && value !== null;
}

// A Firestore Timestamp (anything with `toDate()`) as a valid Date.
export function toDate(value: unknown): Date {
  if (!hasToDate(value)) throw new BadDoc('Not a timestamp');
  const date = value.toDate();
  if (!(date instanceof Date) || Number.isNaN(date.getTime())) throw new BadDoc('Not a date');
  return date;
}

function hasToDate(value: unknown): value is { toDate(): unknown } {
  return typeof value === 'object' && value !== null && typeof (value as DocMap).toDate === 'function';
}
