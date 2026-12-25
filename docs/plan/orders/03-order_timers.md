# Orders / 03 — Order timers

_Status: **approved** · 2026-12-23 · P1, P2 = (a), P3 texts · assumptions L1-L22 confirmed (user).
Changes of the breakdown: the summary runs inside `orderTimers` (P2), its window is 4:00 to 4:00 (L17, A15), sold out covers
`combos` and sizes too (L21). The breakdown shape and `00-architecture.md` follow. Changed 2026-12-25 (user, checkout_payment/10 P4): the message at the opening, L23-L27,
tasks 12 and 13._

- **Goal:** what must happen when time passes with nobody tapping happens by itself: a late order is flagged and the group told,
  a receipt waiting too long is flagged, a rejected receipt with no answer is reminded, a scheduled order is announced 45 minutes
  before, the customer gets the rating push 20 minutes after delivery, the group gets a summary every morning and a message when an
  item is marked sold out.
- **Branch:** `feat/order-timers` (from `develop`)
- **API:** new scheduled function `orderTimers` (every minute) · new trigger `soldOutNotice` on `menu_items/{id}` and `combos/{id}` ·
  the trigger `staffMessages` (E7 04) sends the new group messages · every writer of an order writes `dueAt`: `placeOrder`,
  `changePayment`, `submitReceipt`, `cancelOrder` (E7 03), `staffUpdate` (01) · the rating push through `sendOrderPush` (02)
- **Out of scope:** `endHolds` (E7 03) stays as it is · the bad rating message, `rateOrder`, the customer cancel with a reason,
  attempts 2 and 3 (04) · the late and review alerts in the app (06) · any Flutter code · anything on prod
- **Decision points for the user:** resolved (P1-P3)
- **Starts after:** orders/02 `order_push` is built and merged (`sendOrderPush`, the rating push words)

## Decisions (user, 2026-12-23: P1, P2 = (a), P3 texts as written)

- **P1 Who sends the job's messages to the group** (late, review too long, rejected with no answer, scheduled soon).
  Example: order 1024 should arrive at 9:40 م. At 9:55 م the job finds it late. At that second Telegram is slow.
  (a) the job only writes the flag on the order (`lateAt`). The write wakes `staffMessages`, which already sends every group message
  of an order: it sends «طلب 1024 اتأخر» as a reply under the order's card, writes it in its record, and when Telegram fails it tries
  again for up to 24 hours, never twice. The job needs no Telegram secret · (b) the job sends the message itself: it needs the bot
  secrets, and a failure between the message and the write sends the message twice, or loses it if the write goes first.
  **My pick: (a)**, one path for every message of an order, as E7 04 decided
- **P2 Where the daily summary runs.** Google gives 3 scheduled jobs free per billing account, then $0.10 a job a month. `hika-dev`
  has 2 today (`resetSoldOut`, `endHolds`), `orderTimers` is the 3rd.
  (a) inside `orderTimers`: between 4:00 and 4:59 ص, the minute run checks one record `staff_summaries/{date}` and sends the
  summary once (≈ 60 reads a day more, in that hour only): `hika-dev` stays at 3 free jobs · (b) its own job `dailySummary` at
  4:00 ص: simpler code, a 4th job, $0.10 a month on `hika-dev`. When prod runs on the same billing account (E11) both projects
  count together: (a) 6 jobs, $0.30 a month · (b) 8 jobs, $0.50. **My pick: (a)**. E11 can fold `resetSoldOut` and `endHolds`
  into `orderTimers` too, if the user wants the account at 3
- **P3 Texts:** the table «Texts» below (the group's words, the summary, sold out)

## Assumptions (user confirmed, 2026-12-23)

**When an order is due (one pure module, the writers and the job read it)**
- L1 Late, delivery: as soon as possible `expectedAt` + 15 minutes, a slot `to` + 15, while the status is `received`, `preparing` or
  `onTheWay`. Example: expected 9:40 م, still on the way at 9:55 م → late
- L2 Late, pickup: the same moments, while `received` or `preparing` only. Example: «جاهز حوالي 9:20 م», ready at 9:30 م, the
  customer comes at 10:00 م: not late, the restaurant was ready. A by phone order has no time: never late (A5)
- L3 A transfer counts late only after it is `received` (accepted): before that its time is not real yet; the accept wrote the new
  time (A7). Review too long and the rejected reminder cover it before
- L4 Review too long: `underReview` and `receipt.sentAt` + `reviewMinutes` (config, on the order). One flag per receipt: a new
  receipt (attempts 2 and 3, 04) deletes `reviewLateAt`
- L5 Rejected with no answer (B1): `receiptRejected` and `rejected.at` + 30 minutes, once per attempt (`reminded.rejected` = the
  attempt). Attempt 3 too (the page is locked): its words ask for the call (Texts)
- L6 Scheduled soon: a slot order still `received` at `from` − 45 minutes, only when it was received more than 45 minutes before
  `from` (placed for cash, accepted for a transfer). Example: placed at 6:00 م for 6:15 م → no message, the new order card just came.
  Already `preparing` → no message
- L7 Rating push: `delivered`, `stageAt.delivered` + 20 minutes, no `rating` yet, before the 12 hours end (D1 of the review: at any
  hour). `rating` is 04's field: 03 only looks whether it is there
- L8 `dueAt` = the earliest of the moments above that are still open, or deleted when none is (cancelled, by phone, done). An
  awaiting receipt order has none: `endHolds` owns it

**The writers (breakdown D1 (a))**
- L9 Every write of an order writes `dueAt` from the order as the write leaves it: `placeOrder`, `changePayment` (to cash),
  `submitReceipt` (also deletes `reviewLateAt`), `cancelOrder` (deletes `dueAt`, so every cancel: customer, hold, restaurant), every
  staff action of 01 through `staffUpdate`. «تأخير» and «قبول» also delete `lateAt` (01 «For 03»): the job counts again from the new
  time and the app's alert goes
- L10 An order written before the deploy has no `dueAt`: it gets one on its next write. Only test orders on `hika-dev`

**The job `orderTimers`**
- L11 Every minute, one query `dueAt <= now`, only the refs (as `endHolds`). Each order is read again in its own transaction: what is
  due is written (`lateAt`, `reviewLateAt`, `reminded.rejected`, `reminded.scheduled`, `reminded.rating`) with the next `dueAt`. A
  moment that passed while the order moved on writes nothing but the new `dueAt`
- L12 The rating push goes after the transaction, with `sendOrderPush` (02, G8): never blocks, never twice. The flag is written
  first, so a crash after it loses that push, never sends it twice
- L13 A bad order doc: logged once with its id and code, its `dueAt` deleted so it is not read every minute; the others go on (E7
  R17). A failed query throws: the run shows as failed. Most runs find nothing and log nothing
- L14 The flags are on the order, so the app reads them (A13): `lateAt` → «تأخر الطلب عن موعده», `reviewLateAt` → `ReviewLong`. The
  app never uses its own clock for them. `dueAt` and `reminded` mean nothing to the app

**The group messages (P1 (a))**
- L15 `staffMessages` sends one message per flag, as a reply under the order's card, with sound: late once per `lateAt` (a delay then
  late again = a second message) · review once per attempt · rejected once per attempt · scheduled once. Its record keeps what it
  sent, so a retry never sends twice
- L16 A message whose moment passed while the trigger waited (Telegram down for hours) is not sent: late only while the order still
  runs, review only while it is still `underReview` with that attempt, rejected only while it is still `receiptRejected` with that
  attempt, scheduled only while still `received`. The card itself does not change for a flag

**Daily summary (A15, P2 (a))**
- L17 Sent once a day at 4:00 ص Cairo, silent. Window: the orders made from 4:00 ص the day before to 4:00 ص now, by `createdAt`.
  A15 said 6:00 ص to 6:00 ص, but at 4:00 ص that day is not over yet: 4:00 to 4:00 leaves no order out and none twice. Closed from
  3:00 ص, so it is the same day in practice. The day in the title is the day it started
- L18 It counts: all orders · delivered, cancelled, still open (a slot order for tomorrow is open) · revenue = `bill.total` of the
  delivered ones, split cash and transfer, count and sum · cancellations by customer, restaurant, hold. One query, one read per order
  of the day. A day with no order sends one line
- L19 The record `staff_summaries/{date}` (server only, deny all) is written after the send: a crash between the two can send it
  twice, never skips it. Telegram down for the whole hour → no summary that day, an error in the log
- L20 The same run deletes `staff_questions` older than a day (01 T20): one query a day

**Sold out (A16)**
- L21 A trigger on `menu_items/{id}` and `combos/{id}` (both carry `soldOut`): an item or a meal turning sold out → «{name} نفد
  اليوم» · a size turning sold out → «{name} · {size} نفد اليوم». Back to false, a new doc, a delete, any other field → nothing. The
  night reset (`resetSoldOut`) only turns them false: no message. Silent: the staff marked it themselves in the console
- L22 One Telegram call per change, no retry: a lost one is logged (the item still shows sold out in the app). No Firestore read

**The message at the opening (2026-12-25, checkout_payment/10 P4)**
- L23 A waiting order = a by phone delivery that is `received`, has `waitsForOpening` and no fee yet. Its `dueAt` is
  `waitsForOpening.opensAt`; closed by hand (`null`) it has none, L26 gives it one. Once announced (`reminded.opening`) it has none
- L24 The job finds the first one due, reads `config/app` once, and when the restaurant is open sends **one** message with sound with
  every waiting order, oldest first: also one that is not due by itself. It never goes through `staffMessages`: it is about many orders
- L25 `reminded.opening` is written on each of them after the send: a crash between the two can send the message twice, never skips it.
  Telegram down → they stay due, the next minute tries again. A list over Telegram's limit goes on in a second message, no line is cut
- L26 `closedNow` can still be on at the opening: the job sends nothing and deletes the `dueAt`. A new trigger on `config/app` acts only when
  `closedNow` goes from true to false: inside the hours each waiting order gets `dueAt` = now, outside them the next opening
  (`nextOpening`, checkout_payment/10 task 01). The job sends within a minute, one path for the message
- L27 The hours changed and the restaurant is not open yet at the `dueAt` → the next opening is written, nothing is sent

## Texts

Words of the staff group: no tashkeel, `·` between two things on one line (E7 04 Y8). Sample order 1024, Cairo times.

| Message | Text |
|---|---|
| Late, delivery | «طلب 1024 اتأخر · الوصول كان 9:40 م» · slot «طلب 1024 اتأخر · الوصول كان بين 6:15 و 6:45 م» · line 2 «لو محتاج وقت اضغط تأخير 15 أو تأخير 30» |
| Late, pickup | «طلب 1024 اتأخر · الاستلام كان 9:20 م» · slot «… الاستلام كان بين 6:15 و 6:45 م» · line 2 as above |
| Review too long | «إيصال طلب 1024 مستني المراجعة من 15 دقيقة» (the order's `reviewMinutes`) |
| Rejected, no answer | «طلب 1024 · مفيش إيصال جديد من 30 دقيقة بعد الرفض» · «اتصل بالعميل أو الغي الطلب» · the phone |
| Rejected, attempt 3 | «طلب 1024 · الإيصال اترفض 3 مرات» · «اتصل بالعميل لإكمال الطلب أو الغيه» · the phone |
| Scheduled soon | «طلب 1024 مجدول · الوصول بين 6:15 و 6:45 م · ابدأ التحضير» · pickup «… الاستلام بين 6:15 و 6:45 م …» |
| Sold out | «بيتزا مارجريتا نفد اليوم» · «بيتزا مارجريتا · كبير نفد اليوم» · «وجبة العيلة نفد اليوم» |
| Waiting for the call | «طلبات مستنية المكالمة 2», then one line an order: «1021 · 2:40 ص · أحمد · 0112 345 6789 · قرية د» (no name → without it) |
| Summary | below |

```
ملخص يوم الأحد 21 ديسمبر
الطلبات 42 · اتسلمت 37 · اتلغت 4 · مفتوحة 1
الإيراد 12,450 ج.م
نقدي 25 طلب · 8,200 ج.م
تحويل 12 طلب · 4,250 ج.م
الإلغاء · العميل 2 · المطعم 1 · وقت التحويل خلص 1
```

A day with no order: «ملخص يوم الأحد 21 ديسمبر · مفيش طلبات». A line with 0 stays (the cancel line shows only when there is one).

## How it works

```
any writer of an order ──▶ the order + dueAt (L9) ──▶ staffMessages (E7 04) ──▶ the card, notices, the timer messages (L15)
orderTimers every minute ──▶ orders dueAt <= now ──▶ per order, one transaction: flags + next dueAt
                                                   └▶ rating flag → sendOrderPush (02)
                         ──▶ 4:00-4:59 ص, no staff_summaries/{date} ──▶ orders of the day ──▶ summary ──▶ record · old questions go
                         ──▶ a waiting order due, really open ──▶ one message with all of them ──▶ reminded.opening (L24, L25)
config/app, closedNow true → false ──▶ openingDue ──▶ dueAt on each waiting order (L26)
menu_items or combos updated, soldOut false → true ──▶ soldOutNotice ──▶ one message
```

```
orders/{id}  + these fields, server written
  dueAt?                     Timestamp   the next moment the job must look (L8)
  lateAt?                    Timestamp   deleted by «تأخير» and «قبول»
  reviewLateAt?              Timestamp   deleted by a new receipt
  reminded { rejected?: 1-3, scheduled?: true, rating?: true, opening?: true }
staff_messages/{orderId}.timers   string[]   what the trigger sent: late@{ms} · review@{attempt} · rejected@{attempt} · scheduled
staff_summaries/{date}            { sentAt }  server only
```

New files: `functions/src/orders/{timer-rules,order-timers}.ts` · `functions/src/staff/{timer-notices,daily-summary,run-summary,
sold-out,opening-notice}.ts` · `functions/src/orders/opening-due.ts`. No new package, no new secret: `orderTimers` and `soldOutNotice` get the two E7 Telegram secrets. Indexes: `dueAt`,
`createdAt` and `askedAt` are single fields, made by Firestore on its own.

## Server calls

Free limits: functions 2M calls a month, Firestore 50,000 reads and 20,000 writes a day, Cloud Scheduler 3 jobs per billing account.

| Moment | Function calls | Firestore | Telegram / FCM |
|---|---|---|---|
| `orderTimers`, nothing due | 1 a minute (1,440 a day) | 1 read (an empty query counts 1) | — |
| a due order | — | 1 read, 1 write · `staffMessages` 2 reads, 1 write | 1 message · rating: the push of 02 |
| the summary | inside the 4:00 run | ≈ 60 reads of the record in that hour, 1 per order of the day, 1 write, old questions deleted | 1 message |
| the opening, with waiting orders | inside the job | 1 read of the config, 1 per order that is `received`, 1 write per waiting order (each wakes `staffMessages`: 2 reads) | 1 message |
| any change of `config/app` | 1 trigger | none, unless `closedNow` went off: 1 read per `received` order, 1 write per waiting one | — |
| a sold out mark | 1 trigger per write of a menu doc | none | 1 message when it turns sold out |

A cash delivery adds 2-3 due moments (late check, rating) ≈ 6 reads and 4 writes. 100 orders a day ≈ 1,440 + 600 + 160 reads: far
under the limits. `endHolds` keeps its own 1,440.

---

## 01 — The order reads the timer fields

- **Layer:** backend (pure TS)
- **Goal:** `readOrder` reads `dueAt`, `lateAt`, `reviewLateAt`, `reminded` and whether `rating` is there, strictly.
- **Touch:** `functions/src/orders/order-doc.ts` · `functions/test/unit/orders/order-doc.test.ts`
- **Do NOT touch:** the reading of `rating` beyond its presence (04)
- **Done when:** tests: an order of 01 still reads the same · each field read back · each one wrong (not a date, `reminded.rejected`
  0 or 4, `scheduled` false, an unknown key in `reminded`) → `ConfigError` · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — When an order is due

- **Layer:** backend (pure TS)
- **Goal:** order → the open moments, the next `dueAt`, and what is due now (L1-L8).
- **Touch:** create `functions/src/orders/timer-rules.ts` (`openTimers(order)`, `nextDueAt(order)`, `dueNow(order, now)`) ·
  `functions/test/unit/orders/timer-rules.test.ts`
- **Do NOT touch:** anything that writes
- **Done when:** tests: late for delivery and pickup, as soon as possible and slot, each status in and out (L1, L2) · by phone and
  awaiting receipt → none · a waiting order → its opening, closed by hand, announced or with its fee → none (L23) · a transfer before and after accept (L3) · review with and without the flag, attempt 2 · rejected
  attempts 1 and 3, already reminded · scheduled: placed early, placed late, accepted late, already preparing (L6) · rating at 20
  minutes, rated, after 12 hours · two open moments → the earlier · cancelled and done → none · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — The E7 writers write dueAt

- **Layer:** backend
- **Goal:** placing, paying cash, sending a receipt and every cancel leave the right `dueAt` (L9).
- **Touch:** `functions/src/orders/build-order.ts` · `functions/src/orders/change-payment.ts` · `functions/src/orders/submit-receipt.ts`
  (`reviewLateAt` deleted too) · `functions/src/orders/cancel-order.ts` (`dueAt` deleted) · their tests in `functions/test/unit/orders/`
  and `functions/test/functions/`
- **Do NOT touch:** `end-holds.ts` (it cancels through `cancelOrder`) · what the callables answer
- **Done when:** tests: a waiting order → its opening · cash as soon as possible → expected + 15 · slot placed early → `from` − 45 · transfer → none · cash after
  the change → the new time + 15 · a receipt → `sentAt` + `reviewMinutes`, the flag gone · each cancel → none · the E7 tests still
  pass · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — The staff taps write dueAt

- **Layer:** backend (pure TS)
- **Goal:** every action of 01 leaves the right `dueAt`; «تأخير» and «قبول» delete `lateAt` (L9).
- **Touch:** `functions/src/orders/staff-updates.ts` · `functions/test/unit/orders/staff-updates.test.ts`
- **Do NOT touch:** `status-rules.ts` · `run-action.ts` (it writes what `staffUpdate` gives)
- **Done when:** tests: each stage, back a step from ready (late due again) · delivered → rating moment · pickup ready → none ·
  delay after late → `lateAt` deleted, the new late moment · accept → the new time + 15 · reject → `at` + 30 · fee → none · the 01
  tests still pass · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — The job's words for the group

- **Layer:** backend (pure TS)
- **Goal:** the texts of late, review, rejected and scheduled (Texts).
- **Touch:** create `functions/src/staff/timer-notices.ts` · `functions/test/unit/staff/timer-notices.test.ts`
- **Do NOT touch:** `notices.ts`
- **Done when:** tests, each the whole text: late delivery and pickup, as soon as possible and slot · review with its minutes ·
  rejected attempts 1 and 3 with the phone · scheduled delivery and pickup · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — The trigger sends them

- **Layer:** backend
- **Goal:** `staffMessages` sends each flag once, as a reply under the card, and drops a stale one (L15, L16).
- **Touch:** `functions/src/staff/steps.ts` (the timer steps, `timers` in `StaffRecord`) · `functions/src/staff/sync-order.ts` (send
  with sound, `replyTo` the card, record the key; a record with no `timers` = none) · `functions/test/unit/staff/steps.test.ts` ·
  `functions/test/functions/sync-order.test.ts`
- **Do NOT touch:** the card text and `cardKey`
- **Done when:** tests: each flag → one message, the second run → none · late, delay, late again → two · a late flag on a delivered
  order → none · review and rejected per attempt · the order of steps: card first · the E7 and 01 tests still pass · build, lint,
  `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — The job

- **Layer:** backend (scheduled function)
- **Goal:** `orderTimers` every minute writes what is due and sends the rating push (L11-L13).
- **Touch:** create `functions/src/orders/order-timers.ts` (`runOrderTimers(db, messaging, now)`) · `functions/src/index.ts` (`onSchedule`
  every minute, the messaging) · `functions/test/functions/order-timers.test.ts` · `functions/test/unit/index.test.ts`
- **Do NOT touch:** `end-holds.ts`
- **Done when:** Emulator tests with a fake messaging: nothing due → no write · late → `lateAt` and the next `dueAt` · an order that
  moved in between → only the new `dueAt` · rating → flag, then one push · the push fails → the flag stays, the next order goes on ·
  a bad doc → logged, `dueAt` deleted · two due → both · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — The summary

- **Layer:** backend (pure TS)
- **Goal:** the orders of a day → the summary text and its window (L17, L18).
- **Touch:** create `functions/src/staff/daily-summary.ts` (`summaryWindow(now)`, `dailySummary(day, orders)`) ·
  `functions/test/unit/staff/daily-summary.test.ts`
- **Do NOT touch:** anything that reads or sends
- **Done when:** tests, the whole text: a sample day as «Texts» · no order · no cancel · a by phone order with its fee in the
  revenue · the window at 4:00 ص in winter and in summer time · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — The summary is sent

- **Layer:** backend
- **Goal:** inside `orderTimers`, once a day between 4:00 and 4:59 ص, and the old questions go (L19, L20, P2).
- **Touch:** create `functions/src/staff/run-summary.ts` · `functions/src/index.ts` (the two Telegram secrets on `orderTimers`) ·
  `functions/test/functions/run-summary.test.ts` · `functions/test/rules/firestore.rules.test.ts` (`staff_summaries` refused to all)
- **Do NOT touch:** `firestore.rules` (deny all closes it: the test proves it)
- **Done when:** Emulator tests with a fake Telegram: 4:00 → sent, recorded · 4:01 after it → nothing · Telegram fails at 4:00, works
  at 4:02 → one summary · 3:59 and 5:00 → nothing · questions of 2 days ago deleted, of an hour ago kept · build, lint, the three test
  commands clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 10 — Sold out words

- **Layer:** backend (pure TS)
- **Goal:** a menu doc before and after → the sold out messages or none (L21).
- **Touch:** create `functions/src/staff/sold-out.ts` (`soldOutNotices(before, after)`) · `functions/test/unit/staff/sold-out.test.ts`
- **Do NOT touch:** `menu/reset-sold-out.ts`
- **Done when:** tests: item, size, meal turning sold out · back to false, created, deleted, another field → none · two sizes at
  once → two · a doc with no name → none, logged · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 11 — Sold out trigger

- **Layer:** backend (trigger)
- **Goal:** `soldOutNotice` on `menu_items/{id}` and `combos/{id}` sends the messages, silent, no retry (L22).
- **Touch:** `functions/src/index.ts` (`onDocumentUpdated` × 2, the Telegram secrets) · create `functions/test/functions/sold-out.test.ts`
  · `functions/test/unit/index.test.ts`
- **Do NOT touch:** `resetSoldOut`
- **Done when:** Emulator tests with a fake Telegram: mark sold out → one message · the night reset → none · Telegram fails → logged,
  nothing thrown · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 12 — The words at the opening

- **Layer:** backend (pure TS)
- **Goal:** the waiting orders → the message or messages (L23-L25, Texts).
- **Touch:** create `functions/src/staff/opening-notice.ts` (`waitingOrders(orders)`, `openingNotices(orders)`) ·
  `functions/test/unit/staff/opening-notice.test.ts`
- **Do NOT touch:** anything that reads or sends · `order-card.ts`
- **Done when:** tests, the whole text: one, two in the order they were sent, no name, HTML in a name · with its fee, cancelled, preparing,
  already announced, an ordinary by phone order → not in it · none → no message · over the limit → two messages, no line cut · build,
  lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 13 — The opening is announced

- **Layer:** backend
- **Goal:** the job sends the message once, and `closedNow` going off makes it due (L24-L27).
- **Touch:** `functions/src/orders/order-timers.ts` · create `functions/src/orders/opening-due.ts` · `functions/src/index.ts` (`openingDue`,
  `onDocumentUpdated` on `config/app`) · `functions/test/functions/order-timers.test.ts` · create
  `functions/test/functions/opening-due.test.ts` · `functions/test/unit/index.test.ts`
- **Do NOT touch:** `core/opening-hours.ts` · `placeOrder`
- **Done when:** Emulator tests with a fake Telegram: 11:00 with two waiting → one message, both marked, the next minute → none · 10:59 →
  nothing · Telegram fails, then works → one message · still closed by hand → nothing sent, no `dueAt` · `closedNow` off inside the
  hours → due now, off at 5:00 ص → 11:00 · another field of the config → nothing written · the hours moved to 12:00 → due at 12:00 · build,
  lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 14 — Review, merge, deploy, try in the group

- **Layer:** wiring
- **Goal:** the timers run on `hika-dev` and the user sees each message in the test group.
- **Touch:** none (Build's progress files only)
- **Steps:** `@code-reviewer` opus on the whole branch: every writer has `dueAt`, never twice, stale messages, the summary window,
  no token or name in a log · PR · the user okays the merge on the review and the tests → from `develop`: deploy `orderTimers`, `openingDue`,
  `soldOutNotice`, `staffMessages`, `placeOrder`, `changePayment`, `submitReceipt`, `cancelWaitingOrder`, `endHolds`,
  `telegramWebhook` → sample orders on `hika-dev`, Build guiding one step at a time: a cash order with a short area time left with no
  tap → late message · then «تأخير 15» → late again later · a transfer receipt left alone → review message · a rejected one → the
  reminder after 30 minutes · a slot order placed an hour early → the 45 minutes message · an item marked sold out in the console →
  its message · a by phone order with `closedNow` on, then off → the list with sound within a minute · the next morning → the summary
- **Done when:** the user said «تمام» on the messages · the logs of the functions have no error · the rating push is checked on the
  phone in 12
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 14.

**For 04:** `rateOrder` writes `rating` with the new `dueAt` (the rating moment closes) · the customer cancel goes through
`cancelOrder` (`dueAt` deleted there) · attempts 2 and 3 go through `submitReceipt` (`reviewLateAt` deleted there). **For 06:** the
late alert from `lateAt`, `ReviewLong` from `reviewLateAt`, never from the phone's clock. **For E11:** fold `resetSoldOut` and
`endHolds` into `orderTimers` if the billing account should stay at 3 jobs with prod.
