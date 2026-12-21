// Lines of the order (plan checkout_payment/02 task 06, W17, W18): each billed request line and
// its priced line become the copy the order keeps. Names and photos come from the docs read for
// the bill, never from the request; the ids stay, for the cart again (03) and order again (E8).
// The caller compared first (task 07), so a line that is not billed, or a doc that is not there,
// is a programming error and throws.

import type { PricedLine } from '../cart/bill.js';
import type { ItemDoc, MealDoc } from '../cart/menu-docs.js';
import type { ItemLinePrice } from '../cart/price-item.js';
import type { MealLinePrice } from '../cart/price-meal.js';
import type { DocsById } from '../cart/read-cart.js';
import type { ItemLineInput, MealLineInput, NotedLineInput, SizeKey } from '../cart/request.js';

type Noted = Pick<NotedLineInput, 'note'>;

export interface OrderNamedId {
  id: string;
  name: string;
}

export interface OrderFlavor extends OrderNamedId {
  count: number;
}

export interface OrderMealPick {
  itemId: string;
  name: string;
  size: SizeKey | null;
}

// [size] is the size key: the docs have no size name, the app shows it from its texts.
export type OrderLine =
  | {
      type: 'item';
      itemId: string;
      name: string;
      imageUrl: string | null;
      size: SizeKey | null;
      addons: OrderNamedId[];
      flavors: OrderFlavor[];
      note: string | null;
      qty: number;
      unitPrice: number;
      offerSaving: number;
    }
  | {
      type: 'meal';
      mealId: string;
      name: string;
      imageUrl: string | null;
      picks: OrderMealPick[];
      note: string | null;
      qty: number;
      unitPrice: number;
    };

// [requestLines] and [pricedLines] in the same order, as readCart prices them.
export function orderLinesOf(
  requestLines: readonly NotedLineInput[],
  pricedLines: readonly PricedLine[],
  items: DocsById<ItemDoc>,
  meals: DocsById<MealDoc>,
): OrderLine[] {
  if (requestLines.length !== pricedLines.length) throw new Error('Lines and priced lines differ');
  return requestLines.map((line, index) => {
    const priced = pricedLines[index];
    if (priced.key === line.key) {
      if (line.type === 'item' && priced.type === 'item') return itemLine(line, priced.price, items);
      if (line.type === 'meal' && priced.type === 'meal') return mealLine(line, priced.price, meals, items);
    }
    throw new Error(`Line not priced: ${line.key}`);
  });
}

// Add-ons in the request order; flavors in the request order, one entry per flavor with its count.
function itemLine(line: ItemLineInput & Noted, price: ItemLinePrice, items: DocsById<ItemDoc>): OrderLine {
  const item = docOf(items, line.itemId);
  return {
    type: 'item',
    itemId: item.id,
    name: item.name,
    imageUrl: item.imageUrl,
    size: line.size,
    addons: line.addonIds.map((id) => named(item.addons, id)),
    flavors: Object.entries(line.flavors).map(([id, count]) => ({
      ...named(item.flavors?.options ?? [], id),
      count,
    })),
    note: line.note,
    qty: line.qty,
    unitPrice: billedUnitPrice(line.key, price),
    offerSaving: price.offerSaving,
  };
}

// Picks in the slot order, as sent; each name from its item doc.
function mealLine(
  line: MealLineInput & Noted,
  price: MealLinePrice,
  meals: DocsById<MealDoc>,
  items: DocsById<ItemDoc>,
): OrderLine {
  const meal = docOf(meals, line.mealId);
  return {
    type: 'meal',
    mealId: meal.id,
    name: meal.name,
    imageUrl: meal.imageUrl,
    picks: line.picks.map((pick) => ({
      itemId: pick.itemId,
      name: docOf(items, pick.itemId).name,
      size: pick.size,
    })),
    note: line.note,
    qty: line.qty,
    unitPrice: billedUnitPrice(line.key, price),
  };
}

// The live unit price of a billed line (bill.ts: ok or priceChanged).
function billedUnitPrice(key: string, price: ItemLinePrice | MealLinePrice): number {
  if (price.status !== 'ok' && price.status !== 'priceChanged') throw new Error(`Line not billed: ${key}`);
  return price.unitPrice;
}

function docOf<T>(docs: DocsById<T>, id: string): T {
  const doc = docs.get(id) ?? null;
  if (doc === null) throw new Error(`Doc not read: ${id}`);
  return doc;
}

// The first entry with [id]: flavor option ids may repeat in a doc.
function named(entries: readonly OrderNamedId[], id: string): OrderNamedId {
  const entry = entries.find((candidate) => candidate.id === id);
  if (entry === undefined) throw new Error(`Option not on the doc: ${id}`);
  return { id: entry.id, name: entry.name };
}
