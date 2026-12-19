// Payload check for previewCart (plan cart/01 task 01; areaId: plan address/01 task 05): the
// unknown payload becomes a typed cart request, or it is refused as a whole. Every listed key is
// required, since a missing key fails its value check (promoCode and areaId may be absent =
// null); unknown keys are refused.
// Codes and strings are kept as sent: normalizing is the code check's job.
// Lengths are UTF-16 units (String.length).

import { asRecord, hasOnlyKeys, isDocId } from '../core/payload.js';

export type SizeKey = 'small' | 'medium' | 'large';

export interface ItemLineInput {
  key: string;
  type: 'item';
  itemId: string;
  size: SizeKey | null;
  addonIds: string[];
  flavors: Record<string, number>;
  qty: number;
  unitPrice: number;
}

export interface MealPickInput {
  itemId: string;
  size: SizeKey | null;
}

export interface MealLineInput {
  key: string;
  type: 'meal';
  mealId: string;
  picks: MealPickInput[];
  qty: number;
  unitPrice: number;
}

export interface CartRequest {
  lines: (ItemLineInput | MealLineInput)[];
  promoCode: string | null;
  useBalance: boolean;
  areaId: string | null;
}

export type CartRequestResult = { ok: true; value: CartRequest } | { ok: false };

const LINES_MAX = 50;
const KEY_MAX = 1000;
const QTY_MAX = 20;
const UNIT_PRICE_MAX = 100_000;
const ADDONS_MAX = 20;
const FLAVORS_MAX = 10;
const FLAVOR_COUNT_MAX = 20;
const PICKS_MAX = 10;
const PROMO_CODE_MAX = 30;
const SIZES: readonly SizeKey[] = ['small', 'medium', 'large'];

const PAYLOAD_KEYS = ['lines', 'promoCode', 'useBalance', 'areaId'];
const ITEM_LINE_KEYS = ['key', 'type', 'itemId', 'size', 'addonIds', 'flavors', 'qty', 'unitPrice'];
const MEAL_LINE_KEYS = ['key', 'type', 'mealId', 'picks', 'qty', 'unitPrice'];
const PICK_KEYS = ['itemId', 'size'];

const REFUSED = { ok: false } as const;

export function parseCartRequest(data: unknown): CartRequestResult {
  const payload = asRecord(data);
  if (payload === null || !hasOnlyKeys(payload, PAYLOAD_KEYS)) return REFUSED;

  const lines = parseLines(payload.lines);
  const promoCode = parsePromoCode(payload);
  const areaId = parseAreaId(payload);
  if (
    lines === null ||
    promoCode === undefined ||
    typeof payload.useBalance !== 'boolean' ||
    areaId === undefined
  ) {
    return REFUSED;
  }
  return { ok: true, value: { lines, promoCode, useBalance: payload.useBalance, areaId } };
}

function parseLines(value: unknown): (ItemLineInput | MealLineInput)[] | null {
  if (!Array.isArray(value) || value.length < 1 || value.length > LINES_MAX) return null;
  const lines: (ItemLineInput | MealLineInput)[] = [];
  const keys = new Set<string>();
  for (const raw of value) {
    const line = parseLine(raw);
    if (line === null || keys.has(line.key)) return null;
    keys.add(line.key);
    lines.push(line);
  }
  return lines;
}

function parseLine(value: unknown): ItemLineInput | MealLineInput | null {
  const line = asRecord(value);
  if (line === null) return null;
  switch (line.type) {
    case 'item':
      return parseItemLine(line);
    case 'meal':
      return parseMealLine(line);
    default:
      return null;
  }
}

function parseItemLine(line: Record<string, unknown>): ItemLineInput | null {
  if (!hasOnlyKeys(line, ITEM_LINE_KEYS)) return null;
  const { key, itemId, qty, unitPrice } = line;
  const size = parseSize(line.size);
  const addonIds = parseAddonIds(line.addonIds);
  const flavors = parseFlavors(line.flavors);
  if (
    !isKey(key) ||
    !isDocId(itemId) ||
    size === undefined ||
    addonIds === null ||
    flavors === null ||
    !isQty(qty) ||
    !isUnitPrice(unitPrice)
  ) {
    return null;
  }
  return { key, type: 'item', itemId, size, addonIds, flavors, qty, unitPrice };
}

function parseMealLine(line: Record<string, unknown>): MealLineInput | null {
  if (!hasOnlyKeys(line, MEAL_LINE_KEYS)) return null;
  const { key, mealId, qty, unitPrice } = line;
  const picks = parsePicks(line.picks);
  if (!isKey(key) || !isDocId(mealId) || picks === null || !isQty(qty) || !isUnitPrice(unitPrice)) {
    return null;
  }
  return { key, type: 'meal', mealId, picks, qty, unitPrice };
}

function parsePicks(value: unknown): MealPickInput[] | null {
  if (!Array.isArray(value) || value.length < 1 || value.length > PICKS_MAX) return null;
  const picks: MealPickInput[] = [];
  for (const raw of value) {
    const pick = asRecord(raw);
    if (pick === null || !hasOnlyKeys(pick, PICK_KEYS)) return null;
    const size = parseSize(pick.size);
    if (!isDocId(pick.itemId) || size === undefined) return null;
    picks.push({ itemId: pick.itemId, size });
  }
  return picks;
}

function parseAddonIds(value: unknown): string[] | null {
  if (!Array.isArray(value) || value.length > ADDONS_MAX) return null;
  const ids: string[] = [];
  for (const id of value) {
    if (!isDocId(id) || ids.includes(id)) return null;
    ids.push(id);
  }
  return ids;
}

function parseFlavors(value: unknown): Record<string, number> | null {
  const flavors = asRecord(value);
  if (flavors === null) return null;
  const entries = Object.entries(flavors);
  if (entries.length > FLAVORS_MAX) return null;
  const valid = entries.every(([id, count]) => isDocId(id) && isIntInRange(count, 1, FLAVOR_COUNT_MAX));
  // fromEntries defines own properties, so an id like `__proto__` stays a plain key.
  return valid ? Object.fromEntries(entries) as Record<string, number> : null;
}

// undefined = refused; null = no size.
function parseSize(value: unknown): SizeKey | null | undefined {
  if (value === null) return null;
  return SIZES.find((size) => size === value);
}

// undefined = refused; absent or null = no code.
function parsePromoCode(payload: Record<string, unknown>): string | null | undefined {
  const code = payload.promoCode;
  if (code === undefined || code === null) return null;
  if (typeof code !== 'string' || code.length < 1 || code.length > PROMO_CODE_MAX) return undefined;
  return code;
}

// undefined = refused; absent or null = no area.
function parseAreaId(payload: Record<string, unknown>): string | null | undefined {
  const { areaId } = payload;
  if (areaId === undefined || areaId === null) return null;
  return isDocId(areaId) ? areaId : undefined;
}

function isKey(value: unknown): value is string {
  return typeof value === 'string' && value.length >= 1 && value.length <= KEY_MAX;
}

function isQty(value: unknown): value is number {
  return isIntInRange(value, 1, QTY_MAX);
}

function isUnitPrice(value: unknown): value is number {
  return isIntInRange(value, 0, UNIT_PRICE_MAX);
}

function isIntInRange(value: unknown, min: number, max: number): value is number {
  return typeof value === 'number' && Number.isInteger(value) && value >= min && value <= max;
}
