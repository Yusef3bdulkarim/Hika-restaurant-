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
- **address/03 `cart_delivery`** merged (PR #79), no deploy needed. `hika-dev`: `config/app.restaurantPhone` is a test number, the real one is
  needed before the release; `seed:config --dev` keeps it from checkout_payment/01 task 09 on
- **address/05 `my_addresses`** merged (PR #84), no deploy needed: **E6 address is closed**
- **checkout_payment/02 `place_order`** merged (PR #88). `hika-dev` has its rules, `placeOrder` and `counters/orders` at 1000 (2026-12-21)
- **checkout_payment/01 `checkout_options`** merged (PR #86). `hika-dev` has `checkoutOptions`, `pickupMinutes`, `branch` and `config/payments`
  with made-up accounts (2026-12-21). Build does 01-04 in order, no separate Backend lane (from the user's «كمل checkout_payment/01»)
- **checkout_payment/03 `transfer_backend`** merged (PR #90). `hika-dev` has its index, Storage rules, the 4 callables, `endHolds` and the bucket
  `hika-dev-3fb2e.firebasestorage.app` (`receipts/` deleted after 2 days, soft delete off) (2026-12-21)
- **checkout_payment/04 `staff_telegram`** merged (PR #92). `hika-dev` has `staffMessages` and both Telegram secrets, the bot is in the test group
  «هيكا تجربه» (2026-12-22). Prod needs its own bot, group and secrets (E11). Set a secret with `--data-file <file>`, never by pasting in the prompt
- **Now: `checkout_payment/05 checkout_data`** on `feat/checkout-data`, all 18 tasks done, `@code-reviewer` next (then 06-09, all in `prep.md` «Ready for Build»). E8 after E7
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

## Notes from checkout_payment/05 (Emulator check, 2026-12-22)

- `staffMessages` runs in the Emulator too and reads the real Telegram secrets through ADC: the test orders 1001-1006 very likely reached the dev
  group «هيكا تجربه». Before the next Emulator run: a `functions/.secret.local` with dummy values, or start without the trigger (user decides)
- `cancelWaitingOrder` keeps `payment.uploadFile` on the cancelled doc; `orderFromJson` accepts it

## Notes from checkout_payment/03 for the next plans

- 05: a Vodafone Cash sender is not cleaned by the server: send plain digits · `uploadFile`, `holdExtended`, `receipt`, `cancel` are absent until written
- 08: every upload needs a new `startReceiptUpload`, also when the upload was full but its answer was lost: the same name again is refused
- E11, prod: deploy the Storage rules with `--interactive --force`, or the permission to read Firestore is skipped with no message and every upload is refused

## Log

- 2026-12-18 · pipeline started · history before this date is in `docs/progress/archive.md`
- 2026-12-21 · checkout_payment/04 task 01: `readFullOrder`: the whole stored order read strictly for the group (93 tests) · unit 1680 / 1680
- 2026-12-21 · checkout_payment/04 task 02: `format.ts`: clock, day, money, phone, HTML escape and size words for the group (24 tests) · unit 1704 / 1704
- 2026-12-21 · checkout_payment/04 task 03: `order-card.ts`: the message of an order and its item messages (Y7), `cardKey` (35 tests) · unit 1739 / 1739
- 2026-12-21 · checkout_payment/04 task 04: `notices.ts`: the receipt caption, the cash and cancel replies (16 tests) · unit 1755 / 1755
- 2026-12-21 · checkout_payment/04 task 05: `telegram.ts`: sendText, editText, sendPicture with a typed answer for every refusal, no token in any result (71 tests)
- 2026-12-21 · checkout_payment/04 task 06: `steps.ts`: what the group still misses, in order, from the order and its record (27 tests) · unit 1853 / 1853 · tests type-check with `tsc` too
- 2026-12-21 · checkout_payment/04 task 09: `telegram:groups`: prints the groups the bot is in with their ids, never the token (25 tests) · unit 1878 / 1878
- 2026-12-21 · checkout_payment/04 task 07: `syncOrder`: read, send one step, write it down, again until nothing is missing, the order never written (21 Emulator tests) · unit 1878 / 1878, functions 330 / 330
- 2026-12-21 · checkout_payment/04 task 08: `staffMessages` trigger on `orders/{id}`, retry, one at a time, both secrets on it only; `staff_messages` closed (12 tests) · unit 1885 / 1885, rules 177 / 177, functions 330 / 330
- 2026-12-21 · checkout_payment/04: `@code-reviewer` pass (0 major, 7 minors/nits: 3 fixed in one round, 2 → known-issues, 2 ask the user) · unit 1888, functions 332, rules 177
- 2026-12-21 · checkout_payment/04 fix round: the card stays split once its items were sent · Storage errors log a code only · shared `cancelText`, `STATUSES`, `readIntFrom` (5 tests) · unit 1888 / 1888, functions 332 / 332
- 2026-12-22 · checkout_payment/04 task 10: the user okayed the samples · PR #92 merged · `staffMessages` deployed to `hika-dev` (second try) · live order 9001 reached the group · E7/04 closed
- 2026-12-22 · checkout_payment/05 task 01: `phone_rules` and the json readers (`asJsonMap`, `readPresent`, `readNullableInt`) shared in core, `cartLineToRequest` public (9 tests) · unit 6458 / 6458
- 2026-12-22 · checkout_payment/05 task 02: `Order`, `OrderPlace`, `OrderTime`, `OrderPayment`, `TransferAccount` entities, private data out of `toString` (29 tests)
- 2026-12-22 · checkout_payment/05 task 03: `OrdersRepository`, `TransferRepository`, `WatchOrder`, `StartReceiptUpload`, `SubmitReceipt`, `ChangePayment`, `CancelWaitingOrder` (11 tests)
- 2026-12-22 · checkout_payment/05 task 04: `orderFromJson`: a stored order read strictly, lines keep the cart key, absent transfer fields = not yet (58 tests)
- 2026-12-22 · checkout_payment/05 task 05: `OrdersRemoteDataSource` and `OrdersRepositoryImpl`: one order live, `exists` from the server only (29 tests)
- 2026-12-22 · checkout_payment/05 task 06: `TransferRemoteDataSource` and `TransferRepositoryImpl`: the 4 transfer callables with the typed refusals (87 tests)
- 2026-12-22 · checkout_payment/05 task 07: `CheckoutOptions`, `AsapState`, `SlotDay`, `TimeSlot`, `dayPartOf`, `TimeChoice`, `CheckoutDraft` (53 tests)
- 2026-12-22 · checkout_payment/05 task 08: `settleDraft`, `transferBlockOf`, `confirmBlockOf`: what stays chosen and what stops the confirm (55 tests)
- 2026-12-22 · checkout_payment/05 task 09: `OrderRequest`, `SeenBill`, `buildOrderRequest`: the order as the customer saw it (39 tests) · `noAddress` also for an area alone
- 2026-12-22 · checkout_payment/05 task 10: `PlaceOrderResult`, `OrderRefusal`, `OrderChange`, `orderChangesOf` in page order (72 tests)
- 2026-12-22 · checkout_payment/05 task 11: checkout repositories, `SentOrder`, `GetCheckoutOptions`, `OrderIdFor`, `PlaceOrder`, `CheckSentOrder`, `ForgetSentOrder` (31 tests)
- 2026-12-22 · checkout_payment/05 task 14: the sent order kept per account under `sent_order_{uid}`, a bad value removed (29 tests)
- 2026-12-22 · checkout_payment/05 task 15: `accountPhone` on the profile repository, `GetAccountPhone`, read from the phone's copy when offline (16 tests)
- 2026-12-22 · checkout_payment/05 task 12: `checkoutOptions` request and strict answer, `CheckoutRemoteDataSource`, `CheckoutRepositoryImpl.options` (91 tests)
- 2026-12-22 · checkout_payment/05 task 16: `Branch` in `AppConfig` for pickup, absent = null, a bad one fails the config (13 tests)
- 2026-12-22 · checkout_payment/05 task 13: `placeOrder` request and answer, `newOrderId`, every unsure answer is `OrderUnsure` (97 tests)
- 2026-12-22 · checkout_payment/05 task 17: orders and checkout wiring in `get_it`, `GetAccountPhone` (15 tests) · unit 7139 / 7139
- 2026-12-22 · checkout_payment/05 task 18: contract check on the Emulator: 6 orders, 4 options answers, every refusal and change parsed, nothing fixed
