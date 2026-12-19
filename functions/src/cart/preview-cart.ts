// previewCart (plan cart/01 task 09, B10, B11, B13; area: plan address/01 task 05): reads the
// docs the cart names and joins the pure parts: price every line, check the code on the billed
// subtotal, build the bill. The only cart file that reads Firestore. Logs hold the uid and an
// error code only.

import { type DocumentSnapshot, type Firestore, getFirestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/https';

import { readDeliveryArea } from '../core/delivery-area.js';
import { toHttpsError } from '../core/errors.js';
import { type Bill, type BillInput, buildBill, billedSubtotal, type PricedLine } from './bill.js';
import { readBalance, readFreeDelivery, readLoyalty } from './config-docs.js';
import { type CategoryDoc, type ItemDoc, type MealDoc, readCategory, readItem, readMeal } from './menu-docs.js';
import { priceItemLine } from './price-item.js';
import { priceMealLine, resolveMeal } from './price-meal.js';
import { type CodeCheck, checkCode, normalizeCode } from './promo.js';
import { type CartRequest, parseCartRequest } from './request.js';

// The part of the callable's `request.auth` this handler reads. `AuthData` fits it.
export interface CartCaller {
  uid: string;
}

// A null value is a bad doc, a missing key a missing doc (the shape resolveMeal takes).
type DocsById<T> = Map<string, T | null>;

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

export async function handlePreviewCart(
  data: unknown,
  auth: CartCaller | undefined,
  now: Date = new Date(),
): Promise<Bill> {
  if (auth === undefined) {
    throw new HttpsError('unauthenticated', 'Sign in first.');
  }
  // No details: the app never sends a bad cart, so it is a bug or a script (B10).
  const parsed = parseCartRequest(data);
  if (!parsed.ok) {
    throw new HttpsError('invalid-argument', 'Invalid cart.');
  }

  const { uid } = auth;
  try {
    return await previewCart(getFirestore(), uid, parsed.value, now);
  } catch (error) {
    throw toHttpsError(error, { fn: 'previewCart', uid });
  }
}

async function previewCart(db: Firestore, uid: string, cart: CartRequest, now: Date): Promise<Bill> {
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
  const first = await readDocs(db, [
    userPath,
    'config/app',
    'config/loyalty',
    ...itemIds.map((id) => `${ITEMS}/${id}`),
    ...mealIds.map((id) => `${MEALS}/${id}`),
    ...(codeRead === null ? [] : [codeRead.docPath, codeRead.redemptionPath]),
    ...(cart.areaId === null ? [] : [`${AREAS}/${cart.areaId}`]),
  ]);

  const user = snapshot(first, userPath);
  if (!user.exists) {
    throw new HttpsError('failed-precondition', 'Complete your profile first.');
  }
  const balance = readBalance(user.data());
  const loyalty = readLoyalty(snapshot(first, 'config/loyalty').data());
  const freeDelivery = readFreeDelivery(snapshot(first, 'config/app').data());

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
    readDocs(db, optionItemIds.map((id) => `${ITEMS}/${id}`)),
    db.collection(CATEGORIES).get(),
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

  return buildBill({
    lines,
    code: codeResult(cart.promoCode, codeRead, first, billedSubtotal(lines), now),
    freeDelivery,
    loyalty,
    balance,
    useBalance: cart.useBalance,
    delivery: deliveryInput(cart.areaId, first),
  });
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
async function readDocs(db: Firestore, paths: string[]): Promise<Snapshots> {
  if (paths.length === 0) return new Map();
  const snaps = await db.getAll(...paths.map((path) => db.doc(path)));
  return new Map(snaps.map((snap) => [snap.ref.path, snap]));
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
