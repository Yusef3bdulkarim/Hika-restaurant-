# Checkout and payment / 11 — The bill and the times on the phone

_Status: **approved** · 2026-12-25 · P1-P9 decided one by one · assumptions B1-B14 confirmed (user)._

- **Goal:** the cart opens with its total at once and the checkout knows its times by itself: no `checkoutOptions` call, one `previewCart` per cart
  visit at most, and nothing but a new code waits for a weak connection
- **Branch:** `feat/local-bill-and-times` (from `develop`)
- **API:** `previewCart` (the same request, two more fields in the answer) · `placeOrder` (the same request and answer, no transfer limit by time) ·
  `checkoutOptions` is deleted
- **Out of scope:** the menu, banners, codes and areas in one doc each (Prep step 54) · weak connection in the rest of the app (step 56) · payment
  logos (step 55) · the closed banner of Home, which keeps the time zone of the phone · anything on prod
- **Decision points for the user:** resolved (P1-P9)
- **Starts after:** `checkout_payment/10` is merged, and before `orders/01`

## Decisions (user)

- **P1 When the cart asks the server** ✓ (a) (user, 2026-12-25): once when the cart opens, only if something changed since the last answer, and
  once for a typed code the phone does not know. Everything else is worked out on the phone (live menu, public codes, areas, `config/app`):
  adding from outside, a quantity, a removed line, the area. `placeOrder` stays the last check. Accepted: a balance that changed on another
  phone while the cart is open is told at the confirm
- **P2 Points and balance before the server answers** ✓ (a) (user, 2026-12-25): the phone keeps the balance, the minimum and the points rate of
  the last answer (`previewCart` also sends the rate). Both lines show at once, follow the quantity, and the answer corrects them. The first
  time ever: the gray bar in place of the points until the answer. No extra read, `config/loyalty` stays server only
- **P3 The promo code** ✓ (a) (user, 2026-12-25): the discount shows only after the server said the code is good, for a public code too (it can be
  already used). Until then the total has no discount, with the loading mark of today at the code. Every new code is asked once, typed or from
  Offers (a small change of P1). After that the phone keeps the rule of the code (percent or amount, most discount, least order, end; `previewCart`
  sends it) and works the discount out by itself, on the next visits too
- **P4 The server answers with another total** ✓ nothing is built for it (user, 2026-12-25: too rare, the restaurant does not change prices in the
  middle of the orders, and the confirm checks again). The answer takes the place of the phone's bill, no new message, no task. The alerts that exist
  (a price, an item that is out, the fee, the code) stay as they are
- **P5 The server does not answer, weak connection** ✓ (a) (user, 2026-12-25: the connection there is very weak, few errors wanted). The phone's full
  bill stays, fee too, with no alert: «تعذر تحديث الأسعار» and «تحدد عند عودة الاتصال» go. From the cart to the confirm button nothing waits for the
  server except a new code:
  - «إتمام الطلب» opens the checkout at once, also while the cart is being checked. «تعذر تحميل الأوقات المتاحة» goes
    with `checkoutOptions` (but for a broken config, B13)
  - a new code waits 10 seconds at most (today 60, the default of the plugin), then «تعذر التحقق من الكود» with a retry. It does not stop the
    customer: the confirm checks the code, a good one answers `changed` with the discount, and the customer taps again
  - a check that failed runs again by itself when the connection is back, silent
  - the confirm stays as built in 07 (asks after 10 seconds whether the order arrived, never makes it twice)
- **P6 The pickup bill and the confirm button** ✓ follows from P1 and P5: the pickup bill is the phone's too (no fee), with no `previewCart`, and the
  confirm does not wait for a check that runs
- **P7 The times on the phone** ✓ (a) (user, 2026-12-25): the app works in Cairo time by itself, summer time included (last Friday of April to the last
  Thursday of October), from the real instant of the phone and never from its time zone, so the label the customer picks is the instant the
  restaurant gets. No package. A slot that is gone is still refused by `placeOrder`. A change of the summer time law needs an app update
- **P8 The hold of a transfer near the closing** ✓ (a) (user, 2026-12-25), not Claude's pick: always the full `holdMinutes`, also past the closing or
  the start of the slot. The end of W16 and the 15 minutes of V12 go. A transfer that comes after the closing: the restaurant calls the customer,
  gives the money back or keeps the order for the next day. A by phone area stays cash only: its total is not known yet, and the phone knows the area
- **P9 A transfer method the owner switched off** ✓ (a) (user, 2026-12-25): the three methods always show. The confirm says «لم يعد الدفع عبر فودافون كاش
  متاحا وأصبح الدفع نقدا», as built. «تغيير طريقة الدفع» on the transfer page shows the other method always too, and its refusal is built

## Assumptions (user confirmed, 2026-12-25)

**The bill**
- B1 The phone works out the bill with the same rules as the server (`functions/src/cart/`): live prices and offers, what is out or gone, the code, free
  delivery, the balance, the points. One file of cases is tested on both sides, so they cannot drift apart
- B2 It is worked out again at once when the cart, the menu, the area, the config, the balance switch or an answer changes, from any page
- B3 The menu is not here yet (the first moment of a start) → the prices kept in the cart are used, so the total still shows at once
- B4 The area is not here yet → the gray bars of today until it comes, or until the server answers. Never a total without its fee
- B5 «Something changed» of P1: another cart, code, balance switch, area or account than the last answer of this run of the app, or the first visit
- B6 A new code is asked at once from any page, when the cart is not empty. The same code again, already confirmed, is not asked. A refused one put
  again is asked again
- B7 An answer that comes after the cart changed is not thrown away: its balance, rate and code rule are used for the cart as it is now
- B8 «إتمام الطلب» opens the checkout at once, offline too: the offline message comes at «تأكيد الطلب». With nothing to order it stays off, as today
- B9 An order with a code that was not checked yet sends the code. Good → `changed` with the discount (P5). Bad → the order is placed at the total the
  customer saw, with no code
- B10 A bill of a `changed` answer stays on the checkout until the cart, the area, the method or the balance switch changes, as today. Its balance, rate
  and code go to the cart at once, so the next bill does not bring back a code the server refused

**The times**
- B11 They are worked out again when the page opens, the method, the area or the config changes, the time sheet opens, the app comes back, and at the tap on
  «تأكيد الطلب». No timer
- B12 Closed by hand while the app is open is not known to the phone: the confirm says it (accepted 2026-12-24). After such an answer the config is read
  again (1 read), so the page does not offer the same time
- B13 A config with no hours or no pickup minutes is a mistake of the owner: only then the box «تعذر تحميل الأوقات المتاحة» stays, with its retry

**The server**
- B14 `checkoutOptions` is deleted from the code and from `hika-dev`: no version of the app is out, so nothing else calls it

## How it works

```
live menu ─┐
cart ──────┤                                     ┌▶ bill (with the area)  ─▶ cart page, checkout on delivery
area ──────┼─▶ CartPageBloc ─▶ localBill(...) ───┤
config ────┤        ▲                            └▶ bill (no area)        ─▶ checkout on pickup
rules ─────┘        │
  balance, minimum, │ kept on the phone per account, from the last answer
  points rate, code │
                    └── previewCart, 10 s at most: the cart opens after a change (P1) · a new code (P3)

config + area + Cairo time ─▶ checkoutOptionsOf(...) ─▶ CheckoutBloc: as soon as possible, slots
«تأكيد الطلب» ─▶ placeOrder: placed | changed (the last check of everything)
```

```
previewCart answer (Bill)  + earn     { rate, pointsPerPound } | null         null = points paused
                           + codeRule { type: percent | amount, value, maxDiscount | null, minOrder | null, endsAt } | null
                                      only with a code that is `applied` or `belowMin`
```

`placeOrder` sends the same `Bill` in `changed`, so it has both fields too.

## Server calls

A cart of 3 items with an area and no code is about 13 reads a `previewCart` (user, 2 configs, 3 items, area, 6 categories).

| Moment | Today | After |
|---|---|---|
| a new item from outside, a quantity, a removed line, the balance switch, another area | 1 `previewCart` each | 0 |
| the cart opens after a change | 1 `previewCart` | 1 `previewCart` |
| the cart opens, nothing changed | 0 | 0 |
| a new code | 1 `previewCart` | 1 `previewCart` |
| «إتمام الطلب» | 1 `checkoutOptions` (3 reads), 0 within 30 minutes | 0 |
| pickup for the first time | 1 `checkoutOptions`, 1 `previewCart` | 0 |
| a time that `placeOrder` refused | 1 `checkoutOptions` | 1 read of the config |

Example (4 adds from the menu, 3 quantity changes, checkout): 7 `previewCart` + 1 `checkoutOptions`, about 94 reads → 1 `previewCart`, about 13 reads.
`placeOrder` is the same in both.

---

## 01 — The answer carries the rules

- **Layer:** backend
- **Goal:** `previewCart` sends `earn` and `codeRule` (P2, P3).
- **Touch:** `functions/src/cart/bill.ts` · `functions/src/cart/promo.ts` (`CodeCheck` of `applied` and `belowMin` keeps its rule) ·
  `functions/test/unit/cart/{bill,promo}.test.ts` · `functions/test/functions/{preview-cart,place-order}.test.ts` (whole bills only)
- **Do NOT touch:** the amounts of the bill · `config/loyalty` rules (server only)
- **Done when:** tests: earn with its rate, paused → `null` · a percent code with and without `maxDiscount` and `minOrder`, an amount code, `belowMin` → its rule ·
  no code, not found, expired, used → `null` · every other field as before · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned. `earn` is sent also when the points round down to none, `null` only when paused; `endsAt` is an ISO 8601 UTC string, as in `code`. Outside the list: two fixture lines in
  `test/unit/orders/{build-order,compare,order-doc}.test.ts` (`Bill` needs the fields, `npx tsc --noEmit`). `place-order.test.ts` has no whole bill, so no change there

## 02 — A transfer at any time, a full hold

- **Layer:** backend
- **Goal:** no transfer limit by time, and the hold is always `holdMinutes` (P8).
- **Touch:** `functions/src/checkout/times.ts` (`canTransfer` and `transfer` go) · `functions/src/orders/compare.ts` (`TransferOff` without `time`) ·
  `functions/src/orders/build-order.ts` (`lastTransferMoment` goes) · `functions/src/checkout/checkout-options.ts` (its answer without `transfer`) ·
  `functions/test/unit/checkout/times.test.ts` · `functions/test/unit/orders/{compare,build-order}.test.ts` ·
  `functions/test/functions/{checkout-options,place-order}.test.ts`
- **Do NOT touch:** `byPhone` and `methodOff` · `end-holds.ts`, the 10 more minutes of an upload
- **Done when:** tests: hours to 3:00 ص, a transfer at 2:38 ص → placed, hold to 3:38 ص · a slot of 8:00 م ordered at 7:25 م → placed, a full hour · by phone →
  `byPhone` · a method that is `null` → `methodOff` · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned. 13 old tests removed with the limit they tested, 4 changed to the new behavior. 2:38 ص is orderable only as a pickup with no `lastOrder` (with 2:30 the server says `closed`): the phone run of 15 near the closing comes before 2:30

## 03 — The app has no transfer limit by time

- **Layer:** domain + data + presentation
- **Goal:** the two transfer cards always show, off only for a by phone area (P8, P9).
- **Touch:** `lib/features/checkout/domain/entities/{checkout_options,checkout_draft}.dart` (`transfer`, `transfers` and `TransferLostReason.time` go) ·
  `lib/features/checkout/domain/utils/draft_rules.dart` · `lib/features/checkout/data/models/{checkout_options_model,place_order_model}.dart` ·
  `lib/features/checkout/presentation/bloc/checkout_state.dart` · `lib/features/checkout/presentation/widgets/checkout_payment_part.dart` ·
  `lib/core/l10n/app_ar.arb` and `app_en.arb` (`payCashOnlyTime`, `changeTransferTime` go) + the generated files · their tests
- **Do NOT touch:** the by phone line «الدفع نقدا فقط لهذه المنطقة» · the look of the cards
- **Done when:** tests: both cards on for as soon as possible and for every slot · a by phone area → off with its line, a chosen transfer becomes cash · back to a
  fixed fee area → on again · `methodOff` of an answer → cash and its text · an unknown reason → `FormatException` · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned but for `CheckoutOptions.transfers`: `change_method_sheet.dart` still reads it, so it goes in 04 with the ask of the sheet. The checkout no longer reads it. When the times fail or offline the three methods show (before: cash alone).
  `app_en.arb` had neither key. Outside the list: constructor lines of fixtures only

## 04 — The change method sheet asks nothing

- **Layer:** presentation
- **Goal:** the other transfer method shows at once (P9).
- **Touch:** `lib/features/orders/presentation/widgets/change_method_sheet.dart` · `lib/features/orders/presentation/pages/transfer_page.dart` (`getOptions` goes) ·
  `lib/core/router/app_router.dart` · `test/features/orders/presentation/widgets/change_method_sheet_test.dart` ·
  `test/features/orders/presentation/pages/transfer_page_test.dart` · `test/core/router/app_router_test.dart`
- **Do NOT touch:** `TransferActionBloc` · the refusal alert `transferMethodOff`
- **Done when:** tests: the other method and cash at once, no gray card · `methodOff` → its alert, the sheet stays · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned, with `CheckoutOptions.transfers` out (moved here from 03): entity, model, their tests, the fixture and the `transfers:` lines of the tests

## 05 — The lines at the live prices

- **Layer:** domain
- **Goal:** from a cart and the menu to the `LineStatus` and the offer saving of each line (B1, B3).
- **Touch:** create `lib/features/cart/domain/utils/price_lines.dart` (`priceLines(cart, menu, now)`) · create
  `test/features/cart/domain/utils/price_lines_test.dart`
- **Do NOT touch:** `item_pricing.dart`, `meal_pricing.dart`, `meal_display.dart` (used as they are) · `Cart`, `CartLine`
- **Done when:** tests, the cases of `price-item.test.ts` and `price-meal.test.ts`: ok, price up and down, an offer on and just ended, an item or its size out, item, size,
  add-on or flavor gone · a meal out, a pick out, a pick gone, a price difference · no menu → every line `LineOk` at its own price · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned. `offerSaving` is per piece and also there on a sold out line, as on the server: 06 counts billed lines only. A menu cached in part shows missing lines as `LineRemoved` until the server snapshot (read in the code, for 08)

## 06 — The bill on the phone

- **Layer:** domain
- **Goal:** the same `CartPreview` as the server gives, with no server (B1).
- **Touch:** create `lib/features/cart/domain/entities/bill_rules.dart` (`BillRules`: balance and minimum, `EarnRate`, `CodeRule` or the refusal of a code) · create
  `lib/features/cart/domain/utils/local_bill.dart` · `lib/features/cart/domain/entities/cart_preview.dart` (`earn`, `codeRule`) · create
  `functions/test/fixtures/bill-cases.json` · `functions/test/unit/cart/bill.test.ts` (runs the cases) · create
  `test/features/cart/domain/utils/local_bill_test.dart` (runs the same file) · `test/features/cart/domain/entities/cart_preview_test.dart`
- **Do NOT touch:** `bill.ts`, `promo.ts`, `delivery.ts`: the server is the reference, the app follows it
- **Done when:** the file has at least: no code · percent with its most discount · amount bigger than the items · under the least order · just ended · free delivery reached,
  short by 1, lost through the code · by phone, closed, missing, no area · balance off, on, under the minimum, more than the items · points rounded down,
  paused · a line that is out · an offer saving. Same result in both suites · a code with no rule → no discount and a `null` code state · analyze, build,
  lint clean · tests pass on both sides
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned, 37 cases in the shared file. `localBill` takes the lines of `priceLines` (as `buildBill` does), not the cart. New sealed `CodeRefusal` over not found, expired and used. `earn` and `codeRule` are required in `CartPreview`, so outside the list:
  two `null` lines in `cart_preview_model.dart` until 07, and constructor lines in 20 tests

## 07 — The rules come from the answer

- **Layer:** data
- **Goal:** the answer is read with its rules, kept per account, in 10 seconds at most (P2, P3, P5).
- **Touch:** `lib/features/cart/data/models/cart_preview_model.dart` · `lib/features/cart/data/data_sources/cart_pricing_remote_data_source.dart` (10 seconds) ·
  `lib/features/cart/domain/repositories/cart_pricing_repository.dart` and `lib/features/cart/data/repositories/cart_pricing_repository_impl.dart`
  (`lastRules(uid)`) · create `lib/features/cart/domain/usecases/load_bill_rules.dart` · `lib/core/di/injection.dart` · their tests
- **Do NOT touch:** the request · `LoadLastBill` (goes in 09)
- **Done when:** tests: both fields, each `null` · a missing one, a bad type, percent 0 or 100 → `FormatException` · a stored answer of before this change → dropped, as if
  there was none · nothing stored → no rules · a timeout → a failure · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned. `BillRules.fromAnswer` is the one conversion, in `bill_rules.dart` (added to Touch by the orchestrator, 08 needs it too), for server answers only. `code` and `codeRule` must fit each other. `lastRules` is built on `lastPreview` (no new store): a `changed` answer is not kept on the phone

## 08 — The cart works out its bill

- **Layer:** presentation (bloc)
- **Goal:** `CartPageBloc` gives a bill at once and asks the server only as P1 and P3 say.
- **Touch:** `lib/features/cart/presentation/bloc/cart_page_{bloc,event,state}.dart` · `lib/features/cart/presentation/cart_area_listener.dart` (sends the live area and the
  free delivery of the config) · `lib/core/di/injection.dart` · `lib/features/cart/presentation/pages/cart_page.dart` and
  `lib/features/checkout/presentation/pages/checkout_page.dart` (only what the new state needs to compile) · their tests
- **State:** `cart` · `bill` and `pickupBill` (`CartPreview?`) · `codeCheck` (none, checking, failed) · `useBalance` · `feeChange`. `CartPricing`, `answer`, `statuses`,
  `strip`, `checkoutPending` and `outcome` go. The menu comes from `WatchMenu` (the shared live menu, no new read)
- **Size:** over 150 lines: the state changes shape once, and half a change does not compile
- **Do NOT touch:** `CartBloc` · the look of the page (09) · `CheckoutBloc` (13)
- **Done when:** tests: an add from outside → a new bill, 0 calls · opened after it → 1 call, opened again → 0 · quantity, removed line, balance switch, area, menu, free
  delivery → a new bill at once, 0 calls · a new code → 1 call, no discount before it, the discount after, then right for another quantity with 0 calls ·
  the known code again → 0 calls · refused → its state · an answer after the cart changed → its rules on the new cart · failed or offline → the bill stays, a
  code says it was not checked, the connection back → asked once more · another account → nothing of the last one · area not here → no bill, then the
  bill · `CartBillOutdated` → the next visit asks · the rules of a `changed` answer replace the kept ones, 0 calls · the fee change message as today · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned, but for the changed fee told across two runs of the app (the kept rules have no fee): it goes into 09. Two more state fields, `hasRules` (the gray bar of P2) and `isChecking` (the fee message waits for a running check). `CartRulesReceived` is built, 13 sends it.
  `CheckoutBloc` still uses `LoadLastBill` and waits for a running check until 13, so that use case is deleted in 13, not 09. Outside the list: `app_router_test` (old pricing calls), fixtures. With no config the phone knows no free delivery until the answer

## 09 — The cart page without waiting

- **Layer:** presentation
- **Goal:** the page shows the full bill in every case, and the leftovers go (P2, P4, P5, B8).
- **Touch:** `lib/features/cart/presentation/pages/cart_page.dart` · `lib/features/cart/presentation/widgets/{cart_bill_card,cart_footer,cart_code_section,cart_code_box,
  cart_balance_panel,cart_discounts_card}.dart` · delete `cart_price_error.dart`, `lib/features/cart/domain/usecases/load_last_bill.dart` and
  `lib/features/cart/domain/entities/cart_bill.dart` (`PricedCart` moves to `cart_preview.dart`) · `lib/features/checkout/presentation/{bloc/checkout_bloc,
  bloc/checkout_state,widgets/checkout_summary}.dart` (`CartPreview` in place of `CartBill`) · `lib/core/di/injection.dart` · `lib/core/l10n/app_ar.arb` and
  `app_en.arb` (`cartCodeUnchecked` «تعذر التحقق من الكود» comes, `cartPriceErrorTitle`, `cartPriceErrorMessage`, `cartDeliveryFeeOffline` go) + the generated
  files · their tests
- **Do NOT touch:** the design of the cards · `CartPriceAlert`, `CartLineAlert`, the fee message · «تطبيق» with no connection (its snackbar stays)
- **Done when:** tests: a full bill offline and after a failure, with no alert · the points follow the quantity · the first time ever → the gray bar until the answer · a code
  that was not checked → its text and a retry, no discount · «إتمام الطلب» opens the page while a check runs, and offline, once on a double tap · nothing
  to order → off · 360 × 640 at 130 % font, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned. Approved by the user (2026-12-26): the fee that changed between two runs of the app is told again (`LoadBillRules` gives the kept `PricedCart`, `lastRules` gone), the balance switch moves offline with no snackbar, and with no config a fee can show that the answer or the confirm waives.
  Left for 13, as the checkout still uses them: `LoadLastBill`, `CartBill`, the key `cartPriceErrorTitle`. The unchecked code shows in the existing `InlineAlert` under the code box

## 10 — Cairo time in the app

- **Layer:** domain (core)
- **Goal:** from an instant to the Cairo clock and back, never from the time zone of the phone (P7).
- **Touch:** create `lib/core/utils/cairo_time.dart` · create `test/core/utils/cairo_time_test.dart`
- **Do NOT touch:** `formatters.dart` · the closed banner of Home
- **Done when:** tests, the cases of `cairo-time.test.ts`: winter and summer · the last Friday of April 2026 and 2027, the hour that is skipped · the last Thursday of October, the
  hour that comes twice is its first showing · midnight and the next date · the same result with a local and a UTC `DateTime` · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned. Dates are `DateTime` at midnight UTC, not strings. Compared with the server module on the local Node in both directions: 2026-2027 every minute, 2026-2030 every 15 minutes, 2023-2060 every hour, no difference (2022 had no summer time, the rule starts in 2023)

## 11 — The times on the phone

- **Layer:** domain
- **Goal:** as soon as possible and the slots of the two working days, as the server gives them (P7).
- **Touch:** create `lib/features/checkout/domain/utils/checkout_times.dart` (`checkoutOptionsOf`) · `lib/features/app_config/domain/entities/app_config.dart`
  (`pickupMinutes`, `null` when not set, under 1 fails loudly) · create `functions/test/fixtures/times-cases.json` ·
  `functions/test/unit/checkout/times.test.ts` (runs the cases) · create `test/features/checkout/domain/utils/checkout_times_test.dart` (runs the same file) ·
  `test/features/app_config/domain/entities/app_config_test.dart`
- **Do NOT touch:** `times.ts`, `opening-hours.ts`: the server is the reference · `CheckoutOptions`, `TimeSlot`
- **Done when:** the file has at least: noon, 11:30 م, 1:00 ص, 2:32 ص after the last order, 2:50 ص, 4:00 ص, 10:59 ص · closed by hand · the two nights the clock changes ·
  hours that do not cross midnight. The starts are the same instants in both suites · in the app: pickup, fixed fee, by phone, closed, missing and no
  area · no hours, or pickup with no minutes → `null` · analyze, build, lint clean · tests pass on both sides
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned, 25 cases in the shared file, and a one time sweep of 4,788 instants around the clock changes with no difference. The area comes as in `localBill` (`areaId` with a null `area` when it is gone): an area that is still loading must not reach it. `SlotDay.date` is midnight UTC, right in every phone zone

## 12 — The checkout knows its times

- **Layer:** presentation
- **Goal:** `CheckoutBloc` works out the options by itself (P5, P7, B11-B13).
- **Touch:** `lib/features/checkout/presentation/bloc/checkout_{bloc,event,state}.dart` · `lib/features/checkout/presentation/pages/checkout_page.dart` (sends the config and
  the state of the area, reads the config again after a refused time) · `lib/features/checkout/presentation/widgets/{checkout_time_part,
  checkout_payment_part}.dart` · `lib/core/di/injection.dart` · their tests
- **Size:** over 150 lines, most of it deleted code (`_CheckoutTimesLoad`, `_freshTimes`, `_isDeliveryStale`) and its tests
- **Do NOT touch:** `settleDraft` and `confirmBlockOf` · the time sheet · the by phone card of plan 10
- **Done when:** tests: the options are in the first state, no bars · another method or area → its options in the same state · area not here → bars, then the options · the sheet
  opens, the app comes back, the tap → worked out at that time · a slot that is gone at the tap → its alert, nothing is sent · a time refused by the server →
  the config is asked once, closed by hand then shows · no hours → the box, its retry reads the config · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned. The config comes from the page right after `CheckoutStarted` (the router was not in Touch), so at most the opening frame has bars. A refused time hides the times until one read of the config ended, 10 seconds at most, then the phone goes on with what it knows. A time lost at the tap shows its alert,
  the next tap opens the sheet, as after a refusal of the server. An area told closed, gone or by phone by a `changed` answer counts at once. Outside the list: `app_router_test` (its mock of the times)

## 13 — The checkout has no pricing

- **Layer:** domain + presentation
- **Goal:** the checkout shows the two bills of the cart, and the confirm waits for nothing (P6, B9, B10).
- **Touch:** `lib/features/checkout/presentation/bloc/checkout_{bloc,event,state}.dart` (`PreviewCart`, `CheckoutLoad pricing`, `retryCartBill`, `CheckoutBillOutdated` go) ·
  `lib/features/checkout/presentation/pages/checkout_page.dart` · `lib/features/checkout/presentation/widgets/{checkout_summary,checkout_footer}.dart` ·
  `lib/features/checkout/domain/utils/build_order_request.dart` (a code with no state yet is sent) · `lib/core/di/injection.dart` · their tests
- **Do NOT touch:** `OrderSendBloc` · `order_changes.dart`
- **Done when:** tests: delivery ↔ pickup → its bill at once, 0 calls · a tap while the cart is checked → confirmed · a code not checked → sent, discount seen 0 · a refused
  code → not sent, as today · the bill of a `changed` answer stays until the cart, area, method or switch changes, and a code it refused does not come back then · the earlier transfer cancelled → the
  cart asks once, the balance and the code are back · nothing to order → no send · offline → the message at the tap · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned, with the leftovers of 09 (`LoadLastBill`, `cart_bill.dart`, `cartPriceErrorTitle`) gone. `CheckoutBillOutdated` stays, only to let a held `changed` bill go after an earlier transfer is cancelled. That bill also goes when the live data of the same area changes (closed to open, another fee).
  After an answer to an order sent with no code, the checkout holds the cart without its refused code until something changes. An unchecked code has no sign on the checkout page, only no discount. Outside the list: `app_router.dart`, `checkout_time_part.dart`, comments of `order_request.dart`

## 14 — `checkoutOptions` goes

- **Layer:** backend + data
- **Goal:** nothing of the old call is left (B14).
- **Touch:** delete `functions/src/checkout/{checkout-options,request}.ts` and their tests · `functions/src/index.ts` and its test · `functions/src/checkout/payments.ts`
  (`transfersOf`) and its test · delete `lib/features/checkout/data/models/checkout_options_model.dart`,
  `lib/features/checkout/domain/usecases/get_checkout_options.dart` and their tests · `lib/features/checkout/data/data_sources/checkout_remote_data_source.dart` ·
  `lib/features/checkout/domain/repositories/checkout_repository.dart` · `lib/features/checkout/data/repositories/checkout_repository_impl.dart` ·
  `lib/core/di/injection.dart` · their tests
- **Do NOT touch:** `times.ts`, `readPickupMinutes`, `readPayments`: `placeOrder` uses them
- **Done when:** no `checkoutOptions` left in `lib/`, `test/`, `functions/` but in old comments that name a plan · analyze, build, lint clean · all suites pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned. `request.ts` had no other user. The kept answers of 30 minutes went with the call. Outside the list: comments that named the deleted files, and `config-data.test.ts` checks both transfer methods through `readPayments` in place of `transfersOf`. The function on `hika-dev` is deleted after the merge (15)

## 15 — Review, phone run, merge

- **Layer:** wiring
- **Goal:** the user sees a total with no wait, also on a weak connection.
- **Touch:** none (Build's progress files only)
- **Steps:** `@code-reviewer` on the whole branch · PR · the app and the functions against the local Emulator: 4 adds from the menu → the cart opens with its total,
  one `previewCart` in the log · quantity, balance switch, another area → at once, no call · a good code, a used code, a private code, then another
  quantity · airplane mode: the full bill, no alert, the checkout opens, the message at the confirm · a slow connection (developer options or the network
  limit of the Emulator): nothing waits but a new code, 10 seconds at most · delivery ↔ pickup · the time zone of the phone changed by hand → the slots stay
  in Cairo time · `closedNow` on while the page is open → the confirm says it, then the page shows closed · `vodafoneCash: null` → the confirm says it ·
  a transfer near the closing → a full hour · «تمام» → merge → deploy `previewCart` and `placeOrder` to `hika-dev` from `develop`, delete
  `checkoutOptions` there → one real order
- **Done when:** the user said «تمام» · the logs have no error
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 15. The new app reads `earn` and `codeRule` strictly: `hika-dev` must have the new `previewCart` before it is used there.

## Changes in the other docs (written there, 2026-12-25)

- `00-breakdown.md`: row 11, `checkoutOptions` gone · `00-design-review.md`: T1 and the transfer limit of V12, W16
- `00-architecture.md`: `checkoutOptions` out of the callables, the bill worked out on the phone · `00-project-overview.md` L38: the hold is always full
- The open decision of `prep.md` about the fee row when `previewCart` fails is closed (P5)
