# Checkout and payment / 05 — Checkout data (app)

_Status: **approved** · 2026-12-20 · P1-P3 = (a) · assumptions U1-U24 confirmed (user).
Changed 2026-12-20 with plan 08: no live query for a waiting order (U20 dropped), `Order` has `promoCode`._

- **Goal:** the app can ask what is open for an order, build the order from what the customer saw, send it without ever making it
  twice, name every change that comes back, and follow the order live. No screen yet: 06, 07 and 08 show all of it.
- **Branch:** `feat/checkout-data` (from `develop`)
- **API:** callables `checkoutOptions` (01), `placeOrder` (02), `submitReceipt`, `startReceiptUpload`, `changePayment`,
  `cancelWaitingOrder` (03) · Firestore `orders` (own orders, live) and `users/{uid}` (own phone)
- **Out of scope:** any Bloc, page or text (06-08) · uploading the picture, `firebase_storage`, `image_picker`, the rules of the sender
  field, returning the items after a hold that ended (08) · emptying the cart (07) · orders list, invoice, names of add-ons and
  flavors in an order (E8) · any `functions/` or Rules change · new packages (none needed)
- **Decision points for the user:** resolved (P1-P3)
- **Starts after:** 02 and 03 are merged and on `hika-dev`

## Decisions (user, 2026-12-20: all = (a))

- **P1 Checkout opens after as soon as possible has ended** (2:20 ص, still open, 45 minutes do not fit any more). When the restaurant is closed
  the first slot is chosen by itself (breakdown A3). Here the first slot is noon the next day.
  (a) nothing is chosen, the time part shows «انتهى استقبال الطلبات الفورية اليوم» and the customer picks a time · (b) the first slot
  is chosen by itself, as when closed. **My pick: (a)**: somebody who orders at 2:20 ص wants to eat now, and a quick tap would book
  noon by mistake
- **P2 Numbers that moved only because of another change.** An item is sold out, so a percentage code takes off less.
  (a) one alert for the cause («نفد صاروخ الجمبري اليوم»), the bill shows the new numbers · (b) an alert for every number that moved.
  **My pick: (a)**: the approved `cout` drawing has one alert. A changed delivery fee always has its own alert, whatever the cause
- **P3 An order that did arrive although the app never got the answer,** found when the app opens again.
  (a) the cart still has the same items → it is emptied, with a message · the customer changed it since → it is not touched, only the message ·
  (b) the cart is never touched, only the message. **My pick: (a)**: with (b) the same food stays in the cart and is easily ordered twice

## Assumptions (user confirmed, 2026-12-20)

**Order id and lost answers**
- U1 The id is written on the phone, with the items of the cart, **before** the order is sent. The app closed in the middle → the next open knows
  what to ask about. It cannot be written → the order is sent all the same, and only the open page remembers the id
- U2 One id per account, kept until the order is there and the cart was emptied. `changed`, a refusal and «not there» keep it: the next
  try uses the same id, so a late first call can never make a second order
- U3 **Sure answers:** `placed`, `changed`, a refusal, and errors that stop a call before it runs. **Everything else is not sure:** no
  connection, timeout, `internal`, an answer the app cannot read. Not sure → the app asks the server for the order itself
- U4 That question goes to the server only, never to the copy on the phone. No connection → no answer, not «not there»
- U5 The call waits 60 seconds, as long as the function itself may run. A shorter wait could say «لم يصل الطلب» while the order
  is still being made

**What is sent**
- U6 Lines: only the billed ones, at the price in the bill. The code is sent only when the bill applied it, the balance only when the bill used it. So the server
  compares with exactly what was on the screen
- U7 By phone area: the time is sent as «as soon as possible», the server keeps none
- U8 The phone is cleaned as at sign-up (Arabic digits, spaces) and has its rules. The account phone is read when checkout opens, from the copy on the
  phone too, and is the default in every new order

**Time and payment choices**
- U9 First opening: as soon as possible when it can be had, else the first slot when closed, else P1. No address yet and closed → nothing, until
  there is an address
- U10 New times arrive (another address, pickup, the app comes back): a choice that is still there stays. One that is gone → nothing is chosen, with its
  reason. Nothing is chosen by itself after that
- U11 A chosen slot is checked only when the area gives slots. Through a closed area or a by phone one it is kept, so the next good address still has it
- U12 A transfer that is not possible any more (time, by phone area, method switched off) → cash is chosen, and stays chosen if the transfer
  comes back
- U13 What stops the confirm button, first one wins: every item out · no address · area closed or gone · by phone area while closed · no time ·
  no phone. What the page does with each one is 06 (breakdown D2)

**What changed**
- U14 The list is in page order: address, time, payment, items, fee, code, balance
- U15 The code counts as lost when the new bill does not apply it. The balance has its own alert when the balance itself changed or can no
  longer be used
- U16 The same food has the same key, so each change knows its row in the bill

**Order on the phone**
- U17 An order keeps what E7 shows or needs to return: number, status, place, time, items as cart lines, promo code, total, fee, points, payment, who cancelled.
  E8 adds the rest. The contact phone is not read
- U18 Times of an order are shown in the time zone of the phone, as in the rest of the app. The slots come from the server ready to show
- U19 An order not on the phone and no connection = `NetworkFailure`. The server says it is not there = `NotFoundFailure`
- U20 Dropped (08 P3): the phone remembers its waiting order, the server is never asked for one
- U21 An order doc the app cannot read: `ServerFailure`. It still counts as «there» in U3

**Config and privacy**
- U22 `config/app.branch` missing → no branch data, 06 decides what pickup shows. A bad one fails the whole config, as `freeDelivery` and
  `maxAddresses` do. The map link must be `https`
- U23 Phone, address, sender and account never appear in a `toString`: in debug builds a printed state would show them
- U24 The answers of the four transfer calls need no new `Failure` type (table below). All of them are safe to send again (03 R18)

## Error maps

`placeOrder`:

| Server answer | App |
|---|---|
| `placed` | `OrderPlaced` |
| `changed` | `OrderChanged` |
| `failed-precondition` with a reason of 02 | `OrderRefused` |
| `failed-precondition` without one · `invalid-argument` · `unauthenticated` · `permission-denied` · `not-found` · `resource-exhausted` | `ApiFailure`, the shared mapper: surely not made |
| anything else | `OrderUnsure` |

The four transfer calls:

| Server answer | App |
|---|---|
| reason `orderMissing` · `notWaiting` · `holdOver` | `ValidationFailure({'order': 'missing'})` · `'notWaiting'` · `'holdOver'` |
| reason `methodOff` · `pictureMissing` | `ValidationFailure({'method': 'off'})` · `({'picture': 'missing'})` |
| anything else | `mapCallableException` |

`checkoutOptions`: `mapCallableException`, an answer that cannot be read → `ServerFailure`.

## Domain shape

```
lib/features/orders/                        (imports cart entities)
OrderStatus        awaitingReceipt · received · underReview · receiptRejected · preparing · onTheWay · ready · delivered · cancelled
Order              id · number · status · createdAt · place · time? · lines: List<CartLine> · promoCode? · total · deliveryFee? · points? · payment · cancelledBy?
sealed OrderPlace      DeliveredTo(areaName, description) · PickedUp
sealed OrderTime       ExpectedAt(at) · BookedFor(from, to)                         null = by phone
PaymentMethod          cash · vodafoneCash · instapay
sealed OrderPayment    CashPayment · TransferPayment(method, account, holdUntil, reviewMinutes, isHoldExtended, uploadFile?, isReceiptSent)
sealed TransferAccount VodafoneCashAccount(number, name) · InstapayAccount(address, name, link?)
CancelledBy            customer · hold

lib/features/checkout/                      (imports orders, cart, address entities)
CheckoutOptions    place: ok | byPhone | none | closed | missing · asap · days · transfers
sealed AsapState   AsapOk(minutes?, transfer) · AsapEnded · AsapClosed(opensAt?)
SlotDay            day: tonight | today | tomorrow · date · slots        TimeSlot   start · from · to · transfer
DayPart            noon · evening · afterMidnight
sealed TimeChoice  NoTime(lost?: asapEnded | closed | slotGone) · AsapChoice · SlotChoice(slot)
CheckoutDraft      method: delivery | pickup · place: DeliveryPlace · time · phone? · payment
OrderRequest       id · lines · promoCode? · useBalance · addressId? · time · phone · payment · seen(discount, deliveryFee?, balance)
sealed PlaceOrderResult  OrderPlaced(number, status) · OrderChanged(preview, time?, transferOff?) · OrderRefused(refusal) · OrderUnsure
sealed OrderRefusal      ProfileMissing · UnderMaintenance · UpdateNeeded · AddressGone · TransferWaiting(orderId)
sealed OrderChange       AreaClosedNow · AreaGone · FeeByPhoneNow · TimeLost(reason) · TransferLost(reason: time | byPhone | methodOff)
                         PriceChanged(key, oldPrice, newPrice) · LineOut(key) · MealPartOut(key, itemId) · LineGone(key)
                         FeeChanged(oldFee?, newFee) · CodeLost(state?) · DiscountChanged(discount) · BalanceChanged(state?)
SentOrder (stored)       id · cart
sealed SentOrderCheck    NothingSent · SentOrderArrived(id, cart) · SentOrderNotThere(id)
```

On the phone: `sent_order_{uid}` = `{ id, cart }`.

---

## 01 — Shared helpers in core

- **Layer:** core (refactor, no behavior change)
- **Goal:** one copy of what checkout and orders need from auth and cart.
- **Touch:** move `lib/features/auth/domain/profile/phone_rules.dart` → `lib/core/utils/phone_rules.dart` and its test · the import in
  `complete_profile.dart` · `lib/core/utils/json_readers.dart`: `asJsonMap`, `readPresent`, `readNullableInt`, from the private ones of
  `cart_preview_model.dart`, which uses them · `lib/features/cart/data/models/cart_preview_model.dart`: the request of one line becomes public
  (`cartLineToRequest`) · `test/core/utils/json_readers_test.dart`
- **Do NOT touch:** existing tests, except import lines
- **Done when:** one copy of each · tests of the three readers · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `phone_rules` and its test moved to `core/utils` · `asJsonMap`, `readPresent`, `readNullableInt` public in `json_readers.dart`
  (9 tests) · `cartLineToRequest` public. No behavior change

## 02 — Order entity

- **Layer:** domain
- **Goal:** a stored order as typed values (shape above, U17, U23).
- **Touch:** create under `lib/features/orders/domain/entities/`: `order.dart` (`Order`, `OrderStatus`, `OrderPlace`, `OrderTime`, `CancelledBy`) ·
  `order_payment.dart` (`PaymentMethod`, `OrderPayment`, `TransferAccount`) · their tests
- **Do NOT touch:** the cart entities (`CartLine` and `Points` are used as they are)
- **Done when:** tests: equality per type · the list of lines cannot be changed · `toString` of the order, the place and the accounts holds no
  address, name, number or link · analyze clean · tests pass · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `order.dart`, `order_payment.dart` as drawn (29 tests). `toString`: `Order(id, number, status)`, `DeliveredTo(areaName)`,
  `VodafoneCashAccount()`, `InstapayAccount(hasLink)`. All nullable props `required`

## 03 — Orders contracts and use cases

- **Layer:** domain
- **Goal:** what 06-08 can call about an order.
- **Touch:**
  - create under `lib/features/orders/domain/repositories/`: `orders_repository.dart` (`Stream<ApiResult<Order>> watchOrder(String id)` ·
    `Future<ApiResult<bool>> exists(String id)`) · `transfer_repository.dart`
    (`Future<ApiResult<String>> startUpload(String orderId)` · `submitReceipt({orderId, file, sender?})` ·
    `changePayment({orderId, method})` · `cancelWaiting(String orderId)`, the last three `Future<ApiResult<void>>`)
  - create under `lib/features/orders/domain/usecases/`: `watch_order.dart` · `start_receipt_upload.dart` ·
    `submit_receipt.dart` · `change_payment.dart` · `cancel_waiting_order.dart` · one test file each
- **Do NOT touch:** the entities
- **Done when:** tests with mocktail repositories: arguments, result and failure pass through · analyze clean · tests pass · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `OrdersRepository`, `TransferRepository` and the 5 use cases (11 tests). `WatchOrder` is a plain stream class like `WatchAddresses`

## 04 — Order model

- **Layer:** data
- **Goal:** read an `orders` doc strictly (02 and 03, § Firestore).
- **Touch:** create `lib/features/orders/data/models/order_model.dart` (`orderFromJson(id, json)`) · fixtures
  `test/fixtures/orders/{cash,transfer,pickup,by_phone}.json` · its test
- **Do NOT touch:** `cart_model.dart` (a stored order line has another shape)
- **Done when:** tests: every status · delivery, pickup · as soon as possible, slot, `null` time · item line (size, add-ons, the same flavor twice, note) and meal
  line → the cart line with the same key as before the order · both accounts, InstaPay with and without a link, a link that is not
  `https` refused · `uploadFile`, `holdExtended`, `receipt`, `cancel` absent = not yet, present = read · `null` fee, points and code ·
  a missing field, unknown status, unknown method, quantity 21 → refused · extra keys ignored · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `orderFromJson` (58 tests, 4 fixtures). Instants arrive as `DateTime` (the data source converts). Entity `ArgumentError`s pass
  through as in `cart_model.dart`: 05 catches `FormatException | TypeError | ArgumentError`. Empty `lines` or `code` refused like the server

## 05 — Live orders

- **Layer:** data
- **Goal:** one order live, and «is it there» (U4, U19, U21).
- **Touch:** create `lib/features/orders/data/data_sources/orders_remote_data_source.dart` (`orders/{id}` snapshots ·
  `exists` with `Source.server` · metadata changes included, every `Timestamp`, nested ones too, →
  `DateTime`) · `repositories/orders_repository_impl.dart` · their tests
- **Do NOT touch:** the address and favorites files (same pattern, read only)
- **Done when:** tests: order, then a change of its status · missing in the phone's copy → `NetworkFailure`, missing on the server → `NotFoundFailure` · bad doc →
  `ServerFailure`, next good one → the order · listener error → an `ApiFailure` item, never a raw error ·
  `exists`: yes, no, a bad doc → yes, offline →
  `NetworkFailure` · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `OrdersRemoteDataSource` (every nested `Timestamp` → `DateTime`) and `OrdersRepositoryImpl` (29 tests). A bad doc gives `ServerFailure`
  and the stream goes on

## 06 — Transfer calls

- **Layer:** data
- **Goal:** the four callables of 03 and their answers (U24).
- **Touch:** create `lib/features/orders/data/data_sources/transfer_remote_data_source.dart` · `repositories/transfer_repository_impl.dart` · their tests
- **Do NOT touch:** `firebase_failure_mapper.dart`
- **Done when:** tests: the exact map of each call, `sender: null` is sent · the file name comes back, an answer without one → `ServerFailure` · every row of the
  table · `details` missing or malformed → `ServerFailure` · offline on Android and iOS → `NetworkFailure` · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `TransferRemoteDataSource` and `TransferRepositoryImpl` (87 tests). Unknown reason and malformed `details` both end as `ServerFailure`

## 07 — Options and draft entities

- **Layer:** domain
- **Goal:** what can be chosen and what was chosen, as typed values.
- **Touch:** create under `lib/features/checkout/domain/entities/`: `checkout_options.dart` (with `dayPartOf(TimeSlot)`: before 6:00 ص after midnight,
  before 5:00 م noon, else evening: 01 P1) · `checkout_draft.dart` (`TimeChoice`, `CheckoutDraft`) · their tests
- **Do NOT touch:** `delivery_place.dart` (used as it is)
- **Done when:** tests: equality per type · lists cannot be changed · day part of 11:30, 12:00, 4:30 م, 5:00 م, 11:30 م, 12:00 ص, 2:30 ص · `toString` of the draft has no
  phone · analyze clean · tests pass · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `checkout_options.dart`, `checkout_draft.dart` (53 tests). `SlotDayKind` for the day, `CheckoutDraft.copyWith` clears the phone with a
  private sentinel (no `ValueGetter` in domain)

## 08 — Rules of the draft

- **Layer:** domain
- **Goal:** what stays chosen when new options arrive, and what stops the confirm (U9-U13, P1).
- **Touch:** create `lib/features/checkout/domain/utils/draft_rules.dart`: `CheckoutDraft settleDraft(CheckoutDraft draft, CheckoutOptions options)` ·
  `TransferLostReason? transferBlockOf(CheckoutOptions options, TimeChoice time)` (time or by phone, for the line under the disabled cards) ·
  `ConfirmBlock? confirmBlockOf({draft, options, preview})` (enum, order of U13) · its test
- **Do NOT touch:** the entities
- **Done when:** tests: first opening: open, closed, closed by hand, ended (P1), no address and closed, then an address · as soon as possible kept, ended, closed · slot kept with its
  new `transfer`, gone · slot kept through a closed area and a by phone one, then checked again · nothing is chosen after a loss, until the customer
  chooses · transfer → cash: 10:00 slot without a transfer, by phone area, method off · cash stays when the transfer comes back · each block alone,
  two at once → the first · pickup needs no address · all good → `null` · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `draft_rules.dart` with `TransferLostReason` and `ConfirmBlock` (55 tests). The first-opening choice happens only while the time is
  `NoTime(lost: null)`; closed with no slots stays so until an address gives some · `transferBlockOf`: byPhone wins over time · empty bill = allOut

## 09 — The request

- **Layer:** domain
- **Goal:** the order exactly as the customer saw it (U6-U8).
- **Touch:** create `lib/features/checkout/domain/entities/order_request.dart` · `lib/features/checkout/domain/utils/build_order_request.dart`
  (`OrderRequest buildOrderRequest({id, cart, preview, draft, options})`, a draft that cannot be confirmed → `ArgumentError`) · their tests
- **Do NOT touch:** `cart.dart`, `cart_preview.dart`
- **Done when:** tests: a changed price → sent at the new one · out, part out, removed and lines missing from the bill are not sent · order and notes kept ·
  code applied → sent, below its minimum, expired → `null` with `discount` 0 · balance used, switched on but too low → `false` with 0 · fee, free
  fee 0, by phone `null` with the time as soon as possible · pickup → no address, no fee · phone with Arabic digits and spaces · `toString` has no phone · analyze clean ·
  tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `OrderRequest` with `SeenBill` and `method` (the server needs `type`), `buildOrderRequest` (39 tests). Small fix in `draft_rules.dart`:
  `noAddress` also for an `AreaPlace` on delivery (U13, the server needs the saved address; plan 06 `areaonly`). A bad phone throws without its value

## 10 — What changed

- **Layer:** domain
- **Goal:** every change of one `changed` answer, in page order (U14-U16, P2).
- **Touch:** create `lib/features/checkout/domain/entities/place_order_result.dart` (`PlaceOrderResult`, `OrderRefusal`) · `order_change.dart` ·
  `lib/features/checkout/domain/utils/order_changes.dart` (`List<OrderChange> orderChangesOf(OrderRequest sent, OrderChanged answer)`) · their tests
- **Do NOT touch:** `cart_preview.dart`
- **Done when:** tests, numbers of the design: `cprice` 170 → 180 · `cout` · part of a meal · removed · `cfee` 25 → 20 · free → 25 because a line is out: both · `ccode` ·
  `cbalance` 17 → 5 · `cinstant` · closed · `cslot` · `carea`, area gone, by phone now (with its lost transfer) · transfer off, each reason · P2: a percentage code after a line
  out → one change, the same code changed alone → its own · balance used less because the total fell → no alert of its own · every row of the tests of 02 task 07
  gives at least one change · two changes in page order · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `PlaceOrderResult`, `OrderRefusal`, 13 `OrderChange` types, `orderChangesOf` (72 tests). `PriceChanged.oldPrice` is the sent price ·
  `BalanceChanged` also when less balance is used and nothing else moved the total (the server row «balance used is lower», U15)

## 11 — Checkout contracts and use cases

- **Layer:** domain
- **Goal:** what 06 and 07 can call (U1-U4, P3).
- **Touch:**
  - create under `lib/features/checkout/domain/repositories/`: `checkout_repository.dart` (`options({required CheckoutMethod method, String? areaId})` ·
    `String newOrderId()` · `Future<ApiResult<PlaceOrderResult>> place(OrderRequest request)`) · `sent_order_repository.dart` (`load(uid)` →
    `ApiResult<SentOrder?>` · `save(uid, sent)` · `remove(uid)`)
  - create `lib/features/checkout/domain/entities/sent_order.dart` (`SentOrder`, `SentOrderCheck`, `bool isStillIn(Cart cart)`: same keys and
    quantities, prices and code do not count)
  - create under `lib/features/checkout/domain/usecases/`: `get_checkout_options.dart` · `order_id_for.dart` (the kept id, else a new one) ·
    `place_order.dart` (saves the id and the cart, then sends) · `check_sent_order.dart` (`OrdersRepository.exists`) · `forget_sent_order.dart` ·
    one test file each
- **Do NOT touch:** the orders feature
- **Done when:** tests: kept id used again, none or unreadable → a new one · `PlaceOrder` writes before it sends, a failed write still sends, nothing is removed
  after any answer · check: nothing kept, there, not there, offline → the failure and the id stays · `isStillIn`: a new price ✓, another quantity, a line more
  or less ✗ · analyze clean · tests pass · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `CheckoutRepository`, `SentOrderRepository`, `SentOrder` with `isStillIn`, `SentOrderCheck` and the 5 use cases (31 tests). A failed `load` in
  `CheckSentOrder` is its failure, in `OrderIdFor` a new id

## 12 — Options data

- **Layer:** data
- **Goal:** `checkoutOptions` (01 § Request and response).
- **Touch:** create under `lib/features/checkout/data/`: `models/checkout_options_model.dart` · `data_sources/checkout_remote_data_source.dart`
  (`options`) · `repositories/checkout_repository_impl.dart` (`options`; the class says `implements` in 13) · fixture
  `test/fixtures/checkout/options_response.json` (9:00 م, 45 minutes) · tests mirrored
- **Do NOT touch:** `json_readers.dart`
- **Done when:** tests: request for pickup without `areaId`, delivery with it and with `null` · each place · each `asap` state, `minutes` and `opensAt` `null` · two
  days, an empty one · `to` 0 at midnight · minute 1440, a slot whose `start` is not a date, unknown day, place, state or method, a missing
  field → `ServerFailure` · nested `Map<Object?, Object?>` · offline → `NetworkFailure` · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `optionsRequestToJson`, `checkoutOptionsFromJson`, `CheckoutRemoteDataSource.options`, `CheckoutRepositoryImpl.options` (91 tests). `start`
  must be UTC (`Z`) and stays UTC · `opensAt` checked as a minute of the day · the enum reader `_named` is a copy of the one in `order_model.dart`
  (a core move is left for a later task)

## 13 — `placeOrder` data

- **Layer:** data
- **Goal:** send the order and never guess what happened to it (U3, U5).
- **Touch:** create `lib/features/checkout/data/models/place_order_model.dart` (request with `cartLineToRequest` + `note`, the answer with
  `cartPreviewFromJson`) · `checkout_remote_data_source.dart` (`place`, `newOrderId` = the id of a new doc reference, the app version from
  `PackageInfo`) · `checkout_repository_impl.dart` (`place`, `newOrderId`) · tests mirrored
- **Do NOT touch:** `cart_preview_model.dart`
- **Done when:** tests: the exact map: delivery with a slot, pickup as soon as possible, item and meal lines, `note` `null`, `start` in UTC · `placed` · `changed` with each `time` and
  `transferOff` · each refusal, `transferWaiting` without an id → `ServerFailure` · every row of the table · not sure: timeout, offline on both systems, `internal`, an
  answer that cannot be read, a bill with other lines than the ones sent · `newOrderId` writes nothing · a bug in the request building is not hidden as a
  failure · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `placeOrderRequestToJson` / `placeOrderResultFromJson`, `newOrderId`, `place` with a 60 s timeout (97 tests). The data source exposes
  `appVersion`, the repository builds the request · `unavailable` and `deadline-exceeded` are `OrderUnsure` here, not `NetworkFailure`

## 14 — The sent order on the phone

- **Layer:** data
- **Goal:** keep the id and the cart per account until the order is sure (U1, U2).
- **Touch:** create under `lib/features/checkout/data/`: `models/sent_order_model.dart` (`cartToJson` / `cartFromJson`) ·
  `data_sources/sent_order_local_data_source.dart` (`LocalStorage`, key `sent_order_{uid}`) · `repositories/sent_order_repository_impl.dart` · tests mirrored
- **Do NOT touch:** `local_storage.dart`, the cart storage files
- **Done when:** tests: round trip · nothing stored → `null` · a bad value → `null` and removed · read, write and remove failure → `CacheFailure` · two accounts do not
  mix · no phone, address or payment in the stored map · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `sentOrderToJson` / `sentOrderFromJson`, `SentOrderLocalDataSource`, `SentOrderRepositoryImpl` as `CartRepositoryImpl` (29 tests)

## 15 — Account phone

- **Layer:** domain + data (auth)
- **Goal:** the default phone of checkout, and «استخدام رقمي» in 08 (U8).
- **Touch:** `lib/features/auth/domain/repositories/profile_repository.dart` (`Future<ApiResult<String>> accountPhone(String uid)`) ·
  create `lib/features/auth/domain/usecases/get_account_phone.dart` · `data/data_sources/profile_remote_data_source.dart` ·
  `data/repositories/profile_repository_impl.dart` · their tests
- **Do NOT touch:** `AppUser`, `hasProfile`, `completeProfile`
- **Done when:** tests: the phone · from the phone's copy while offline · no doc → `NotFoundFailure` · no connection and no copy → `NetworkFailure` · missing or bad phone in the doc →
  `ServerFailure` · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `ProfileRepository.accountPhone`, `GetAccountPhone`, `ProfileRemoteDataSource.readProfile` (plain `get`, the copy when offline) (16 tests).
  17 registers `GetAccountPhone`

## 16 — Branch in the config

- **Layer:** domain (`app_config`)
- **Goal:** name, address and map link of the branch, for pickup (U22).
- **Touch:** `lib/features/app_config/domain/entities/app_config.dart` (`Branch? branch`, optional parameter, in `props`) · create `branch.dart` next to it ·
  `test/features/app_config/data/repositories/app_config_repository_impl_test.dart`
- **Do NOT touch:** other `AppConfig` users
- **Done when:** tests: all three read · absent and `null` → `null` · blank name or address, a link that is not `https`, a missing key → the config fails · analyze clean ·
  all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `Branch(name, address, mapsUrl)` (the seed's key), `AppConfig.branch` optional (13 tests). The link stays a `String` like the other config URLs,
  checked `https` with a host

## 17 — Wiring

- **Layer:** wiring
- **Goal:** 06-08 can get every use case from `get_it`.
- **Touch:** `lib/core/di/injection.dart` (data sources, repositories, use cases, all lazy singletons) · `test/core/di/injection_test.dart`
- **Do NOT touch:** other registrations, `bootstrap.dart`, the router
- **Done when:** tests: every new use case resolves · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** orders and checkout blocks in `injection.dart`, `GetAccountPhone` in the auth block (15 DI tests). Full suite 7139 / 7139

## 18 — Contract check on the Emulator

- **Layer:** check (no code kept)
- **Goal:** the real server accepts the app's requests, and the app reads its answers.
- **Steps:** from this branch start the Firestore, Auth, Functions and Storage emulators · `seed:config`, `seed:areas`, `seed:menu`, `seed:offers` · an Emulator
  user with a `users/{uid}` doc, a balance and a saved address · with the maps built by the app's models, in a throwaway test (not committed):
  - `checkoutOptions`: pickup, a fixed fee area, a by phone one, none
  - `placeOrder`: cash, the same id again, a slot, pickup, by phone, a transfer, then a second transfer → `TransferWaiting` · `changed`: a price and a sold out item
    changed by hand, a fee, a used code · maintenance on, then off
  - the waiting order: `startReceiptUpload`, `submitReceipt` with no picture, `changePayment` both ways, `cancelWaitingOrder` twice
  - every order doc read back through the order model, and its lines give the same keys as the cart that was sent
  - a difference → fix the model in its own commit, say so in `Result:`
- **Do NOT touch:** Rules, `functions/` (a server bug → stop, write it in `build.md`)
- **Done when:** every answer parses to the expected type · totals of the orders in `Result:` (3 lines max, no uid, phone or address)
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** nothing fixed: every answer parsed. Orders 1001-1006 on the Emulator: cash asap 635 (the same id again → 1001 `received`), slot, pickup,
  by phone 635 each, vodafoneCash with 100 balance 535 → cancelled, balance back · `changed` for a price, a sold out line (free delivery lost → fee 15),
  a wrong fee and `FETEER15` used · `transferWaiting`, `maintenance`, `pictureMissing`, `changePayment` both ways · every order's line keys = the cart's

---

**Order:** 01 → … → 18 → `@code-reviewer` opus → PR → stop → merge. 18 tasks (breakdown said 13: the draft rules, the request, the kept id, the account
phone and the Emulator check got their own tasks).

**Stop for the user** (nothing new on the screen, so no phone run, as in address/02): the PR, the test counts and the results of task 18.
«تمام» = merge. No `hika-dev` deploy (no backend change).

**For 06:** ask the options again when the page opens, the method or the area changes, the time sheet opens and the app comes back · `PreviewCart` with no area on pickup
also replaces the kept last bill of the cart, so the cart shows the items total only if it opens offline after that · the account phone is
missing (`NotFoundFailure`) → the phone step.
**For 07:** check the sent order when the app starts and when checkout opens, before a new order can be sent · after `OrderPlaced`: empty the whole cart, code
included and with no undo (a new cart event), **then** `ForgetSentOrder` · known offline → snackbar, nothing is sent · a call with no answer can last 60 seconds: when does
«جار الإرسال» become «جار التأكد», and what ends it while there is still no connection.
**For 08:** the picture, its path and the sender on the phone, per order, and the last waiting order for A18 · `Order.lines` go back into the cart (a new cart event) ·
the countdown uses the clock of the phone, the end of the hold does not (A17).
**For E8:** `Order` gets the names of add-ons and flavors, the pictures and the rest of the bill.
**For E10:** deleting the account also removes `sent_order_{uid}`.
