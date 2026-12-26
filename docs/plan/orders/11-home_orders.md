# Orders / 11 — Home orders

_Status: **approved** · 2026-12-24 · P1-P4 = (a), P5 texts as listed · assumptions H1-H24 confirmed (user) · changed 2026-12-25 for A25, no time on the order page (user) · changed 2026-12-26: H18, a hold that ended while the app was closed (user) · a weak connection, H9, H16-H18 (W7 of `app_shell/00-weak-connection.md`)._

- **Goal:** Home v2: one order card for every stage from the running stream (the one that needs the customer first, then the nearest
  arrival) with «طلب آخر», the delivered card while the rating is open, «طلبك السابق» only when no card shows, the dot on «طلباتي»
  only when the customer must act, a small notice when an order moves while the app is open on another page, and the E7 08 waiting
  transfer fed by the running stream in place of its own listener.
- **Branch:** `feat/home-orders` (from `develop`)
- **API:** no callable · no new read: Firestore `orders` through 05 only, as the blocs of 06 and 10 already read it (`WatchMyOrders`,
  `LoadLastDelivered`) · `config/app.reviewMinutes` (E7, already read) · the E7 08 kept data on the phone (`waiting_transfer_{uid}`)
- **Design:** `M3-08-Home` variants `preparing` `review` `scheduled` `rejected` `multi` `delivered` · `hold` `holdsoon` `holduploading`
  `holdready` (E7 08, built) · the dot on «طلباتي» in `hold*`, `rejected`, `delivered` (none in `preparing`, `review`, `scheduled`,
  `multi`) · `HO-00-Decisions` module 6 · the push words of orders/02 «Texts» for the notice
- **Out of scope:** the push itself, its tap, the channel, the token (12) · a system banner in the foreground (D6 (a)) · a cancelled
  card on Home (not drawn: the order page and the notice say it) · the E7 07 page 19 listener (P4) · any `functions/` or Rules change ·
  new packages (none needed)
- **Decision points for the user:** resolved (P1-P5)
- **Starts after:** orders/10 is merged in `develop` (10 brings «طلبك السابق» and `LastDeliveredBloc`, 09 the sent ratings of
  `MyOrdersBloc`, 08 the rejected follow of `WaitingTransferBloc`, 07 `ratingCardOf`, 06 `MyOrdersBloc` and `arrivalRangeOf`)

## Decisions (user, 2026-12-24: P1-P4 = (a), P5 texts as listed)

- **P1 How long the delivered card stays.** The design draws «تم توصيل طلبك» with «يمكن تقييم الطلب حتى 9:38 ص» and «تقييم الطلب», and
  no «طلبك السابق» under it. Nothing says when it goes.
  Example: order 1024 is delivered at 9:38 م. Ahmed opens the app at 10 م, at 11 م after he rated it with 4 stars, and the next day at
  noon without rating it.
  (a) the newest delivered order shows the card while its rating is open and it has no stars (12 hours, `ratingCardOf` of 07); stars
  sent (also from this session, 09 P3) or the 12 hours over → the card goes and the same order is «طلبك السابق». A running order wins:
  only one card shows, and the delivered one comes back when nothing runs · (b) the card only in the first hour after the delivery,
  then «طلبك السابق» (the dot keeps asking for the rating) · (c) no delivered card: «طلبك السابق» and the dot only.
  **My pick: (a)**: it is the drawn card, and it goes away by itself once it has nothing to ask
- **P2 A receipt rejected 3 times on Home.** The drawn rejected card has the red «رفع الإيصال», but after the 3rd rejection nothing can
  be uploaded (08 N9, B2) and the order waits for a call.
  Example: order 1024 is rejected a third time at 9:30 م. Ahmed opens Home.
  (a) the same card with «الرفع متوقف بعد 3 محاولات» and «سيتواصل المطعم معك على رقمك», the text link «تتبع الطلب» in place of the red
  button (the order page has the locked alert with the call), no dot: the customer has nothing to do in the app · (b) the drawn card
  as is: the red «رفع الإيصال» opens page 21, which shows the lock and the call, and the dot stays. **My pick: (a)**: a button that
  says «upload» where no upload is possible is a dead end
- **P3 The notice while the app is open (D6, not drawn).** D6 (a) said «a small notice at the top», and no page draws it.
  Example: Ahmed is on the menu page choosing a dessert when the staff tap «خرج للتوصيل» for order 1024.
  (a) the app's snackbar, as E7 08 already shows «انتهت مدة الحجز» with «عرض التفاصيل» on any page: the push title «طلبك في الطريق»
  with «عرض الطلب», 4 seconds, above the bottom bar. No new component, no Claude Design round · (b) a new notice at the top as D6 says:
  a Claude Design round first (prompt from here, re-pull, check), then this plan. **My pick: (a)**: same words, same way in as the
  E7 notices, nothing new to draw
- **P4 Page 19 and the running stream.** Plan 05 said 11 moves page 19 «وصل طلبك إلى المطعم» to the running stream too, so
  `watchOrder` can go. Page 19 reads its order once and stops (E7 07, built and checked on the phone).
  Example: Ahmed sends order 1024; page 19 opens and reads it once, 1 read.
  (a) page 19 keeps its one read, `watchOrder` stays for it only · (b) page 19 takes the order from the stream: 0 reads, but the
  stream may not have the order yet when the page opens, so page 19 needs the «not in the stream → read once» path of 06 J20 anyway,
  and its phone-checked offline case changes. **My pick: (a)**: the saving is 1 read an order, the risk is a page that works today.
  The waiting transfer moves as planned (the real saving: 1 read at every follow and 1 per change, H17)
- **P5 Texts the design does not have.** **My pick:**

  | Case | Text |
  |---|---|
  | received, as soon as possible, title · on the way · ready | «تم استلام طلبك» · «طلبك في الطريق» · «طلبك جاهز للاستلام» with «جاهز من 9:18 م ويمكن الاستلام الآن» |
  | pickup before ready, the line | «الاستلام المتوقع حوالي 9:20 م» |
  | a booked slot after «بدء التحضير», the line | delivery «الوصول المتوقع بين 6:15 و 6:45 م» · pickup «الاستلام المتوقع بين 6:15 و 6:45 م» |
  | scheduled, the line under «طلبك مجدول بين 1:00 و 1:30 ص» | today «اليوم» · today after midnight «بعد منتصف الليل» (drawn) · tomorrow «غدا» · tomorrow after midnight «غدا بعد منتصف الليل» · tonight «الليلة» · another day «الخميس 22 أكتوبر» |
  | by phone before the fee (06) · after it (the push of 02) | «يتصل بك المطعم لتحديد رسوم التوصيل ووقت الوصول» · «رسوم التوصيل 40 ج.م والإجمالي 418 ج.م» · before the fee and waiting for the opening (checkout_payment/10 P2, 2026-12-25): the sentence of page 19 |
  | late (06) · review too long (06), the line in place of the time | «تأخر الطلب عن موعده» · «تستغرق المراجعة وقتا أطول من المعتاد» |
  | locked (P2 (a)) | «الرفع متوقف بعد 3 محاولات» · «سيتواصل المطعم معك على رقمك» |
  | the chip of more running orders | one more «طلب آخر» (drawn) · two or more «طلبات أخرى» |
  | delivered, pickup | «استلمت طلبك» · «يمكن تقييم الطلب حتى 9:38 ص» |
  | screen readers, the orders tab with the dot (today «طلباتي فيه طلب جار») | «طلباتي فيه طلب ينتظرك» |
  | the notice (P3): the push title of 02, then the button | «جار تحضير طلبك» · «تم تأكيد الدفع» · «تم تأكيد الدفع وجار تحضير طلبك» (both in one tap, `00-staff-bot.md` T27, 2026-12-26) · «نحتاج صورة أخرى للإيصال» · «تعذر تأكيد الدفع» · «طلبك في الطريق» · «طلبك جاهز» · «تم تحديث وقت الوصول» (pickup «تم تحديث وقت الاستلام») · «تم تحديد رسوم التوصيل» · «ألغى المطعم طلبك» · button «عرض الطلب» |
  | screen readers, a whole card (one node, the link or button its own node) | «جار تحضير طلبك الوصول المتوقع بين 9:30 و 9:50 م طلب 1024» |

## Assumptions (user confirmed, 2026-12-24)

**The card (review E1, E2, E3)**
- H1 One card on Home, under `HomeAlert` and above the banners, where the E7 08 hold card is today. The card of each running status:
  `awaitingReceipt` → the E7 08 hold card as built (its 4 states and countdown) · `receiptRejected` attempt 1-2 → the drawn rejected
  card, its line the reason of the order page alert (06 P3, 08), the red «رفع الإيصال» → `/transfer/:id` · attempt 3 → P2 ·
  `underReview` → the drawn review card, «نراجع الدفع خلال 10 دقائق عادة» from `reviewMinutes`, the review-too-long line from
  `reviewLateAt` · `received` with a slot → the drawn scheduled card · `received` as soon as possible, `preparing`, `onTheWay`, `ready`
  → the drawn preparing card with the title and the line of the status (P5)
- H2 The frame of every card is the drawn one: the round icon of 44, the title, the line, «طلب 1024», the 4 bars, the text link
  «تتبع الطلب» → `/track/:id` with the number and the order (09 P4, 0 reads). Colours as drawn: preparing family red, review and
  scheduled blue, rejected red, delivered green. The icon of the preparing card (the food cover) for all kitchen and road stages: no
  new icon is drawn by Claude
- H3 The bars: the done stages of the 4 of 06 J10, in the card's colour: received 1, preparing 2, on the way or ready 3, delivered 4
  (green). Review, scheduled and rejected: the first bar only, as drawn. The hold card keeps no bars (E7 C3)
- H4 The line has the arrival, which the order page does not show (A25): as soon as possible = the range of `arrivalRangeOf` (06, A3),
  a slot = its `from` and `to`, one time for pickup, «جاهز من» with `stageAt.ready` for ready, the by phone sentences before and
  after the fee, no time ever for a by phone order (A5). A delay just moves the range (no chip on Home); late
  (`lateAt`) puts «تأخر الطلب عن موعده» in place of the range. The app never decides late from its own clock (E7 A17)
- H5 Which card first (E1): the orders that need the customer: `awaitingReceipt` (nearest `holdUntil` first), then `receiptRejected`
  attempt 1-2 (oldest rejection first) · then the others by the nearest arrival (`expectedAt`, the slot `from`, the pickup time),
  then the ones with no time (by phone, under review, locked) oldest first. One rule in the domain, the same list order as «الحالية»
  does not change (09 M2, newest first)
- H6 «طلب آخر» (drawn under the number) when more orders run than the one shown, «طلبات أخرى» for two or more (P5); a tap opens the
  «طلباتي» tab (`context.go`, the list from the stream, 0 reads). The chip goes on the hold card too when it is first
- H7 The delivered card (P1 (a)): green, «تم توصيل طلبك» (pickup «استلمت طلبك»), «يمكن تقييم الطلب حتى 9:38 ص» = `stageAt.delivered`
  + 12 hours, 4 green bars, the link «تقييم الطلب» → the order page, where the stars are (07). From the newest delivered order of 10
  (`LastDeliveredBloc`, `MyOrdersBloc.ended`) with the sent ratings of 09 P3 applied. A delivered order with no `stageAt.delivered`
  → no card (07 R12)
- H8 «طلبك السابق» of 10 shows only when Home shows no card: hidden while an order runs (10 V15) and now also while the delivered card
  shows (the design hides it there). `previousOrderOf` of 10 gets the delivered card's rule; its other tests stay
- H9 No card and no gap: a guest, an account that needs a phone, a failed stream, and `MyOrdersBloc` before its first answer when the copy has no running order.
  **The first answer (W7, 2026-12-26):** when the copy of the phone has a running order, a gray card (`SkeletonBox`, the height of the drawn card) keeps its place 3 seconds at most, then the
  card of the server, or of the copy, which corrects itself. So an old stage never shows on a good connection. Home never
  shows an error for the orders (10 V16). A copy shows its cards as they were, with nothing that says so
- H10 A cancelled order leaves the stream and has no card (not drawn): the order page and the notice of a restaurant cancel say it, the
  E7 08 hold over keeps its own notice

**The dot (E3)**
- H11 The dot on «طلباتي» only when the customer must act: an `awaitingReceipt` order, a `receiptRejected` attempt 1-2, or the newest
  delivered order with its rating open and no stars (H7). Never for under review, scheduled, a running stage or a locked receipt
  (P2 (a)). The same rule for every account page, from the same blocs (0 reads)
- H12 The dot is read with the clock when its blocs change and when the app comes back to the foreground: the rating that closes at
  9:38 ص drops the dot at the next of those, no ticker. The delivered card follows the same (the time of the build, 06 J22)
- H13 The tab's screen reader label says «طلباتي فيه طلب ينتظرك» with the dot (P5), plain «طلباتي» without it

**The notice (D6, P3)**
- H14 From the running stream: a change of a running order shows the snackbar with the push title of 02 and «عرض الطلب» →
  `/track/:id`. The changes: preparing started, payment accepted, accepted and started in one (under review or rejected → preparing), receipt rejected (attempt 3: «تعذر تأكيد الدفع»), on the way, ready,
  time updated (`delayedAt` changed), fee set, cancelled by the restaurant (from `ended`). Not for: received, delivered, «رجوع خطوة»,
  the customer's own cancel, the hold over (E7 08 has its own), the rating (the dot and the card ask) — the same list as the pushes
  (F1)
- H15 Not shown on the order page of that order (D6), and not on Home (the card changed in front of the customer). Shown on every
  other page, also the order page of another order
- H16 Only for a change that comes while the app is in the foreground and the stream is live: the first answer after a start, a
  sign-in or a reconnect compares with nothing (or the copy, also the one shown after 3 seconds, W7) and shows nothing; a change that came while the app was in the background
  is the push's (12). Two changes at once → the last one only

**The waiting transfer on the stream (D3, 05 «For 11», 08 N16)**
- H17 `WaitingTransferBloc` takes its order from `MyOrdersBloc` through `WaitingTransferListener`, never from its own `watchOrder`
  listener: the running list, the ended orders, the unread ids, live or copy. A hold over comes as an ended `HoldCancel` (the items
  back to the cart as E7 08), the customer's cancel as `TransferDropped`, a send that moved it on as `TransferSettled`. Saves 1 read
  at every follow and 1 per change of the waiting order (06, 08 server tables)
- H18 Which order it follows: the kept one of `waiting_transfer_{uid}` while it waits for a picture (08 N16); else the order that
  page 18 or 21 opened (`TransferFollowed`); else the first waiting order of H5 (an order made on another phone shows its hold card
  with no picture, as E7 08 P3 could not). One at a time (E7 X3, 08 N19).
  **The kept order ended while the app was closed (user, 2026-12-26):** the stream never tells it (05 K9). When the first live answer
  after the start has the kept order neither in running, ended nor unread, the bloc reads it once with `GetOrder` (as 06 J20), and its end
  goes the way of today: hold over → the items back and the message, cancelled → `TransferDropped`, sent or accepted →
  `TransferSettled`. The phone's copy without it → no read, the bloc waits for a live answer. The read fails → the kept data stays and
  the next start tries again, `NotFoundFailure` → forgotten (E7 08). An order just placed is never read, it waits for the stream
- H18b A waiting order that came from the copy is followed as the server's: its card shows and its picture may start to upload. An order that does not wait any more is refused by the server, and the
  live answer tells its end. Only a server answer ends an order (W7, 2026-12-26)
- H19 Every E7 08 and orders/08 behavior of the bloc stays: the upload that outlives the page and the app, the picture, the sender,
  the countdown, the hold over return, `sent_receipt_{uid}`. Their tests keep passing with the stream as the source
- H20 A hold card of an order the bloc does not follow shows the empty picture state (`ReceiptEmpty`); the button opens page 18,
  which follows it

**Other**
- H21 Pure rules in the domain (`homeOrderCardOf`, `homeOrdersOf`, `ordersTabDotOf`, `orderChangeOf`), the widgets only draw.
  `homeOrdersOf` takes the time as an argument (no clock in the domain)
- H22 0 new reads and 0 server calls: everything comes from the blocs of 06, 09 and 10 (table below)
- H23 Every new text in `app_ar.arb` + `app_en.arb`, `flutter gen-l10n` in the task that uses it, no tashkeel, no punctuation
- H24 360 × 640 at 130 % font: no overflow, the title and the line wrap, «طلب آخر» never cuts the number, the link keeps 48 of height

## How it works

```
MyOrdersBloc (06): running · ended · unread · sentRatings (09) · isLive        LastDeliveredBloc (10): newest delivered
        │                                                                                │
        ├─▶ homeOrdersOf(running, lastDelivered, sentRatings, now) ──▶ HomeOrders { card?, more } ──▶ Home block (H1-H10)
        │        └ awaitingReceipt first ──▶ the E7 08 hold card, the picture state from WaitingTransferBloc when it follows it
        ├─▶ previousOrderOf(...) (10, + H8) ──▶ «طلبك السابق» or nothing
        ├─▶ ordersTabDotOf(running, lastDelivered, sentRatings, now) ──▶ the dot on «طلباتي» (shell, H11-H13)
        ├─▶ OrderChangeListener ── orderChangeOf(before, after) ──▶ snackbar «طلبك في الطريق» «عرض الطلب» (H14-H16)
        └─▶ WaitingTransferListener ──▶ WaitingTransferBloc.TransferOrdersChanged (H17-H20)   (its own watchOrder goes)
```

## Shape

```
lib/features/orders/domain/utils
  home_order_card.dart   sealed HomeOrderCard: HoldCard(order) · RejectedCard(order, reason, locked) · ReviewCard(order, isLong)
                         · BookedCard(order, slot, day) · StageCard(order, stage, line) · DeliveredCard(order, rateUntil)
                         homeOrderCardOf(order, now) → HomeOrderCard?
  home_orders.dart       HomeOrders { card?, more } · homeOrdersOf(running, lastDelivered, sentRatings, now) · ordersTabDotOf(...)
  order_change.dart      enum OrderChange · orderChangeOf(before?, after) → OrderChange?
  previous_order.dart    (10) + hidden while the delivered card shows
lib/features/orders/presentation
  bloc/waiting_transfer_{bloc,event,state}.dart   + TransferOrdersChanged(running, ended, unread, isLive) · no WatchOrder
  waiting_transfer_listener.dart                  + MyOrdersBloc → TransferOrdersChanged
  order_change_listener.dart                      the notice (P3)
  widgets/home_order_card.dart · home_orders_block.dart · waiting_transfer_card.dart (+ the chip of H6)
lib/core/router/shell_page.dart                   the dot from ordersTabDotOf
```

## Server calls

Free limits: Firestore 50,000 reads a day. Nothing here reads by itself.

| Moment | Reads | Calls | Notes |
|---|---|---|---|
| Home with an order running, every change | 0 more | 0 | the stream of 06 (1 per change, already counted) |
| the delivered card, the dot, «طلبك السابق» | 0 more | 0 | `LastDeliveredBloc` of 10 (1 a run, already counted) |
| a transfer waits, the hold card and page 18 | −1 at the follow, −1 per change | 0 | H17: the E7 08 listener goes |
| page 21 opens (08) | −1 | 0 | the same |
| the app starts and the kept transfer ended while it was closed | 1, once | 0 | `GetOrder` (H18), today's listener reads it too |
| the notice | 0 | 0 | from the stream |

A customer with one transfer order that changes 4 times: 5 reads fewer than before this sub-feature.

---

## 01 — The card of one order

- **Layer:** domain (pure)
- **Goal:** which card a running or delivered order has, and what it says (H1-H4, H7, P2, P5).
- **Touch:** create `lib/features/orders/domain/utils/home_order_card.dart` (`homeOrderCardOf(order, now)`: the card, its title kind,
  its line kind with its times (H4, the range from `arrivalRangeOf` of 06), the bars, the day of a slot from `orderDayOf` (E7 07)
  and after midnight,
  the rating end) · its test
- **Do NOT touch:** `arrivalRangeOf`, `orderDayOf`, `ratingCardOf`, `rejectedViewOf`
- **Done when:** tests: each status, delivery and pickup · as soon as possible and slot · scheduled today, after midnight, tomorrow,
  tomorrow after midnight, another day · by phone before the fee, waiting for the opening with and without its hour, after the fee · delayed → the new range · late → the late line ·
  review and review too long · rejected attempt 1, 2 and 3 (locked) · delivered with the rating open → its end · stars, the 12 hours
  over, no `stageAt.delivered` → null · past and cancelled → null · the bars of each · analyze clean · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — Which card, the dot, «طلبك السابق»

- **Layer:** domain (pure)
- **Goal:** the first card and the count of the others, the dot, and «طلبك السابق» hidden under the delivered card (H5-H8, H11).
- **Touch:** create `lib/features/orders/domain/utils/home_orders.dart` (`homeOrdersOf`, `ordersTabDotOf`) ·
  `lib/features/orders/domain/utils/previous_order.dart` (H8) · their tests
- **Do NOT touch:** `homeOrderCardOf`, `MyOrdersBloc`, `LastDeliveredBloc`
- **Done when:** tests: nothing → no card · one order → it, `more` 0 · a hold and a cash order → the hold, `more` 1 · two holds → the
  nearest end · a hold and a rejected one → the hold · a rejected one and a running one → the rejected · two running ones → the nearest
  arrival, then the ones with no time · running and an open delivered → the running one, no delivered · only an open delivered → it,
  `more` 0 · a sent rating of this session → no delivered card · dot: hold, rejected 1-2, open rating → on · review, scheduled,
  preparing, locked, rated, 12 hours over → off · previous: hidden under the delivered card, shown after the stars, every test of 10
  still passes · analyze clean · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — `WaitingTransferBloc` on the stream

- **Layer:** presentation (bloc)
- **Goal:** the waiting transfer from the running stream, with no listener of its own (H17-H19).
- **Touch:** `lib/features/orders/presentation/bloc/waiting_transfer_{bloc,event,state}.dart` (`TransferOrdersChanged`, the order
  picked by H18, the end from `ended`, or from one `GetOrder` when the kept order ended while the app was closed; `WatchOrder` out of
  its constructor, `GetOrder` in) · its test
- **Do NOT touch:** `MyOrdersBloc`, `TransferActionBloc`, the kept data source, page 18 and 21
- **Done when:** tests: the kept order in the running list → followed, ready · not kept → the page's order, else the first waiting one ·
  no network and no order → offline · a waiting order from the copy → followed, then the server's answer · no end from a copy · unread → failed · ended `HoldCancel` → `TransferHoldOver` pending · ended by the customer → `TransferDropped` ·
  moved to `underReview` → `TransferSettled` and `sent_receipt_{uid}` kept (08 N18) · a rejected order attempt 1-2 followed, 3 shown
  with no picture · another account → cleared · the kept order not in the first live answer → one `GetOrder`: hold over →
  `TransferHoldOver` pending, cancelled by the customer → `TransferDropped`, `underReview` or later → `TransferSettled`, still waiting →
  followed, the stream takes over · not in the phone's copy → no read, then read on the live answer · in running or ended → no read · the
  read fails → the kept data stays, `NotFoundFailure` → forgotten · an order followed after the start and not in the stream yet → no
  read · every E7 08 and orders/08 test of the bloc passes with the stream as the source (the
  upload, the picture, the sender, the countdown) · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — The listener feeds it

- **Layer:** presentation (listener) + wiring
- **Goal:** `MyOrdersBloc` → `WaitingTransferBloc`, and nothing follows a single order any more (H17).
- **Touch:** `lib/features/orders/presentation/waiting_transfer_listener.dart` (every `MyOrdersBloc` answer → `TransferOrdersChanged`) ·
  `lib/core/di/injection.dart` (`WaitingTransferBloc` with `GetOrder` in place of `WatchOrder`; `WatchOrder` stays for page 19, P4) · their tests,
  `injection_test.dart`
- **Do NOT touch:** `OrderPlacedBloc` (P4), the blocs, the routes
- **Done when:** tests: a stream answer → one event with the same lists · the E7 08 links of the listener still work (account, arrived
  order, hold over return) · a hold that ended while the app was closed → the items back in the empty cart, a cart with items not
  touched · no `watchOrder` call while a transfer waits (fake repository counts) · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — The card widget

- **Layer:** presentation (widget)
- **Goal:** the drawn card for each `HomeOrderCard` but the hold one (H2-H4, H6, H7, P5).
- **Touch:** create `lib/features/orders/presentation/widgets/home_order_card.dart` (icon, title, line, number, the chip of H6, the 4
  bars, the link or the red button) · `lib/features/orders/presentation/widgets/waiting_transfer_card.dart` (the chip of H6 only) ·
  ARB · their tests
- **Do NOT touch:** the rules of 01 and 02, the E7 08 card's states and countdown
- **Done when:** tests: `preparing`, `review`, `scheduled`, `rejected`, `multi`, `delivered` with the drawn texts and colours · the
  undrawn ones with the texts of P5 · locked → «تتبع الطلب», no red button · each link or button → its callback once · the chip: one,
  two more · read as one node with the P5 sentence, the link its own node · the hold card with and without the chip, its E7 08 tests
  pass · 360 × 640 at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — The block on Home

- **Layer:** presentation (widget + page)
- **Goal:** the card on Home from the blocs, where the E7 08 card is today (H1, H6, H8-H10, H20).
- **Touch:** create `lib/features/orders/presentation/widgets/home_orders_block.dart` (`MyOrdersBloc`, `LastDeliveredBloc`,
  `WaitingTransferBloc` → `homeOrdersOf`; the hold card with the bloc's picture state when it follows that order, else empty; the
  links: `/track/:id` with the number and the order, `/transfer/:id`, the «طلباتي» tab) · `lib/features/home/presentation/pages/
  home_page.dart` (the block in place of the E7 08 card block, «طلبك السابق» through the rule of 02) · their tests
- **Do NOT touch:** `HomeBloc`, the other Home sections, the cards of 05
- **Done when:** tests with mocked blocs: each card in its place · a hold first with the picture state, an unfollowed hold empty ·
  «طلب آخر» → the tab · «تتبع الطلب» → the order page with the order, no read · «رفع الإيصال» → page 21 · «تقييم الطلب» → the order
  page · guest, no answer yet with nothing in the copy, failure → no block, no gap · no answer yet with a running order in the copy → the gray card, then the card in its place · «طلبك السابق» hidden under a card, shown when nothing shows · the rest of
  Home does not rebuild with every stream answer · old Home tests pass · 360 × 640 at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — The dot on «طلباتي»

- **Layer:** presentation (shell)
- **Goal:** the dot by the rule of 02, on every tab page (H11-H13).
- **Touch:** `lib/core/router/shell_page.dart` (`hasActiveOrder` from `ordersTabDotOf`, read again when the app comes back to the
  foreground) · `lib/core/l10n/app_{ar,en}.arb` (`navOrdersActive` text, P5) · their tests
- **Do NOT touch:** `hika_bottom_nav.dart` (the dot is drawn already), the cart badge
- **Done when:** tests with mocked blocs: hold, rejected, open rating → the dot and the new label · review, preparing, locked, rated →
  none · the rating's end passed, then the app resumed → the dot goes · guest → none · the cart badge tests pass · analyze clean · tests
  pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — What changed

- **Layer:** domain (pure)
- **Goal:** which change of an order gets the notice and with which words (H14).
- **Touch:** create `lib/features/orders/domain/utils/order_change.dart` (`orderChangeOf(before, after)`, the ended order as `after`) ·
  its test
- **Do NOT touch:** `Order`, `MyOrdersBloc`
- **Done when:** tests: received → preparing, slot too · awaitingReceipt or underReview → received (payment accepted) · underReview or receiptRejected → preparing (accepted and started) · underReview →
  receiptRejected, attempt 3 locked · preparing → onTheWay · preparing → ready · `delayedAt` changed, delivery and pickup · fee set ·
  ended by the restaurant · none for: a new order, «رجوع خطوة», delivered, the customer's cancel, the hold over, a rating, no change ·
  analyze clean · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — The notice

- **Layer:** presentation (listener)
- **Goal:** the snackbar when an order moves while the app is open on another page (H14-H16, P3).
- **Touch:** create `lib/features/orders/presentation/order_change_listener.dart` (the stream's answers before and after through
  `orderChangeOf`, the current route, the app's foreground state, the snackbar with «عرض الطلب») · ARB · its test
- **Do NOT touch:** `MyOrdersBloc`, the order page, the E7 08 notices
- **Done when:** tests: a change on the menu page → one snackbar with the title and «عرض الطلب» → `/track/:id` · on that order's page →
  nothing · on the page of another order → shown · on Home → nothing · the first answer, a copy, a reconnect → nothing · in the
  background → nothing · two changes at once → the last · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 10 — Wiring

- **Layer:** wiring
- **Goal:** all of it with the real router, blocs and account.
- **Touch:** `lib/app.dart` (`OrderChangeListener` under the router) · their tests, `app_router_test.dart`
- **Do NOT touch:** the blocs, the routes, the bottom nav
- **Done when:** tests with the real router and a fake stream: an order placed → the Home card → preparing, on the way, delivered →
  the delivered card → stars on the order page → «طلبك السابق» · two orders → the first by H5 and «طلب آخر» → the tab · a hold →
  its card and the dot, uploaded → review card, no dot · rejected → its card → page 21 · a change while on the menu → the notice →
  the order page · sign out → no card, no dot · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 11 — Phone run

- **Layer:** check
- **Goal:** the Home cards, the dot and the notice with real orders on `hika-dev`.
- **Before:** orders/01-04 and 13 deployed on `hika-dev` · the four test groups · the test account
- **Steps (check list for the user):** a cash order → «تم استلام طلبك» with the range → «بدء التحضير» in the orders group → the card follows
  → «خرج للتوصيل» while on the menu → the notice → «عرض الطلب» → the order page · «تم التوصيل» → the delivered card and the dot → stars
  → «طلبك السابق», no dot · a transfer → the hold card and the dot → send → review card, no dot → «رفض» → rejected card and the dot →
  three times → locked card, no dot · a cash order and a transfer together → the transfer first and «طلب آخر» → «طلباتي» · a slot
  order → the scheduled card · a pickup order → its line · a delay → the new range · answers held (the proxy of `app_shell/05` task 17), the app opened again → the gray card 3 seconds, the old stage, then the
  new one · 130 % font
- **Done when:** the user says «تمام» or names a difference (a new task)
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → … → 10 → `@code-reviewer` opus → PR → 11 (phone run) → «تمام» → merge. No `hika-dev` deploy (no backend change).
11 tasks (breakdown said 10: the move of the waiting transfer got two tasks).

**For 12:** a push tap opens `/track/:id` (06) · no banner while the app is open: the notice of 09 shows instead (D6) · the push and
the notice share the titles: 12 does not add texts for them.
