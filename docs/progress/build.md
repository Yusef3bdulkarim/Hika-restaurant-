# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines. Older log lines: `docs/progress/archive.md`._

## Waiting for user

- **What:** checkout_payment/08 `@code-reviewer` (2026-12-24): PASS, no major, 3 minor, 4 nits. Each minor changes behavior outside the approved plan, so the fix round waits for the user
  1. Home card only in the content states: with no connection and no Home cache (or an error) Home shows the full screen state with no `WaitingTransferCard`, so the way back to page 18 is lost. Fix: the card out of the status switch, right under the header
  2. A send found «unknown» after a restart (`isTransfer == null`) replaces the waiting transfer: a cash order sent while a transfer waits, the app dies, it restarts → the transfer loses its Home card, its kept picture and sender, and its hold over is never seen. Fix: replace a waiting order only for `isTransfer == true` (1 bloc test)
  3. Page 18 rebuilds the whole column on each upload progress step. Fix: select the receipt only around `ReceiptPart`, a bool for the footer and the strip
- **Nits → `known-issues.md`:** a failure after the order was read stops following it · 4 reformat hunks in `injection.dart` · `useStorageEmulator` not awaited · the receipt picture stays in the `image_picker` cache, the sender phone in SharedPreferences
- **User:** fix 1, 2, 3 (one fix round, then PR and task 22), or some of them, or none
- **After:** fix round as one task (subagent) → commit → PR to `develop` → task 22

## For Prep

- **Payment logos (user, 2026-12-23, during checkout_payment/08 task 12):** the real Vodafone Cash and InstaPay logos in place of the generic icons, in the payment part
  of the checkout and in the transfer screen (`TransferAccountPart`), matching the app and our design. Open for Prep: design review, Claude Design round, where
  the official logo files come from
- **Change of L8 (user, 2026-12-22, checkout_payment/06 phone run):** an area with its fee by phone while the restaurant is closed → the order is taken and marked «waiting for the opening», the restaurant
  calls the customer when it opens, and these orders go first, in the order they were sent. Today (as approved) the page blocks it with
  «يمكن إرسال الطلب إلى هذه المنطقة بعد الفتح». Touches `placeOrder` (01/02), the time part of 06, the staff card (04/E8). Open for Prep: from when it can
  be sent while closed, the text the customer sees, the staff card

## Now

- **For 08 task 17 (user, 2026-12-23, both points okayed 2026-12-24):** «تغيير الصورة» and «اختيار صورة أخرى» (`onChooseAgain` of `ReceiptPart`) open a choice between «من المعرض» and «الكاميرا»,
  not the gallery straight away. Proposed: a small `HikaBottomSheet` with the two buttons of the empty state (not drawn, okayed) · sheet messages stay an `InlineAlert` in the sheet (okayed) · from 14: the page locks the sender field while sending (X22), and decides `senderTooLong` (no text, unreachable)
- **Merged so far (details in `archive.md`):** E5 cart closed (cart/05, 07, 06) · E6 address closed (address/01-05) · checkout_payment/01-04 merged
  and on `hika-dev` (`checkoutOptions`, `placeOrder`, `counters/orders` at 1000, the 4 transfer callables, `endHolds`, `staffMessages`, both Telegram
  secrets, the bot in the test group «هيكا تجربه»). `config/app.restaurantPhone` is a test number, the real one is needed before the release.
  Prod needs its own bot, group and secrets (E11). Set a secret with `--data-file <file>`, never by pasting in the prompt
- **checkout_payment/05 `checkout_data`** merged (PR #95), no deploy needed (no backend change). **checkout_payment/06 `checkout_screen`** merged (PR #98), no deploy needed (no backend change). **checkout_payment/07 `confirm_order`** merged (PR #99), no deploy needed (no backend change). **Now: `checkout_payment/08 transfer_screen`** on `feat/transfer-screen`, tasks 01-21 done, **next: `@code-reviewer`, then PR and task 22** (the generated plugin files of `linux/`, `macos/`, `windows/` stay out of the commits)
  (then 07-09, all in `prep.md` «Ready for Build»). E8 after E7
- Open for the user, from address/05: one shared «is it the current place» check in place of 4 private ones (`addresses_notice`, `address_form_page`,
  `addresses_page`, `place_sheet`; `DeliveryPlaceState` was not to change) · `_addressName` in `cart_place_row.dart` repeats `addressLabelText`
- For Prep (user, 2026-12-20, address/05 phone run): the look of the «عناويني» screen will be changed as a whole later. Built now with the app's
  centered `EmptyState` for the empty view
- Full test suite: `dart run tool/test_all.dart` (about 1 minute, every test file, same count as `flutter test`). A test that
  fails there: confirm it alone with `flutter test <file>`. Out of memory («did not complete», a crash): run it folder by folder, `flutter test -j 2 test/<folder>` (2026-12-24: 6, 3 and 8 bundles all crashed)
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
- 2026-12-23 · checkout_payment/07 phone run: 4 above and under a marked bill row (user) (1 test) · unit 8132 / 8132
- 2026-12-22 · checkout_payment/07 task 16: phone run on RMX2001, user's «تمام» · PR #99 merged · no deploy · E7/07 closed
- 2026-12-23 · checkout_payment/08 task 01: `firebase_storage`, `image_picker`, `StorageProvider`, iOS texts for the camera and the photos (1 test) · unit 8133 / 8133
- 2026-12-23 · checkout_payment/08 task 02: `ReceiptPicture`, `UploadStep`, `KeptTransfer`, `checkSender` (28 tests) · unit 8161 / 8161
- 2026-12-23 · checkout_payment/08 task 03: `ReceiptRepository`, `KeptTransferRepository` and six use cases (20 tests) · unit 8184 / 8184
- 2026-12-23 · checkout_payment/08 task 04: `waiting_transfer_{uid}` on the phone (51 tests) · unit 8233 / 8233
- 2026-12-23 · checkout_payment/08 task 05: choosing a picture: `ReceiptPickerDataSource`, `ReceiptRepositoryImpl` pick, lost data, the checks of the file (37 tests) · unit 8270 / 8270
- 2026-12-23 · checkout_payment/08 task 06: uploading: `ReceiptRemoteDataSource`, `upload` with progress and cancel (22 tests) · unit 8292 / 8292
- 2026-12-23 · checkout_payment/08 task 07: items of a cancelled order back to the cart: `ReturnLines`, `CartOrderReturned`, `CartReturnedNotice` (21 tests) · unit 8313 / 8313
- 2026-12-23 · checkout_payment/08 task 08: `WaitingTransferBloc` follows the waiting order and says how it ended (49 tests) · unit 8362 / 8362
- 2026-12-23 · checkout_payment/08 task 09: `WaitingTransferBloc` the picture: pick, upload by itself, retry, the sender kept after 0.5 s (53 tests) · unit 8414 / 8414
- 2026-12-23 · checkout_payment/08 task 10: `TransferActionBloc` send, change, cancel (32 tests) · unit 8446 / 8446
- 2026-12-23 · checkout_payment/08 task 11: `HoldTimer`, `HoldCountdown`, `HoldStrip`, `countdown` (45 tests) · unit 8491 / 8491
- 2026-12-23 · checkout_payment/08 task 12: `CopyButton`, `TransferAccountPart` (31 tests) · unit 8522 / 8522
- 2026-12-23 · checkout_payment/08 task 12 follow-up: `HikaIcons.external` on «فتح InstaPay» (user) (1 test) · unit 8523 / 8523
- 2026-12-23 · checkout_payment/08 task 13: `ReceiptPart` in its six states (43 tests) · unit 8566 / 8566
- 2026-12-23 · checkout_payment/08 task 14: `SenderField`, `TransferFooter` (39 tests) · unit 8605 / 8605
- 2026-12-23 · checkout_payment/08 task 15: the back, method and waiting sheets (48 tests) · unit 8653 / 8653
- 2026-12-23 · checkout_payment/08 task 16: `HoldOverView` (31 tests) · unit 8684 / 8684
- 2026-12-24 · checkout_payment/08 task 17: `TransferPage`, `openAppSettings` (80 tests) · unit 8764 / 8764
- 2026-12-24 · checkout_payment/08 task 17 follow-up: no retry on the offline box of the page (user) · unit 8764 / 8764
- 2026-12-24 · checkout_payment/08 task 18: `WaitingTransferCard` on Home (29 tests) · unit 8793 / 8793
- 2026-12-24 · checkout_payment/08 task 19: page 19 for a transfer, the blue stamp, `onStillWaiting` (37 tests) · unit 8830 / 8830
- 2026-12-24 · checkout_payment/08 task 20: the checkout sends transfers, the waiting sheet, `CheckoutBillOutdated` (31 tests) · unit 8861 / 8861
- 2026-12-24 · checkout_payment/08 task 21: wiring: `WaitingTransferListener`, DI, `/transfer/:id`, the shell messages, `/checkout/confirm` gone (43 tests) · unit 8904 / 8904
- 2026-12-24 · checkout_payment/08 task 21 follow-up: the shell tells a hold over with items not put back too (user); the double message in `known-issues.md` (1 test) · unit 8905 / 8905
