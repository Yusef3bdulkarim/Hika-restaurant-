# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines. Older log lines: `docs/progress/archive.md`._

## Before any release (must be done)

- **checkout_payment/09 task 07, the test on Android 13 or newer:** put off by the user (2026-12-26), PR #117 merged without it, an exception for this sub-feature only. The task stays
  `todo` in the plan. **Never start the Android emulator before the user says so.** The phone (RMX2001, Android 11) never shows the sheet (F6). To run it:
  `emulator -avd Pixel_4a -skin 1080x2340` (Android 17; its skin file is missing, `Medium_Phone_API_36.1` has no files)
- **The Android backup decision (user):** the backup can bring the count of the sheet and the «was asked» flag of `firebase_messaging` to a new phone or a reinstall (review 09, minor 2).
  (a) keep the stored data of the app out of the backup (Build's pick) · (b) accept it, into `known-issues.md`

## Order of work (user, 2026-12-26), one chat each

`checkout_payment/10` → `checkout_payment/11` → `menu/10` → `orders/01`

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
- **Change of L8 (user, 2026-12-22, checkout_payment/06 phone run):** an area with its fee by phone while the restaurant is closed → the order is taken and marked «waiting for the opening», the restaurant
  calls the customer when it opens, and these orders go first, in the order they were sent. Today (as approved) the page blocks it with
  «يمكن إرسال الطلب إلى هذه المنطقة بعد الفتح». Touches `placeOrder` (01/02), the time part of 06, the staff card (04/E8). Open for Prep: from when it can
  be sent while closed, the text the customer sees, the staff card

## Now

- **Merged so far (details in `archive.md`):** E5 cart closed (cart/05, 07, 06) · E6 address closed (address/01-05) · checkout_payment/01-04 merged
  and on `hika-dev` (`checkoutOptions`, `placeOrder`, `counters/orders` at 1000, the 4 transfer callables, `endHolds`, `staffMessages`, both Telegram
  secrets, the bot in the test group «هيكا تجربه»). `config/app.restaurantPhone` is a test number, the real one is needed before the release.
  Prod needs its own bot, group and secrets (E11). Set a secret with `--data-file <file>`, never by pasting in the prompt
- **checkout_payment/05 `checkout_data`** merged (PR #95), no deploy needed (no backend change). **checkout_payment/06 `checkout_screen`** merged (PR #98), no deploy needed (no backend change). **checkout_payment/07 `confirm_order`** merged (PR #99), no deploy needed (no backend change). **checkout_payment/08 `transfer_screen`** merged (PR #113), no deploy needed (no backend change). **checkout_payment/09 `order_permission`** merged (PR #117) without its task 07 (see above), no deploy needed (no backend change). **Next: `checkout_payment/10 by_phone_while_closed`** (the generated plugin files of `linux/`, `macos/`, `windows/` stay out of the commits). E8 after E7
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
- 2026-12-24 · checkout_payment/08: `@code-reviewer` (0 major, 3 minor, 4 nits) → fix round (user): the Home card in every Home state, a send of unknown type no longer replaces a waiting transfer, page 18 rebuilds only `ReceiptPart` on upload progress (11 tests) · nits in `known-issues.md` · unit 8916 / 8916
- 2026-12-24 · checkout_payment/08 task 22 fix: the sender error stays above the footer and the keyboard, `WidgetsBindingObserver` on `TransferPage` (user) (2 tests) · unit 8918 / 8918
- 2026-12-25 · checkout_payment/08 task 22 fixes (user): `+20` in the sender number (`SenderNumberFormatter`), «فتح InstaPay» once on a double tap, no keyboard again after a sheet · the TalkBack copy label not reproduced in code (test added, check on the phone) (23 tests) · unit 8941 / 8941
- 2026-12-25 · checkout_payment/08 task 22: phone run okayed (user), the five fixes checked on RMX2001 · not testable there: C2 / C3, C9, C21 · `hika-dev`: orders 1019-1037 stay as test data · unit 8941 / 8941
- 2026-12-25 · checkout_payment/09 task 01: `firebase_messaging` 17.2.0, push registration off on both systems · unit 8941 / 8941
- 2026-12-25 · checkout_payment/09 task 02: the rule of the sheet, `OpenPushPrompt`, `TurnOnNotifications` (53 tests) · unit 8994 / 8994
- 2026-12-25 · checkout_payment/09 task 03: the permission of the phone and the stored count (66 tests) · unit 9060 / 9060
- 2026-12-25 · checkout_payment/09 task 04: `PushPromptBloc` (20 tests) · unit 9080 / 9080
- 2026-12-25 · checkout_payment/09 task 05: `showPushPromptSheet`, `PushSampleCards` (46 tests) · unit 9126 / 9126
- 2026-12-25 · checkout_payment/09 task 06: page 19 opens the sheet, DI, router (65 tests) · unit 9191 / 9191
- 2026-12-25 · checkout_payment/09: `@code-reviewer` (0 major, 2 minor, 2 nits) → fix: the sheet closes on the answer also from under another route (2 tests) · backup minor waits for the user, nits in `known-issues.md` · unit 9193 / 9193
- 2026-12-26 · checkout_payment/10 task 01: `nextOpening` (12 tests) · functions unit 1900 / 1900
- 2026-12-26 · checkout_payment/10 task 02: the time never stops a by phone order (11 tests, 1 replaces an old one) · functions unit 1910 / 1910
- 2026-12-26 · checkout_payment/10 task 03: `waitsForOpening` on the order, written and read (22 tests) · functions unit 1930 / 1930, functions 334 / 334
- 2026-12-26 · checkout_payment/10 task 05: `Order.waitsForOpening` in the app (10 tests) · unit 9203 / 9203
- 2026-12-26 · checkout_payment/10 task 04: the silent staff card with when to call (6 tests) · functions unit 1936 / 1936, functions 334 / 334
