// Meal line price and status (plan cart/01 task 04, B1, B2, B12, menu M1): one cart meal line is
// checked against the live meal, with the app's rules. Options resolve against the items as the
// app's menu mapper does (lib/features/menu/data/mappers/menu_mapper.dart), and "out" is the
// app's `MealDisplay.isOut` / `MealOptionDisplay.isOut` (lib/features/menu/domain/utils/
// meal_display.dart). Status, first match wins: removed → soldOut → mealPartOut → priceChanged →
// ok. Price = meal price + Σ pick priceDiff, no item discount (meal_pricing.dart). The app's
// `unitPrice` is only compared, never trusted.

import type { CategoryDoc, ItemDoc, MealDoc, MealOptionDoc } from './menu-docs.js';
import type { MealLineInput, SizeKey } from './request.js';

// An option whose item is on the menu; `out` when its item or its size is sold out.
export interface ResolvedMealOption {
  itemId: string;
  sizeKey: SizeKey | null;
  priceDiff: number;
  out: boolean;
}

// The options left after the dropped ones, in data order (never empty: the default is kept).
export interface ResolvedMealSlot {
  options: ResolvedMealOption[];
}

export interface ResolvedMeal {
  price: number;
  soldOut: boolean;
  slots: ResolvedMealSlot[];
}

// `unitPrice` is the live price of one meal (a sold-out or part-out line keeps it).
export type MealLinePrice =
  | { status: 'removed'; unitPrice: null; oldUnitPrice: null; outItemId: null }
  | { status: 'ok' | 'soldOut'; unitPrice: number; oldUnitPrice: null; outItemId: null }
  | { status: 'mealPartOut'; unitPrice: number; oldUnitPrice: null; outItemId: string }
  | { status: 'priceChanged'; unitPrice: number; oldUnitPrice: number; outItemId: null };

const REMOVED = { status: 'removed', unitPrice: null, oldUnitPrice: null, outItemId: null } as const;

// The meal as the app sees it, or null when the app leaves it out: the meal is missing or
// inactive, or a slot loses its default option (an emptied slot included). [items] and
// [categories] hold the docs read by id: a null value is a bad doc, a missing key a missing doc.
export function resolveMeal(
  meal: MealDoc | null,
  items: ReadonlyMap<string, ItemDoc | null>,
  categories: ReadonlyMap<string, CategoryDoc | null>,
): ResolvedMeal | null {
  if (meal === null || !meal.active) return null;

  const slots: ResolvedMealSlot[] = [];
  for (const slot of meal.slots) {
    const options: ResolvedMealOption[] = [];
    let hasDefault = false;
    for (const optionDoc of slot.options) {
      const option = resolveOption(optionDoc, items, categories);
      if (option === null) continue;
      options.push(option);
      if (optionDoc.itemId === slot.defaultItemId) hasDefault = true;
    }
    if (!hasDefault) return null;
    slots.push({ options });
  }
  return { price: meal.price, soldOut: meal.soldOut, slots };
}

export function priceMealLine(line: MealLineInput, meal: ResolvedMeal | null): MealLinePrice {
  if (meal === null) return REMOVED;

  const picked = pickedOptions(line, meal);
  if (picked === null) return REMOVED;

  const unitPrice = picked.reduce((sum, option) => sum + option.priceDiff, meal.price);

  if (isMealOut(meal)) return { status: 'soldOut', unitPrice, oldUnitPrice: null, outItemId: null };
  const outPick = picked.find((option) => option.out);
  if (outPick !== undefined) {
    return { status: 'mealPartOut', unitPrice, oldUnitPrice: null, outItemId: outPick.itemId };
  }
  if (unitPrice !== line.unitPrice) {
    return { status: 'priceChanged', unitPrice, oldUnitPrice: line.unitPrice, outItemId: null };
  }
  return { status: 'ok', unitPrice, oldUnitPrice: null, outItemId: null };
}

// Null when the item is not on the menu (missing, bad doc, inactive, or its category missing, bad
// or inactive), or the size does not match it: a sized item needs one of its sizes, a
// fixed-price item needs none.
function resolveOption(
  option: MealOptionDoc,
  items: ReadonlyMap<string, ItemDoc | null>,
  categories: ReadonlyMap<string, CategoryDoc | null>,
): ResolvedMealOption | null {
  const item = items.get(option.itemId) ?? null;
  if (item === null || !item.active) return null;
  const category = categories.get(item.categoryId) ?? null;
  if (category === null || !category.active) return null;

  const { itemId, sizeKey, priceDiff } = option;
  if (item.price !== null) {
    return sizeKey === null ? { itemId, sizeKey, priceDiff, out: item.soldOut } : null;
  }
  const size = item.sizes.find((candidate) => candidate.key === sizeKey);
  if (size === undefined) return null;
  return { itemId, sizeKey, priceDiff, out: item.soldOut || size.soldOut };
}

// The option of each pick, one per slot in slot order (matched by item and size); null when the
// picks do not fit the meal (P1).
function pickedOptions(line: MealLineInput, meal: ResolvedMeal): ResolvedMealOption[] | null {
  if (line.picks.length !== meal.slots.length) return null;
  const picked: ResolvedMealOption[] = [];
  for (const [index, slot] of meal.slots.entries()) {
    const pick = line.picks[index];
    const option = slot.options.find(
      (candidate) => candidate.itemId === pick.itemId && candidate.sizeKey === pick.size,
    );
    if (option === undefined) return null;
    picked.push(option);
  }
  return picked;
}

// The app's `Meal.isOut` (menu M1): the flag, or a slot with no free option left that is not out.
function isMealOut(meal: ResolvedMeal): boolean {
  return (
    meal.soldOut ||
    meal.slots.some((slot) => !slot.options.some((option) => !option.out && option.priceDiff === 0))
  );
}
