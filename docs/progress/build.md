# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines. Older log lines: `docs/progress/archive.md`._

## Waiting for user

- **What:** address/04 phone run (task 12): the dev build is on the phone (Android 11), the test areas of `hika-dev` are around the point the user sent
- **The user:** the check list in the chat (task 12 of the plan, without the approximate location: Android 12 and newer only), then «تمام» or the problem
- **After «تمام»:** merge the PR → `npm run seed:areas -- --dev` with no center → `git switch develop` → address/05 `my_addresses`
- For Prep: the example of the description is «بجوار البنك الزراعي» (user, 2026-12-20), the design still draws «بجوار مسجد النور والبوابة الخضراء»
- To look at: the note blinks when an Android alert closes · «عنوان جديد» for one frame on an edit · the looks listed in the `Result:` of 08 and 09

## Now

- **address/01 `address_backend`** merged (PR #57), before E5 ends by the user's decision. `hika-dev` has its rules, `saveAddress`,
  `deleteAddress`, `maxAddresses` and the 8 test areas around a made-up center (address/04 needs `--center`)
- **Order (user, 2026-12-19): cart/05 `edit_from_cart` → cart/07 `cart_redesign` → cart/06 `cross_sell`.** The hold is off, the
  plans of cart/05 and cart/06 did not change. cart/07 (PR #58) covers the empty cart, the icons and the line prices
- **cart/05 `edit_from_cart`** merged (PR #63). **cart/07 `cart_redesign`** merged (PR #64).
  **cart/06 `cross_sell`** merged (PR #65): **E5 cart is closed**
- **address/02 `address_data`** merged (PR #72). `hika-dev` has its functions and the 8 test areas with no minimum order (2026-12-20)
- **address/03 `cart_delivery`** merged (PR #79), no deploy needed. `hika-dev`: `config/app.restaurantPhone` is a test number, the real one is
  needed before the release; `seed:config --dev` clears it
- **Next: address/04 `address_form`** on `feat/address-form`: tasks 01-11 done, waits (above).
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

## Log

- 2026-12-18 · pipeline started · history before this date is in `docs/progress/archive.md`
- 2026-12-20 · address/03 task 01: the areas in two sorted parts, with search; `search_text` moved to core (17 tests) · 5241 / 5241
- 2026-12-20 · address/03 task 03: `CartPageBloc` waits for the area of the account and prices with it (34 tests) · 5275 / 5275
- 2026-12-20 · address/03 task 04: `feeChange`: the delivery fee is not the one the customer knows, until it is seen (46 tests) · 5321 / 5321
- 2026-12-20 · address/03 task 05: the core sheet takes a fixed header, a fixed height and stays above the keyboard (12 tests) · 5333 / 5333
- 2026-12-20 · address/03 task 06: `AreasBloc`: the live areas and the query of the areas sheet (27 tests) · 5360 / 5360
- 2026-12-20 · address/03 task 07: `AreaRow`, `AreasHeader`, `AreasList`, `AreasSkeleton`: the areas sheet in its 6 states (51 tests) · 5411 / 5411
- 2026-12-20 · address/03 task 08: `showAreaPicker` with «منطقتي غير موجودة», `dialPhone` (40 tests) · 5451 / 5451
- 2026-12-20 · address/03 fix: the areas search field stays while there is text in it, also under 8 areas (user, 1 test)
- 2026-12-20 · address/03 task 09: `CartPlaceRow`, `CartAreaClosedAlert`: where the order goes, in every state (35 tests) · 5487 / 5487
- 2026-12-20 · address/03 fix: `HikaButton.primary` can lead with an icon, the phone on «الاتصال بالمطعم» as drawn (user, 1 test)
- 2026-12-20 · address/03 task 10: the bill says the fee of the area: paid, free with the old one struck, by phone, later or offline (9 tests) · 5497 / 5497
- 2026-12-20 · address/03 task 11: `CartAreaListener`: the bill follows the place from app start; snackbar when the place is not saved (28 tests) · 5525 / 5525
- 2026-12-20 · address/03 task 12: the delivery row, the closed alert, the areas and the fee notice on the real cart (55 tests) · 5580 / 5580
- 2026-12-20 · address/03: `@code-reviewer` pass (2 minors: the save-failed message stays on the screen, fixed, 1 test; the offline fee text waits for the user; nits → known-issues) · 5581 / 5581
- 2026-12-20 · address/03 task 13: the user okayed the phone run · `hika-dev` areas put back · no deploy needed
- 2026-12-20 · address/03: PR #79 merged
- 2026-12-20 · address/04 task 01: what the form can ask about the phone location (13 tests) · 5594 / 5594
- 2026-12-20 · address/04 task 02: reads one good point from the phone, with a typed answer for the rest; Android and iOS parts of `geolocator` only (43 tests) · 5637 / 5637
- 2026-12-20 · address/04 task 03: what the form needs from the core field, chip, button and dialog (16 tests) · 5653 / 5653
- 2026-12-20 · address/04 task 04: `AddressFormBloc`: area, description and name with the live lists (42 tests) · 5695 / 5695
- 2026-12-20 · address/04 task 05: `AddressFormBloc`: the location, the nearest area and the far warning (55 tests) · 5750 / 5750
- 2026-12-20 · address/04 fix: coming back to the app never opens the Android «turn on» window (M13, 1 test) · 5751 / 5751
- 2026-12-20 · address/04 task 06: `AddressFormBloc`: the save, what it waits for and how it ends (73 tests) · 5824 / 5824
- 2026-12-20 · address/04 task 07: `AddressLocationBlock`: the location part of the form in its 7 looks (41 tests) · 5865 / 5865
- 2026-12-20 · address/04 task 08: `AddressAreaField`, `FieldNoteLine`: the area with its fee, time and warnings (32 tests) · 5897 / 5897
- 2026-12-20 · address/04 task 09: `AddressNameField`: the three names and the typed one (39 tests) · 5936 / 5936
- 2026-12-20 · address/04 task 10: `AddressFormPage`: the whole form, new and edit (86 tests) · 6022 / 6022
- 2026-12-20 · address/04 task 11: the form opens at `/address`, with two dev buttons in the account tab (25 tests) · 6047 / 6047
- 2026-12-20 · address/04: `@code-reviewer` pass (3 minors: the old failure message fixed, 1 test, two wait for the user; nits → known-issues) · 6048 / 6048
- 2026-12-20 · address/04: two decisions of the user after the review: the save asks for the account of the form again, back cancels the wait for the location (30 tests) · 6078 / 6078
- 2026-12-20 · address/04 fix: the example of the description is «بجوار البنك الزراعي» (user) · 6078 / 6078
