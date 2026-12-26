# E8 — Orders · Breakdown

_Status: **approved** · 2026-12-22 · D1-D6 = (a) · A1-A24 confirmed (user).
Built on the design review `00-design-review.md` (artifact version `1797904111-a697`), the bot talk `00-staff-bot.md` (S1-S8)
and the E7 plans 02-09 (their «For E8» lines)._

**Changed 2026-12-26** on the four groups (`00-staff-bot.md` T1-T28), approved (user, 2026-12-26). Where this file and the plans differ, the plans win:
three new backend plans (13, 14, 15) · D4 is out (no admins) · A3 cancel before preparing only, then «لم يستلم» · A7 accept and start in one tap ·
A13 late until the courier leaves · A14 the messages are alerts that go when handled · A15 a report to the owner group · A16 dropped, the panel shows it.

Goal: the order lives after the confirmation. The staff move it from Telegram (3 taps, receipts, cancel, fee, delay, refund),
the customer follows it on one order page with a time range, gets a push at every step that matters, cancels while allowed,
uploads a new receipt after a rejection, sees all orders in one list, orders again and rates. Home gets the order cards and the
dot. Milestone **M4, full lifecycle**, with E9.

## Flow

```
orders group (Telegram, the cashier)                     customer (app)
 new order card (E7) ──▶ «بدء التحضير» ──▶ kitchen group: card, «خلص» ──▶ alerts group: «طلب 1024 جاهز»
                     ──▶ «بدء التحضير» ──▶ «خرج للتوصيل» | «جاهز للاستلام» ──▶ «تم التوصيل» | «تم التسليم»
   │ «رجوع خطوة» on the first two         │ each tap: order written → card redrawn (E7 trigger) → push (F1)
   │ under the picture: «قبول وبدء التحضير» or «قبول بس» → payment accepted, the time starts again · «رفض» → 4 reasons → attempt 2, 3 → locked
   │ «تأخير 15» «تأخير 30» → new range, push      «رسوم التوصيل» (by phone) → typed fee → new total, push
   │ «إلغاء» (before preparing) → reason → cancelled, push · paid → «كم وصل» → refund waiting → «تم رد المبلغ»
   │ «لم يستلم» (on the way, ready) → cancelled, refund as above
   │ job every minute → alerts group: not started · late · review too long · rejected with no answer · scheduled in 45 minutes · the calls at the
   │   opening · and the rating push · 4:00 ص → owner group: the report
   ▼
 order page «طلب #1024» ◀── Home card · «طلباتي» list · push tap · page 19 «تتبع الطلب»
   running: alert? · 4 stages (no time on the page, A25 of the review) · delivery · items folded · bill · payment · call, WhatsApp · cancel
   rejected receipt ──▶ 21 new picture (E7 upload) ──▶ under review again
   cancelled: one card, refund words · delivered: stars from the card → «أضف تعليقا» sheet · «مشكلة في الطلب» 24 hours
   «إعادة الطلب» (Home, list, page) ──▶ today's menu, missing lines named ──▶ cart (add or replace)
```

## Design sources (`docs/brief/design/project/`)

| Part | Pages | In E8 |
|---|---|---|
| Order page, running | `M6-20-Track` `-Full` `-Received` `-OnTheWay` `-Ready` `-Scheduled` `-ItemsOpen` `-Hold` `-Review` `-ReviewLong` `-Rejected` `-Transfer` `-Late` `-Delayed` `-ByPhone` `-ByPhoneFee` `-Loading` `-Offline` `-Error` | 06 |
| Order page, cancel and the end | `M6-20-CancelDialog` `-CancelDialogNone` `-CancelStarted` `-CancelFail` `-Cancelled` `-Refunded` `-UserCancelled` `-HoldOver` `-Delivered` `-Rated` `-RatedFull` `-Problem` `-LatePast` · rating sheet `M6-24-*` (8) | 07 |
| Receipt rejected | `M6-21-Reject` `-Amount` `-NotFound` `-OtherOrder` `-NoPicture` `-Locked` `-Uploading` `-Failed` | 08 |
| My orders | `M6-22-Orders` `-Past` `-Waiting` `-LoadMore` `-None` `-Loading` `-Refresh` `-Offline` `-Error` · guest → `M2-07-Auth-Orders` (E3) | 09 |
| Reorder | `M3-08-Reorder` `-Unavailable` · `M5-15-Reordered` | 10 |
| Home | `M3-08-OrderPreparing` `-OrderReview` `-OrderScheduled` `-OrderRejected` `-OrderDelivered` `-OrderMulti` · `-OrderHold*` (4, built in E7 08, follow the new listener) | 11 |
| Confirmation texts (A3, A5 of the review) | `M5-19-Cash` | 06 |
| Boards | `M6-00-States` · `HO-00-Decisions` module 6 | all |

## Sub-features (in order)

| # | Sub-feature | Branch | Contents | Depends on | ~Tasks |
|---|---|---|---|---|---|
| 01 | `staff_buttons` (backend) | `feat/staff-buttons` | HTTPS `telegramWebhook` with the secret header · one status-rules module (which tap is allowed from which status, delivery and pickup) · the 3 stage taps and «رجوع خطوة» (S1, S3) · «متأكد» before delivered, cancel, reject, «لم يستلم» · accept a receipt with or without starting it (T24): `payment.confirmedAt`, the expected time starts again · reject with the 4 reasons, «المبلغ ناقص» asks the sum (S4), attempts 2 and 3, locked after 3 · cancel by the restaurant before preparing with 4 reasons, typed one ≤ 150 (S5, T7) · the secret of the four groups · fee by phone typed (S6) · «تأخير 15» «تأخير 30» (A2) · refund: «كم وصل» after a paid cancel, «تم رد المبلغ» (A9) · typed answers with `ForceReply`, owned by the asker, «رجوع» closes them · `cardKey` grows with status, fee, buttons (E7 04) · `setWebhook` script and `my_chat_member` log for the group id | E7 04 | 17 |
| 13 | `kitchen_and_alerts` (backend) | `feat/kitchen-and-alerts` | the kitchen card with «خلص» and its line · the alerts of an order worked out from its state, deleted when handled, «افتح الطلب» · «طلب 1024 جاهز» with the courier's words | 01 | 7 |
| 02 | `order_push` (backend) | `feat/order-push` | `push_tokens/{token}` with its rules (02 P1) · `sendOrderPush(order, kind)`: the 10 pushes of F1 with their words, to every token, dead tokens deleted, data `{ orderId }` · sent by the writer right after the write (D2): the taps of 01 and 13, the hold job of E7 03 (hold over), the callables and the job of 03 and 04 · never blocks the tap | 13 | 8 |
| 03 | `order_timers` (backend) | `feat/order-timers` | `dueAt` on the order, computed by every write (D1) · job `orderTimers` every minute, one query, each a flag and its alert (13): not started after 5 and 10 minutes · late · review too long · rejected receipt with no answer in 30 minutes (B1) · scheduled order 45 minutes before · one alert per by phone order at the opening · rating push 20 minutes after delivery · `endHolds` of E7 untouched | 02 | 9 |
| 04 | `order_actions` (backend) | `feat/order-actions` | the customer cancel callable grows (D5): cash and by phone until preparing, transfer until the receipt is sent, optional reason, group message with it · `rateOrder`: stars once, then tags and comment once, 12 hours after `deliveredAt`, 1 or 2 stars → an alert with «تم التواصل» · attempts 2 and 3 open `startReceiptUpload` and `submitReceipt` to `receiptRejected` (E7 03) · indexes for the lists and the job · rules: nothing else opens (the token rules are in 02) | 03 | 14 |
| 14 | `daily_report` (backend) | `feat/daily-report` | the owner's report at 4:00 ص inside `orderTimers`: orders, money, cancels, refunds, most ordered, ratings | 04 | 3 |
| 15 | `shift_panel` (backend) | `feat/shift-panel` | the pinned panel: sold out, busy, closed and open, all back at 3:00 ص, the owner told of closed and open | 14, menu/10 | 7 |
| 05 | `orders_data` (app domain + data) | `feat/orders-data` | `Order` grows: stage times, delay, late, by phone fee, confirmed payment, rejection with reason and attempt, cancel by the restaurant with reason, refund, rating, `deliveredAt` · `watchRunningOrders()` one stream (D3) · `loadPastOrders(after)` 10 at a time · `getOrder(id)` once · use cases: cancel with reason, rate, add a comment, `buildReorder(order, menu)` pure (A11) · push token repository · failures mapped | 04, E7 05, 08 | 14 |
| 06 | `order_page` | `feat/order-page` | one page `/orders/:id` in place of `/track/:id` (E7 07): 4 stages for delivery, pickup and transfer, scheduled, late, delayed, by phone before and after the fee, items folded and open, bill, payment, phone icon, call and WhatsApp with the order number, loading, offline, error · a running order from the stream, a past one read once · the confirmation texts of E7 07 become the range (A3, A5) | 05 | 15 |
| 07 | `order_end` | `feat/order-end` | cancel dialog with and without the line, started, failed, cancelled cards (restaurant, customer, hold over, refunded) · delivered: folded stage row, rating card, stars sent with one tap, `BadSent`, «أضف تعليقا» sheet with tags that follow the stars, sending, failed, expired, pickup tags · «مشكلة في الطلب» sheet for 24 hours · sticky «إعادة الطلب» (the action itself is 10) | 06 | 13 |
| 08 | `receipt_rejected` | `feat/receipt-rejected` | page 21: reason, the rejected picture from the phone or the fixed icon, attempt x of 3, the two steps of page 18 again with the E7 upload and sheets, Vodafone sender, uploading, failed, locked · way in from the order page, Home and the list | 06, E7 08 | 8 |
| 09 | `orders_list` | `feat/orders-list` | page 22 as the «طلباتي» tab: «الحالية» from the stream, «السابقة» 10 per read with «تحميل المزيد», waiting and rejected cards with «رفع الإيصال», past card with «إعادة الطلب» and «التقييم» while open, refresh, none, loading, offline, error · guest → Auth (exists) · the dot on the tab (E3) | 07, 08 | 10 |
| 10 | `reorder` | `feat/reorder` | «إعادة الطلب» from Home, the list and the order page: today's menu and prices, a line that cannot be made the same way is left out and named, note kept, the cart opens, add or replace dialog, `M5-15-Reordered`, «أصناف هذا الطلب غير متاحة الآن» | 09, E5 | 8 |
| 11 | `home_orders` | `feat/home-orders` | Home v2: the order cards for every stage from the running stream, the E7 hold cards follow it, which card first (E1), «طلب آخر» → «طلباتي», «طلبك السابق» only when no order runs, the dot rules (E3), an in-app notice when the app is open on another page (D6) | 10 | 10 |
| 12 | `push_app` | `feat/push-app` | registration on after the permission (E7 09), the token saved and refreshed, removed at sign-out, the Android channel, a tap opens the order page from the background and from a cold start, no banner while the app is open (D6) · **pushes on the phone** | 11 | 8 |

**Total ≈ 151 tasks.** 01, 13, 02, 03, 04, 14, 15 (built in this order) are backend only and go to the Backend lane if the user opened one (pipeline §1); they wait for
E7 03 and 04 on `develop`. 05-12 wait for all of E7. The order inside the app follows the pages a customer meets first.

## Backend shape (draft: the final one is in plans 01-04)

```
orders/{id}  (E7) + these fields, server written
  status      the E7 list · received for a transfer = payment accepted
  stageAt { preparing, onTheWay, ready, delivered }       the times of the stages, back a step removes one
  time { …, delayedAt? }                                  «تأخير» moved expectedAt (asap) or from and to (slot)
  bill.deliveryFee, bill.total                            written once by the fee tap of a by phone order
  payment.confirmedAt                                     transfer accepted
  receipt { …, attempt 1-3, rejected { reason, received?, at }?, receivedBefore? }     receivedBefore: 04 P2
  cancel { by: 'customer' | 'hold' | 'restaurant', reason?, at }
  refund { amount, collectedAt? }                         money that arrived for a cancelled order
  rating { stars, at, tags?, comment?, commentAt? }
  dueAt · waitingSince · lateAt · reviewLateAt · reminded { notStarted, rejected, scheduled, rating, opening }      the job
  kitchenDoneAt (13) · ratingContactedAt (04)             staff only, the app ignores them
staff_state/{panel | shift | report-{date}}               server only (14, 15)
push_tokens/{token}              { uid, platform, updatedAt }    owner write · server read and delete (02 P1)
staff_questions/{chatId}_{msgId} { orderId, kind, by, askedAt }  server only · a typed answer waits here
indexes: orders (uid, status, createdAt) · orders (dueAt)

telegramWebhook (HTTPS, secret header) · cancelWaitingOrder({ orderId, reason? }) grows (D5) ·
rateOrder({ orderId, stars } | { orderId, tags, comment }) · orderTimers every minute, the daily report inside it (03 P2, 14) ·
openingDue and shiftConfig on config/app (03, 15) · shiftPanel on public/catalog (15)
```

## Server calls and reads (free tier, prep.md «Open decisions»)

| Moment | Reads | Notes |
|---|---|---|
| a signed-in customer, nothing runs | 1 query a start, usually empty | the running stream (D3) · an empty query costs 1 read |
| an order runs | 1 per change of its doc | one stream feeds Home, the dot, the list and the order page |
| «طلباتي» opens | 10, then 10 per «تحميل المزيد» | cached by Firestore; a past order page reads 0 from the list, else 1 |
| «طلبك السابق» on Home | 0 or 1 | the newest delivered order, from the list when loaded |
| `orderTimers` | ≈ 1,440 a day + the due orders | one query a minute (D1 (a)); `endHolds` of E7 adds the same |
| a push | 1 read of the tokens, per push | 10 pushes an order at most |
| a tap in a group | 1 read of the order, 1 write, the E7 card redraw | the kitchen and the alerts in the same run |

## Decisions (user)

- **D1 How the job finds what is due** (late, review too long, rejected reminder, scheduled reminder, rating push).
  (a) one field `dueAt` on the order, set by every write to the earliest next moment, one query `dueAt <= now` a minute: ≈ 1,440
  reads a day plus the due orders · (b) one query per kind, 5 queries a minute: ≈ 7,200 reads a day, no new field · (c) Cloud
  Tasks, one task per moment, no polling: a new service to enable and to test. **My pick: (a)**
- **D2 Who sends the push.** (a) the code that writes the order sends it right after the write (the tap handler, the job, the
  callable): one event, never twice, no record on the order · (b) a trigger on `orders/{id}` like `staffMessages`: it can run
  twice and out of order, so every push needs a record on the order and a read before it. **My pick: (a)**
- **D3 How the app knows its running orders.** (a) one app-lifetime stream «my orders that are not done» (uid + status in the
  running list), started at sign-in: Home cards, the dot, «الحالية» and the order page of a running order all read it; the
  kept-order follow of E7 08 goes, the phone keeps the picture, file and sender only; an order made on another phone shows too ·
  (b) keep E7's kept-order follow and give every page its own listener: 2 to 3 reads per change instead of 1. **My pick: (a)**
- **D4 Admin check in the group.** (a) `getChatMember` on every admin-only tap (accept, reject, cancel, refund): one Telegram
  call, always right, the bot has to be an admin of the group (user step) · (b) `getChatAdministrators` once an hour, kept in
  memory: a removed admin keeps the rights up to an hour. **My pick: (a)**
- **D5 The customer cancel callable.** (a) `cancelWaitingOrder` of E7 03 grows: cash and by phone orders until preparing starts,
  transfer until the receipt is sent, `reason?` → the group message; the app of E7 08 keeps its use case and gets the reason ·
  (b) a new `cancelOrder`, the old one removed, E7 08 switches to it. **My pick: (a)**, the smallest change
- **D6 The app is open on another page when the order moves** (`firebase_messaging` shows nothing in the foreground on Android).
  (a) a small notice at the top from the running stream, «جار تحضير طلبك» with «عرض الطلب», never on the order page itself, no
  new package · (b) `flutter_local_notifications` to show the system banner in the foreground too: a new package, the Android
  channel through it. **My pick: (a)**, E11 polishes the notifications anyway

## Assumptions

**Status and the bot**
- A1 Allowed moves, delivery: `received` → `preparing` → `onTheWay` → `delivered`; pickup: `received` → `preparing` → `ready` →
  `delivered`; transfer: `awaitingReceipt` → `underReview` → `received` (accepted) or `receiptRejected` → `underReview` (attempt
  2, 3). A tap that is not allowed from the current status answers «الطلب اتغير» and redraws the card, nothing is written
- A2 «رجوع خطوة»: `preparing` → `received`, `onTheWay` and `ready` → `preparing`, the stage time removed, no push (S3). Not from
  `delivered` or `cancelled`
- A3 Cancel by the restaurant: any status before `delivered`, admins only, one of the 5 reasons, «سبب آخر» typed ≤ 150. The
  customer gets the push with the reason, the group gets the E7 cancel notice with the name of who tapped
- A4 Refund: the question «كم وصل» comes only after a cancel of a transfer order whose receipt was sent or accepted: all, a typed
  sum, nothing. `refund.amount` is what arrived; `collectedAt` by «تم رد المبلغ», admins, «متأكد» first. A cash order never
  asks
- A5 Fee by phone: a whole number of pounds, 1 to 999, anyone in the group (S6); `bill.total` = the old total + the fee; the
  push «رسوم التوصيل 40 ج.م والإجمالي 418 ج.م». No time is ever written for such an order, so no range, no late
- A6 Delay: `expectedAt` + 15 or 30 minutes for as soon as possible, `from` and `to` for a slot; `delayedAt` set; `lateAt` cleared
  so the job counts again from the new time; one push «تم تحديث وقت الوصول بين 9:45 و 10:05 م». Anyone in the group, from
  `received` until `delivered` (the courier can be late too), never on a by phone order (it has no time)
- A7 Accepting a receipt: `received`, `payment.confirmedAt` = now; as soon as possible → `expectedAt` = now + (the old
  `expectedAt` − `createdAt`), so the area minutes are read from the order itself, no read; a slot keeps its slot. Push
  «تم تأكيد الدفع» (F1), «قيد التحضير» stays a second tap and a second push
- A8 Rejecting: `receiptRejected`, `receipt.rejected { reason, received?, at }`, attempt unchanged; «المبلغ ناقص» writes the
  sum that arrived and the message says what is left (S4). Attempt 3 rejected → the page is locked, the order stays
  `receiptRejected` until the admin cancels or accepts by phone (B2). The hold job never touches an order with a receipt (E7)
- A9 Typed answers: the bot asks with `ForceReply` and a «رجوع» button, and writes `staff_questions/{chatId}_{msgId}`; the
  answer must reply to that message and come from the same person, anyone else gets «السؤال موجه لـ {name}»; «رجوع» deletes
  the question; a question older than 30 minutes is dropped. Privacy mode stays on: the bot gets replies to its own messages
- A10 Callback data is `{action}:{orderId}` (≤ 64 bytes, the id has 36 characters); every tap gets `answerCallbackQuery` within
  the handler, the order write comes next, the card is redrawn by the E7 trigger through `cardKey` (one path for the card), the
  push last (D2). A webhook call without the right `X-Telegram-Bot-Api-Secret-Token` is refused with 403 and logged once
- A11 «متأكد»: delivered, cancel, accept, reject and refund show two buttons «متأكد» and «رجوع» on the same card, 60 seconds,
  then the card goes back by itself
- A12 The webhook secret is a Functions secret `TELEGRAM_WEBHOOK_SECRET`, set by the user's own hand like the token (E7 04).
  `setWebhook` runs from a seed script with the deployed URL. The E7 groups script (`getUpdates`) stops working after that
  (bot facts): the webhook logs the group id on `my_chat_member` instead, never the token

**Jobs and messages**
- A13 Late = `expectedAt` + 15 minutes (slot: `to` + 15) with no `delivered`: `lateAt` written, the group gets «الطلب #1024
  اتأخر», the app shows the alert from `lateAt`, never from its own clock (E7 A17). No push to the customer (F1)
- A14 Review too long = `receipt.sentAt` + `reviewMinutes` while `underReview`: `reviewLateAt` written, the group reminded,
  the app shows `ReviewLong` from the field. Rejected with no new receipt in 30 minutes: one reminder to the group (B1).
  Scheduled: one message 45 minutes before `from`. Rating: one push 20 minutes after `deliveredAt` when no stars yet (D1 of the
  review). Each flag once, the job handles every due order in its own transaction, a bad doc is logged and skipped (E7 R17)
- A15 Daily summary at 4:00 ص Cairo for the business day (6:00 ص to 6:00 ص, as `orderDayOf` of E7 07): orders, delivered
  revenue, cash against transfer, cancellations by who. One query a day, a few hundred reads at most
- A16 Sold out: a trigger on `menu_items/{id}` when `soldOut` turns true sends «{name} نفد اليوم» to the group; back to false
  sends nothing. Here because the overview lists it, not because E8 needs it
- A17 The 10 pushes of F1 with the card words, as fixed strings in `functions/` (no tashkeel, no punctuation), to every token of
  the account; an `unregistered` token is deleted; the payload carries `{ type, orderId }`; a deleted account gets nothing

**App**
- A18 Rating: 1 to 5 stars once, within 12 hours of `deliveredAt`, cannot change; tags and comment once after that, inside the
  same 12 hours; the tags are the drawn lists by id, the comment ≤ 300; pickup hides the courier tags; 1 or 2 stars → `BadSent`
  at once and the group message «تقييم سيئ» with the stars; the callable refuses after the 12 hours with `expired`
- A19 Customer cancel: cash and by phone while `received`, transfer while `awaitingReceipt`, otherwise `started` → the dialog
  closes and the snackbar with the call (A7 of the review). The reason is optional and goes into the group message only
- A20 Reorder is built in the app from the cached menu at today's prices: a line stays only when the item is live and every
  chosen size, add-on, flavor and meal pick still exists; the quantity stays within today's maximum, the note stays; left-out
  lines are named one by one in the snackbar; nothing left → the snackbar and the cart unchanged; a cart with items → the drawn
  add or replace dialog. «طلبك السابق» = the newest `delivered` order. The empty-cart reorder card stays out (cart redesign)
- A21 Lists: «الحالية» = the running stream (D3), «السابقة» = `delivered` and `cancelled` by `createdAt` descending, 10 at a time
  with the composite index; pull to refresh reads the first page again; offline → the cached pages with the offline bar
- A22 The order page keeps the E7 `/track/:id` route name for the links already built (page 19, the hold card), it only changes
  what opens. Items folded while running, open after the end; the points line «أضيفت 260 نقطة» comes with E9 (review)
- A23 Push in the app: registration on after `granted` (E7 09), the token written to `push_tokens/{token}` (02 P1) on start and on
  refresh, deleted at sign-out; one Android channel «الطلبات» made in `MainActivity.kt` with a few lines, no new package; a tap
  opens `/track/:id` from the background and from a cold start through the splash routing; iOS entitlement and APNs key with
  the iOS build (E11). Nothing is shown while the app is open (D6)
- A24 New packages: none. `firebase_messaging` and `url_launcher` are in, Telegram through `fetch` as in E7 04

## Needed from the user

| What | Before |
|---|---|
| Four test groups with the bot in each (01 task 17), guided | 01 deploy |
| Pin the shift panel in the alerts group | 15 |
| `TELEGRAM_WEBHOOK_SECRET` set by hand in the Functions secrets of `hika-dev`, then the `setWebhook` script (guided, one step at a time) | 01 deploy |
| Taps in the test group on sample orders of `hika-dev` | after 01 is merged and deployed |
| WhatsApp number of the restaurant for `config/app.branch` (test value until then) | 06 phone run |
| Android phone with the dev build, notifications allowed, app closed, in the background and open | 12 |
| Apple developer account for APNs | E11, iOS |

## Moved out of E8

- **E9:** points added on delivery, the points line and the level on the delivered order, wallet history
- **E10:** notification switches in the settings (they filter the pushes of A17), the privacy text with Telegram and push,
  account deletion removes the tokens, `sent_order_{uid}` and `waiting_transfer_{uid}`
- **E11:** the in-app notifications list, iOS push (entitlement, APNs key), the email alert on webhook errors, App Check on the
  webhook and the callables, the bot and the four groups of prod with their three secrets
- **Not built:** the empty-cart reorder card (cart redesign took it out) · `M2-GS-Orders` (obsolete) · a foreground banner (D6)

## Doc updates on approval (✓ done 2026-12-22)

- `00-project-overview.md`: orders (one order page, the arrival as a range, cancel of a by phone order until preparing, refund
  recorded by the staff, stars with one tap, bot buttons) · §6 Telegram list (delay, fee, refund, back a step)
- `00-roadmap.md`: E8 row · `00-architecture.md` §5 and §6: `users/{uid}/tokens`, `staff_questions`, the webhook, `rateOrder`,
  the jobs
- `00-staff-bot.md` «To settle» → settled here (A4, A5, A9, A13-A16)
- `checkout_payment/07-confirm_order.md` is merged: its two texts change through task 06 of this epic, not by editing the plan

## Review

`@code-reviewer` **opus** for every sub-feature (money and status rules in 01-04, the webhook is the first public HTTPS
function). 01-04 are tested on the Emulator with fake Telegram updates and a fake `fetch`; the real taps are checked by the user
in the test group after each backend sub-feature is merged and deployed to `hika-dev` (a webhook needs a public URL). Phone run
after 06, 07, 08, 09, 10, 11 and 12.
