# Cart / 05 — Edit from cart

_Status: **approved** · 2026-12-18 · P1-P3 = (a) · assumptions E1-E13 confirmed (user)._

- **Goal:** a line in the cart opens its item or meal page filled with its choices, «حفظ التعديل» puts the changed line
  back, and a line with a sold-out part or size can be fixed from its alert.
- **Branch:** `feat/cart-edit` (from `develop`, after `cart/04` is merged)
- **API:** none new. `CartLineReplaced` (02) · `WatchMenu`. The cart prices itself again when it is back on screen (03 S2)
- **Design:** `M4-12-Edit` · `M4-13-Edit` · `M4-13-Sheet` · `M5-15-Cart` (`noarea`, `alerts`)
- **Out of scope:** cross-sell (06) · area (E6) · the note on the cart line (03 S10) · a new status for a choice that
  left the menu (01 P1) · any `functions/` change
- **Decision points for the user:** resolved (P1-P3)

## Decisions (user, 2026-12-18: all = (a))

- **P1 Only the line's size is sold out.** The server says `soldOut` for the whole item, so 03 shows «نفد هذا الصنف
  اليوم» + «إزالة», even when the other sizes are there. (a) like the meal alert: «نفد الحجم الكبير اليوم ولن يحسب
  الصنف في الطلب» + «تغيير الحجم» + «إزالة» · «تغيير الحجم» opens the edit page with an available size picked and a notice
  over the sizes, in the look of the meal one: «نفد الحجم الكبير فاخترنا الحجم المتوسط بدلا منه» · (b) as 03: only
  «إزالة», the customer adds the item again. **My pick: (a)**: the order is saved with one tap. The app knows it from the
  live menu, no server change. Not in the design (texts only, same components)
- **P2 Which lines have «تعديل».** The review says «lines with choices» (C1, R4). A can added with the note «بدون ثلج» has
  no choices, and its note shows nowhere in the cart. (a) «تعديل» when the product has something to choose (more than one
  size, flavors, add-ons, a meal with a part that can change), **or the line has a note** · (b) choices only.
  **My pick: (a)**: without it a note cannot be read or fixed. A plain can or sauce stays with no «تعديل»
- **P3 Back with changes not saved.** (a) back closes the page and the line stays as it was, no question · (b) a dialog
  «تجاهل التعديلات». **My pick: (a)**: the choices are a few taps, and «حفظ التعديل» is always on the screen

## Assumptions (user confirmed, 2026-12-18)

**Opening**
- E1 A tap on the photo, name or choices = «تعديل». The stepper and the alert are not part of that area. A screen
  reader hears one action only: «تعديل بيتزا ميكس لحوم»
- E2 «تعديل» by line status:

  | Status | «تعديل» | Alert action |
  |---|---|---|
  | ok, price changed, or no answer yet | by P2 | — |
  | meal part sold out | yes (design) | «تغيير الصاروخ» + «إزالة» |
  | sold out, another size is there (P1) | yes | «تغيير الحجم» + «إزالة» |
  | sold out (whole item or meal) · removed | no | «إزالة» |

- E3 The menu is not loaded: «تعديل» goes by what the line holds (a size, add-ons, flavors, a note, or a meal), and
  the alert of a meal part says «تغيير» with no part name
- E4 «تغيير الصاروخ» opens the meal page, then the sheet of that part once the page is in place. The page has already
  put a free available option there, with the built notice «نفد صاروخ جمبري فاخترنا صاروخ فراخ بدلا منه». Closing the sheet
  keeps that option; nothing reaches the cart before «حفظ التعديل». «تعديل» on the same line opens the page without the
  sheet

**The page**
- E5 Filled from the line: size, flavors, add-ons, picks, note, quantity. The hidden add-ons open by themselves when one
  of them is chosen. The heart stays (design)
- E6 Prices are the live ones, so the total can differ from the cart's. The saved line takes the live price
- E7 What the menu no longer has is dropped by the built rules (menu A2, A6). A missing flavor turns the button into
  «اختيار نكهة إضافية», as when adding. An add-on that is gone is dropped with no notice: the server marks such a line
  removed (01 P1), so it is seen only if the page opens before the answer
- E8 The whole item or meal goes out, or leaves the menu, while the page is open: the built sold-out and removed
  views, with nothing to save. Back → the cart, which shows its alert. Loading, error and offline views: as built
- E9 «−» stops at 1. Removing a line stays in the cart

**Saving**
- E10 «حفظ التعديل» is always on (a missing flavor is the only exception), also with nothing changed. It closes the
  page at once, like an add. The line keeps its place. No message, except the merge one (02 C6, C10) or a failed save
- E11 It goes through `addToCart`'s gate and its one-at-a-time guard: signed in passes at once, a lost session opens
  the sign-in page. Works offline (K3)
- E12 The line travels as go_router's `extra`, not in the address (the note is the customer's own text). Without it
  the same pages add, as today
- E13 No new package, no DI change

## Texts (ARB, `app_ar.arb` + `app_en.arb` + `flutter gen-l10n` in the task that uses them)

`cartEditLine` تعديل · `cartEditLineLabel` «تعديل بيتزا ميكس لحوم» (screen reader) · `cartChangeSize` تغيير الحجم ·
`cartSizeOut` «نفد الحجم الكبير اليوم ولن يحسب الصنف في الطلب» · `itemSaveEdit` حفظ التعديل · `itemSizeSwapNotice` «نفد
الحجم الكبير فاخترنا الحجم المتوسط بدلا منه». The size goes in as an ICU `select` (الصغير, المتوسط, الكبير).
Reused: `mealSlotChangeLabel`, `mealSlotChange`, `mealSwapNotice`, `cartLineMerged`, `cartRemoveLine`.

---

## 01 — Starting selection from a line

- **Layer:** domain (menu)
- **Goal:** the page's first selection from a cart line, valid for the live menu (E5, E7, P1).
- **Touch:** `lib/features/menu/domain/utils/item_details_rules.dart`: `({ItemSelection selection, SizeSwap? swap})
  selectionFromLine(MenuItem item, ItemLine line)` (through `reconcile`; `swap` = the line's size and the picked one,
  when they differ) · `item_selection.dart` (`typedef SizeSwap = ({SizeKey out, SizeKey picked})`) ·
  `meal_details_rules.dart`: `({MealSelection selection, List<MealSwap> swaps}) mealSelectionFromLine(Menu menu, Meal
  meal, MealLine line)` (each pick found in its slot by item id and size; one that left the slot is named from the menu
  for its swap; one that left the menu too → the slot's first pick, no swap; then `reconcileMeal`) · tests mirrored
- **Do NOT touch:** `reconcile`, `reconcileMeal`, `initialSelection`, `initialMealSelection`, the cart entities
- **Done when:** tests, item: every choice, note and qty taken · size out → an available one + `swap` · every size out →
  no size, no `swap` · add-on gone → dropped · flavor gone → one missing · fixed price → no size. Meal: picks with sizes
  · paid pick kept · pick out → free option + swap · pick gone from the slot, from the menu · fewer or more picks than
  slots · meal out → defaults, no swaps · `toLine` / `toMealLine` of an untouched selection give the same key · analyze
  clean · tests pass · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 22 tests. A pick whose item is on the menu without that size counts as gone from the menu (slot's first pick, no swap). `SizeSwap` is also
  set when the size left the item, and can be set on an item that is out: the notice must stay off the sold-out view (06).

## 02 — `ItemDetailsBloc`: start from a line

- **Layer:** presentation
- **Goal:** the item page opens filled (E5, P1).
- **Touch:** `lib/features/menu/presentation/bloc/item_details_{bloc,event,state}.dart`: `ItemDetailsStarted(itemId,
  {ItemLine? line})` · state `SizeSwap? sizeSwap` (set with the first selection, cleared by `ItemSizeChosen`) ·
  `test/features/menu/presentation/bloc/item_details_bloc_test.dart`
- **Do NOT touch:** the favorite handlers; the existing tests pass unchanged
- **Done when:** tests: start with a line → its selection · size out → `sizeSwap`; a size chosen (also the same one) →
  cleared; a menu change or a favorite change keeps it · the customer's change survives a menu update (the line is not
  read again) · failure then retry → the line's selection, not the default one · item removed, then back → the line's
  again · no line → as today · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 10 tests. A menu change keeps `sizeSwap`, so when the picked size goes out too the swap names a size no longer selected:
  06 shows the notice only while the selected size is the swap's `picked` one.

## 03 — `MealDetailsBloc`: start from a line

- **Layer:** presentation
- **Goal:** the meal page opens filled, and knows which part to open (E4, E5).
- **Touch:** `lib/features/menu/presentation/bloc/meal_details_{bloc,event,state}.dart`: `MealDetailsStarted(mealId,
  {MealLine? line, String? outItemId})` · state `int? openSlot` (set once with the first content: the first slot whose
  pick in the line is `outItemId` and is out, else the first that holds it; never a fixed slot, never when the meal is
  out) · `MealSlotOpened` (clears it) · `test/features/menu/presentation/bloc/meal_details_bloc_test.dart`
- **Do NOT touch:** the pick and swap handlers; the existing tests pass unchanged
- **Done when:** tests: line → its picks, note, qty · part out → swap + `openSlot` · the same item in two slots, the
  second out → the second · the phone's menu does not know it is out yet → still opens the slot that holds it · fixed
  slot, meal out, unknown id, no `outItemId` → null · `MealSlotOpened` → null, and a menu update does not set it again ·
  retry → the line's picks · no line → as today · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 16 tests. `openSlot` is set once in the life of the bloc, and a menu update clears it when the slot can no longer open: 07 reads it
  from the live state after the animation.

## 04 — `addToCart`: replace

- **Layer:** presentation (cart)
- **Goal:** the same gate and guard for an edited line (E11).
- **Touch:** `lib/features/cart/presentation/add_to_cart.dart` (`{String? replacing}`: the key of the edited line →
  `CartLineReplaced(replacing, line)` in place of `CartLineAdded`) · `test/features/cart/presentation/add_to_cart_test.dart`
- **Do NOT touch:** `CartBloc`, the other callers
- **Done when:** tests: `replacing` → one `CartLineReplaced` with the old key, no add · gate closed → nothing, `false` ·
  `line()` null → nothing, `false` · second call while one is running → `false` · no `replacing` → the existing tests
  pass unchanged · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 4 tests. The guard is shared: an add and a save of an edit block each other while one is running.

## 05 — Page widgets for edit

- **Layer:** presentation (menu)
- **Goal:** the parts the two edit pages share (E5, E10, P1).
- **Touch:** `lib/features/menu/presentation/widgets/item_bottom_bar.dart` (`isEdit`, default `false` → «حفظ التعديل») ·
  `item_addons_section.dart` (starts open when a chosen add-on is past the first 4) · create `swap_notice.dart` (the
  look of `MealSwapNotice`, takes the text) · `meal_swap_notice.dart` (uses it) · create `item_size_swap_notice.dart` ·
  ARB · tests mirrored
- **Do NOT touch:** the look of the built widgets; `meal_swap_notice_test.dart` passes unchanged
- **Done when:** tests: edit label with the total · edit with a missing flavor → «اختيار نكهة إضافية» · add-ons: 5th
  chosen → all shown, first 4 only → collapsed, a toggle later does not open or close it · size notice for each pair of
  sizes, live region · 130 % font at 360 wide, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 20 tests. One built test edited (add-ons: the tap that opened the list is gone, E5 opens it). `SizeKey` large is the ICU `other`.
  `app_en.arb` holds only the locale, as built.

## 06 — Item page: edit

- **Layer:** presentation
- **Goal:** `M4-12-Edit` (E5-E10).
- **Touch:** `lib/features/menu/presentation/pages/item_details_page.dart` (`ItemDetailsPage({ItemLine? editing})`: the
  bar's `isEdit`, `addToCart(…, replacing: editing.key)`, the size notice over the size picker) ·
  `test/features/menu/presentation/pages/item_details_page_test.dart`
- **Do NOT touch:** the add flow; the existing tests pass unchanged
- **Done when:** tests: `editing` → «حفظ التعديل» and the live total · save → `CartLineReplaced(old key, new line)` and the
  page closes · save with nothing changed → the same · changes then back → nothing sent · size notice shown, gone
  after a size is chosen · the note shows in its row · sold out, removed, error and offline views in edit → no save
  button · a similar item opens the add page · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 17 tests. The size notice shows only while the picked size is still the selected one, 16 over it and 28 under it (no design, the spacing of
  the meal page). 10 gives the same `ItemLine` to the event and to the page.

## 07 — Meal page: edit

- **Layer:** presentation
- **Goal:** `M4-13-Edit`, and the sheet that opens by itself (E4-E10).
- **Touch:** `lib/features/menu/presentation/pages/meal_details_page.dart` (`MealDetailsPage({MealLine? editing})`; with
  `openSlot`: waits for the route animation to end, sends `MealSlotOpened`, opens the slot's sheet) ·
  `test/features/menu/presentation/pages/meal_details_page_test.dart`
- **Do NOT touch:** `meal_swap_sheet.dart`, the add flow; the existing tests pass unchanged
- **Done when:** tests: save → `CartLineReplaced` and the page closes · changes then back → nothing sent · `openSlot` →
  one sheet, after the page is in place, also with reduced motion · a choice in it → the pick changes and the notice
  goes · closed with no choice → pick and notice stay · a menu update after that → no second sheet · page closed before
  the animation ends → no sheet, no error · no `openSlot` → no sheet · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 23 tests. When the customer has already opened something over the page as it comes in, the sheet does not open over it and is not tried
  again. The page tests use `MaterialPage` like the router.

## 08 — What a line allows

- **Layer:** domain (cart)
- **Goal:** the P2 rule and the E2 table, outside the widgets.
- **Touch:** create `lib/features/cart/domain/utils/line_edit.dart`: `bool canEditLine(CartLine line, Menu? menu,
  LineStatus? status)` · `sealed LineFix` = `ChangeSize(SizeKey out)` · `ChangePart(String outItemId, String? slotName)`
  · `LineFix? lineFix(CartLine line, Menu? menu, LineStatus? status)` · create
  `test/features/cart/domain/utils/line_edit_test.dart`
- **Do NOT touch:** `line_details.dart`, the menu entities and rules (`opensDetails` is for the Menu «+», it leaves
  add-ons out)
- **Done when:** tests, one per row of E2, and: one-size item, add-ons only, flavors only, plain, plain with a note ·
  meal with every slot fixed, with and without a note · `null` menu → by the line (E3) · item or meal not in the menu →
  no · sold out but the phone's menu still has the size → no fix, no edit · part name: the out slot when two slots hold
  the item · analyze clean · tests pass · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 54 tests. A part that is out in a meal that left the loaded menu: no edit, no fix. `slotName` is also null when no slot that can change
  holds the item. The rule for the out slot is one helper, `outSlotIndex` (menu domain), used here and by `MealDetailsBloc`.

## 09 — Line and alert

- **Layer:** presentation
- **Goal:** «تعديل» on the line, the fix in its alert (E1, E2, P1).
- **Touch:** `lib/features/cart/presentation/widgets/cart_line_row.dart` (`onEdit`, null → no button and no tap; «تعديل»
  under the choices, `primaryDeep`, 48 px tap area) · `cart_line_alert.dart` (`LineFix?` + `onFix`: «تغيير الصاروخ» or
  «تغيير الحجم» before «إزالة», and the size text) · ARB · tests mirrored
- **Do NOT touch:** the stepper, `cart_price_alert.dart`
- **Done when:** tests: tap on the photo, the name, the choices and «تعديل» → `onEdit` once · stepper and alert taps do not
  call it · `onEdit` null → no button, no tap · one edit action for screen readers, with the name · no choices line (a
  note only) → «تعديل» under the name · each alert row of E2 · part with no name → «تغيير» · both actions at 360 wide and
  130 % font, no overflow · the 03 tests pass unchanged · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 40 tests. Name, choices and «تعديل» are one tap target, the photo is a second one (a failed photo keeps its retry). The alert buttons wrap: check
  «تغيير الصاروخ» and «إزالة» on one row at 360 wide and 130 % on the phone. The look of «تعديل» is from `M5-15-Cart` before round 3.

## 10 — Wiring

- **Layer:** wiring
- **Goal:** the cart opens the edit pages (E12).
- **Touch:** `lib/core/router/app_routes.dart` (`typedef MealEdit = ({MealLine line, String? outItemId})`, doc of `extra`)
  · `lib/core/router/app_router.dart` (item: `state.extra as ItemLine?` · meal: `state.extra as MealEdit?` → the started
  event and the page) · `lib/features/cart/presentation/pages/cart_page.dart` (`canEditLine`, `lineFix`, the pushes) ·
  `test/core/router/app_router_test.dart`, `cart_page_test.dart`
- **Do NOT touch:** the shell, DI, the bloc files
- **Done when:** tests with the real router: edit an item → save → the cart shows the new choices in the same place, and
  one preview with them · edit into another line → one line and «تم دمج الصنف مع صنف مماثل» · «تغيير الصاروخ» → meal page
  and its sheet · «تغيير الحجم» → item page with the notice · back with no save → cart unchanged · a price accepted on
  leaving (03 S7) does not stop the save (the key has no price) · item and meal from the Menu → add pages, as today ·
  analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 21 tests, 11 over the real router and blocs. `extra` is matched by type, not cast: null or another type opens the add page.

## 11 — Phone run

- **Layer:** check
- **Goal:** editing on a real phone against `hika-dev`.
- **Steps (check list for the user):** a pizza with a size, add-ons and a note → tap the line → everything is there →
  change the size and the quantity, save → same place, new choices, new bill · two pizzas that differ in size, edit one to
  match the other → one line, «تم دمج الصنف مع صنف مماثل» · an item with flavors: remove one → the button asks for it · a
  meal → change a part and the note, save · change something, then back → nothing changed · a can → no «تعديل»; a can
  with a note → «تعديل» · Claude marks a meal part sold out on `hika-dev` → «تغيير الصاروخ» → the page, then the sheet →
  choose, save → the alert is gone · Claude marks one pizza size sold out → «تغيير الحجم» → the notice, save · Claude
  hides an item → only «إزالة» · then Claude puts all of it back · airplane mode: edit and save work · biggest font
- **Do NOT touch:** prod
- **Done when:** the user says «تمام»
- **Model:** Opus
- **Owner:** Shared
- **Status:** done
- **Result:** the user okayed both parts on the phone (2026-12-19). The dev data is back as it was.

---

**Order:** 01 → 02 → … → 10 → `@code-reviewer` opus → PR → 11 (phone run) → «تمام» → merge. No `hika-dev` deploy (no
backend change).
11 tasks (breakdown said 8: the cart rule, the shared widgets and the phone run are their own tasks).
