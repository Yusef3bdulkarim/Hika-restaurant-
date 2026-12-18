// Menu doc readers (plan cart/01 task 02): raw `menu_categories`, `menu_items` and `combos`
// docs become typed shapes with the app's rules (B12: lib/features/menu/data/models/), or
// null for a bad doc, which the app leaves out. Fields the pricing does not use are checked
// but not kept, so a doc the app drops is dropped here too. The app only sees docs with
// `active == true` (its query); the server reads by id, so `active` is a required bool here
// and the pricing decides. Meal options are not resolved against items here (price-meal).

import type { SizeKey } from './request.js';

export interface CategoryDoc {
  id: string;
  active: boolean;
}

export interface ItemSize {
  key: SizeKey;
  price: number;
  soldOut: boolean;
}

export interface ItemAddon {
  id: string;
  price: number;
}

export interface ItemFlavors {
  count: number;
  optionIds: string[];
}

export interface ItemDiscount {
  percent: number;
  endsAt: Date;
}

// Exactly one of `price` (fixed) or `sizes` (1-3, unique keys): a fixed-price item has no sizes.
export interface ItemDoc {
  id: string;
  categoryId: string;
  active: boolean;
  price: number | null;
  sizes: ItemSize[];
  addons: ItemAddon[];
  flavors: ItemFlavors | null;
  discount: ItemDiscount | null;
  soldOut: boolean;
}

export interface MealOptionDoc {
  itemId: string;
  sizeKey: SizeKey | null;
  priceDiff: number;
}

// `defaultItemId` is one of the option item ids, and its option has `priceDiff` 0.
export interface MealSlotDoc {
  defaultItemId: string;
  options: MealOptionDoc[];
}

export interface MealDoc {
  id: string;
  active: boolean;
  price: number;
  soldOut: boolean;
  slots: MealSlotDoc[];
}

type DocMap = Record<string, unknown>;

const SIZE_KEYS: readonly SizeKey[] = ['small', 'medium', 'large'];
const DISCOUNT_PERCENT_MIN = 1;
const DISCOUNT_PERCENT_MAX = 99;

// Thrown by the field readers on a bad value; the doc reader turns it into null.
class BadDoc extends Error {}

export function readCategory(id: string, data: unknown): CategoryDoc | null {
  return readDoc(data, (doc) => {
    readNonEmptyString(doc, 'name');
    readInt(doc, 'order');
    readOptionalString(doc, 'imageUrl');
    return { id, active: readBool(doc, 'active') };
  });
}

export function readItem(id: string, data: unknown): ItemDoc | null {
  return readDoc(data, (doc) => {
    const hasPrice = isPresent(doc.price);
    if (hasPrice === isPresent(doc.sizes)) throw new BadDoc('Needs exactly one of price or sizes');

    readNonEmptyString(doc, 'name');
    readOptionalString(doc, 'description');
    readOptionalString(doc, 'imageUrl');
    readBool(doc, 'isBestSeller');
    readBool(doc, 'isNew');
    readInt(doc, 'order');
    return {
      id,
      categoryId: readNonEmptyString(doc, 'categoryId'),
      active: readBool(doc, 'active'),
      price: hasPrice ? readInt(doc, 'price') : null,
      sizes: hasPrice ? [] : readSizes(doc),
      addons: readAddons(doc),
      flavors: readFlavors(doc),
      discount: readDiscount(doc),
      soldOut: readBool(doc, 'soldOut'),
    };
  });
}

export function readMeal(id: string, data: unknown): MealDoc | null {
  return readDoc(data, (doc) => {
    const price = readInt(doc, 'price');
    const oldPrice = isPresent(doc.oldPrice) ? readInt(doc, 'oldPrice') : null;
    if (oldPrice !== null && oldPrice <= price) throw new BadDoc('oldPrice not above price');

    const slots = readOptionalList(doc, 'slots').map(readSlot);
    if (slots.length === 0) throw new BadDoc('Empty slots');

    readNonEmptyString(doc, 'name');
    readOptionalString(doc, 'imageUrl');
    readInt(doc, 'order');
    return { id, active: readBool(doc, 'active'), price, soldOut: readBool(doc, 'soldOut'), slots };
  });
}

function readSizes(doc: DocMap): ItemSize[] {
  const sizes = readOptionalList(doc, 'sizes').map((size) => ({
    key: readSizeKey(size, 'key'),
    price: readInt(size, 'price'),
    soldOut: readBool(size, 'soldOut'),
  }));
  if (sizes.length === 0) throw new BadDoc('Empty sizes');
  requireUnique(sizes.map((size) => size.key));
  return sizes;
}

function readAddons(doc: DocMap): ItemAddon[] {
  const addons = readOptionalList(doc, 'addons').map((addon) => {
    readNonEmptyString(addon, 'name');
    return { id: readNonEmptyString(addon, 'id'), price: readInt(addon, 'price') };
  });
  requireUnique(addons.map((addon) => addon.id));
  return addons;
}

// Flavor option ids may repeat: the app does not check it.
function readFlavors(doc: DocMap): ItemFlavors | null {
  if (!isPresent(doc.flavors)) return null;
  const flavors = asDocMap(doc.flavors);

  const count = readInt(flavors, 'count');
  if (count < 1) throw new BadDoc('Flavor count below 1');
  const optionIds = readOptionalList(flavors, 'options').map((option) => {
    readNonEmptyString(option, 'name');
    return readNonEmptyString(option, 'id');
  });
  if (optionIds.length === 0) throw new BadDoc('Empty flavor options');
  return { count, optionIds };
}

function readDiscount(doc: DocMap): ItemDiscount | null {
  if (!isPresent(doc.discount)) return null;
  const discount = asDocMap(doc.discount);

  const percent = readInt(discount, 'percent');
  if (percent < DISCOUNT_PERCENT_MIN || percent > DISCOUNT_PERCENT_MAX) {
    throw new BadDoc('Discount percent out of 1-99');
  }
  return { percent, endsAt: toDate(discount.endsAt) };
}

function readSlot(slot: DocMap): MealSlotDoc {
  const fixed = readBool(slot, 'fixed');
  const defaultItemId = readNonEmptyString(slot, 'defaultItemId');
  const options = readOptionalList(slot, 'options').map(readOption);

  if (options.length === 0) throw new BadDoc('Empty slot options');
  if (fixed && options.length !== 1) throw new BadDoc('Fixed slot needs 1 option');
  requireUnique(options.map((option) => option.itemId));

  const defaultOption = options.find((option) => option.itemId === defaultItemId);
  if (defaultOption === undefined) throw new BadDoc('Default item not in options');
  if (defaultOption.priceDiff !== 0) throw new BadDoc('Default option priceDiff not 0');

  readNonEmptyString(slot, 'name');
  return { defaultItemId, options };
}

function readOption(option: DocMap): MealOptionDoc {
  const priceDiff = readInt(option, 'priceDiff');
  if (priceDiff < 0) throw new BadDoc('Negative priceDiff');
  return {
    itemId: readNonEmptyString(option, 'itemId'),
    sizeKey: isPresent(option.sizeKey) ? readSizeKey(option, 'sizeKey') : null,
    priceDiff,
  };
}

function readDoc<T>(data: unknown, read: (doc: DocMap) => T): T | null {
  try {
    return read(asDocMap(data));
  } catch (error) {
    if (error instanceof BadDoc) return null;
    throw error;
  }
}

// A Firestore Timestamp (anything with `toDate()`) as a valid Date.
function toDate(value: unknown): Date {
  if (!hasToDate(value)) throw new BadDoc('Not a timestamp');
  const date = value.toDate();
  if (!(date instanceof Date) || Number.isNaN(date.getTime())) throw new BadDoc('Not a date');
  return date;
}

function hasToDate(value: unknown): value is { toDate(): unknown } {
  return typeof value === 'object' && value !== null && typeof (value as DocMap).toDate === 'function';
}

// A whole number; `130.0` is the same number as `130` in JS. A fraction, NaN or Infinity throws.
function readInt(doc: DocMap, key: string): number {
  const value = doc[key];
  if (typeof value !== 'number' || !Number.isInteger(value)) throw new BadDoc(`Not a whole number: ${key}`);
  return value;
}

function readNonEmptyString(doc: DocMap, key: string): string {
  const value = doc[key];
  if (typeof value !== 'string' || value.trim() === '') throw new BadDoc(`Empty ${key}`);
  return value;
}

function readOptionalString(doc: DocMap, key: string): void {
  const value = doc[key];
  if (isPresent(value) && typeof value !== 'string') throw new BadDoc(`Not a string: ${key}`);
}

function readBool(doc: DocMap, key: string): boolean {
  const value = doc[key];
  if (typeof value !== 'boolean') throw new BadDoc(`Not a bool: ${key}`);
  return value;
}

function readSizeKey(doc: DocMap, key: string): SizeKey {
  const sizeKey = SIZE_KEYS.find((size) => size === doc[key]);
  if (sizeKey === undefined) throw new BadDoc(`Unknown size key: ${key}`);
  return sizeKey;
}

// A list of maps, or an empty list when the key is absent or null.
function readOptionalList(doc: DocMap, key: string): DocMap[] {
  const value = doc[key];
  if (!isPresent(value)) return [];
  if (!Array.isArray(value)) throw new BadDoc(`Not a list: ${key}`);
  return value.map(asDocMap);
}

function asDocMap(value: unknown): DocMap {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) throw new BadDoc('Not a map');
  return value as DocMap;
}

function requireUnique(values: string[]): void {
  if (new Set(values).size !== values.length) throw new BadDoc('Duplicate value');
}

// Present = neither absent nor null, as the app's `!= null`.
function isPresent(value: unknown): boolean {
  return value !== undefined && value !== null;
}
