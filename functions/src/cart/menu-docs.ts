// Menu doc readers (plan cart/01 task 02): raw `menu_categories`, `menu_items` and `combos`
// docs become typed shapes with the app's rules (B12: lib/features/menu/data/models/), or
// null for a bad doc, which the app leaves out. Fields that neither the pricing nor the order
// copy (checkout_payment/02 W17) uses are checked but not kept, so a doc the app drops is
// dropped here too. The app only sees docs with `active == true` (its query); the server
// reads by id, so `active` is a required bool here and the pricing decides. Meal options are
// not resolved against items here (price-meal).

import {
  asDocMap,
  BadDoc,
  type DocMap,
  isPresent,
  readBool,
  readDoc,
  readInt,
  readNonEmptyString,
  toDate,
} from '../core/doc-fields.js';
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
  name: string;
  price: number;
}

export interface FlavorOption {
  id: string;
  name: string;
}

export interface ItemFlavors {
  count: number;
  options: FlavorOption[];
}

export interface ItemDiscount {
  percent: number;
  endsAt: Date;
}

// Exactly one of `price` (fixed) or `sizes` (1-3, unique keys): a fixed-price item has no sizes.
export interface ItemDoc {
  id: string;
  name: string;
  imageUrl: string | null;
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
  name: string;
  imageUrl: string | null;
  active: boolean;
  price: number;
  soldOut: boolean;
  slots: MealSlotDoc[];
}

const SIZE_KEYS: readonly SizeKey[] = ['small', 'medium', 'large'];
const DISCOUNT_PERCENT_MIN = 1;
const DISCOUNT_PERCENT_MAX = 99;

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

    readOptionalString(doc, 'description');
    readBool(doc, 'isBestSeller');
    readBool(doc, 'isNew');
    readInt(doc, 'order');
    return {
      id,
      name: readNonEmptyString(doc, 'name'),
      imageUrl: readOptionalString(doc, 'imageUrl'),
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

    readInt(doc, 'order');
    return {
      id,
      name: readNonEmptyString(doc, 'name'),
      imageUrl: readOptionalString(doc, 'imageUrl'),
      active: readBool(doc, 'active'),
      price,
      soldOut: readBool(doc, 'soldOut'),
      slots,
    };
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
  const addons = readOptionalList(doc, 'addons').map((addon) => ({
    id: readNonEmptyString(addon, 'id'),
    name: readNonEmptyString(addon, 'name'),
    price: readInt(addon, 'price'),
  }));
  requireUnique(addons.map((addon) => addon.id));
  return addons;
}

// Flavor option ids may repeat: the app does not check it.
function readFlavors(doc: DocMap): ItemFlavors | null {
  if (!isPresent(doc.flavors)) return null;
  const flavors = asDocMap(doc.flavors);

  const count = readInt(flavors, 'count');
  if (count < 1) throw new BadDoc('Flavor count below 1');
  const options = readOptionalList(flavors, 'options').map((option) => ({
    id: readNonEmptyString(option, 'id'),
    name: readNonEmptyString(option, 'name'),
  }));
  if (options.length === 0) throw new BadDoc('Empty flavor options');
  return { count, options };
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

// A string, or null when the key is absent, null or blank; any other type throws.
function readOptionalString(doc: DocMap, key: string): string | null {
  const value = doc[key];
  if (!isPresent(value)) return null;
  if (typeof value !== 'string') throw new BadDoc(`Not a string: ${key}`);
  return value.trim() === '' ? null : value;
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

function requireUnique(values: string[]): void {
  if (new Set(values).size !== values.length) throw new BadDoc('Duplicate value');
}
