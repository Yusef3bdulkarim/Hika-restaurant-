# Orders / 05 — Orders data (app)

_Status: **approved** · 2026-12-23 · P1, P2 = (a) · assumptions K1-K24 confirmed (user) · changed 2026-12-26: a weak connection, K8, K14, K25 (W5, W7 of `app_shell/00-weak-connection.md`)._

- **Goal:** the app reads everything the server now writes on an order, follows all the running orders of the account with one
  listener, knows when one of them ends, reads the past orders 10 at a time, cancels with a reason, rates, builds a reorder from
  today's menu and keeps the phone's push token. No screen yet: 06-12 show all of it.
- **Branch:** `feat/orders-data` (from `develop`)
- **API:** Firestore `orders` (own orders: the running query, the past pages, one order) · callables `cancelWaitingOrder` (with
  `reason`, 04) and `rateOrder` (04) · Firestore `push_tokens/{token}` (02) · FCM token (`firebase_messaging`, E7 09)
- **Out of scope:** any Bloc, page or text (06-12) · the app-lifetime bloc of the running orders (06) · moving the E7 08 waiting
  transfer and the E7 07 placed page to the running stream (11) · the arrival range and the 4 stages (06) · turning the
  registration on, the Android channel, the tap on a push (12) · the «مشكلة في الطلب» sheet (07: WhatsApp and call, no server) ·
  any `functions/` or Rules change · new packages (none needed)
- **Decision points for the user:** resolved (P1, P2)
- **Starts after:** `app_shell/05` (`firstAnswer`, `SafeCallable`) · all of E7 is merged (07 and 08 bring the users of `Order`, 09 brings `firebase_messaging`) and orders/04 is
  merged in `develop` (the cancel reason, `rateOrder`, the past index)

## Decisions (user, 2026-12-23: P1, P2 = (a))

- **P1 An order that ends while the app is open.** The running stream (D3) asks for «my orders that are not done», so an order
  that becomes `delivered` or `cancelled` leaves it: the app only learns that it is gone, not how it ended.
  Example: order 1024 is on the way and Ahmed has its page open. At 9:38 م the courier taps «تم التوصيل». The stream now has no
  1024. The page must turn into the delivered page with the stars, Home must show the delivered card. Another example: a transfer
  whose hold ends at 10:05 م leaves the stream too, and its items must go back to the cart (E7 08).
  (a) when an order leaves the stream, the app reads it once from the server and gives it as «ended» with its last state: 1 read
  per order end, only when it happens while the app runs (and once at the next start when the phone's copy still had it running) ·
  (b) the order page keeps a second listener on its own order while it is open: 1 read more per change of that order while the page
  is open, and Home and the hold over still need (a) · (c) a field on the order that keeps it in the stream for a while after the end
  (written by the server): reopens the approved backend plans 01-04. **My pick: (a)**
- **P2 The promo code in a reorder.** Example: order 1024 used the code `HIKA20` (20 ج.م off). Two weeks later Ahmed taps «إعادة
  الطلب». A code works once for each customer (cart/01), so the same code would come back as «استخدمت هذا الكود من قبل».
  (a) no code goes into the cart with a reorder: the cart keeps the code it has, the customer adds one if they want ·
  (b) the old code goes into the cart and the cart says whether it still works. **My pick: (a)**: (b) shows a red line on almost
  every reorder. The code of a hold over still goes back to the cart (E7 08, the order never happened)

## Assumptions (user confirmed, 2026-12-23)

**What the app reads of an order**
- K1 `Order` grows with everything the server writes for the customer: the whole bill, the names in each line, the stage times,
  the delay, the late and review-too-long flags, the receipt (attempt, rejection with its reason and sum, what arrived before, sent
  time), the payment confirmation, the cancel of all three sides with its reason, the refund and the rating. Not read: `dueAt`,
  `reminded`, `waitingSince`, `kitchenDoneAt`, `ratingContactedAt` (staff only, 2026-12-26), the contact, `address.location`, the line pictures (the order page draws none), `offerSaving` and `bill.savings`
  (the page shows no savings row)
- K2 Strict as E7 (U21): a field that must be there and is not, or a value the app does not know (a reason, a tag, a stage), fails
  the whole order with `ServerFailure`. Absent means «not yet» only for: `stageAt` and each of its keys, `time.delayedAt`, `lateAt`,
  `reviewLateAt`, `payment.confirmedAt`, `payment.receipt` and inside it `rejected` and `receivedBefore`, `cancel`, `refund`,
  `rating`, and `rating.tags` + `rating.comment` + `rating.commentAt` (together or none, 04 H9). `refund.collectedAt`,
  `rejected.received` and the restaurant's `cancel.note` are written as explicit nulls. A customer cancel with no `reason` key reads
  as no reason (04 H3)
- K3 Each line keeps its cart line (the same key as the cart, E7 U16), so reorder and the hold over return still work, plus the
  names the server stored: add-ons, flavors with their count, meal picks, in the order the server wrote them. The order page shows
  the names of the day of the order, never today's menu
- K4 `total`, `deliveryFee`, `lines`, `isReceiptSent` and `cancelledBy` stay as getters, so the E7 code keeps compiling. A by phone
  order after its fee has `deliveryFee` and the new `total` (01 A5)
- K4b `waitsForOpening` (checkout_payment/10, 2026-12-25) stays on `Order` as it is; a missing key reads as `null`
- K5 `toString` shows no address, phone, account, typed staff note, comment or token (E7 U23)

**Running orders (D3, P1)**
- K6 Running = `awaitingReceipt`, `received`, `underReview`, `receiptRejected`, `preparing`, `onTheWay`, `ready`. Past = `delivered`,
  `cancelled`. One list in the domain, the query and the rules use the same
- K7 One query `uid == me` and `status in running`, no order and no limit: the index of 04 covers it. The app sorts the list newest
  first; which card comes first on Home is 11 (E1)
- K8 Every emission says whether it is live or the phone's copy. An empty copy does not mean «no running order».
  **Weak connection (W7, 2026-12-26):** the first answer waits for the server 3 seconds at most, then the copy comes (an empty one too) and the server's answer after it. No network
  at all → the copy at once. A stream that already answered never waits again. While it waits it says one thing: whether the copy has a running order, never which
  stage (for the gray card of Home, 11). An order that is running in the copy and gone in a server answer within the 3 seconds is not in `ended`: nobody saw it. The kept transfer has its own read (11 H18)
- K9 P1 (a): the use case compares each emission with the one before. An id that left is read once from the server: read → it is
  in `ended`; the read failed → its id is in `unread`, and the page that needs it reads it again with «إعادة المحاولة». The first
  emission has no ended orders. `ended` holds only what ended since the last emission
- K10 One unreadable order fails that emission with `ServerFailure`, the listener goes on and the next good snapshot gives the list
  (as `watchOrder` of E7). The server writes every order, so a bad one is a bug to see, not to hide
- K11 Signed out or another account: the stream of the old account is cancelled by its listener (06), a new one starts for the new
  account. The domain takes the uid, it never reads the account itself

**Past orders and one order**
- K12 «السابقة»: `uid == me`, `status in [delivered, cancelled]`, `createdAt` newest first, 10 a page; the next page starts after
  the last order (its `createdAt` and id). A full page means «تحميل المزيد» shows; the tap that finds nothing costs 1 read and hides it
- K13 «طلبك السابق» and the rating dot (11): the newest `delivered` order, limit 1, through the same index
- K14 A past page, the last delivered and one order are read from the server, 10 seconds at most (W7, 2026-12-26), then from the phone's copy, marked as such
  (A21). No network at all → the copy at once. No copy → `WeakConnectionFailure`, or `NetworkFailure` with no network. One order missing on the server = `NotFoundFailure`, missing in the copy = one of those two, never «not found» (E7 U19)
- K15 After a cancel or a rating the app does not read the order again: the callables answer `{}` and the screen shows what was
  sent (04 H14). The running stream brings a cancel by itself

**Actions**
- K16 Cancel: one use case with the order id and an optional reason (`tooLong`, `wrongOrder`, `other`), sent as `reason` or null.
  The E7 transfer page keeps its call with no reason. The answers stay those of E7: `notWaiting` = the restaurant started (A19)
- K17 Rating: stars 1 to 5, then tags and an optional comment (≤ 300, trimmed by the server); the answers `rated`, `notRated`,
  `expired`, `notDelivered`, `orderMissing` become a `ValidationFailure` with the key `rating` (or `order` for the missing one), as
  E7 U24 does for the transfer calls. A bad tag is a bug: the shared mapper
- K18 The rules the server checks are also pure rules in the app, the same table (01 T9, 04): who can cancel (cash while
  `received`, a transfer while `awaitingReceipt`), the 12 hours of the rating from `stageAt.delivered`, the comment after the stars,
  the tag lists by stars and by delivery or pickup, and the 24 hours of «مشكلة في الطلب». The server still decides: the app only
  hides what cannot work

**Reorder (A20, C2)**
- K19 `buildReorder(order, menu, now)` is pure: an item line stays only when the item is in today's menu, not sold out, and the
  same size, add-ons and flavor counts can still be chosen (the menu's own `canAdd`); a meal line only when the meal and every pick
  in its slot are still there and not out. A kept line takes today's price (with today's discount), its note and its quantity
- K20 It gives back the kept lines and the left-out lines (the order's lines, with their names, for 10's snackbar). The cart, the
  dialog and the code are 10 (P2)

**Push token (02 P1, A23)**
- K21 `push_tokens/{token}` = `{ uid, platform, updatedAt }` written whole, `updatedAt` by the server time (the rule asks for the
  request time), `platform` from the phone (`android` | `ios`). A token the phone cannot give (no Google services, iOS before E11)
  = nothing saved, no error
- K22 Remove = delete the doc of this phone's token. It must run before the sign-out (the rule asks the owner); after it, it is
  refused, and the next sign-in on this phone takes the doc over anyway (02 P1)
- K23 The token is never logged or shown, also not in a `toString`
- K25 Cancel, stars and comment go through `SafeCallable`: two tries of 15 seconds (W5, 2026-12-26). The same call again is safe: the same cancel, the same stars and the same comment
  answer «done» (E7 03 R18, 04 H8, H9)
- K24 When it saves and how often is 12 (registration, refresh, sign-out). 05 only gives the use cases

## How it works

```
account ──▶ WatchMyOrders(uid) ──▶ orders where uid == me, status in running ──▶ RunningOrders { orders, isLive }
                                   └ an id left since the last emission ──▶ getOrder(id) once ──▶ MyOrders { running, ended, unread, isLive }
«السابقة» ──▶ LoadPastOrders(uid, after?) ──▶ delivered + cancelled, newest first, 10 ──▶ PastOrdersPage { orders, hasMore, isLive }
Home     ──▶ LoadLastDelivered(uid) ──▶ newest delivered, 1 ──▶ Order?
push tap ──▶ GetOrder(id) ──▶ one read ──▶ Order
dialog   ──▶ CancelOrder(id, reason?) ──▶ cancelWaitingOrder { orderId, reason }
card     ──▶ RateOrder(id, stars) · AddRatingComment(id, tags, comment?) ──▶ rateOrder
reorder  ──▶ buildReorder(order, menu, now) ──▶ ReorderLines { lines, leftOut }
12       ──▶ SavePushToken(uid) · RemovePushToken() · WatchPushToken() ──▶ push_tokens/{token}
```

## Domain shape

```
lib/features/orders/domain
Order              + bill: OrderBill · items: List<OrderLine> · stages: OrderStages · lateAt? · reviewLateAt?
                     cancel?: OrderCancel · refund?: Refund · rating?: OrderRating
                     getters: total · deliveryFee · lines (cart lines) · cancelledBy
OrderBill          subtotal · discount · deliveryFee? · isDeliveryFree · balance · total
OrderLine          line: CartLine · addonNames · flavors: List<(String name, int count)> · pickNames
OrderStages        preparing? · onTheWay? · ready? · delivered?             (none = OrderStages.none)
OrderTime          ExpectedAt(at, delayedAt?) · BookedFor(from, to, delayedAt?)
TransferPayment    + receipt?: SentReceipt · confirmedAt?          getter isReceiptSent
SentReceipt        sentAt · attempt 1-3 · rejection?: ReceiptRejection · receivedBefore?
ReceiptRejection   reason: unclear | amountShort | notFound | otherOrder · received? · at
sealed OrderCancel CustomerCancel(at, reason?: tooLong | wrongOrder | other) · HoldCancel(at)
                   RestaurantCancel(at, reason: itemOut | noAnswer | customerAsked | cannotDeliver | other, note?)
CancelledBy        customer · hold · restaurant
Refund             amount · collectedAt?
OrderRating        stars · at · tags: List<RatingTag> · comment? · commentAt?
RatingTag          taste · hot · cold · fast · late · wrongItem · packaging · courier · portion
RunningOrders      orders · isLive · or waiting(hasCopy) before the first answer (K8)      (repository)
MyOrders           running · ended · unread (ids) · isLive · or waiting(hasCopy)      (use case)
PastOrdersPage     orders · hasMore · isLive
ReorderLines       lines: List<CartLine> · leftOut: List<OrderLine>
order_rules.dart   runningStatuses · pastStatuses · canCustomerCancel · canRate · canComment · tagsFor · canReportProblem

lib/features/notifications/domain
PushTokenRepository   token() → ApiResult<String?> · tokenChanges() → Stream<String> · save(uid, token) · remove(token)
SavePushToken(uid) · RemovePushToken() · WatchPushToken()
```

## Error maps

| Call | Server answer | App |
|---|---|---|
| `cancelWaitingOrder` | as E7 05 (`orderMissing`, `notWaiting`, `holdOver`, the shared mapper) | unchanged |
| `rateOrder` | reason `rated` · `notRated` · `expired` · `notDelivered` | `ValidationFailure({'rating': <reason>})` |
| `rateOrder` | reason `orderMissing` | `ValidationFailure({'order': 'missing'})` |
| `rateOrder` | no answer in the two tries | `WeakConnectionFailure`, `NetworkFailure` with no network (K25) |
| `rateOrder` | anything else | `mapCallableException` |
| queries, one order | a listener or read error | `mapFirebaseException` · an unreadable doc → `ServerFailure` |
| push token | FCM or Firestore error | `mapFirebaseException` · anything else → `ServerFailure` |

## Server calls

Free limits: Firestore 50,000 reads and 20,000 writes a day, functions 2M calls a month.

| Moment | Reads | Writes / calls |
|---|---|---|
| app start, nothing runs | 1 (an empty query costs 1) | — |
| app start, N orders run | N | — |
| a running order changes | 1 | — |
| an order ends while the app runs (P1) | 1 | — |
| the listener was away more than 30 minutes (Firestore rule) | the running orders again | — |
| «السابقة», one page | 10 (1 when empty) | — |
| «طلبك السابق» | 1 | — |
| an order page that is not running and not in a loaded page | 1 | — |
| cancel · stars · comment | — | 1 call each |
| push token | — | 1 write when 12 saves it |

A customer who orders once a day and opens the app 5 times: ≈ 5 start reads, ≈ 8 changes, 1 end, 10 for one page of «طلباتي».
Far under the limits.

---

## 01 — Order samples for tests

- **Layer:** test (no behavior change)
- **Goal:** one place that builds a sample order, so the new fields of 02-04 do not change every test that builds one.
- **Touch:** create `test/helpers/order_samples.dart` (`sampleOrder({...})`, `sampleTransfer({...})`: every field named, with
  defaults) · every test file that builds an `Order` or a `TransferPayment` by hand (`git grep -lE "Order\(|TransferPayment\(" test/`
  at the start of the task: E7 05, 07, 08 tests; list them in `Result:`)
- **Do NOT touch:** `lib/`
- **Done when:** the same tests, the same count, all passing · no test builds an `Order` by hand any more · analyze clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — The whole bill

- **Layer:** domain + data
- **Goal:** read every row of the bill (K1, K2, K4).
- **Touch:** create `lib/features/orders/domain/entities/order_bill.dart` · `order.dart` (`bill`; getters `total`, `deliveryFee`) ·
  `lib/features/orders/data/models/order_model.dart` · `test/helpers/order_samples.dart` · tests of the entity, `order_test.dart`,
  `order_model_test.dart`
- **Do NOT touch:** the lines (03)
- **Done when:** tests: cash and transfer orders give the bill · free delivery (0, `deliveryFree`) · a by phone order before
  (`deliveryFee` null) and after its fee · a missing bill key, a fraction, a negative amount → the E7 errors · `total` and
  `deliveryFee` as before · analyze clean · all tests pass · no `package:flutter` import under `domain/`
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — The names in each line

- **Layer:** domain + data
- **Goal:** each line keeps its cart line and the names the server stored (K3, K4).
- **Touch:** create `lib/features/orders/domain/entities/order_line.dart` · `order.dart` (`items`; getter `lines`) ·
  `order_model.dart` · `test/helpers/order_samples.dart` · their tests
- **Do NOT touch:** `CartLine`
- **Done when:** tests: add-on names in order · flavors with names and counts · a meal with its pick names · an add-on, flavor or
  pick without a name → `TypeError` or `FormatException` as E7 · `lines` gives the same cart lines and keys as before · analyze
  clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — Stages, delay, flags

- **Layer:** domain + data
- **Goal:** what moves while the order runs (K1, K2).
- **Touch:** create `lib/features/orders/domain/entities/order_stages.dart` · `order.dart` (`stages`, `lateAt`, `reviewLateAt`;
  `ExpectedAt` and `BookedFor` get an optional `delayedAt`) · `order_model.dart` · `test/helpers/order_samples.dart` · their tests
- **Do NOT touch:** the payment part (06)
- **Done when:** tests: no `stageAt` → none · each stage · back a step (the key gone) · `delayedAt` on as soon as possible and on a
  slot · `lateAt`, `reviewLateAt` · an unknown stage key → `FormatException` · `dueAt`, `reminded`, `waitingSince`, `kitchenDoneAt` and `ratingContactedAt` present → ignored · E7 docs
  read the same · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — Rating

- **Layer:** domain + data
- **Goal:** the stars, the tags and the comment (K1, K2).
- **Touch:** create `lib/features/orders/domain/entities/order_rating.dart` (`OrderRating`, `RatingTag`) · `order.dart` (`rating`) ·
  `order_model.dart` · `test/helpers/order_samples.dart` · their tests
- **Do NOT touch:** the tag lists by stars (08)
- **Done when:** tests: stars only · stars with tags and a comment · tags only, comment only · stars outside 1-5, a tag twice, an
  unknown tag, tags without `commentAt`, `commentAt` alone → refused · `toString` with no comment · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — Receipt and payment confirmation

- **Layer:** domain + data
- **Goal:** the receipt's story and the accept (K1, K2, K4).
- **Touch:** `lib/features/orders/domain/entities/order_payment.dart` (`SentReceipt`, `ReceiptRejection`, `TransferPayment.receipt`
  and `confirmedAt`, getter `isReceiptSent`) · `order_model.dart` · `test/helpers/order_samples.dart` · their tests
- **Do NOT touch:** the cancel (07)
- **Done when:** tests: attempt 1 sent · rejected «المبلغ ناقص» with its sum, rejected for another reason with null · attempt 2 with
  `receivedBefore` · `confirmedAt` · attempt outside 1-3, an unknown reason, a missing `received` key → refused · `isReceiptSent` as
  before · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — Cancel and refund

- **Layer:** domain + data
- **Goal:** who cancelled, why, and the money back (K1, K2, K4).
- **Touch:** create `lib/features/orders/domain/entities/order_cancel.dart` (`OrderCancel` and its three, the reason enums, `Refund`)
  · `order.dart` (`cancel`, `refund`, getter `cancelledBy`; `CancelledBy.restaurant`) · `order_model.dart` ·
  `test/helpers/order_samples.dart` · their tests · an E7 `switch` on `CancelledBy` that `dart analyze` flags (add the case, nothing
  else; list it in `Result:`)
- **Do NOT touch:** the payment part (06)
- **Done when:** tests: customer cancel with each reason, with null, with no key · hold cancel · restaurant cancel with each reason,
  with a note and with null · refund waiting and collected · an unknown side or reason, a missing `note` key, a refund with no
  `collectedAt` key → `FormatException` · `cancelledBy` as before · `toString` with no note · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — Order rules

- **Layer:** domain (pure)
- **Goal:** the server's rules the screens need, in one place (K6, K18).
- **Touch:** create `lib/features/orders/domain/utils/order_rules.dart` (`runningStatuses`, `pastStatuses`,
  `canCustomerCancel(order)`, `canRate(order, now)`, `canComment(order, now)`, `tagsFor(stars, {isPickup})`,
  `canReportProblem(order, now)`) · its test
- **Do NOT touch:** the entities
- **Done when:** tests: cash `received` yes, cash `preparing` no, transfer `awaitingReceipt` yes, transfer `received` (accepted) no,
  `underReview` no · rating open at 11:59 after delivery, closed at 12:00, closed with stars · comment only after stars and before
  tags, inside the 12 hours · each star count, delivery and pickup → the list of 04 «Texts» · problem at 23:59 yes, 24:00 no ·
  running and past cover all 9 statuses once · analyze clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — Contracts and use cases to read

- **Layer:** domain
- **Goal:** what the screens ask for: the running orders, a past page, the last delivered, one order (K7, K8, K12-K14).
- **Touch:** create under `lib/features/orders/domain/`: `entities/running_orders.dart` (`RunningOrders`, `MyOrders`) ·
  `entities/past_orders_page.dart` · `repositories/orders_repository.dart` (+ `watchRunning(uid)`, `loadPast(uid, {after})`,
  `loadLastDelivered(uid)`, `getOrder(id)`) · `usecases/load_past_orders.dart` · `usecases/load_last_delivered.dart` ·
  `usecases/get_order.dart` · one test file each
- **Do NOT touch:** `watchOrder` and `exists` (E7 users)
- **Done when:** tests: each use case passes its arguments and gives the repository's answer, failures too · `MyOrders` equality ·
  analyze clean · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 10 — Running orders and the ones that end

- **Layer:** domain
- **Goal:** one stream of the running orders that also tells which ended and how (P1, K9-K11).
- **Touch:** create `lib/features/orders/domain/usecases/watch_my_orders.dart` (`WatchMyOrders`: `watchRunning` of the repository, `GetOrder` for each order that left) · its test
- **Do NOT touch:** the repository
- **Done when:** tests: first emission, no ended · the same list again → no read · 1024 leaves → one read → in `ended` once, not in
  the next emission · waiting passes through, nothing compared with it · two leave at once → two reads · the read fails → its id in `unread` · a failure item passes through and the
  next list is compared with the last good one · newest first · cancelled → the listener stops, no read after it · analyze clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 11 — Queries

- **Layer:** data
- **Goal:** the running listener, a past page, the last delivered, one order (K7, K12-K14), each read from the server or from the copy.
- **Touch:** `lib/features/orders/data/data_sources/orders_remote_data_source.dart` (`watchRunning(uid)`, `loadPast(uid, {after})`,
  `loadLastDelivered(uid)`, `getOrder(id)`; dates as today) · its test
- **Do NOT touch:** `watchOrder`, `exists`
- **Done when:** mocked Firestore tests: the exact filters, order, limit and cursor (`createdAt`, then the id) · the statuses from
  `runningStatuses` and `pastStatuses` · the source asked for, server or cache · metadata changes included on the listener · `fromCache` passed on · errors untouched ·
  analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 12 — Repository for the reads

- **Layer:** data
- **Goal:** the four reads as `ApiResult`, strict (K8, K10, K14).
- **Touch:** `lib/features/orders/data/repositories/orders_repository_impl.dart` (`firstAnswer` with 3 seconds for the running stream, the 10 seconds of the reads) · its test
- **Do NOT touch:** the E7 methods · `first_answer.dart`
- **Done when:** tests: live and copy marked · with `fake_async`: the server at 2 s → only it, after a waiting with or without orders in the copy · at 8 s → the copy at 3 s, then it · no network → the copy at
  once · a read answered at 9 s → live · nothing at 10 s → the copy · no copy → `WeakConnectionFailure` · one bad doc → `ServerFailure` item, the stream goes on · a full page `hasMore`, a short
  one not · empty → `null` for the last delivered · one order: missing on the server → `NotFoundFailure`, no network and no copy → `NetworkFailure` ·
  a Firebase error mapped · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 13 — Cancel and rating, domain

- **Layer:** domain
- **Goal:** cancel with a reason, the stars, the tags and comment (K16, K17).
- **Touch:** `lib/features/orders/domain/repositories/transfer_repository.dart` (`cancelWaiting(orderId, {reason})`) · create
  `repositories/rating_repository.dart` (`rate(orderId, stars)`, `addComment(orderId, tags, comment)`) · create under `usecases/`:
  `cancel_order.dart` · `rate_order.dart` · `add_rating_comment.dart` · one test file each
- **Do NOT touch:** `cancel_waiting_order.dart` (E7 page, no reason)
- **Done when:** tests: arguments passed as given, answers and failures passed through · analyze clean · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 14 — Cancel and rating, data

- **Layer:** data
- **Goal:** the two callables with their payloads and refusals (K16, K17, «Error maps»).
- **Touch:** `lib/features/orders/data/data_sources/transfer_remote_data_source.dart` (`reason`) ·
  `repositories/transfer_repository_impl.dart` · create `data_sources/rating_remote_data_source.dart` (`SafeCallable`,
  K25) · `repositories/rating_repository_impl.dart` · tests mirrored
- **Do NOT touch:** the other transfer calls
- **Done when:** tests: cancel sends `{ orderId, reason }` with each key and with null · stars `{ orderId, stars }` · comment
  `{ orderId, tags, comment }` with the tag names and null · each refusal of the table · no answer in two tries → `WeakConnectionFailure` · no network → `NetworkFailure` · the comment
  never in a log · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 15 — Reorder lines

- **Layer:** domain (pure)
- **Goal:** today's cart lines from an order, and the ones that cannot be made the same way (K19, K20, P2).
- **Touch:** create `lib/features/orders/domain/utils/build_reorder.dart` (`ReorderLines`, `buildReorder(order, menu, now)`) ·
  `lib/features/menu/domain/utils/meal_pricing.dart` (`mealFits(meal, selection)`, public, the check `toMealLine` already makes) ·
  their tests
- **Do NOT touch:** `canAdd`, `toLine`, `toMealLine` (used as they are)
- **Done when:** tests: all kept at today's price and discount, note and quantity kept · item gone, sold out, its size gone or sold
  out, an add-on gone, a flavor gone, the flavor count changed → left out · meal gone or out, a pick gone or out → left out · nothing
  kept → empty lines and every line named · line keys equal the cart's for the same choices · no code anywhere · analyze clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 16 — Push token, domain

- **Layer:** domain
- **Goal:** save, remove and follow this phone's token (K21-K24).
- **Touch:** create under `lib/features/notifications/domain/`: `repositories/push_token_repository.dart` · `usecases/save_push_token.dart`
  · `usecases/remove_push_token.dart` · `usecases/watch_push_token.dart` · one test file each
- **Do NOT touch:** the permission files of E7 09
- **Done when:** tests: save asks the token then writes it with the uid · no token → success, nothing written · remove asks the token
  then deletes it · no token → success · failures pass through · analyze clean · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 17 — Push token, data

- **Layer:** data
- **Goal:** the token from FCM, its doc in Firestore (K21-K23).
- **Touch:** create under `lib/features/notifications/data/`: `data_sources/push_token_remote_data_source.dart` (`FirebaseMessaging`,
  `FirestoreProvider`, the platform injected) · `repositories/push_token_repository_impl.dart` · tests mirrored
- **Do NOT touch:** `setAutoInitEnabled` and the permission (12)
- **Done when:** mocked tests: `getToken` → the value, null → null · `set` of exactly `uid`, `platform`, `updatedAt` as the server
  time on `push_tokens/{token}` · `delete` of that doc · `onTokenRefresh` passed on · errors mapped · no token in a log or a
  `toString` · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 18 — Wiring

- **Layer:** wiring
- **Goal:** every new data source, repository and use case in `get_it`.
- **Touch:** `lib/core/di/injection.dart` · `test/core/di/injection_test.dart`
- **Do NOT touch:** the blocs
- **Done when:** each new type resolves · the E7 ones unchanged · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 19 — Contract check on the Emulator

- **Layer:** check (no code kept)
- **Goal:** the real server and Rules agree with the app's reads, payloads and answers.
- **Steps:** from this branch start the Firestore, Auth and Functions emulators · `seed:config`, `seed:areas`, `seed:menu` · an
  Emulator user with a profile · in a throwaway test (not committed), through the app's data sources and models:
  - orders made with `placeOrder` (cash, transfer, pickup, slot, by phone); the staff fields of 01-04 written by hand on them with the
    Emulator's admin access, in the shapes of the 01-04 tests (stages, delay, flags, receipt rejected and attempt 2, the three
    cancels, refund, rating) → every doc reads through the model
  - the running listener with Rules on: an order moved to `delivered` leaves it and reads as ended · another account's uid refused
  - the past query and the last delivered with Rules on (the Emulator does not check the index, 04 H23)
  - `cancelWaitingOrder` with a reason and without · `rateOrder` stars, again, other stars → `rated`, the comment, before the stars →
    `notRated`, `stageAt.delivered` 13 hours ago → `expired`
  - `push_tokens/{token}` saved, taken over by a second account, deleted by its owner, deleted by another → refused
  - a difference → fix the app in its own commit, say so in `Result:`
- **Do NOT touch:** Rules, `functions/` (a server bug → stop, write it in `build.md`)
- **Done when:** every answer parses to the expected type · `Result:` 3 lines (no uid, phone, token or comment)
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

---

**Order:** 01 → … → 19 → `@code-reviewer` opus → PR → stop → merge. 19 tasks (breakdown said 14: the test samples, the order's
parts (entity and model together, so every task builds), the ended orders and the Emulator check got their own tasks).

**Stop for the user** (nothing new on the screen, so no phone run, as in checkout_payment/05): the PR, the test counts and the
results of task 19. «تمام» = merge. No `hika-dev` deploy (no backend change). The real queries against the index of `hika-dev` run
on the phone in 06 (running) and 09 (past).

**For 06:** one app-lifetime bloc on `WatchMyOrders` feeds the order page, Home, the list and the dot · a running order page reads
from it, `ended` turns the page into its end, `unread` → error with «إعادة المحاولة» (`GetOrder`) · a page from a push or a past order
→ `GetOrder` · the arrival range (A3) and the 4 stages are 06's pure rules.
**For 07:** `canCustomerCancel`, `canRate`, `canComment`, `tagsFor`, `canReportProblem` · after a send, show what was sent (K15) ·
`notWaiting` on cancel = started.
**For 08:** `receipt.attempt`, `rejection`, `receivedBefore`, `sentAt`.
**For 09:** `LoadPastOrders` with the last order as `after` · `isLive` false is not «offline» any more: the bar is for no network at all (09 M16).
**For 10:** `buildReorder` gives the lines and the left-out ones; no code (P2).
**For 11:** the E7 08 waiting transfer follows `WatchMyOrders` (a hold over comes as `ended` with `HoldCancel`), `watchOrder` goes when
its last user does · `LoadLastDelivered` for «طلبك السابق» and the rating dot.
**For 12:** save the token after `granted`, on its refresh, and only when the token or the account changed since the last save
(kept on the phone): one write, not one per start · remove it before the sign-out.
