# Menu / 05 — Meal details

_Status: **approved** · 2026-12-14 · M1-M4 = recommended (user) · assumptions 1-13 confirmed (user, 2026-12-14)._

## Context

03 pushes `/meal/:id` from the Menu meal card and its `+` (R6), but the route is still a placeholder
(`app_router.dart`). This sub-feature builds the meal page per `M4-13` (review R1-R7 + W1-W9,
`00-design-review.md`) so a user can swap the meal's components, add a note and a quantity, see the live total and
add the meal to the cart. The item page (04) is the pattern: same frame, same states, same bottom bar.

- **Goal:** meal page per `M4-13`: cream stage hero (one whole-meal photo, W1), title block with the saving, slot
  rows + swap sheet, default-out auto swap + notice, notes, add → gate → cart → pop, meal out + «وجبات أخرى»,
  removed, loading / offline empty / error. No favorite heart (D4)
- **Branch:** `feat/menu-meal` (from `develop` after PR #31 is merged, the user creates it)
- **API:** none new. Reads `WatchMenu` / `StartMenuSync` (01). Cart via `addToCart` + `CartBloc` (02)
- **Out of scope:** edit from cart «حفظ التعديل» (E5, W9) · favorite (D4) · real meal photos (photo step 5) ·
  new packages · snackbar on add (I2)
- **Decision points for the user:** resolved (M1-M4)

## Decisions (user, 2026-12-14: all = recommended)

- **M1 Every free option of a slot is out, a paid one is still there** (the breakdown rule only covers «every
  option out»). (a) **meal out** for that day · (b) the slot is left empty and the user must pick (missing label on
  the add button, like the flavors) · (c) auto pick the cheapest paid option, the total goes up.
  **My pick: (a)**: the meal promise is the shown price, the case is rare (9 of 10 rockets are free), no new
  missing state
- **M2 Line under the name.** The design shows «صاروخ + بطاطس + صوص» in `default` and the item names with size in
  `mealout`. (a) **the current picks**, item name + size, joined by « + », follows a swap · (b) the default item
  names like the Menu card (`componentNames`), does not follow a swap · (c) slot names.
  **My pick: (a)**: it says what is in the box, no mismatch with the rows after a swap
- **M3 Meal out on the Menu card.** Today the card reads only `meal.soldOut`. (a) **the card uses the same domain
  rule as the page** (flag, fixed component out, slot all out, M1) · (b) the card keeps the flag only.
  **My pick: (a)**: the card never says available while the page says out. Small task (10)
- **M4 Auto swap notice.** (a) **an inline box per swapped slot** above «مكونات الوجبة», stays while the page is
  open, goes when the user picks in that slot · (b) a snackbar once. **My pick: (a)** (as in `defaultout`)

## Assumptions (confirmed 2026-12-14)

1. **Slots by position:** a slot has no id in the data, so picks are a list in slot order (same as `MealLine`)
2. **Option out:** the option's item is sold out, or its size is sold out
3. **Default out → auto swap:** the first available option with `priceDiff == 0` in data order → notice
   «نفد صاروخ الفراخ فاخترنا صاروخ ميكس فراخ بدلا منه» (out name + picked name)
4. **Meal out:** `meal.soldOut` · a fixed slot's option out · every option of a slot out · M1. Meal out view: photo
   in full color, badge «نفدت اليوم», line «نفدت اليوم وتعود غدا», slot rows read only (default picks, no
   «تغيير»), no notes, no bottom bar, «وجبات أخرى»
5. **Price:** unit = `meal.price + Σ pick.priceDiff` · no item discount inside a meal (01 A5) · total = unit × qty ·
   the title block keeps `meal.price` + struck `oldPrice` + «توفير N ج.م» (no saving when `oldPrice` is null)
6. **Live menu:** the page reads the in-memory menu (`WatchMenu`, D5). A change while open reconciles the picks:
   a pick gone or out → the default if available, else A3 → notice · a changed `priceDiff` is taken from the live
   option · meal gone → removed view · meal out → meal out view
7. **Swap sheet (W6):** title «اختيار» + slot name, sub line «اختيار صنف أرخص لا يغير السعر», close button ·
   every option in data order with a 48 thumb (photo or placeholder), name, sub label («بدون فرق في السعر» ·
   «+30 ج.م» · «نفد اليوم»), radio · the current pick checked · tap picks and closes · sold out does not tap
8. **Slot row:** 52 thumb, slot name, pick name (item name + size name, «بيتزا ميكس لحوم متوسط»), «تغيير» (a11y
   «تغيير الصاروخ») · fixed slot: no «تغيير», sub label «ثابتة في الوجبة»
9. **Reuse from 04:** `ItemStageHero` and `ItemCollapsedBar` take `name` + `imageUrl` instead of a `MenuItem`
   (item page unchanged) · `ItemNotesRow` · `ItemBottomBar` (missing 0) · `ItemDetailsSkeleton` · the
   `SimilarItemCard` frame for the meal cards
10. **States (W7):** no menu yet → skeleton · failure with no menu → offline empty / error + retry (same mapping as
    `ItemDetailsBloc`) · «تعذر تحميل الوجبة» · removed «هذه الوجبة لم تعد متاحة في القائمة» + «عرض القائمة كاملة»
11. **After add:** `addToCart` (gate first) → true → pop, no snackbar, badge pulse (I2) · qty 1-20 · note 140
12. **وجبات أخرى:** the first 3 available meals in menu order, not this one · none → hidden · whole card taps
    (W5) → push `/meal/:id`
13. **Copy:** ARB keys, no tashkeel / punctuation, «+» between components allowed · every page widget test also
    runs at text scale 1.3 · edit from cart (E5) gets a starting selection from the domain (like I3)

## Reused code

- `Meal`, `MealSlot`, `MealOption`, `MealDisplay.saving` — `lib/features/menu/domain/`
- `MealLine`, `MealPick`, `maxLineQty` — `lib/features/cart/domain/entities/cart_line.dart`
- `addToCart(context, line)` — `lib/features/cart/presentation/add_to_cart.dart`
- `ItemDetailsBloc` (load, failure mapping, retry) as the bloc pattern · item page widgets above (A9)
- route `AppRoutes.meal` (`MaterialPage` already) — `lib/core/router/app_router.dart`
- design: `docs/brief/design/project/M4-13-Meal.dc.html` (default, sheet, defaultout, mealout, loading, error;
  `edit` → E5)

---

## Tasks

### 01 — Meal availability
- **Layer:** domain
- **Goal:** one rule for «option out» and «meal out», used by the page and the Menu card
- **Do:** in `meal_display.dart`: `MealOption.isOut` (A2) · `MealSlot.availableOptions` · `Meal.isOut` (A4, M1:
  a slot with no free option available counts as out) · `Menu.mealById(id)` in `menu.dart`
- **Touch:** `lib/features/menu/domain/utils/meal_display.dart` · `lib/features/menu/domain/entities/menu.dart` ·
  their tests
- **Do NOT touch:** `meal.dart` fields, data layer
- **Tests:** item out → option out · size out → option out · sized option with the size open → not out · flag →
  meal out · fixed option out → meal out · every option of a slot out → meal out · only paid options left → meal
  out (M1) · one free option left → not out · `mealById` found / null
- **Done when:** analyze clean · tests green · no Flutter import
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 02 — Meal selection and auto swap
- **Layer:** domain
- **Goal:** one pure value for the picks and the rules that change it
- **Do:** `MealSelection` (`equatable`): `picks` (`List<MealOption>`, one per slot), `note`, `qty` ·
  `MealSwap` (`slotIndex`, `out` option, `picked` option) · `initialMealSelection(meal)` →
  `({MealSelection selection, List<MealSwap> swaps})` (default, or A3 when out) · `withPick(slotIndex, option)`
  (only an available option of a non fixed slot, else no-op) · `withNote` (cut to 140) · `withQty` (clamped 1-20) ·
  a `from(...)` constructor for E5
- **Touch:** `lib/features/menu/domain/entities/meal_selection.dart` · test mirrored
- **Do NOT touch:** `item_selection.dart`, cart files
- **Tests:** defaults picked · default out → first free available, swap returned · fixed slot keeps its option ·
  pick a paid option · pick a sold out option → no-op · pick on a fixed slot → no-op · wrong slot index → no-op ·
  note cut at 140 · qty clamps at 1 and 20
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 03 — Meal price, cart line, reconcile and other meals
- **Layer:** domain
- **Goal:** the live total, the cart line, a valid selection after a menu change, and the «وجبات أخرى» list
- **Do:** `meal_pricing.dart`: `mealUnitPrice(meal, selection)` (A5) · `mealTotalPrice` · `toMealLine(meal,
  selection)` → `MealLine` (name, picks with size, note, qty, unit price), throws `StateError` when the meal is out ·
  `meal_details_rules.dart`: `reconcileMeal(meal, selection)` → selection + swaps (A6, picks matched by item id +
  size) · `pickLabel(option)` parts for M2 / A8 (item name + size key, the page maps the size key to its word) ·
  `otherMeals(menu, meal)` (A12, max 3)
- **Touch:** `lib/features/menu/domain/utils/meal_pricing.dart` · `.../utils/meal_details_rules.dart` · tests
- **Do NOT touch:** `item_pricing.dart`, `cart_line.dart`
- **Tests:** default total = `meal.price` · paid pick adds its diff · × qty · line picks in slot order with size ·
  line note trimmed · two equal selections → same `MealLine.key` · out → `StateError` · reconcile: pick out →
  default + swap · pick and default out → free option + swap · diff changed → new diff · nothing changed → same
  value · other meals: order, available only, not itself, max 3, none → empty
- **Done when:** analyze clean · tests green · mutation check on the price math
- **Model:** Opus (money path) · **Owner:** Claude · **Status:** done

### 04 — Meal details bloc
- **Layer:** presentation
- **Goal:** one bloc that follows the live meal and holds the selection
- **Do:** `MealDetailsBloc(WatchMenu, StartMenuSync)` · events (`sealed`): `MealDetailsStarted(mealId)`,
  `MealPickChosen(slotIndex, option)`, `MealNoteChanged`, `MealQtyChanged`, `MealDetailsRetried` · state (`final
  class`): `ViewStatus`, `meal?`, `selection?`, `swaps` (M4: a pick in a slot removes its swap), `others`,
  `failure?` · `emit.forEach` on `WatchMenu`: first meal → `initialMealSelection`, later → `reconcileMeal` ·
  removed → `empty` · failure with no meal → same mapping as `ItemDetailsBloc` · DI `registerFactory`
- **Touch:** `lib/features/menu/presentation/bloc/meal_details_bloc.dart` (+ `_event`, `_state` parts) · DI ·
  bloc test
- **Do NOT touch:** `ItemDetailsBloc`, `MenuBloc`, router
- **Tests:** loading → success with defaults · default out → swaps · meal missing → empty · failure → error /
  offline empty · retry → `StartMenuSync` · live pick out → reconciled + swap · pick event clears its slot's swap ·
  note / qty events · meal out → success with `meal.isOut`
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 05 — Shared stage widgets
- **Layer:** presentation
- **Goal:** the hero and the collapsed bar work for a meal too
- **Do:** `ItemStageHero` and `ItemCollapsedBar` take `name` + `imageUrl` in place of `item` (A9) · item page
  passes them
- **Touch:** `item_stage_hero.dart` · `item_collapsed_bar.dart` · `item_details_page.dart` · their tests
- **Do NOT touch:** anything else on the item page
- **Tests:** existing item tests green (updated constructors only)
- **Done when:** analyze clean · tests green · item page looks the same
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 06 — Route and page frame
- **Layer:** wiring + presentation
- **Goal:** the real page on `/meal/:id` with its frame and non-ready states
- **Do:** router `AppRoutes.meal` → `BlocProvider(create: sl<MealDetailsBloc>()..add(MealDetailsStarted(id)))` +
  `MealDetailsPage` (placeholder gone) · same frame as the item page: stage hero, back button, sheet, collapsed bar
  with thumb + name, no heart · skeleton · error «تعذر تحميل الوجبة» + retry · offline empty «ستظهر الوجبة عند
  عودة الاتصال» · removed + «عرض القائمة كاملة»
- **Touch:** `app_router.dart` · `lib/features/menu/presentation/pages/meal_details_page.dart` · ARB · page test
- **Do NOT touch:** item route, menu page
- **Tests:** each status shows its view · retry sends the event · removed button goes to the Menu tab · bar hidden
  at top, shown after scroll · no heart · font 1.3
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 07 — Info block, swap notice and slot rows
- **Layer:** presentation
- **Goal:** name, picks line, price, the auto swap notice and the components list
- **Do:** `MealInfoBlock`: name (display font), picks line (M2), price + struck old price + «توفير N ج.م», meal out
  → neutral «نفدت اليوم» badge + muted price · `MealSwapNotice` (W4: `surfaceMuted`, radius 12, info icon
  `textSecondary`, text `textPrimary`, live region) one per swap · `MealSlotsSection`: «مكونات الوجبة» + one row per
  slot (A8), `onChange(slotIndex)` · read only mode for meal out
- **Touch:** `.../widgets/meal_info_block.dart` · `.../widgets/meal_swap_notice.dart` ·
  `.../widgets/meal_slots_section.dart` · page · ARB · widget tests
- **Do NOT touch:** bloc
- **Tests:** saving shown / hidden · picks line follows the selection · notice text with both names · fixed row has
  no «تغيير» + sub label · «تغيير» a11y label · tap → callback with the index · read only → no «تغيير» · font 1.3
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 08 — Swap sheet
- **Layer:** presentation
- **Goal:** pick another option of a slot
- **Do:** `showMealSwapSheet(context, slot, current)` → `Future<MealOption?>` (A7): handle, title, sub line,
  close, radiogroup rows · page: «تغيير» → sheet → picked → `MealPickChosen`
- **Touch:** `.../widgets/meal_swap_sheet.dart` · page · ARB · widget test
- **Do NOT touch:** bloc
- **Tests:** every option shown in order · labels free / «+30 ج.م» / «نفد اليوم» · current checked · tap returns
  the option and closes · sold out does not tap · close returns null · page sends the event · font 1.3
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 09 — Notes, bottom bar and add
- **Layer:** presentation
- **Goal:** the notes row and the floating bar that adds and closes the page
- **Do:** `ItemNotesRow` → `MealNoteChanged` · `ItemBottomBar` (missing 0) with the live total →
  `toMealLine` → `addToCart(context, line)` → true → `context.pop()` (A11) · both hidden when the meal is out
- **Touch:** page · page test
- **Do NOT touch:** cart files, `addToCart`, the item widgets
- **Tests:** total follows picks and qty · stepper events · add → `CartLineAdded` with the right `MealLine` + pop ·
  gate closed → no add, no pop · meal out → no bar, no notes · font 1.3
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 10 — Meal out and other meals
- **Layer:** presentation
- **Goal:** the meal out view with up to 3 other meals, and the Menu card using the same rule (M3)
- **Do:** line «نفدت اليوم وتعود غدا» · «وجبات أخرى» cards (photo or placeholder, name, price) → push
  `/meal/:id`, whole card taps · row hidden when empty · card frame shared with `SimilarItemCard` · Menu
  `MealCard`: `meal.soldOut` → `meal.isOut`
- **Touch:** `.../widgets/meal_sold_out_block.dart` · `.../widgets/other_meal_card.dart` ·
  `similar_item_card.dart` (frame only) · `meal_card.dart` · page · ARB · tests
- **Do NOT touch:** menu bloc, menu sections
- **Tests:** meal out → line + rows read only + no bar · 3 cards · 0 → no row · tap → push with id · Menu card
  shows out when a fixed component is out · font 1.3
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 11 — Device run
- **Layer:** manual
- **Goal:** check the page on a real phone before the review
- **Do:** `--profile` on the dev project: وجبة الفرد default · swap a rocket, a paid one (total + 30) · fixed slot
  (كومبو السهرة) · default out (set `sarokh-chicken` sold out in the console) → notice · live swap while open ·
  meal out (fixed pizza out) + other meals · Menu card out · removed · loading on a cold start · offline empty /
  error · notes · add as guest and signed in → pop → badge pulse · two equal adds merge in the cart · font 130 ·
  findings → fix tasks 12+
- **Touch:** none (findings into this plan + `docs/progress.md`)
- **Done when:** user ran every case, findings recorded
- **Model:** Opus · **Owner:** User + Claude · **Status:** done (2026-12-14, every case passed, no findings)

### 12 — Review fix round
- **Layer:** presentation (bloc) + tests
- **Goal:** fix the `@code-reviewer` sonnet findings (PASS WITH NITS, 2026-12-14) the user picked: 3 · 5 · 6
- **Do:** F3 `MealPickChosen` ignored while the meal is out (read only in the bloc too) · F5 no code change: the
  free default is enforced at the data boundary (`meal_model.dart` throws, tested) · F6 split «keep the note and
  qty» into new meal + note and qty · add bloc tests: meal back after out · failure after empty keeps empty ·
  retry then a new result · note before the meal is shown
- **Kept as is (user, 2026-12-14):** F1 a swap notice stays while the page is open even if the out option comes
  back (M4) · F2 a meal that goes out and comes back while open starts again from the defaults, no notice ·
  F4 → known issue (line built before the gate, same on the item page)
- **Touch:** `meal_details_bloc.dart` · `meal_details_bloc_test.dart`
- **Tests:** listed in Do
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## Review

`/flutter-code-review` per task · `@code-reviewer` **sonnet** on `git diff develop...HEAD` after 11 (03 money path
already Opus at task level) · PR `feat/menu-meal` → `develop`.
