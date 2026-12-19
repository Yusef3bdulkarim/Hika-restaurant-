# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines. Older log lines: `docs/progress/archive.md`._

## Waiting for user

- **What:** cart/05 is ready: PR open, `@code-reviewer` pass, dev build on the phone (2026-12-19 19:53)
- **Steps:** task 11 of `docs/plan/cart/05-edit_from_cart.md`. Part 1, alone: edit, merge, flavors, meal, back, can, airplane mode, big font.
  Part 2, with Claude: a meal, a pizza with a size and one more item in the cart → Claude marks a part and a size sold out and
  hides the item on `hika-dev` → «تغيير الصاروخ», «تغيير الحجم», «إزالة» → Claude puts all of it back
- **To put back on `hika-dev` (`menu_items`), changed 2026-12-19 for part 2:** `sarokh-chicken.soldOut` → `false` ·
  `pizza-margherita.sizes[large].soldOut` → `false` · `sarokh-sausage.active` → `true`
- **After it:** «تمام» → merge → cart/07 `cart_redesign`

## Now

- **address/01 `address_backend`** merged (PR #57), before E5 ends by the user's decision. `hika-dev` has its rules, `saveAddress`,
  `deleteAddress`, `maxAddresses` and the 8 test areas around a made-up center (address/04 needs `--center`)
- **Order (user, 2026-12-19): cart/05 `edit_from_cart` → cart/07 `cart_redesign` → cart/06 `cross_sell`.** The hold is off, the
  plans of cart/05 and cart/06 did not change. cart/07 (PR #58) covers the empty cart, the icons and the line prices
- **cart/05 `edit_from_cart`** on `feat/cart-edit`: tasks 01-10 done, `@code-reviewer` pass, waits for the phone run (11)
- Full test suite: `dart run tool/test_all.dart` (about 1 minute, every test file, same count as `flutter test`). A test that
  fails there: confirm it alone with `flutter test <file>`
- No closed banner in the cart (user): the `closed` variant of `M5-15-Cart` is out
- `hika-dev` has the cart/01 rules, `previewCart` and seeds (from `develop`, 2026-12-18). cart/03 and cart/04 need no deploy

## To check at the cart/05 phone run

- Small points the user has not answered (built as they are): `HikaButton` side padding 14, 4 digits wrap at 360 wide ·
  «تغيرت أسعار صنفين في السلة», «11 صنفا» · «ستضاف نقطة واحدة», «نقطتان» · a struck price wraps under a long one · the bill skeleton has one
  row more than the bill with no code and no balance · all lines sold out still shows the delivery strip · a failed retry of the cart load
  also shows «تعذر تحديث السلة» · `InlineAlert` icon gap 12 (design 10) · the empty view shows for a moment at app start ·
  the offers icon for the coupon glyph of the code · «رصيدك» is green while the price is pending

## Log

- 2026-12-18 · pipeline started · history before this date is in `docs/progress/archive.md`
- 2026-12-18 · cart/03 first commit: `unknown` from `previewCart` on iOS counts as offline (3 tests)
- 2026-12-19 · cart/03 task 01: `lineDetails`: photo, size, flavors, add-ons and meal picks of a line (15 tests)
- 2026-12-19 · cart/03 task 02: `HikaButton` label at the start and price at the end, `priceLoading`; `QtyStepper.compact` `onMaxTap` (11 tests)
- 2026-12-19 · cart/03 task 03: `CartPageBloc` prices the open cart: skeleton, saved bill, offline, failed, retry (37 tests)
- 2026-12-19 · cart/03 task 04: `CartCheckoutTapped`: opens, waits for the bill, or says offline (25 tests)
- 2026-12-19 · cart/03 task 05: `CartMenuBloc`: live menu, best sellers and `hasOffers` for the cart (17 tests)
- 2026-12-19 · cart/03 task 06: `BestSellersRow`, `ClosedBanner.tone`, `sizeName`, and the cart tab plurals (15 tests)
- 2026-12-19 · cart/03 task 07: `CartLineRow` and `lineChoicesText`: photo, choices, price x qty, stepper (27 tests)
- 2026-12-19 · cart/03 task 08: `CartLineAlert`, `CartPriceAlert`, `CartPriceError` with the P4 texts (31 tests)
- 2026-12-19 · cart/03 task 09: `CartBillCard`, `CartBillSkeleton` and `moneyOff` (30 tests)
- 2026-12-19 · cart/03 task 10: `CartFooter`: free delivery strip and the checkout button (21 tests)
- 2026-12-19 · cart/03 task 11: `CartEmptyView` with the pizza box drawing, best sellers and offers line (13 tests)
- 2026-12-19 · cart/03 task 12: `CartReloaded` reads a cart that failed to load again (6 tests)
- 2026-12-19 · cart/03 task 13: `CartPage`: lines, alerts, bill, footer, empty and load error views (36 tests)
- 2026-12-19 · cart/03 task 14: page life: priced when shown, quiet when hidden, prices accepted on leave, checkout outcome (30 tests)
- 2026-12-19 · cart/03 task 15: wiring: cart tab → `CartPage`, `/checkout` placeholder, both blocs in `get_it` (9 tests)
- 2026-12-19 · cart/03: `@code-reviewer` pass (nits → known-issues) · full suite 3814 / 3814 · PR #54 open · dev build on the phone
- 2026-12-19 · cart/03 phone fixes: icon only in a photo placeholder under 80 · «حاول مرة أخرى» on the load error (3815 tests)
- 2026-12-19 · cart/03 phone fixes: background pricing (27 tests) · strip stays while pricing + price before an offer (45 tests) · 3884 / 3884 · new build on the phone
- 2026-12-19 · cart/03: closed banner out of the cart (user) · review of the fix round: pass · 3882 / 3882
- 2026-12-19 · cart/03: the user okayed the phone run · PR #54 merged · no `hika-dev` deploy needed
- 2026-12-19 · cart/04 task 01: `CartPageBloc`: balance switch, last answer, `codeOf`, no wait on a code change (37 tests)
- 2026-12-19 · cart/04 task 02: `CartPromoCodeSet.announceReplaced`: a code typed over a refused one says nothing (3 tests)
- 2026-12-19 · cart/04 task 03: `HikaTextField`: hint, error detail, focus node, submit, read-only, formatters (19 tests)
- 2026-12-19 · cart/04 task 04: `HikaSwitchRow.detail`: a second line, only the last one is green (10 tests)
- 2026-12-19 · cart/04 task 05: `CartCodeChip`: the code on the cart, its discount, below min, «إزالة» (21 tests)
- 2026-12-19 · cart/04 task 06: `CartCodeSection` and `CodeInputFormatter`: collapsed, field, checking, refused, chip (95 tests)
- 2026-12-19 · cart/04 task 07: `CartBalanceRow` and «الرصيد» in the bill (31 tests)
- 2026-12-19 · cart/04 task 08: «الخصومات» card on `CartPage`: apply, remove, switch, offline, refused code dropped on leave (66 tests)
- 2026-12-19 · cart/04 review fixes: leaving the tab closes the keyboard of the code field · each failed retry after «تطبيق» says it again (10 tests) · 4174 / 4174
- 2026-12-19 · cart/04: `@code-reviewer` pass after the fix round (nits → known-issues) · 4174 / 4174 · PR #56 open · dev APK built
- 2026-12-19 · cart/04: the user okayed the phone run, live alerts included · PR #56 merged · no `hika-dev` deploy needed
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
