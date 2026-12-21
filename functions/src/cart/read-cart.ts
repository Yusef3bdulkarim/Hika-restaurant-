// Cart reader (plan cart/01 task 09, B11, B13; area: plan address/01 task 05; one reader: plan
// checkout_payment/02 task 04): reads the docs the cart names and joins the pure parts: price
// every line, check the code on the billed subtotal, build the bill. `previewCart` reads with
// the database, `placeOrder` with its transaction, so both price a cart with the same code.

import {
  type DocumentData,
  type DocumentSnapshot,
  type Firestore,
  getFirestore,
  type QuerySnapshot,
  Transaction,
} from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/https';

import { type DeliveryArea, readDeliveryArea } from '../core/delivery-area.js';
import { type Bill, type BillInput, buildBill, billedSubtotal, type PricedLine } from './bill.js';
import { readBalance, readFreeDelivery, readLoyalty } from './config-docs.js';
import { type CategoryDoc, type ItemDoc, type MealDoc, readCategory, readItem, readMeal } from './menu-docs.js';
import { priceItemLine } from './price-item.js';
import { priceMealLine, resolveMeal } from './price-meal.js';
import { type CodeCheck, checkCode, normalizeCode } from './promo.js';
import type { CartRequest } from './request.js';

// The database, or a transaction: both read docs with one `getAll`.
export type CartReader = Firestore | Transaction;

// A null value is a bad doc, a missing key a missing doc (the shape resolveMeal takes).
export type DocsById<T> = Map<string, T | null>;

export interface CartRead {
  // `users/{uid}`, which exists.
  user: DocumentData;
  // `config/app` as read; its free delivery part is checked.
  app: unknown;
  bill: Bill;
  lines: PricedLine[];
  // The line items and the meal option items.
  items: DocsById<ItemDoc>;
  meals: DocsById<MealDoc>;
  // The chosen area; null when none was sent or its doc is missing or bad.
  area: DeliveryArea | null;
}

type Snapshots = Map<string, DocumentSnapshot>;

// A code with a valid shape and the two docs read for it.
interface CodeRead {
  code: string;
  docPath: string;
  redemptionPath: string;
}

const ITEMS = 'menu_items';
const MEALS = 'combos';
const CATEGORIES = 'menu_categories';
const AREAS = 'delivery_areas';

export async function readCart(reader: CartReader, uid: string, cart: CartRequest, now: Date): Promise<CartRead> {
  const db = getFirestore();
  const code = cart.promoCode === null ? null : normalizeCode(cart.promoCode);
  const codeRead: CodeRead | null =
    code === null
      ? null
      : { code, docPath: `promo_codes/${code}`, redemptionPath: `promo_redemptions/${uid}_${code}` };
  const itemIds = unique(cart.lines.flatMap((line) => (line.type === 'item' ? [line.itemId] : [])));
  const mealIds = unique(cart.lines.flatMap((line) => (line.type === 'meal' ? [line.mealId] : [])));

  // Round 1 (B11): the user, the configs, the line items and meals, the code and its redemption,
  // the chosen area.
  const userPath = `users/${uid}`;
  const first = await readDocs(reader, db, [
    userPath,
    'config/app',
    'config/loyalty',
    ...itemIds.map((id) => `${ITEMS}/${id}`),
    ...mealIds.map((id) => `${MEALS}/${id}`),
    ...(codeRead === null ? [] : [codeRead.docPath, codeRead.redemptionPath]),
    ...(cart.areaId === null ? [] : [`${AREAS}/${cart.areaId}`]),
  ]);

  const user = snapshot(first, userPath).data();
  if (user === undefined) {
    throw new HttpsError('failed-precondition', 'Complete your profile first.');
  }
  const balance = readBalance(user);
  const loyalty = readLoyalty(snapshot(first, 'config/loyalty').data());
  const app = snapshot(first, 'config/app').data();
  const freeDelivery = readFreeDelivery(app);

  const items = readById(first, ITEMS, itemIds, readItem);
  const meals = readById(first, MEALS, mealIds, readMeal);

  // Round 2 (B11): the meal option items not read yet, and the categories. An option item's
  // category is only known once the item is read, so the categories come from one read of
  // the (small) category collection, never a scan of `menu_items`.
  const optionItemIds = unique(
    [...meals.values()].flatMap((meal) =>
      meal === null || !meal.active
        ? []
        : meal.slots.flatMap((slot) => slot.options.map((option) => option.itemId)),
    ),
  ).filter((id) => !itemIds.includes(id));
  const [second, categorySnaps] = await Promise.all([
    readDocs(reader, db, optionItemIds.map((id) => `${ITEMS}/${id}`)),
    readCategories(reader, db),
  ]);
  for (const [id, item] of readById(second, ITEMS, optionItemIds, readItem)) items.set(id, item);
  const categories: DocsById<CategoryDoc> = new Map(
    categorySnaps.docs.map((doc) => [doc.id, readCategory(doc.id, doc.data())]),
  );

  const lines = cart.lines.map((line): PricedLine => {
    if (line.type === 'item') {
      const item = items.get(line.itemId) ?? null;
      const category = item === null ? null : (categories.get(item.categoryId) ?? null);
      return { key: line.key, qty: line.qty, type: 'item', price: priceItemLine(line, item, category, now) };
    }
    const meal = resolveMeal(meals.get(line.mealId) ?? null, items, categories);
    return { key: line.key, qty: line.qty, type: 'meal', price: priceMealLine(line, meal) };
  });

  const delivery = deliveryInput(cart.areaId, first);
  const bill = buildBill({
    lines,
    code: codeResult(cart.promoCode, codeRead, first, billedSubtotal(lines), now),
    freeDelivery,
    loyalty,
    balance,
    useBalance: cart.useBalance,
    delivery,
  });
  return { user, app, bill, lines, items, meals, area: delivery?.area ?? null };
}

// No code sent → null · a bad shape → notFound with no read (B4) · else the check.
function codeResult(
  sent: string | null,
  codeRead: CodeRead | null,
  snaps: Snapshots,
  subtotal: number,
  now: Date,
): CodeCheck | null {
  if (sent === null) return null;
  if (codeRead === null) return { code: sent.trim(), state: 'notFound' };
  return checkCode({
    code: codeRead.code,
    doc: snapshot(snaps, codeRead.docPath).data(),
    redeemed: snapshot(snaps, codeRead.redemptionPath).exists,
    subtotal,
    now,
  });
}

// No area sent → null · a missing or a bad doc → a null area, which the bill shows as missing (G1).
function deliveryInput(areaId: string | null, snaps: Snapshots): BillInput['delivery'] {
  if (areaId === null) return null;
  return { areaId, area: readDeliveryArea(areaId, snapshot(snaps, `${AREAS}/${areaId}`).data()) };
}

// One `getAll` for the paths (none when empty), keyed by path.
async function readDocs(reader: CartReader, db: Firestore, paths: string[]): Promise<Snapshots> {
  if (paths.length === 0) return new Map();
  const snaps = await reader.getAll(...paths.map((path) => db.doc(path)));
  return new Map(snaps.map((snap) => [snap.ref.path, snap]));
}

// A transaction reads a query with its own `get`, the database through the query.
function readCategories(reader: CartReader, db: Firestore): Promise<QuerySnapshot> {
  const query = db.collection(CATEGORIES);
  return reader instanceof Transaction ? reader.get(query) : query.get();
}

function snapshot(snaps: Snapshots, path: string): DocumentSnapshot {
  const snap = snaps.get(path);
  if (snap === undefined) throw new Error(`Doc not read: ${path}`);
  return snap;
}

// The docs that exist, read with [read] (null = bad doc); a missing doc gets no key.
function readById<T extends ItemDoc | MealDoc>(
  snaps: Snapshots,
  collection: string,
  ids: string[],
  read: (id: string, data: unknown) => T | null,
): DocsById<T> {
  const docs: DocsById<T> = new Map();
  for (const id of ids) {
    const snap = snapshot(snaps, `${collection}/${id}`);
    if (snap.exists) docs.set(id, read(id, snap.data()));
  }
  return docs;
}

function unique(values: string[]): string[] {
  return [...new Set(values)];
}
