# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines. Older log lines: `docs/progress/archive.md`._

## Waiting for user

- **What:** checkout_payment/07 phone run (task 16) · PR #99 open · `@code-reviewer` done, fix round committed · unit 8131 / 8131
- **Why:** the sub-feature ends with the user's run on the phone (`Owner: Shared`)
- **User steps:** connect the phone (RMX2001) with USB debugging and say «كمل» → Claude runs `flutter run --flavor dev -t lib/main_dev.dart`, then the
  check list of task 16 one step at a time (Claude changes `hika-dev` for the change cases and puts it back after) → «تمام» or the problem
- **After the answer:** «تمام» → merge PR #99 → `develop` pulled → no deploy (no backend change) → next: `checkout_payment/08 transfer_screen`
- `hika-dev` checked 2026-12-22: `counters/orders` at 1002, branch with map link, 8 areas (قرية د by phone), `placeOrder` and `staffMessages` deployed

## For Prep (user, 2026-12-22, checkout_payment/06 phone run)

- **Change of L8:** an area with its fee by phone while the restaurant is closed → the order is taken and marked «waiting for the opening», the restaurant
  calls the customer when it opens, and these orders go first, in the order they were sent. Today (as approved) the page blocks it with
  «يمكن إرسال الطلب إلى هذه المنطقة بعد الفتح». Touches `placeOrder` (01/02), the time part of 06, the staff card (04/E8). Open for Prep: from when it can
  be sent while closed, the text the customer sees, the staff card

## Now

- **Merged so far (details in `archive.md`):** E5 cart closed (cart/05, 07, 06) · E6 address closed (address/01-05) · checkout_payment/01-04 merged
  and on `hika-dev` (`checkoutOptions`, `placeOrder`, `counters/orders` at 1000, the 4 transfer callables, `endHolds`, `staffMessages`, both Telegram
  secrets, the bot in the test group «هيكا تجربه»). `config/app.restaurantPhone` is a test number, the real one is needed before the release.
  Prod needs its own bot, group and secrets (E11). Set a secret with `--data-file <file>`, never by pasting in the prompt
- **checkout_payment/05 `checkout_data`** merged (PR #95), no deploy needed (no backend change). **checkout_payment/06 `checkout_screen`** merged (PR #98), no deploy needed (no backend change). **Now: `checkout_payment/07 confirm_order`** (PR #99, waits for the phone run)
  (then 07-09, all in `prep.md` «Ready for Build»). E8 after E7
- Open for the user, from address/05: one shared «is it the current place» check in place of 4 private ones (`addresses_notice`, `address_form_page`,
  `addresses_page`, `place_sheet`; `DeliveryPlaceState` was not to change) · `_addressName` in `cart_place_row.dart` repeats `addressLabelText`
- For Prep (user, 2026-12-20, address/05 phone run): the look of the «عناويني» screen will be changed as a whole later. Built now with the app's
  centered `EmptyState` for the empty view
- Full test suite: `dart run tool/test_all.dart` (about 1 minute, every test file, same count as `flutter test`). A test that
  fails there: confirm it alone with `flutter test <file>`. Out of memory («did not complete»): `test_all.dart 3`
- No closed banner in the cart (user): the `closed` variant of `M5-15-Cart` is out
- `hika-dev` has the cart/01 rules, `previewCart` and seeds (from `develop`, 2026-12-18). cart/03 and cart/04 need no deploy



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
- For 07/08 (code review): `WatchOrder` on a just placed order can emit `NetworkFailure` first, from the phone's copy, before the server snapshot: not an
  error screen until the server answered
- The account phone and the draft phone are checked with `isValidPhone` (fix round): a bad stored phone is a `ServerFailure`, a bad typed one a `noPhone` block

## Notes from checkout_payment/03 for the next plans

- 05: a Vodafone Cash sender is not cleaned by the server: send plain digits · `uploadFile`, `holdExtended`, `receipt`, `cancel` are absent until written
- 08: every upload needs a new `startReceiptUpload`, also when the upload was full but its answer was lost: the same name again is refused
- E11, prod: deploy the Storage rules with `--interactive --force`, or the permission to read Firestore is skipped with no message and every upload is refused

## Log

- 2026-12-18 · pipeline started · history before this date is in `docs/progress/archive.md`
- 2026-12-22 · checkout_payment/06 task 01: `HikaRadioCard` off when `onTap` is null, `InlineAlert` with a second action (7 tests) · unit 7154 / 7154
- 2026-12-22 · checkout_payment/06 task 02: `HikaTabs.page` sublabels, `HikaChoiceChip.slot` (10 tests) · unit 7164 / 7164
- 2026-12-22 · checkout_payment/06 task 03: `slotRange`, `weekdayAndDate`, `phoneGroups` (15 tests) · unit 7177 / 7177
- 2026-12-22 · checkout_payment/06 task 04: `SectionTitle` moved to core, `CartBillRows` out of `CartBillCard` (8 tests) · unit 7185 / 7185
- 2026-12-22 · checkout_payment/06 task 04b: the cart is priced once, accepted prices make no call (13 tests) · `cart_page.dart` touched for the fee snackbar · unit 7196 / 7196
- 2026-12-22 · checkout_payment/06 task 04c: checkout options kept 30 minutes, `fresh`, account phone from the copy on the phone (17 tests) · unit 7208 / 7208
- 2026-12-22 · checkout_payment/06 task 05: the address form starts on an area, `/address` with an `AreaPlace`, the place sheet without «اختيار المنطقة فقط» (13 tests) · unit 7221 / 7221
- 2026-12-22 · checkout_payment/06 task 06: `CheckoutBloc` times and choices, private `restartable` load, `settleDraft` on every answer (39 tests) · unit 7260 / 7260
- 2026-12-22 · checkout_payment/06 task 07: `CheckoutBloc` bill: the cart view on delivery, one pickup pricing kept per cart and balance, `billedLines` (20 tests) · unit 7280 / 7280
- 2026-12-22 · checkout_payment/06 task 08: `CheckoutBloc` account phone, the missing mark and the confirm tap outcomes (26 tests) · unit 7306 / 7306
- 2026-12-22 · checkout_payment/06 task 09: `CheckoutAddressPart` in its six variants, 8 ARB keys (39 tests) · unit 7345 / 7345
- 2026-12-22 · checkout_payment/06 task 10: `CheckoutBranchPart`, 5 ARB keys (14 tests) · unit 7359 / 7359
- 2026-12-22 · checkout_payment/06 task 11: `CheckoutTimePart` and its skeleton, 18 ARB keys (41 tests) · unit 7400 / 7400
- 2026-12-22 · checkout_payment/06 task 12: the time sheet of page 17, 14 ARB keys (23 tests) · unit 7423 / 7423
- 2026-12-22 · checkout_payment/06 task 13: `CheckoutPhonePart` and the phone sheet, 11 ARB keys (29 tests) · unit 7452 / 7452
- 2026-12-22 · checkout_payment/06 task 14: `CheckoutPaymentPart`, 9 ARB keys (21 tests) · unit 7473 / 7473
- 2026-12-22 · checkout_payment/06 task 15: `CheckoutSummary` and `CheckoutFooter`, 9 ARB keys (38 tests) · unit 7511 / 7511
- 2026-12-22 · checkout_payment/06 task 16: `CheckoutPage` with its sheets, outcomes and the forwarding of place, bill and connection (73 tests) · unit 7584 / 7584
- 2026-12-22 · checkout_payment/06 task 17: `/checkout` wired, `CheckoutBloc` in DI, `openPhoneStep`, account rules on the page, one page per cart tap (35 tests) · unit 7620 / 7620
- 2026-12-22 · checkout_payment/06: `@code-reviewer` (1 major, 5 minor, 3 nits) → fix round: offline delivery tap, snackbar retry behind the account, no silent pickup tap, old outcome dropped (6 tests) · unit 7626 / 7626
- 2026-12-22 · checkout_payment/06: phone run on RMX2001, user's «تمام» · PR #98 merged · no deploy · E7/06 closed
- 2026-12-22 · checkout_payment/07 task 01: `loadingLabel` already there, gallery sample and the price case (8 tests) · unit 7634 / 7634
- 2026-12-22 · checkout_payment/07 task 02: `HikaStamp.placed` with `onDone` (11 tests) · unit 7645 / 7645
- 2026-12-22 · checkout_payment/07 task 03: `CartOrdered` with `EmptyCart`, `CartBillOutdated` (15 tests) · unit 7660 / 7660
- 2026-12-22 · checkout_payment/07 task 04: `orderDayOf`, `timeBetween` (24 tests) · unit 7684 / 7684
- 2026-12-22 · checkout_payment/07 task 05: `OrderSendBloc` the answer (39 tests) · unit 7723 / 7723
- 2026-12-22 · checkout_payment/07 task 06: `OrderSendBloc` no answer: the check at 10 s, `Unknown`, the start check (38 tests) · unit 7761 / 7761
- 2026-12-22 · checkout_payment/07 task 07: `CheckoutBloc` takes the `changed` answer (42 tests) · unit 7803 / 7803
- 2026-12-22 · checkout_payment/07 task 08: the alerts over the bill and the marked rows (64 tests) · unit 7864 / 7864
- 2026-12-22 · checkout_payment/07 task 09: the lost time and the lost transfer (12 tests) · unit 7876 / 7876
- 2026-12-22 · checkout_payment/07 task 10: the send alert and the footer by send state (41 tests) · unit 7917 / 7917
- 2026-12-22 · checkout_payment/07 task 11: the checkout sends and follows the answer (70 tests) · unit 7972 / 7972
- 2026-12-22 · checkout_payment/07 task 12: `OrderPlacedBloc` reads the order once (18 tests) · unit 7990 / 7990
- 2026-12-22 · checkout_payment/07 task 13: the card of the confirmation and its texts (52 tests) · unit 8042 / 8042
- 2026-12-22 · checkout_payment/07 task 14: the confirmation page with its motion (22 tests) · unit 8064 / 8064
- 2026-12-22 · checkout_payment/07 task 15: wiring: cart to the stamp with the real router (41 tests) · unit 8104 / 8104
- 2026-12-22 · checkout_payment/07: `@code-reviewer` (1 major, 8 minor, 2 nits) → fix round: the arrived message kept until the shell, a check after a reconnect during a tap, no locked button after a failed cart save, the stamp with reduced motion, the lost transfer alert in `CheckoutState` (27 tests) · the rest in `known-issues.md` · unit 8131 / 8131
