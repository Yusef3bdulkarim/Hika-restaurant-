# App shell / 05 — Weak connection

_Status: **approved** · 2026-12-26 · P1, P2 = (a) · assumptions E1-E20 confirmed (user)._

- **Goal:** on a very weak connection the app opens in 3 seconds with what the phone has, says an error only after 30, never locks a page for 60, and loads
  a quarter of the photo bytes
- **Branch:** `feat/weak-connection` (from `develop`)
- **API:** no callable changes its request or answer · `menu_items` and `combos` get an optional `thumbUrl`, copied to `public/catalog` with the rest of the doc ·
  `placeOrder` writes the small photo on the order lines
- **Review:** `00-weak-connection.md`, W1-W6 (user, 2026-12-26)
- **Out of scope:** orders (W7, written in `orders/05-09` and `11`) · «تأكيد الطلب» (`checkout_payment/07` P1) · `previewCart` (10 seconds, `checkout_payment/11` P5) ·
  Google sign-in · page 19 · the location · the real photos · new packages (none needed) · anything on prod
- **Decision points for the user:** resolved (P1, P2)
- **Starts after:** `menu/10` is merged, and before `orders/01`

## Decisions (user, 2026-12-26)

- **P1 The late answer says «maintenance» or «old version»** ✓ (a) (user, 2026-12-26). W1: after 3 seconds the app opens with the settings on the phone, the real ones come later.
  Example: the restaurant turned maintenance on at 8:00 م. Ahmed opens the app at 8:05 م on a weak connection. The menu opens after 3 seconds with
  yesterday's settings, and at the 12th second the answer comes: maintenance.
  (a) nothing moves in front of him: the answer is kept on the phone, the next opening shows the maintenance page, and `placeOrder` refuses an order meanwhile (built) ·
  (b) the app goes to the maintenance page at once, wherever he is, also in the middle of choosing an item. (a): rare, and the server already
  protects the order. (b) needs a listener over the whole app and care for the pages open at that moment
- **P2 The words after 30 seconds** ✓ (a), the words as written (user, 2026-12-26). W2: with a network and no answer in 30 seconds, an error shows with «إعادة المحاولة». The two screens of today are both wrong for it:
  «لا يوجد اتصال بالإنترنت» is only for no network at all (W2), and «حدثت مشكلة من جهتنا» says that the fault is ours.
  Example: a new customer opens the menu in a far village, his phone shows one bar of network, and nothing came for 30 seconds.
  (a) the same screen and picture as no connection, with other words: «الاتصال ضعيف» and «التحميل مستمر ويمكن إعادة المحاولة الآن» ·
  (b) «حدثت مشكلة من جهتنا» as it is, no new text. (a): no new look, so no Claude Design round

## Assumptions (user confirmed, 2026-12-26)

**The network**
- E1 «No network at all» = the phone says it has none (`connectivity_plus`, as today). Unknown counts as online. A Wi-Fi with no internet behind it counts as weak
- E2 A new failure `WeakConnectionFailure`: there is a network, and no answer in time. `NetworkFailure` stays for no network at all in everything this plan touches

**Opening (W1)**
- E3 The settings come from one listen of `config/app`: the copy of the phone, then the answer of the server, then it stops. Still 1 read. The refresh when the app comes back stays as it is
- E4 The answer came within 3 seconds → the copy is never used. No network at all → the copy at once
- E5 A copy that says maintenance is not enough while there is a network: the splash goes on waiting, 30 seconds at most, then that page shows. Without this a customer who
  opened the app during yesterday's maintenance would see that page again today, with the restaurant open
- E6 The account: a copy of `users/{uid}` is enough to open. The server is still asked behind it (the same 1 read), so the copy stays fresh for the checkout. No copy → as today

**First load (W2, W6)**
- E7 30 seconds from the start of the load, or from a retry. The menu starts loading with the app, so a customer who stayed 30 seconds on the welcome page may meet the error at once on Home
- E8 One rule for: splash, Home, menu, search, offers, item, meal, the areas and the addresses. What is on the phone shows at once, as today
- E9 After the error the listener goes on, an answer opens the screen by itself, the splash too
- E10 «إعادة المحاولة» stops the listener, makes Firestore connect again (`disableNetwork`, `enableNetwork`: its own wait between tries can reach a minute), and listens again. Two
  retries together connect once

**Buttons (W5, W6)**
- E11 One helper for the calls that are safe to repeat: `submitReceipt`, `changePayment`, `cancelWaitingOrder`, `saveAddress`, `deleteAddress`, `completeProfile`. The 15 seconds of a try are
  counted by the app and cover all of it: the limit of the plugin does not cover the renewal of the sign-in token before the call
- E12 A try that fails fast because of the connection → the second starts after 3 seconds, and both together never pass 30. Any real answer of the server, a refusal too, ends it: no second try. No network at all → no second try, the
  failure at once
- E13 `startReceiptUpload`: one try, 20 seconds (W4)
- E14 «الاتصال ضعيف حاول مرة أخرى» shows where the offline message of the same button shows today, with the same retry. What has no «إعادة المحاولة» today (the change method
  sheet, the phone page) keeps its own button, which is the retry
- E15 An address that did not go, or did not come back, says «تعذر حذف العنوان» or «تعذر استرجاع العنوان» in every case, no network too (W6), with «إعادة المحاولة»

**Receipt upload (W4)**
- E16 The first two tries that fail: the next one after 3 seconds, the box still says «جار الرفع». The third → the failed box, and a new try 30 seconds after each failed one, behind it. A tap on
  «إعادة المحاولة» → «جار الرفع», and the count starts again
- E17 It stops when the order does not wait any more, the hold ended, another picture was chosen, or there is no network at all (the network back → a try at once, as today). A broken
  picture is not tried again
- E18 At 0 the box says «جار الرفع» with its empty bar and no number

**Photos (W3)**
- E19 `thumbUrl`, square 468. Small: the menu rows, best sellers, similar items, the search, the offers, the cart, the meal picks, the collapsed bar, the flying photo, the Home item cards, the
  tile of the meals, the order lines. Big: the item page, the meal page, the wide meal cards, a Home banner that takes the photo of its item. A category and a banner keep
  their one photo: we export a category photo at 468
- E20 The item page: the big one fails → the small one stays, with no failed box, and the big one is tried again as W3b. A photo on a page behind another one, or in a tab that is
  not open, waits: nothing is asked for it

## How it works

```
NetworkStatus (core) ── no network at all? ──┬──────────────────┬───────────────────┐
                                             ▼                  ▼                   ▼
config/app ─ listen ─▶ firstAnswer(copy after 3 s, fail after 30 s)   SafeCallable   HikaNetworkImage
public/catalog ──────▶ firstAnswer(copy at once, fail after 30 s)     15 s + 15 s    5 s, 15 s, then a tap
addresses ───────────▶ firstAnswer(copy at once, fail after 30 s)
                              │ nothing in time: network → WeakConnectionFailure · none → NetworkFailure
                              └ the listener goes on: a later answer passes
```

```
lib/core/network/network_status.dart     hasNetwork: Stream<bool>, the last value first · isOffline
lib/core/result/first_answer.dart        sealed LiveAnswer<T>: FromServer(value) · FromCopy(value) · NoCopy · AnswerFailed(failure)
                                         firstAnswer(answers, hasNetwork, copyAfter, failAfter, trustsCopy) → Stream<ApiResult<T>>
lib/core/firebase/safe_callable.dart     SafeCallable.call(name, data) → Object? · throws WeakConnectionException
lib/core/widgets/network_scope.dart      InheritedWidget: isOffline, for the photos
```

## Server calls

| Moment | Today | After |
|---|---|---|
| a start | 1 read of the config, 1 of the account, 1 catalog | the same |
| «إعادة المحاولة» of a first load | 0, it repeats the old failure | 1 read when the answer comes |
| a button with no answer | 1 call | 2 calls at most |
| a receipt that does not go, for an hour | 1 to 2 calls | about 35 `startReceiptUpload` at most (2 reads, 1 write each), for that customer only |
| the photos of 45 items | about 4.9 MB | about 1.2 MB |

---

## 01 — Is there a network

- **Layer:** core + data
- **Goal:** one place that knows whether the phone has a network, for everybody who asks at any time (E1).
- **Touch:** create `lib/core/network/network_status.dart` · delete `lib/features/connectivity/data/data_sources/connectivity_data_source.dart` ·
  `lib/features/connectivity/data/repositories/connectivity_repository_impl.dart` · `lib/core/di/injection.dart` · their tests
- **Do NOT touch:** `ConnectivityBloc`, `ObserveConnectivity`
- **Done when:** tests: Wi-Fi, mobile, none · a second listener gets the last value at once (the plugin gives the first value to its first listener only) · before any value → not
  offline, nothing emitted · an error of the plugin → the last value stays · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — The wait for the first answer

- **Layer:** core
- **Goal:** one rule for «the copy after 3 seconds» and «the error after 30» (E2, E4, E5, E7, E9). `orders/05` uses it too.
- **Touch:** create `lib/core/result/first_answer.dart` · `lib/core/error/failure.dart` (`WeakConnectionFailure`) · create `test/core/result/first_answer_test.dart` ·
  `test/core/error/failure_test.dart`
- **Do NOT touch:** `SharedLiveResult` · the Firebase mapper
- **Done when:** tests with `fake_async`: the server at 2 s → only it · the copy, then nothing → the copy at 3 s, the server later → it passes · `copyAfter` 0 → the copy at once ·
  a copy that is not trusted → at 30 s, the server before that → only it · no network → the copy at once, none → `NetworkFailure` at once · the network goes at 5 s → the same then ·
  nothing for 30 s, or only «no copy» → `WeakConnectionFailure`, a later answer passes · after the first server answer everything passes with no wait · a real error passes at once ·
  cancelled → no timer left · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — The catalog waits 30 seconds, the retry really tries

- **Layer:** core + data
- **Goal:** menu, banners, codes and areas follow the rule (E7-E10).
- **Touch:** `lib/core/result/shared_live_result.dart` · `lib/core/firebase/firestore_provider.dart` (`reconnect()`) ·
  `lib/features/menu/data/repositories/menu_repository_impl.dart` · `lib/features/home/data/repositories/banners_repository_impl.dart` ·
  `lib/features/offers/data/repositories/promo_codes_repository_impl.dart` · `lib/features/address/data/repositories/delivery_areas_repository_impl.dart` ·
  `lib/core/di/injection.dart` · their tests
- **Shape:** `start()`: a value is here or the first answer is awaited → nothing · the last result is a failure → stop, reconnect when there is a network, listen again
- **Do NOT touch:** `CatalogDataSource`, the parsers, the blocs
- **Done when:** tests: an empty copy with a network → nothing, at 30 s `WeakConnectionFailure`, the answer at 40 s → the value · with no network → `NetworkFailure` at once · `start()` after a
  failure → a new listener, one reconnect for two calls together · with a value → no new listener, no reconnect · a second subscriber gets the latest result · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — The addresses wait 30 seconds

- **Layer:** data
- **Goal:** the first load of the addresses follows the same rule (W6, E8).
- **Touch:** `lib/features/address/data/repositories/addresses_repository_impl.dart` (`watchAddresses`: a watch that follows a failed one reconnects first) · `lib/core/di/injection.dart` ·
  its test
- **Do NOT touch:** `save`, `delete` (11) · `AddressesBloc`
- **Done when:** tests: a copy with addresses → at once, `isFromServer` false · an empty copy with a network → nothing until 30 s · none → at once · the retry → one reconnect ·
  analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — The settings of the restaurant in 3 seconds

- **Layer:** domain + data + presentation (bloc)
- **Goal:** `AppConfigBloc` has a config after 3 seconds at most when the phone has one (W1, E3-E5).
- **Touch:** `lib/features/app_config/data/data_sources/app_config_remote_data_source.dart` (`watchAppConfig()`: the copy, then the server, then it closes) ·
  `lib/features/app_config/data/repositories/app_config_repository_impl.dart` · `lib/features/app_config/domain/repositories/app_config_repository.dart` · create
  `lib/features/app_config/domain/usecases/load_app_config.dart` · `lib/features/app_config/presentation/bloc/app_config_bloc.dart` (`LoadAppConfig` restartable, follows the stream) ·
  `lib/core/di/injection.dart` · their tests
- **Do NOT touch:** `AppConfigRefreshed` and `GetAppConfig` · `AppConfig`
- **Done when:** tests: the answer at 1 s → one `AppConfigLoaded` · at 12 s → the copy at 3 s, then the new one, no loading between · a maintenance copy → waits, the answer → it ·
  no copy → error at 30 s, the answer later → loaded · a broken doc on the server after a copy → the copy stays · a doc that is not on the server → `ServerFailure` · a retry while the first
  load runs → one load · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — The account from the copy

- **Layer:** data
- **Goal:** a customer who has a profile on the phone never waits for the server at the start (W1, E6).
- **Touch:** `lib/features/auth/data/data_sources/profile_remote_data_source.dart` (`profileExists`) · its test · `test/features/auth/data/repositories/profile_repository_impl_test.dart`
- **Do NOT touch:** `WatchSession`, `readProfile`
- **Done when:** tests: a copy that exists → true at once, one server read behind it, its failure said to nobody · no copy, or a copy that says «no profile» → the server decides, as today ·
  analyze clean · tests pass · the known issue «Splash waits for the session» loses its part about the profile read
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — The splash opens by itself

- **Layer:** presentation
- **Goal:** the splash follows the rule of the first load, and an answer after the error opens it (W2, E9, P1 (a), P2).
- **Touch:** `lib/features/app_config/presentation/bloc/splash_{bloc,event,state}.dart` (`SplashProblemKind.weak`; start and retry share one restartable handler that goes on listening after a
  problem) · `lib/features/app_config/presentation/pages/splash_page.dart` · `lib/core/l10n/app_ar.arb` and `app_en.arb` (`weakTitle` «الاتصال ضعيف», `weakMessage` «التحميل مستمر ويمكن
  إعادة المحاولة الآن») + the generated files · their tests
- **Do NOT touch:** the gates, the look of the page · «جار تجهيز القائمة» after 3 seconds
- **Done when:** tests: a copy → Home at 3 s · no network and no copy, first opening → «لا يوجد اتصال بالإنترنت» at once · a network → the loading, the weak problem at 30 s · the answer after either →
  the welcome page by itself · the retry → the loading again · the late config of P1 → no navigation · a returning guest with a failure → Home, as today · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — The weak screen

- **Layer:** core + presentation
- **Goal:** every first load says the right words after 30 seconds (P2, E8).
- **Touch:** `lib/core/presentation/view_status.dart` (`weakEmpty`, `emptyStatusOf(failure)` in place of the 8 copies) · `lib/core/widgets/{state_views,hika_status_view}.dart`
  (`WeakConnectionFullScreen`) · the blocs `menu`, `search`, `item_details`, `meal_details`, `home`, `offers`, `addresses`, `areas` · the pages `menu`, `search`, `item_details`, `meal_details`, `home`,
  `offers`, `addresses` and `lib/features/address/presentation/widgets/areas_list.dart` · their tests
- **Size:** over 150 lines: the new status makes every `switch` on `ViewStatus` ask for its case
- **Do NOT touch:** the offline and the error screens · the skeletons
- **Done when:** tests: each bloc: `NetworkFailure` → offline, `WeakConnectionFailure` → weak, others → error · offers with a weak and a server failure → error · a value after the failure → the content · each
  page shows the words and its retry · 360 × 640 at 130 % font, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — A call in two tries

- **Layer:** core (data)
- **Goal:** one helper that ends in 30 seconds at most (W5, E11, E12).
- **Touch:** create `lib/core/firebase/safe_callable.dart` · `lib/core/error/exceptions.dart` (`WeakConnectionException`) · `lib/core/firebase/firebase_failure_mapper.dart` (one function for the errors of a
  safe call) · `lib/core/di/injection.dart` · their tests
- **Do NOT touch:** `FunctionsProvider` · `mapFirebaseException`
- **Done when:** tests with `fake_async`: an answer → one call · nothing for 15 s → a second call with the same data, its answer is given · nothing for 30 s → `WeakConnectionException` · `unavailable` at
  1 s → the second call at 4 s · at 14 s → the end at 30 s · a refusal → at once, one call · no network → one call at most, `NetworkFailure` · iOS `unknown` → as `unavailable` · an answer of the first try that comes
  during the second → used once · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 10 — The buttons of the transfer page

- **Layer:** data + presentation
- **Goal:** send the receipt, change the method and cancel in 30 seconds at most, with the right words (W5, E13, E14).
- **Touch:** `lib/features/orders/data/data_sources/transfer_remote_data_source.dart` · `lib/features/orders/data/repositories/transfer_repository_impl.dart` ·
  `lib/features/orders/presentation/bloc/transfer_action_{bloc,state}.dart` (`TransferActionRefusal.weak`) · `lib/features/orders/presentation/pages/transfer_page.dart` ·
  `lib/features/orders/presentation/widgets/{change_method_sheet,waiting_transfer_sheet}.dart` · `lib/core/l10n/app_ar.arb` and `app_en.arb` (`weakTryAgain` «الاتصال ضعيف حاول مرة أخرى») + the
  generated files · `lib/core/di/injection.dart` · their tests
- **Do NOT touch:** the lock of the page while a call runs · the refusals
- **Done when:** tests: the three calls go through the helper, `startReceiptUpload` in one try of 20 s · weak → its words, the page opens again, the sender and the picture still there, the retry sends the
  same · no network → «لا يوجد اتصال بالإنترنت» · the order ended meanwhile → as today · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 11 — Addresses and the phone number

- **Layer:** data + presentation
- **Goal:** save, delete, «تراجع» and the phone page follow W5 (W6, E14, E15).
- **Touch:** `lib/features/address/data/data_sources/addresses_remote_data_source.dart` · `lib/features/address/data/repositories/addresses_repository_impl.dart` ·
  `lib/features/address/presentation/bloc/{addresses_bloc,addresses_state,address_form_bloc,address_form_state}.dart` (`isOffline` and `RestoreFailure.offline` go, `AddressFormOutcome.weak`) ·
  `lib/features/address/presentation/addresses_notice.dart` · `lib/features/address/presentation/pages/address_form_page.dart` ·
  `lib/features/auth/data/data_sources/profile_remote_data_source.dart` · `lib/features/auth/data/repositories/profile_repository_impl.dart` ·
  `lib/features/auth/presentation/bloc/phone_{bloc,state}.dart` (`PhoneError.weak`) · `lib/features/auth/presentation/pages/phone_page.dart` · `lib/core/di/injection.dart` · their tests
- **Do NOT touch:** the undo rules, `wasCurrent` · the limits and the refusals
- **Done when:** tests: save weak → its words with the retry, the form as typed · delete with no answer → the card back, «تعذر حذف العنوان», the same with no network, the retry from another page works · undo the
  same with its words · the phone page weak → its words, the number still there · «already has a profile» on the second try → success · an offline iPhone → the offline words (closes that known
  issue of cart 02) · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 12 — The receipt goes on by itself

- **Layer:** presentation
- **Goal:** the upload tries until it goes, while the hold stands (W4, E16-E18).
- **Touch:** `lib/features/orders/presentation/bloc/waiting_transfer_{bloc,event}.dart` · `lib/features/orders/presentation/widgets/receipt_part.dart` (no number at 0) · their tests
- **Do NOT touch:** `UploadReceipt`, `ReceiptRepositoryImpl`, `StorageProvider` · the quality of the picture · the kept transfer
- **Done when:** tests with `fake_async`: fails twice then works → «جار الرفع» all the way, then uploaded · three fails → the failed box, a try 30 s later that works → uploaded by itself, no «جار الرفع»
  between · a tap while one waits → one upload, not two · the order ended, another picture, another account, closed → no more tries · no network → no tries, back → one at once · a broken
  picture → the empty box, no try · 0 → no number, not read as 0 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 13 — The small photo in the app

- **Layer:** domain + data + presentation
- **Goal:** every small photo asks for the small file (W3, E19).
- **Touch:** `lib/features/menu/domain/entities/{menu_item,meal}.dart` (`thumbUrl`, `smallPhoto` = the small one, else the big one) ·
  `lib/features/menu/data/models/{menu_item_model,meal_model}.dart` (blank = none) · `lib/features/menu/data/mappers/menu_mapper.dart` · `lib/features/menu/domain/utils/build_tiles.dart` ·
  `lib/features/cart/domain/utils/line_details.dart` · the widgets of `menu`, `cart`, `home` and `offers` that E19 names · their tests
- **Do NOT touch:** `category.imageUrl`, `build_banners.dart`, `meal_card.dart`, `item_stage_hero.dart` (15)
- **Done when:** tests: read, missing, null, blank · not a string → the doc is left out, as `imageUrl` · an item with no small one → the big one · each widget of E19 asks for the right file · analyze clean ·
  tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 14 — A photo tries again by itself

- **Layer:** core (widget) + wiring
- **Goal:** a failed photo loads with no tap (W3b, E20).
- **Touch:** `lib/core/widgets/hika_network_image.dart` · create `lib/core/widgets/network_scope.dart` · `lib/app.dart` (the scope, from `ConnectivityBloc`) · their tests, `test/app_test.dart`
- **Do NOT touch:** the look of the failed box, the tap on it, the disk cache
- **Done when:** tests: fails → loading, again at 5 s, again at 20 s, then the failed box · works at the second → the photo · a tap → loads · no network, then back → the photos on the screen load, once each ·
  behind another page or in a closed tab → nothing asked, back on it → goes on · removed from the tree → no timer left · no scope above it → works, with no reload on the return ·
  analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 15 — The item page starts with the small one

- **Layer:** core (widget) + presentation
- **Goal:** the photo of the row is there at once, the big one takes its place (W3, E20).
- **Touch:** `lib/core/widgets/hika_network_image.dart` (`previewUrl`) · `lib/features/menu/presentation/widgets/item_stage_hero.dart` ·
  `lib/features/menu/presentation/pages/{item_details_page,meal_details_page}.dart` · their tests
- **Do NOT touch:** the size and the frame of the photo
- **Done when:** tests: the small one shows while the big one loads, then the big one, with no skeleton or jump between · the small one not on the phone → the skeleton, then whichever comes first · the big one fails →
  the small one stays, no failed box · no small one → as today · read once by screen readers · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 16 — The small photo on the server

- **Layer:** backend + tool
- **Goal:** the order lines keep the small photo, and `tool/hika_photo` makes it (W3).
- **Touch:** `functions/src/cart/menu-docs.ts` (`thumbUrl`, optional) · `functions/src/orders/order-lines.ts` (the small one, else the big one, in `imageUrl`) · their tests in
  `functions/test/unit/` · `tool/hika_photo/hika_photo.py` (`small`, one file of 468 × 468, WebP 85, in place of `thumb`, which no screen asks for) · `tool/hika_photo/test_hika_photo.py`
- **Do NOT touch:** `catalog.ts` (it copies the whole doc) · the shape of an order line · the seeds (the photos are placeholders)
- **Done when:** tests: an item and a meal with a small photo, without one, a bad type → a bad doc as `imageUrl` · the tool writes one `small` of 468 × 468 and the big ones as before · build, lint, `test:unit`,
  the tests of the tool clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 17 — Review, phone run, merge

- **Layer:** wiring
- **Goal:** the user sees it on a connection as weak as the villages.
- **Touch:** none (Build's progress files only)
- **Before:** a small proxy on the PC between the phone and the local Emulator, which can slow the answers, hold them, or cut them, with the phone still «online» (Build makes it for the run, not
  committed). «No network at all» is tried with airplane mode against `hika-dev`: over the cable the phone reaches the Emulator in airplane mode too
- **Steps:** `@code-reviewer` on the whole branch · PR · the check list: a normal start → no difference · answers held → Home after 3 seconds, nothing says an error · a config changed meanwhile → used when it
  comes · the app data cleared and answers held → the loading, the weak screen at 30 seconds, answers let go → it opens by itself · the retry · airplane mode and cleared data → «لا يوجد اتصال بالإنترنت» at
  once · save an address, delete one, the phone page, send a receipt, change the method, cancel: held → back in about 30 seconds with everything typed · a receipt cut three times → the failed box, then
  uploaded by itself · photos cut → they come by themselves · one item with a small photo of its own → the row, then the item page · the stuck case: the first message of Firestore let through, the
  rest held (review «For the plan») · «تمام» → merge → deploy `placeOrder` to `hika-dev` from `develop`
- **Done when:** the user said «تمام» · the logs have no error
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 17.

**Not checked:** the upload on an iPhone (no iPhone build yet, E11).

## Changes in the other docs

- `menu/00-breakdown.md`: `thumbUrl?` in the schema of `menu_items` and `combos`, A3 · `menu/00-photo-identity.md`: the sizes · `app_shell/00-breakdown.md`: row 05
- `orders/05`, `06`, `07`, `08`, `09`, `11`: W4, W5, W7, each marked «changed 2026-12-26». `08` P7: page 21 stops after 20 tries
