# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines. Older log lines: `docs/progress/archive.md`._

## Waiting for user

- **What:** checkout_payment/02 task 14, last step: PR #88 merged and deployed to `hika-dev`; `placeOrder` answers there
- **The user:** opens the dev app already on the phone (it talks to `hika-dev`) → adds an item to the cart and sees the bill → saves or edits
  an address → says «تمام» or the problem. No new build is needed: the app did not change
- **After the answer:** task 14 done · `prep.md` gets nothing (Build does not write it) · next: `checkout_payment/03 transfer_backend`

## Now

- **address/01 `address_backend`** merged (PR #57), before E5 ends by the user's decision. `hika-dev` has its rules, `saveAddress`,
  `deleteAddress`, `maxAddresses` and the 8 test areas around a made-up center (address/04 needs `--center`)
- **Order (user, 2026-12-19): cart/05 `edit_from_cart` → cart/07 `cart_redesign` → cart/06 `cross_sell`.** The hold is off, the
  plans of cart/05 and cart/06 did not change. cart/07 (PR #58) covers the empty cart, the icons and the line prices
- **cart/05 `edit_from_cart`** merged (PR #63). **cart/07 `cart_redesign`** merged (PR #64).
  **cart/06 `cross_sell`** merged (PR #65): **E5 cart is closed**
- **address/02 `address_data`** merged (PR #72). `hika-dev` has its functions and the 8 test areas with no minimum order (2026-12-20)
- **address/03 `cart_delivery`** merged (PR #79), no deploy needed. `hika-dev`: `config/app.restaurantPhone` is a test number, the real one is
  needed before the release; `seed:config --dev` keeps it from checkout_payment/01 task 09 on
- **address/05 `my_addresses`** merged (PR #84), no deploy needed: **E6 address is closed**
- **checkout_payment/02 `place_order`** merged (PR #88). `hika-dev` has its rules, `placeOrder` and `counters/orders` at 1000 (2026-12-21)
- **checkout_payment/01 `checkout_options`** merged (PR #86). `hika-dev` has `checkoutOptions`, `pickupMinutes`, `branch` and `config/payments`
  with made-up accounts (2026-12-21). Build does 01-04 in order, no separate Backend lane (from the user's «كمل checkout_payment/01»)
- **Next: E7 `checkout_payment/03 transfer_backend`**
- Open for the user, from address/05: one shared «is it the current place» check in place of 4 private ones (`addresses_notice`, `address_form_page`,
  `addresses_page`, `place_sheet`; `DeliveryPlaceState` was not to change) · `_addressName` in `cart_place_row.dart` repeats `addressLabelText`
- For Prep (user, 2026-12-20, address/05 phone run): the look of the «عناويني» screen will be changed as a whole later. Built now with the app's
  centered `EmptyState` for the empty view
- **address/04 `address_form`** merged (PR #83), no deploy needed. `hika-dev` areas are back around the made-up center.
  For Prep: the example of the description is «بجوار البنك الزراعي» (user), the design still draws «بجوار مسجد النور والبوابة الخضراء»
  Design answers (user, 2026-12-20): `pin_off` icon added to core as drawn · the approximate note is orange, the other notes neutral · the icon of
  «أنا في هذا العنوان الآن» stays as the app's button draws it
  No Linux part (user, 2026-12-20): `geolocator_android`, `geolocator_apple` and `geolocator_platform_interface` in place of `geolocator`, whose
  `geolocator_linux` clashes with `connectivity_plus` 7.3.2 over `dbus`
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

## address/03 points still open

- `previewCart` fails on the server with an area chosen: the fee row says «تحدد عند عودة الاتصال» while the phone is online (P2 is for no
  connection only). The same text shows offline for a by phone area, whose row says the restaurant tells the fee. Proposed to the user for a server failure: «تحدد بعد تحديث السلة», not answered
- For Prep, address/04: the texts of «منطقتك غير موجودة» speak of the pickup and the cart, also when the form opens it with no pickup button

## Notes from checkout_payment/02 for the next plans

- 05: `placeOrder` with the same id again answers the stored `status`: after the staff move the order it can be a later one, not only
  `received | awaitingReceipt` as the contract says. The app must accept any order status there

## Log

- 2026-12-18 · pipeline started · history before this date is in `docs/progress/archive.md`
- 2026-12-21 · checkout_payment/01 task 01: Cairo time both ways, clock change nights included (45 tests) · unit 904 / 904
- 2026-12-21 · checkout_payment/01 task 02: `readConfigDoc` moved to core, no behavior change · unit 904 / 904, functions 81 / 81
- 2026-12-21 · checkout_payment/01 task 03: opening hours read as strictly as the app, and the two working days around now (51 tests) · unit 955 / 955
- 2026-12-21 · checkout_payment/01 task 04: the area keeps its minutes, the bill does not change · unit 955 / 955, functions 81 / 81
- 2026-12-21 · checkout_payment/01 task 05: `config/payments` read without ever stopping cash, and the pickup minutes (45 tests) · unit 1000 / 1000
- 2026-12-21 · checkout_payment/01 task 06: `asapOf`: ok, ended or closed, with the last moment of a transfer (24 tests) · unit 1024 / 1024
- 2026-12-21 · checkout_payment/01 task 07: `slotDays`: the two days with their half hour slots, clock change nights included (22 tests) · unit 1046 / 1046
- 2026-12-21 · checkout_payment/01 task 08: the `checkoutOptions` callable, 3 docs at most (46 tests) · unit 1067 / 1067, functions 106 / 106
- 2026-12-21 · checkout_payment/01 task 09: the config seed adds only missing keys, checkout test values, `config/payments` closed in the rules test (20 tests) · unit 1083 / 1083, rules 136 / 136
- 2026-12-21 · checkout_payment/01: `@code-reviewer` pass (0 major, 3 minors and 2 nits → known-issues) · unit 1083, functions 106, rules 136
- 2026-12-21 · checkout_payment/01 task 10: the user okayed the Emulator table · PR #86 merged · `checkoutOptions` and `seed:config --dev` on `hika-dev`, hand values kept
- 2026-12-21 · checkout_payment/02 task 01: `cleanText`, `isPhone`, `readStoredAddress` moved to core, one phone rule (16 tests) · unit 1099 / 1099, functions 106 / 106
- 2026-12-21 · checkout_payment/02 task 02: item, meal, add-on and flavor names and the photo kept from the menu docs (14 tests) · unit 1113 / 1113, functions 106 / 106
- 2026-12-21 · checkout_payment/02 task 03: `DeliveryArea.name` and `readFullAddress` with the description and location (34 tests) · unit 1147 / 1147, functions 106 / 106
- 2026-12-21 · checkout_payment/02 task 04: `readCart` reads and prices the cart with the database or a transaction, `previewCart` uses it · unit 1147 / 1147, functions 106 / 106
- 2026-12-21 · checkout_payment/02 task 05: `parsePlaceOrder`, line notes for orders only (121 tests) · unit 1268 / 1268, functions 106 / 106
- 2026-12-21 · checkout_payment/02 task 06: `orderLinesOf`: the copy of the lines kept in the order (23 tests) · unit 1291 / 1291, functions 106 / 106
- 2026-12-21 · checkout_payment/02 task 07: `changesOf`: every change of one tap, bill, time and transfer (41 tests) · unit 1332 / 1332, functions 106 / 106
- 2026-12-21 · checkout_payment/02 task 08: `compareVersions` and the service gate: maintenance, then an old app (44 tests) · unit 1376 / 1376, functions 106 / 106
- 2026-12-21 · checkout_payment/02 task 09: `buildOrder`: the order doc, its status, contact, time and the hold of a transfer (19 tests) · unit 1395 / 1395, functions 106 / 106
- 2026-12-21 · checkout_payment/02 task 10: `placeOrder`: one transaction, numbers from 1001, code, balance, the same id again (15 Emulator tests) · unit 1397 / 1397, functions 121 / 121
- 2026-12-21 · checkout_payment/02 task 11: refusals in their order, calls at the same time, private values out of the logs (27 tests) · user's (a): the losing call may be `internal` on the Emulator · functions 148 / 148
- 2026-12-21 · checkout_payment/02 task 12: `orders` read by their owner only, missing ones too, never written by the app (15 tests) · rules 151 / 151
- 2026-12-21 · checkout_payment/02 task 13: `seed:config` creates `counters/orders` at 1000 and never lowers it (5 tests) · unit 1402 / 1402, functions 148 / 148
- 2026-12-21 · checkout_payment/02: `@code-reviewer` pass (0 major, 2 minors: one asks the user, one → known-issues; 4 nits → known-issues) · unit 1402, functions 148, rules 151
- 2026-12-21 · checkout_payment/02: user's (a) on review minor 1: a code with a 0 discount stays used up · no change
- 2026-12-21 · checkout_payment/02: the user okayed the sample orders · PR #88 merged · rules, 6 functions and `seed:config --dev` (`counters/orders` added) on `hika-dev`
