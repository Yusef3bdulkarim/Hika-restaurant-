# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines. Older log lines: `docs/progress/archive.md`._

## Now

- **address/01 `address_backend`** merged (PR #57), before E5 ends by the user's decision. `hika-dev` has its rules, `saveAddress`,
  `deleteAddress`, `maxAddresses` and the 8 test areas around a made-up center (address/04 needs `--center`)
- **Order (user, 2026-12-19): cart/05 `edit_from_cart` → cart/07 `cart_redesign` → cart/06 `cross_sell`.** The hold is off, the
  plans of cart/05 and cart/06 did not change. cart/07 (PR #58) covers the empty cart, the icons and the line prices
- **cart/05 `edit_from_cart`** merged (PR #63). **cart/07 `cart_redesign`** merged (PR #64).
  **cart/06 `cross_sell`** merged (PR #65): **E5 cart is closed**
- **address/02 `address_data`** in progress on `feat/address-data`. The plan changed (PR #68, user, 2026-12-20): no minimum order for the areas,
  new tasks 06a and 06b before 09. After the merge deploy from `develop`: functions first, then `seed:areas --dev`
- Full test suite: `dart run tool/test_all.dart` (about 1 minute, every test file, same count as `flutter test`). A test that
  fails there: confirm it alone with `flutter test <file>`. Out of memory («did not complete»): `test_all.dart 3`
- No closed banner in the cart (user): the `closed` variant of `M5-15-Cart` is out
- `hika-dev` has the cart/01 rules, `previewCart` and seeds (from `develop`, 2026-12-18). cart/03 and cart/04 need no deploy

## Small points left from cart/03-05

- Small points the user has not answered (built as they are): `HikaButton` side padding 14, 4 digits wrap at 360 wide ·
  «تغيرت أسعار صنفين في السلة», «11 صنفا» · a struck price wraps under a long one · the bill skeleton has one
  row more than the bill with no code and no balance · all lines sold out still shows the delivery strip · a failed retry of the cart load
  also shows «تعذر تحديث السلة» · `InlineAlert` icon gap 12 (design 10) · the empty view shows for a moment at app start

## cart/07 points that stay as built (2026-12-19, asked at the phone run, no change wanted)

- Offline: no points line · points paused and no balance: the panel shows for a moment · the balance switch moves with a tap only ·
  grey border on the code field while typing · a one-size item with extras has no row for its own price in the sheet
- For Prep: the design still draws «لا فرق بين الحروف الكبيرة والصغيرة» under a wrong code, the app does not (user)

## Notes from address/02 for the next plans

- address/04: the server counts the 200 and 20 limits in UTF-16 units, `maxLength` counts visible characters: text with emoji can
  pass the field and be refused by the server → count with `String.length`
- address/04: keys of the `ValidationFailure` of `SaveAddress`: `description: invalid` · `name: invalid | taken` · `area: missing | closed` ·
  `addresses: limit` · `profile: missing`
- address/05: «تراجع» calls `SaveAddress` directly, never `checkAddress`: it would refuse an undo into a closed area, the server accepts it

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
- 2026-12-19 · cart/07 task 11: the user okayed the phone run · PR #64 merged · no `hika-dev` deploy needed · «كان» not seen on the phone
- 2026-12-19 · cart/06 task 01: `pickCrossSell`: the first 4 flagged extras that are not in the cart (15 tests)
- 2026-12-19 · cart/06 task 02: `CartMenuBloc.crossSell`: the row chosen once per visit, follows the live menu (17 tests)
- 2026-12-19 · cart/06 task 03: `CrossSellCard`, `CrossSellRow`, `QuickAddButton.flies` (31 tests)
- 2026-12-19 · cart/06 task 04: the row in the cart page, `KeepBelowInPlace`: a new line does not move the row (62 tests)
- 2026-12-19 · cart/06: `@code-reviewer` pass (2 minors: the discount price of a later visit fixed, the jump on a price error waits for the user; nits → known-issues) · 4698 / 4698
- 2026-12-19 · cart/06 task 05: the user okayed the phone run · the price error stays while the cart is priced again (user, 6 tests) · 4704 / 4704 · PR #65 merged · no `hika-dev` deploy needed
- 2026-12-20 · address/02 task 01: areas, addresses and the delivery place as typed entities (46 tests)
- 2026-12-20 · address/02 task 02: distance, nearest area and the far check (12 tests)
- 2026-12-20 · address/02 task 03: `cleanAddressText`, `checkAddress`: the server's cleaning and rules before sending (95 tests)
- 2026-12-20 · address/02 task 04: repository contracts and the 8 use cases (17 tests)
- 2026-12-20 · address/02 task 05: live areas: the model with the server's rules, data source, shared listener (91 tests)
- 2026-12-20 · address/02 task 06: the saved addresses, live and oldest first (43 tests)
- 2026-12-20 · address/02 task 07: save and delete an address, `mapCallableException` shared with the cart (56 tests)
- 2026-12-20 · address/02 task 08: the current place kept on the phone per account (34 tests)
- 2026-12-20 · address/02 task 06a: no minimum order on the server and in the seeded areas (unit 859, functions 81)
