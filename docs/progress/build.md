# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines. Older log lines: `docs/progress/archive.md`._

## Waiting for user

- **What:** checkout_payment/08 task 22, phone run (`Owner: Shared`). PR #113 open. Checked on `hika-dev` (2026-12-24, read only): both methods in `config/payments`,
  `holdMinutes` 60, `reviewMinutes` 10 · Storage rules same as `storage.rules` · `endHolds`, `staffMessages`, `startReceiptUpload`, `submitReceipt`, `cancelWaitingOrder` deployed
- **Why:** `config/payments.instapay.link` is still the seed test link (`example.com`): the user types the real InstaPay link in the Firebase console (never in a file or the chat) · no phone connected
- **Done (2026-12-24):** the user typed the link (read back: `https`, host `ipn.eg`) · RMX2001 on USB
- **Gradle (fixed, 2026-12-24):** the dev build failed on «immutable workspace … modified»: the move of the Gradle home to `F:\dev\.gradle` (05:13) ran while VS Code's Java and Gradle
  extensions were building, so workspaces were split between C and F. Fix (user okayed): `.vscode/settings.json` of `hika_app` and `hika_prep` (local, ignored)
  `java.import.gradle.enabled: false`, `gradle.autoDetect: off`, `java.gradle.buildServer.enabled: off` · daemons stopped · `F:\dev\.gradle\caches\9.3.1` removed. 37 broken files stay in
  `C:\Users\Darwish\.gradle` (unused), the user decides later. Run from `F:\` (upper case) or Dart sees each file twice
- **Now:** the dev build runs on RMX2001 → the check list of task 22, one step at a time
- **After:** Claude reads back only the host of the link → dev build on the phone → the check list of task 22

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
- **checkout_payment/05 `checkout_data`** merged (PR #95), no deploy needed (no backend change). **checkout_payment/06 `checkout_screen`** merged (PR #98), no deploy needed (no backend change). **checkout_payment/07 `confirm_order`** merged (PR #99), no deploy needed (no backend change). **Now: `checkout_payment/08 transfer_screen`** on `feat/transfer-screen`, tasks 01-21 done, `@code-reviewer` and its fix round done, **next: PR and task 22** (the generated plugin files of `linux/`, `macos/`, `windows/` stay out of the commits)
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
- 2026-12-24 · checkout_payment/08: `@code-reviewer` (0 major, 3 minor, 4 nits) → fix round (user): the Home card in every Home state, a send of unknown type no longer replaces a waiting transfer, page 18 rebuilds only `ReceiptPart` on upload progress (11 tests) · nits in `known-issues.md` · unit 8916 / 8916
