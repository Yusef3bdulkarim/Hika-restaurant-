# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines. Older log lines: `docs/progress/archive.md`._

## Waiting for user

- **What:** cart/07 is ready: PR #64 open, `@code-reviewer` pass, dev build on the phone (2026-12-19 21:41)
- **Steps:** task 11 of `docs/plan/cart/07-cart_redesign.md`. Part 1, alone: empty cart, details sheet, code box (`VIP30` works, `HIKA20` under 200,
  a made-up one), balance, bill, offer price, clear and undo, airplane mode, big font. Part 2, with Claude: an item in the cart →
  Claude changes its price on `hika-dev` → «كان» → Claude puts it back. Then the questions under «To ask» below
- **After it:** «تمام» → merge → cart/06 `cross_sell`

## Now

- **address/01 `address_backend`** merged (PR #57), before E5 ends by the user's decision. `hika-dev` has its rules, `saveAddress`,
  `deleteAddress`, `maxAddresses` and the 8 test areas around a made-up center (address/04 needs `--center`)
- **Order (user, 2026-12-19): cart/05 `edit_from_cart` → cart/07 `cart_redesign` → cart/06 `cross_sell`.** The hold is off, the
  plans of cart/05 and cart/06 did not change. cart/07 (PR #58) covers the empty cart, the icons and the line prices
- **cart/05 `edit_from_cart`** merged (PR #63). **cart/07 `cart_redesign`** on `feat/cart-redesign`: tasks 01-10 done, waits for the phone run (11)
- Full test suite: `dart run tool/test_all.dart` (about 1 minute, every test file, same count as `flutter test`). A test that
  fails there: confirm it alone with `flutter test <file>`. Out of memory («did not complete»): `test_all.dart 3`
- No closed banner in the cart (user): the `closed` variant of `M5-15-Cart` is out
- `hika-dev` has the cart/01 rules, `previewCart` and seeds (from `develop`, 2026-12-18). cart/03 and cart/04 need no deploy

## Small points left from cart/03-05

- Small points the user has not answered (built as they are): `HikaButton` side padding 14, 4 digits wrap at 360 wide ·
  «تغيرت أسعار صنفين في السلة», «11 صنفا» · a struck price wraps under a long one · the bill skeleton has one
  row more than the bill with no code and no balance · all lines sold out still shows the delivery strip · a failed retry of the cart load
  also shows «تعذر تحديث السلة» · `InlineAlert` icon gap 12 (design 10) · the empty view shows for a moment at app start

## To ask at the cart/07 phone run

- Offline with a saved full bill: no points line (plan J9), but the design's offline variant draws it. Keep the plan?
- Points paused and no balance: the green panel shows a loading bar, then goes when the answer comes. Keep it, or remember the last answer?
- The balance switch moves with a tap only, not by dragging it
- The border of the code field stays grey while typing (nothing drawn). The other fields of the app turn dark red on focus. Is grey fine?
- The sheet of a one-size item with extras: 145 on top and only «بطاطس بالجبن 25» under it, the 120 of the item is on no row (no row drawn). Fine, or a new row?

## Log

- 2026-12-18 · pipeline started · history before this date is in `docs/progress/archive.md`
- 2026-12-19 · address/01 task 01: shared strict readers in `core/doc-fields.ts` and `core/payload.ts` (75 tests)
- 2026-12-19 · address/01 task 03: `readDeliveryArea`: a raw area doc → typed area, or null (66 tests)
- 2026-12-19 · address/01 task 02: `ConfigError` in `core/errors.ts`, `toHttpsError` logs `config-<doc>` (4 tests)
- 2026-12-19 · address/01 task 06: rules: public `delivery_areas`, own `addresses` read only by the owner (21 tests)
- 2026-12-19 · address/01 task 07: `parseSaveAddress`, `parseDeleteAddress` and `cleanText` (113 tests)
- 2026-12-19 · address/01 task 11: `seed:areas` with the 8 design areas and `--center`, `maxAddresses` in `seed:config` (34 tests)
- 2026-12-19 · address/01 task 04: delivery fee, free delivery and minimum order in `buildBill` (29 tests)
- 2026-12-19 · address/01 task 08: `checkAddress`: limit, missing and closed area, taken name (69 tests)
- 2026-12-19 · address/01 task 05: `previewCart` takes `areaId` and prices with the area (14 tests)
- 2026-12-19 · address/01 task 09: `saveAddress`: create, edit and undo in one transaction (28 tests)
- 2026-12-19 · address/01 task 10: `deleteAddress` (10 tests)
- 2026-12-19 · address/01: `@code-reviewer` pass (3 nits → known-issues) · unit 867, functions 81, rules 132 · PR #57 open
- 2026-12-19 · address/01: the user okayed the sample bills · PR #57 merged · task 12: rules, 5 functions, `seed:config`, `seed:areas` on `hika-dev` (only `maxAddresses` changed in `config/app`); the phone check of the cart is left
- 2026-12-19 · cart/05 task 01: `selectionFromLine`, `mealSelectionFromLine`: a cart line → the page's first selection (22 tests)
- 2026-12-19 · cart/05 task 02: `ItemDetailsBloc` starts from a cart line, `sizeSwap` (10 tests)
- 2026-12-19 · cart/05 task 03: `MealDetailsBloc` starts from a cart line, `openSlot` (16 tests)
- 2026-12-19 · cart/05 task 04: `addToCart(replacing:)`: an edited line takes the place of the old one (4 tests)
- 2026-12-19 · cart/05 task 05: `ItemBottomBar.isEdit`, add-ons that start open, `SwapNotice`, `ItemSizeSwapNotice` (20 tests)
- 2026-12-19 · cart/05 task 06: `ItemDetailsPage(editing:)`: «حفظ التعديل», size notice (17 tests)
- 2026-12-19 · cart/05 task 07: `MealDetailsPage(editing:)`: «حفظ التعديل», the sheet of the part that is out opens by itself (23 tests)
- 2026-12-19 · cart/05 task 08: `canEditLine`, `lineFix`: what a cart line allows (54 tests)
- 2026-12-19 · cart/05 task 09: «تعديل» on `CartLineRow`, «تغيير الصاروخ» and «تغيير الحجم» in `CartLineAlert` (40 tests)
- 2026-12-19 · cart/05 task 10: wiring: the cart opens the item and meal pages to edit a line (21 tests)
- 2026-12-19 · cart/05: the rule for the part that is out is one helper, `outSlotIndex` (4 tests) · 4405 / 4405
- 2026-12-19 · address/01 task 12 done: the user okayed the cart on the phone against the new `previewCart`
- 2026-12-19 · cart/05: `@code-reviewer` pass (4 nits → known-issues) · 4405 / 4405 · PR open · dev build on the phone
- 2026-12-19 · cart/05 task 11: the user okayed the phone run, sold-out cases included · PR #63 merged · no `hika-dev` deploy needed
- 2026-12-19 · cart/07 task 01: category tiles, their types and `openMenuTile` moved from Home to the menu feature (4 tests)
- 2026-12-19 · cart/07 task 02: `featuredOffer`, and the tiles and one offer in `CartMenuState` (10 tests)
- 2026-12-19 · cart/07 task 03: empty cart: card, best sellers, one offer ticket and the category tiles; pizza box drawing out (27 tests)
- 2026-12-19 · cart/07 task 04: `HikaSwitch.positive` is squared, green on and grey off (22 tests)
- 2026-12-19 · cart/07 task 05: `CartBalancePanel`: balance switch and points in one green panel (66 tests)
- 2026-12-19 · cart/07 task 06: promo code box, always open: field with «تطبيق», or the code with «إزالة» (118 tests)
- 2026-12-19 · cart/07 task 07: the bill ends with the total: no points line, no savings box (4 new tests, 8 went with them)
- 2026-12-19 · cart/07 task 08: line prices: green and struck for an offer, «كان» for a changed price; the title is «أصنافك» (4 new tests)
- 2026-12-19 · cart/07 task 09: `lineBreakdown`: the rows of one piece of a line with their prices (21 tests)
- 2026-12-19 · cart/07 task 10: details sheet of a line, opened by «عرض التفاصيل», the photo, the name or the choices (39 tests)
- 2026-12-19 · cart/07: `@code-reviewer` pass (3 nits → known-issues) · 4571 / 4571 · PR #64 open · dev build on the phone
- 2026-12-19 · cart/07 phone fix: one line only under a wrong code, the line about letter case is out (user) · 4571 / 4571 · new build on the phone
