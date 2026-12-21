// Item line price and status (plan cart/01 task 03, B1, B2, P1): one cart item line is checked
// against the live item and its category, with the app's rules
// (lib/features/menu/domain/utils/item_pricing.dart). Status, first match wins: removed →
// soldOut → priceChanged → ok. The app's `unitPrice` is only compared, never trusted.

import type { CategoryDoc, ItemDiscount, ItemDoc } from './menu-docs.js';
import type { ItemLineInput } from './request.js';

// `unitPrice` is the live price of one piece (a sold-out line keeps it); `offerSaving` is what
// the active discount takes off one piece, 0 without one.
export type ItemLinePrice =
  | { status: 'removed'; unitPrice: null; oldUnitPrice: null; offerSaving: 0 }
  | { status: 'ok' | 'soldOut'; unitPrice: number; oldUnitPrice: null; offerSaving: number }
  | { status: 'priceChanged'; unitPrice: number; oldUnitPrice: number; offerSaving: number };

const REMOVED = { status: 'removed', unitPrice: null, oldUnitPrice: null, offerSaving: 0 } as const;

export function priceItemLine(
  line: ItemLineInput,
  item: ItemDoc | null,
  category: CategoryDoc | null,
  now: Date,
): ItemLinePrice {
  if (item === null || !item.active || category === null || !category.active) return REMOVED;

  const base = basePrice(line, item);
  const addons = addonsPrice(line, item);
  if (base === null || addons === null || !flavorsMatch(line, item)) return REMOVED;

  const discount = activeDiscount(item, now);
  const discounted = discount === null ? base : discountedPrice(base, discount.percent);
  const unitPrice = discounted + addons;
  const offerSaving = base - discounted;

  if (item.soldOut || isSizeSoldOut(line, item)) {
    return { status: 'soldOut', unitPrice, oldUnitPrice: null, offerSaving };
  }
  if (unitPrice !== line.unitPrice) {
    return { status: 'priceChanged', unitPrice, oldUnitPrice: line.unitPrice, offerSaving };
  }
  return { status: 'ok', unitPrice, oldUnitPrice: null, offerSaving };
}

// The fixed price, or the chosen size's price; null when the size does not fit the item.
function basePrice(line: ItemLineInput, item: ItemDoc): number | null {
  if (item.price !== null) return line.size === null ? item.price : null;
  return item.sizes.find((size) => size.key === line.size)?.price ?? null;
}

// The sum of the chosen add-ons at full price; null when one is no longer on the item.
function addonsPrice(line: ItemLineInput, item: ItemDoc): number | null {
  let sum = 0;
  for (const id of line.addonIds) {
    const addon = item.addons.find((candidate) => candidate.id === id);
    if (addon === undefined) return null;
    sum += addon.price;
  }
  return sum;
}

// Every flavor is on the item and they add up to its count exactly; none for an item without flavors.
function flavorsMatch(line: ItemLineInput, item: ItemDoc): boolean {
  const entries = Object.entries(line.flavors);
  if (item.flavors === null) return entries.length === 0;
  const { count, options } = item.flavors;
  const total = entries.reduce((sum, [, flavorCount]) => sum + flavorCount, 0);
  return entries.every(([id]) => options.some((option) => option.id === id)) && total === count;
}

// The discount while `now` is before its end, else null.
function activeDiscount(item: ItemDoc, now: Date): ItemDiscount | null {
  const discount = item.discount;
  return discount !== null && now.getTime() < discount.endsAt.getTime() ? discount : null;
}

// [price] after [percent] off, rounded down to a whole pound, as the app's `~/` (menu E1).
function discountedPrice(price: number, percent: number): number {
  return Math.trunc((price * (100 - percent)) / 100);
}

function isSizeSoldOut(line: ItemLineInput, item: ItemDoc): boolean {
  return item.sizes.some((size) => size.key === line.size && size.soldOut);
}
