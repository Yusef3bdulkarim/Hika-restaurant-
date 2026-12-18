// Bill (plan cart/01 task 07, B3, B5-B9): the priced lines, the code result, the configs and the
// user's balance give the full `previewCart` response. Every field is always there (null, never
// absent) and the lines keep the request order.

import type { FreeDelivery, Loyalty } from './config-docs.js';
import type { ItemLinePrice } from './price-item.js';
import type { MealLinePrice } from './price-meal.js';
import type { CodeCheck } from './promo.js';

// One request line with its priced result, from priceItemLine or priceMealLine.
export type PricedLine =
  | { key: string; qty: number; type: 'item'; price: ItemLinePrice }
  | { key: string; qty: number; type: 'meal'; price: MealLinePrice };

export interface BillInput {
  lines: readonly PricedLine[];
  // Null when no code was sent.
  code: CodeCheck | null;
  freeDelivery: FreeDelivery | null;
  loyalty: Loyalty;
  balance: number;
  useBalance: boolean;
}

export type LineStatus = 'ok' | 'priceChanged' | 'soldOut' | 'mealPartOut' | 'removed';

export interface BillLine {
  key: string;
  status: LineStatus;
  unitPrice: number | null;
  oldUnitPrice: number | null;
  outItemId: string | null;
}

// CodeCheck with `endsAt` as an ISO 8601 string.
export type BillCode =
  | { code: string; state: 'applied'; discount: number }
  | { code: string; state: 'belowMin'; minOrder: number; left: number }
  | { code: string; state: 'notFound' }
  | { code: string; state: 'expired'; endsAt: string }
  | { code: string; state: 'used' };

export interface Bill {
  lines: BillLine[];
  subtotal: number;
  code: BillCode | null;
  freeDelivery: { minOrder: number; left: number } | null;
  balance: { available: number; minUse: number; applied: number; left: number } | null;
  points: { points: number; value: number } | null;
  deliveryFee: null;
  savings: number;
  total: number;
}

// Σ live unit price × qty of the `ok` and `priceChanged` lines (B3). Exported for the handler,
// which needs the subtotal for the code check before the bill.
export function billedSubtotal(lines: readonly PricedLine[]): number {
  return lines.reduce((sum, line) => sum + billedUnitPrice(line) * line.qty, 0);
}

export function buildBill({ lines, code, freeDelivery, loyalty, balance, useBalance }: BillInput): Bill {
  const subtotal = billedSubtotal(lines);
  const discount = code?.state === 'applied' ? code.discount : 0;
  // checkCode never gives more than the subtotal; the floor keeps the balance math safe anyway.
  const afterCode = Math.max(0, subtotal - discount);
  const balanceBill = balanceOf(balance, loyalty.minBalanceUse, useBalance, afterCode);

  return {
    lines: lines.map(billLine),
    subtotal,
    code: code === null ? null : billCode(code),
    freeDelivery:
      freeDelivery === null
        ? null
        : { minOrder: freeDelivery.minOrder, left: Math.max(0, freeDelivery.minOrder - afterCode) },
    balance: balanceBill,
    points: pointsOf(subtotal, loyalty),
    deliveryFee: null,
    savings: discount + offerSavings(lines),
    total: Math.max(0, afterCode - (balanceBill?.applied ?? 0)),
  };
}

function isBilled(line: PricedLine): boolean {
  return line.price.status === 'ok' || line.price.status === 'priceChanged';
}

function billedUnitPrice({ price }: PricedLine): number {
  return price.status === 'ok' || price.status === 'priceChanged' ? price.unitPrice : 0;
}

function billLine(line: PricedLine): BillLine {
  const { status, unitPrice, oldUnitPrice } = line.price;
  const outItemId = line.type === 'meal' ? line.price.outItemId : null;
  return { key: line.key, status, unitPrice, oldUnitPrice, outItemId };
}

function billCode(code: CodeCheck): BillCode {
  switch (code.state) {
    case 'applied':
      return { code: code.code, state: 'applied', discount: code.discount };
    case 'belowMin':
      return { code: code.code, state: 'belowMin', minOrder: code.minOrder, left: code.left };
    case 'notFound':
      return { code: code.code, state: 'notFound' };
    case 'expired':
      return { code: code.code, state: 'expired', endsAt: code.endsAt.toISOString() };
    case 'used':
      return { code: code.code, state: 'used' };
  }
}

// B6: none when the user has no balance; used only when switched on and at least the minimum,
// never more than the items after the code.
function balanceOf(available: number, minUse: number, useBalance: boolean, afterCode: number): Bill['balance'] {
  if (available === 0) return null;
  const applied = useBalance && available >= minUse ? Math.min(available, afterCode) : 0;
  return { available, minUse, applied, left: available - applied };
}

// B7: the bronze rate on the subtotal before the code, rounded down to a whole pound.
function pointsOf(subtotal: number, loyalty: Loyalty): Bill['points'] {
  if (loyalty.pointsPaused) return null;
  const value = Math.floor((subtotal * loyalty.bronzeRate) / 100);
  return value === 0 ? null : { points: value * loyalty.pointsPerPound, value };
}

// B8: item offer savings of the billed item lines; a meal adds nothing.
function offerSavings(lines: readonly PricedLine[]): number {
  return lines.reduce(
    (sum, line) => (line.type === 'item' && isBilled(line) ? sum + line.price.offerSaving * line.qty : sum),
    0,
  );
}
