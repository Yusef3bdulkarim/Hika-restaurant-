# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines. Older log lines: `docs/progress/archive.md`._

## Now

- **address/01 `address_backend`** merged (PR #57), before E5 ends by the user's decision. `hika-dev` has its rules, `saveAddress`,
  `deleteAddress`, `maxAddresses` and the 8 test areas around a made-up center (address/04 needs `--center`)
- **Order (user, 2026-12-19): cart/05 `edit_from_cart` → cart/07 `cart_redesign` → cart/06 `cross_sell`.** The hold is off, the
  plans of cart/05 and cart/06 did not change. cart/07 (PR #58) covers the empty cart, the icons and the line prices
- **cart/05 `edit_from_cart`** merged (PR #63). **cart/07 `cart_redesign`** merged (PR #64).
  **cart/06 `cross_sell`** merged (PR #65): **E5 cart is closed**
- **address/02 `address_data`** merged (PR #72). `hika-dev` has its functions and the 8 test areas with no minimum order (2026-12-20)
- **Next: address/03 `cart_delivery`** on `feat/cart-delivery` (branch made, no code yet), from task 01. Task 02 is dropped, task 13 is the phone run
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
- address/04: `DeliveryPlaceChosen` has no uid: if the account changes while `saveAddress` runs, the form must not send it
- address/05: after an error the address listener of `DeliveryPlaceBloc` is finished until the next account change or app start (the retry of
  the page does not restart it) · an undo that ends before the live list showed the delete can end with no place (rare)

## address/03 points to ask the user at the end

- The design has a phone icon on «الاتصال بالمطعم» (`area_not_found_sheet.dart`), `HikaButton.primary` takes no icon. Proposal: an optional
  `icon` on it, as `HikaButton.secondary` has (own commit, the other buttons do not change)
- For Prep, address/04: the texts of «منطقتك غير موجودة» speak of the pickup and the cart, also when the form opens it with no pickup button

## Log

- 2026-12-18 · pipeline started · history before this date is in `docs/progress/archive.md`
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
- 2026-12-20 · address/02 task 06b: no minimum order in the app's areas · 5095 / 5095
- 2026-12-20 · address/02 task 09: `CartDelivery` in `CartPreview`, a fee that does not fit its state is refused (39 tests)
- 2026-12-20 · address/02 task 10: the area goes with every pricing and with the last bill, `null` until 03 (18 tests) · 5151 / 5151
- 2026-12-20 · address/02 task 11: `AppConfig.maxAddresses` (8 tests)
- 2026-12-20 · address/02 task 12: `DeliveryPlaceBloc`: the current place with its live area and address (53 tests) · 5212 / 5212
- 2026-12-20 · address/02 task 13: the areas start with the app, the place follows the account (12 tests) · 5224 / 5224
- 2026-12-20 · address/02: `@code-reviewer` pass (1 minor and 2 nits → known-issues)
- 2026-12-20 · address/02 task 14: the app's models against the real server on the Emulator: no difference, 5 totals in the plan
- 2026-12-20 · address/02: the user okayed the 5 totals · PR #72 merged
- 2026-12-20 · address/02: `hika-dev` deployed from `develop`: 5 functions, then `seed:areas --dev`; read back: 8 areas, none with `minOrder`
- 2026-12-20 · address/03 task 01: the areas in two sorted parts, with search; `search_text` moved to core (17 tests) · 5241 / 5241
- 2026-12-20 · address/03 task 03: `CartPageBloc` waits for the area of the account and prices with it (34 tests) · 5275 / 5275
- 2026-12-20 · address/03 task 04: `feeChange`: the delivery fee is not the one the customer knows, until it is seen (46 tests) · 5321 / 5321
- 2026-12-20 · address/03 task 05: the core sheet takes a fixed header, a fixed height and stays above the keyboard (12 tests) · 5333 / 5333
- 2026-12-20 · address/03 task 06: `AreasBloc`: the live areas and the query of the areas sheet (27 tests) · 5360 / 5360
- 2026-12-20 · address/03 task 07: `AreaRow`, `AreasHeader`, `AreasList`, `AreasSkeleton`: the areas sheet in its 6 states (51 tests) · 5411 / 5411
- 2026-12-20 · address/03 task 08: `showAreaPicker` with «منطقتي غير موجودة», `dialPhone` (40 tests) · 5451 / 5451
- 2026-12-20 · address/03 fix: the areas search field stays while there is text in it, also under 8 areas (user, 1 test)
- 2026-12-20 · address/03 task 09: `CartPlaceRow`, `CartAreaClosedAlert`: where the order goes, in every state (35 tests) · 5487 / 5487
