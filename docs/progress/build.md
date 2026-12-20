# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines. Older log lines: `docs/progress/archive.md`._

## Waiting for user

- **What:** address/04 task 02 is stopped before any code: `geolocator` 14.2.0 does not resolve with `connectivity_plus` 7.3.2
- **Why:** `geolocator_linux` needs `dbus ^0.7.3`, `connectivity_plus` 7.3.2 needs `nm 0.6.0` → `dbus ^0.8.0`. Linux code only, the app does not ship it
- **The user picks:** (a) `connectivity_plus: ^7.3.1` (resolves to 7.3.1; same Dart and Android code, without one iOS fix for apps with several
  Flutter engines), **my pick** · (b) keep 7.3.2 with `dependency_overrides: dbus: ^0.8.1`, a version `geolocator_linux` does not support
- **After the answer:** task 02 goes on as planned, with that line of `pubspec.yaml` added to its scope
- **Found for task 02 (package source):** `intervalDuration: 1 s` must be passed, then Google's service gives no point older than 1 s on
  Android 12 and older (phones without Google services not checked) · `accuracy` is 0.0 when unknown → check `hasAccuracy` ·
  `getLocationAccuracy` throws a raw `PlatformException` `PERMISSION_DENIED` · `getPositionStream` is cached until cancelled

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
- **Next: address/04 `address_form`** on `feat/address-form` : task 01 done, task 02 waits (above). `geolocator` is approved with the plan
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
- 2026-12-20 · address/03 fix: `HikaButton.primary` can lead with an icon, the phone on «الاتصال بالمطعم» as drawn (user, 1 test)
- 2026-12-20 · address/03 task 10: the bill says the fee of the area: paid, free with the old one struck, by phone, later or offline (9 tests) · 5497 / 5497
- 2026-12-20 · address/03 task 11: `CartAreaListener`: the bill follows the place from app start; snackbar when the place is not saved (28 tests) · 5525 / 5525
- 2026-12-20 · address/03 task 12: the delivery row, the closed alert, the areas and the fee notice on the real cart (55 tests) · 5580 / 5580
- 2026-12-20 · address/03: `@code-reviewer` pass (2 minors: the save-failed message stays on the screen, fixed, 1 test; the offline fee text waits for the user; nits → known-issues) · 5581 / 5581
- 2026-12-20 · address/03 task 13: the user okayed the phone run · `hika-dev` areas put back · no deploy needed
- 2026-12-20 · address/03: PR #79 merged
- 2026-12-20 · address/04 task 01: what the form can ask about the phone location (13 tests) · 5594 / 5594
