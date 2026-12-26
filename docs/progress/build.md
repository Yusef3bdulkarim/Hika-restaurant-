# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines. Older log lines: `docs/progress/archive.md`._

## Before any release (must be done)

- **checkout_payment/09 task 07, the test on Android 13 or newer:** put off by the user (2026-12-26), PR #117 merged without it, an exception for this sub-feature only. The task stays
  `todo` in the plan. **Never start the Android emulator before the user says so.** The phone (RMX2001, Android 11) never shows the sheet (F6). To run it:
  `emulator -avd Pixel_4a -skin 1080x2340` (Android 17; its skin file is missing, `Medium_Phone_API_36.1` has no files)
- **The Android backup decision (user):** the backup can bring the count of the sheet and the «was asked» flag of `firebase_messaging` to a new phone or a reinstall (review 09, minor 2).
  (a) keep the stored data of the app out of the backup (Build's pick) · (b) accept it, into `known-issues.md`

## Order of work (user, 2026-12-26), one chat each

`checkout_payment/10` ✓ → `checkout_payment/11` (branch `feat/local-bill-and-times`, running) → `menu/10` → `orders/01`

## For Prep

- **Android 12 and older, for E10 (Build, 2026-12-25, checkout_payment/09 task 03):** when the notifications are off there, the permission reads `refused`, but the system never
  shows a dialog: a button of the settings page through `TurnOnNotifications` would do nothing, with no message. The sheet of 09 never opens there (F6). Open for Prep: the button opens the phone settings there
- **Transfer end cases (user, 2026-12-25, checkout_payment/08 task 22, for E8):** (a) the app is killed during «إرسال الإيصال»: the receipt arrives (`underReview`) but when the app opens
  again nothing tells the customer it was sent (no page 19, no card) · (b) leaving the hold over view (BACK or «العودة إلى الرئيسية») without «إضافة الأصناف إلى السلة» when the
  cart has items loses those items for good: the card is gone and «طلباتي» is empty. Open for Prep: where the customer sees both (order list, order details)
- **No `checkoutOptions` call (user, 2026-12-24, during checkout_payment/08 task 22):** fewer server calls. The checkout works out «في أقرب وقت» and the slots on the phone,
  from `AppConfig` opening hours and the area's minutes (`DeliveryArea`): no call when the page opens or the address changes. Small mistakes (a wrong phone clock,
  closed by hand not read yet) are accepted: `placeOrder` still checks the time at send (`changed`, 07). **Payment: the 3 methods (cash, Vodafone Cash, InstaPay) always
  on, option (a): the V12 rule (no transfer under 15 minutes before the closing or the slot) is dropped, also in `placeOrder`;** a late transfer is handled by the restaurant
  by phone. Touches 01 (`checkoutOptions`, maybe removed), 02 (`compare.ts` `transferOff`), 05, 06. Open for Prep: `methodOff` when the owner sets a method to `null`, a
  by phone area with a transfer, the hold of a transfer that ends after the closing
- **Payment logos (user, 2026-12-23, during checkout_payment/08 task 12):** the real Vodafone Cash and InstaPay logos in place of the generic icons, in the payment part
  of the checkout and in the transfer screen (`TransferAccountPart`), matching the app and our design. Open for Prep: design review, Claude Design round, where
  the official logo files come from
- **Old rule still in `checkout_payment/00-breakdown.md` (review of 10, nit 1):** D3 and A2 say that a by phone area waits until it opens, and the `orders` schema there has no
  `waitsForOpening` → «changed by plan 10» at both, and one schema line, before the `orders/01` chat reads it

## Now

- **Merged so far (details in `archive.md`):** E5 cart closed (cart/05, 07, 06) · E6 address closed (address/01-05) · checkout_payment/01-04 merged
  and on `hika-dev` (`checkoutOptions`, `placeOrder`, `counters/orders` at 1000, the 4 transfer callables, `endHolds`, `staffMessages`, both Telegram
  secrets, the bot in the test group «هيكا تجربه»). `config/app.restaurantPhone` is a test number, the real one is needed before the release.
  Prod needs its own bot, group and secrets (E11). Set a secret with `--data-file <file>`, never by pasting in the prompt
- **checkout_payment/05 `checkout_data`** merged (PR #95), no deploy needed (no backend change). **checkout_payment/06 `checkout_screen`** merged (PR #98), no deploy needed (no backend change). **checkout_payment/07 `confirm_order`** merged (PR #99), no deploy needed (no backend change). **checkout_payment/08 `transfer_screen`** merged (PR #113), no deploy needed (no backend change). **checkout_payment/09 `order_permission`** merged (PR #117) without its task 07 (see above), no deploy needed (no backend change). **checkout_payment/10 `by_phone_while_closed`** merged (PR #120), `placeOrder` and `staffMessages` on `hika-dev`. **Next: `checkout_payment/11 local_bill_and_times`** (the generated plugin files of `linux/`, `macos/`, `windows/` stay out of the commits). E8 after E7
- Open for the user, from address/05: one shared «is it the current place» check in place of 4 private ones (`addresses_notice`, `address_form_page`,
  `addresses_page`, `place_sheet`; `DeliveryPlaceState` was not to change) · `_addressName` in `cart_place_row.dart` repeats `addressLabelText`
- For Prep (user, 2026-12-20, address/05 phone run): the look of the «عناويني» screen will be changed as a whole later. Built now with the app's
  centered `EmptyState` for the empty view
- A real phone reaches the Firebase Emulator only with `adb reverse` on 8080 / 9099 / 5001 / 9199, `automaticHostMapping: false` in the 4 providers and cleartext on in the debug manifest
  (edits for that build only, never committed). `functions/.secret.local` holds dummy Telegram values, so test orders never reach the group (user, 2026-12-26)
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
- 2026-12-26 · checkout_payment/11 task 01: `previewCart` sends `earn` and `codeRule` (12 tests) · functions unit 1948 / 1948, functions 334 / 334
- 2026-12-26 · checkout_payment/11 task 02: a transfer at any time, the hold is always full (4 tests, 13 old ones gone) · functions unit 1935 / 1935, functions 338 / 338
- 2026-12-26 · checkout_payment/11 task 03: both transfer cards always on, off only for a by phone area · unit 9213 / 9213
- 2026-12-26 · checkout_payment/11 task 04: the change method sheet asks nothing, `CheckoutOptions.transfers` gone (2 tests, 11 old ones gone) · unit 9204 / 9204
- 2026-12-26 · checkout_payment/11 task 05: `priceLines`, the server rules on the phone (59 tests) · unit 9263 / 9263
