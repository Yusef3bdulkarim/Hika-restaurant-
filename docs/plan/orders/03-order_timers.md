# Orders / 03 — Order timers

_Status: **approved** 2026-12-23, then **changed 2026-12-26** on the four groups (`00-staff-bot.md` T1-T28, «bot T…» here), approved (user, 2026-12-26):
the messages are alerts of the alerts group (13), new «not started» alert, late until the courier leaves, one alert per order at the opening. Moved out: the
daily summary (→ 14). Dropped: the sold out message (→ the panel of 15). The numbers L17-L22 are gone with them._

- **Goal:** what must happen when time passes with nobody tapping happens by itself: an order nobody started, a late one, a receipt waiting too long, a
  rejected receipt with no answer, a scheduled order 45 minutes before and a customer to call at the opening each ring in the alerts group, and the
  customer gets the rating push 20 minutes after delivery.
- **Branch:** `feat/order-timers` (from `develop`)
- **API:** new scheduled function `orderTimers` (every minute) · new trigger `openingDue` on `config/app` · the trigger `staffMessages` sends the new alerts ·
  every writer of an order writes `dueAt`: `placeOrder`, `changePayment`, `submitReceipt`, `cancelOrder` (E7 03), `staffUpdate` (01, 13) · the rating push
  through `sendOrderPush` (02)
- **Out of scope:** `endHolds` (E7 03) stays as it is · the bad rating, `rateOrder`, the customer cancel with a reason, attempts 2 and 3 (04) · the daily
  report (14) · the shift panel (15) · the late and review alerts in the app (06) · any Flutter code · anything on prod
- **Decision points for the user:** resolved (P1, P3, and T11-T16, T25 of the bot)
- **Starts after:** orders/02 `order_push` is built and merged (`sendOrderPush`, the rating push words) and orders/13 (`wantedAlerts`)

## Decisions (user, 2026-12-23: P1, P2 = (a), P3 texts)

- **P1 Who sends the job's messages to the group** (late, review too long, rejected with no answer, scheduled soon).
  Example: order 1024 should arrive at 9:40 م. At 9:55 م the job finds it late. At that second Telegram is slow.
  (a) the job only writes the flag on the order (`lateAt`). The write wakes `staffMessages`, which already sends every group message
  of an order: it sends «طلب 1024 اتأخر» to the alerts group, writes it in its record, and when Telegram fails it tries
  again for up to 24 hours, never twice. The job needs no Telegram secret · (b) the job sends the message itself: it needs the bot
  secrets, and a failure between the message and the write sends the message twice, or loses it if the write goes first.
  **My pick: (a)**, one path for every message of an order, as E7 04 decided
- **P2 Where the daily summary runs** (a): inside `orderTimers`, no job of its own. It is built in 14 now
- **P3 Texts:** the table «Texts» below (the words of the alerts)

## Assumptions (user confirmed, 2026-12-23)

**When an order is due (one pure module, the writers and the job read it)**
- L1 Late, delivery: as soon as possible `expectedAt` + 15 minutes, a slot `to` + 15, while the status is `received` or `preparing` (bot T11).
  Example: expected 9:40 م, the courier did not leave by 9:55 م → late. Accepted: a courier late on the road gives no alert, nobody taps there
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
- L6b Not started (bot T12): `received` with `waitingSince` + 5 minutes, once more at + 10, then no more. `waitingSince` = the moment the cashier could
  act: a cash order placed, a transfer changed to cash, «قبول بس», the fee typed, a step back to `received`. None for a slot order (L6 covers it) and
  for an order waiting for the opening until its fee is typed. A by phone order with no fee yet counts too, its words ask for the call
- L7 Rating push: `delivered`, `stageAt.delivered` + 20 minutes, no `rating` yet, before the 12 hours end (D1 of the review: at any
  hour). `rating` is 04's field: 03 only looks whether it is there
- L8 `dueAt` = the earliest of the moments above that are still open, or deleted when none is (cancelled, done). An
  awaiting receipt order has none: `endHolds` owns it

**The writers (breakdown D1 (a))**
- L9 Every write of an order writes `dueAt` from the order as the write leaves it: `placeOrder`, `changePayment` (to cash),
  `submitReceipt` (also deletes `reviewLateAt`), `cancelOrder` (deletes `dueAt`, so every cancel: customer, hold, restaurant), every
  staff action of 01 and 13 through `staffUpdate`. «تأخير» and «قبول» also delete `lateAt` (01 «For 03»): the job counts again from the new
  time and the app's alert goes. A write that sets `waitingSince` clears `reminded.notStarted`, one that leaves `received` deletes both
- L10 An order written before the deploy has no `dueAt`: it gets one on its next write. Only test orders on `hika-dev`

**The job `orderTimers`**
- L11 Every minute, one query `dueAt <= now`, only the refs (as `endHolds`). Each order is read again in its own transaction: what is
  due is written (`lateAt`, `reviewLateAt`, `reminded.notStarted`, `reminded.rejected`, `reminded.scheduled`, `reminded.rating`) with the next `dueAt`. A
  moment that passed while the order moved on writes nothing but the new `dueAt`
- L12 The rating push goes after the transaction, with `sendOrderPush` (02, G8): never blocks, never twice. The flag is written
  first, so a crash after it loses that push, never sends it twice
- L13 A bad order doc: logged once with its id and code, its `dueAt` deleted so it is not read every minute; the others go on (E7
  R17). A failed query throws: the run shows as failed. Most runs find nothing and log nothing
- L14 The flags are on the order, so the app reads them (A13): `lateAt` → «تأخر الطلب عن موعده», `reviewLateAt` → `ReviewLong`. The
  app never uses its own clock for them. `dueAt` and `reminded` mean nothing to the app

**The alerts (P1 (a), bot T13, T14, T16)**
- L15 Each flag is an alert of 13: `wantedAlerts` gives it while it still waits, so it comes with sound, opens the order, and goes by itself. Gone when: not
  started → anything but `received`, or the fee typed for a call · late → a delay, the courier left, ready, the end · review → accepted, rejected,
  cancelled · rejected → a new receipt, accepted, cancelled · scheduled → `preparing`, cancelled
- L16 The second «not started» takes the place of the first one, with sound. Late once per `lateAt`: a delay, then late again = a new alert. An alert whose
  moment passed while Telegram was down is not sent at all. «افتح الطلب» of the review alert opens the picture, where accept and reject are (01 T11c)

**At the opening (2026-12-25, checkout_payment/10 P4, changed by bot T25)**
- L23 A waiting order = a by phone delivery that is `received`, has `waitsForOpening` and no fee yet. Its `dueAt` is
  `waitsForOpening.opensAt`; closed by hand (`null`) it has none, L26 gives it one. Once announced (`reminded.opening`) it has none
- L24 The job finds one due, reads `config/app` once a run, and when the restaurant is open writes `reminded.opening`: its alert comes by itself, one per
  order, oldest first, and goes when its fee is typed or it is cancelled. So what is in the group is who is still to be called
- L26 `closedNow` can still be on at the opening: the job writes nothing and deletes the `dueAt`. A new trigger on `config/app` acts only when
  `closedNow` goes from true to false: inside the hours each waiting order gets `dueAt` = now, outside them the next opening
  (`nextOpening`, checkout_payment/10 task 01). The nightly reset of 15 (bot T26) goes the same way
- L27 The hours changed and the restaurant is not open yet at the `dueAt` → the next opening is written, nothing is sent

## Texts

Words of the staff: no tashkeel, `·` between two things on one line (E7 04 Y8). Sample order 1024, Cairo times. Every alert has «افتح الطلب».

| Alert | Text |
|---|---|
| Not started | «طلب 1024 مستني بدء التحضير من 5 دقايق» · the second «… من 10 دقايق» |
| Not started, by phone with no fee | «طلب 1024 مستني المكالمة من 5 دقايق» · the second «… من 10 دقايق» · the name · the phone |
| Late, delivery | «طلب 1024 اتأخر · الوصول كان 9:40 م» · slot «طلب 1024 اتأخر · الوصول كان بين 6:15 و 6:45 م» · line 2 «لو محتاج وقت اضغط تأخير 15 أو تأخير 30» |
| Late, pickup | «طلب 1024 اتأخر · الاستلام كان 9:20 م» · slot «… الاستلام كان بين 6:15 و 6:45 م» · line 2 as above |
| Review too long | «إيصال طلب 1024 مستني المراجعة من 10 دقايق» (the order's `reviewMinutes`) |
| Rejected, no answer | «طلب 1024 · مفيش إيصال جديد من 30 دقيقة بعد الرفض» · «اتصل بالعميل أو الغي الطلب» · the phone |
| Rejected, attempt 3 | «طلب 1024 · الإيصال اترفض 3 مرات» · «اتصل بالعميل لإكمال الطلب أو الغيه» · the phone |
| Scheduled soon | «طلب 1024 مجدول · الوصول بين 6:15 و 6:45 م · ابدأ التحضير» · pickup «… الاستلام بين 6:15 و 6:45 م …» |
| At the opening | «طلب 1021 · اتصل لتحديد الرسوم» · «اتبعت 2:40 ص» · the name (none → no line) · the phone · the area |

Minutes: 3 to 10 «دقايق», 11 and more «دقيقة».

## How it works

```
any writer of an order ──▶ the order + dueAt (L9) ──▶ staffMessages ──▶ the card, the kitchen, wantedAlerts (13)
orderTimers every minute ──▶ orders dueAt <= now ──▶ per order, one transaction: flags + next dueAt ──▶ staffMessages ──▶ alert
                                                   ├▶ rating flag → sendOrderPush (02)
                                                   └▶ a waiting order: really open? ──▶ reminded.opening (L24)
config/app, closedNow true → false ──▶ openingDue ──▶ dueAt on each waiting order (L26)
```

```
orders/{id}  + these fields, server written
  dueAt?                     Timestamp   the next moment the job must look (L8)
  waitingSince?              Timestamp   L6b, only while `received`
  lateAt?                    Timestamp   deleted by «تأخير» and «قبول», kept when the courier leaves
  reviewLateAt?              Timestamp   deleted by a new receipt
  reminded { notStarted?: 1 | 2, rejected?: 1-3, scheduled?: true, rating?: true, opening?: true }
staff_messages/{orderId}.alerts   + notStarted@{1|2} · late@{ms} · review@{attempt} · rejected@{attempt} · scheduled · opening
```

New files: `functions/src/orders/{timer-rules,order-timers,opening-due}.ts` · `functions/src/staff/timer-alerts.ts`. No new package, no new secret: the job sends
nothing itself. The index of `dueAt` is a single field, made by Firestore on its own.

## Server calls

Free limits: functions 2M calls a month, Firestore 50,000 reads and 20,000 writes a day, Cloud Scheduler 3 jobs per billing account.

| Moment | Function calls | Firestore | Telegram / FCM |
|---|---|---|---|
| `orderTimers`, nothing due | 1 a minute (1,440 a day) | 1 read (an empty query counts 1) | — |
| a due order | — | 1 read, 1 write · `staffMessages` 2 reads, 1 write | 1 alert, deleted later · rating: the push of 02 |
| the opening, with waiting orders | inside the job | 1 read of the config, 1 read and 1 write per waiting order (each wakes `staffMessages`: 2 reads) | 1 alert each |
| any change of `config/app` | 1 trigger | none, unless `closedNow` went off: 1 read per `received` order, 1 write per waiting one | — |

A cash delivery adds 2-3 due moments (late check, rating) ≈ 6 reads and 4 writes, one started in 5 minutes has no «not started» moment. 100 orders a day ≈
1,440 + 600 reads: far under the limits. `endHolds` keeps its own 1,440.

---

## 01 — The order reads the timer fields

- **Layer:** backend (pure TS)
- **Goal:** `readOrder` reads `dueAt`, `waitingSince`, `lateAt`, `reviewLateAt`, `reminded` and whether `rating` is there, strictly.
- **Touch:** `functions/src/orders/order-doc.ts` · `functions/test/unit/orders/order-doc.test.ts`
- **Do NOT touch:** the reading of `rating` beyond its presence (04)
- **Done when:** tests: an order of 01 still reads the same · each field read back · each one wrong (not a date, `waitingSince` on a status other than
  `received`, `reminded.notStarted` 3, `reminded.rejected` 0 or 4, `scheduled` false, an unknown key in `reminded`) → `ConfigError` · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — When an order is due

- **Layer:** backend (pure TS)
- **Goal:** order → the open moments, the next `dueAt`, and what is due now (L1-L8).
- **Touch:** create `functions/src/orders/timer-rules.ts` (`openTimers(order)`, `nextDueAt(order)`, `dueNow(order, now)`) ·
  `functions/test/unit/orders/timer-rules.test.ts`
- **Do NOT touch:** anything that writes
- **Done when:** tests: late for delivery and pickup, as soon as possible and slot, each status in and out, `onTheWay` out (L1, L2) · not started at
  5 and 10 minutes, twice done, slot, by phone with and without the fee (L6b) · awaiting receipt → none · a waiting order → its opening, closed by hand, announced or with its fee → none (L23) · a transfer before and after accept (L3) · review with and without the flag, attempt 2 · rejected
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
- **Done when:** tests: a waiting order → its opening, no `waitingSince` · cash as soon as possible → `waitingSince` and + 5 · slot placed early → `from` − 45 · transfer → none · cash after
  the change → `waitingSince` = the change · a receipt → `sentAt` + `reviewMinutes`, the flag gone · each cancel → none · the E7 tests still
  pass · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — The staff taps write dueAt

- **Layer:** backend (pure TS)
- **Goal:** every action of 01 and 13 leaves the right `dueAt`; «تأخير» and «قبول» delete `lateAt` (L9).
- **Touch:** `functions/src/orders/staff-updates.ts` · `functions/test/unit/orders/staff-updates.test.ts`
- **Do NOT touch:** `status-rules.ts` · `run-action.ts` (it writes what `staffUpdate` gives)
- **Done when:** tests: each stage, `onTheWay` → none · «خلص» of a delivery → late still due · back a step from ready (late due again), to `received` (counts again from now) · delivered → rating moment · pickup ready → none ·
  delay after late → `lateAt` deleted, the new late moment · «قبول بس» → + 5, slot → `from` − 45 · accept and start → the new time + 15 · reject → `at` + 30 · fee → + 5 · the 01
  tests still pass · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — The words of the alerts

- **Layer:** backend (pure TS)
- **Goal:** the texts of «Texts».
- **Touch:** create `functions/src/staff/timer-alerts.ts` · `functions/test/unit/staff/timer-alerts.test.ts`
- **Do NOT touch:** `notices.ts` · `ready-alert.ts`
- **Done when:** tests, each the whole text: not started 5 and 10, by phone · late delivery and pickup, as soon as possible and slot · review with 10 and 15
  minutes · rejected attempts 1 and 3 with the phone · scheduled delivery and pickup · the opening with and without a name, `<` in a name · build, lint,
  `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — When each alert is there

- **Layer:** backend
- **Goal:** `wantedAlerts` gives each one while it waits and no longer (L15, L16, L24).
- **Touch:** `functions/src/staff/alerts.ts` · `functions/test/unit/staff/alerts.test.ts` · `functions/test/functions/sync-order.test.ts`
- **Do NOT touch:** `alertSteps` and the sending (13)
- **Done when:** tests: each flag → its alert, and every way it goes · the second «not started» in place of the first · late, delay, late again → a new one · late
  kept on the order, the courier left → no alert · review links to the picture · Emulator: flag → one alert, a second run → none, handled →
  deleted · a flag handled before Telegram came back → nothing sent · the 13 tests still pass · build, lint, `test:unit`, `test:functions` clean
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

## 08 — The opening

- **Layer:** backend
- **Goal:** the job announces the waiting orders once, and `closedNow` going off makes them due (L23-L27).
- **Touch:** `functions/src/orders/order-timers.ts` · create `functions/src/orders/opening-due.ts` · `functions/src/index.ts` (`openingDue`,
  `onDocumentUpdated` on `config/app`) · `functions/test/functions/order-timers.test.ts` · create
  `functions/test/functions/opening-due.test.ts` · `functions/test/unit/index.test.ts`
- **Do NOT touch:** `core/opening-hours.ts` · `placeOrder`
- **Done when:** Emulator tests: 11:00 with two waiting → both marked, the config read once, the next minute → none · 10:59 → nothing · still closed by hand →
  nothing marked, no `dueAt` · `closedNow` off inside the hours → due now, off at 3:00 ص → 11:00 · another field of the config → nothing written · the
  hours moved to 12:00 → due at 12:00 · its fee typed before the opening → never announced · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — Review, merge, deploy, try in the groups

- **Layer:** wiring
- **Goal:** the timers run on `hika-dev` and the user sees each alert come and go.
- **Touch:** none (Build's progress files only)
- **Steps:** `@code-reviewer` opus on the whole branch: every writer has `dueAt` and `waitingSince`, never twice, every alert has its end, no token or name in a
  log · PR · the user okays the merge on the review and the tests → from `develop`: deploy `orderTimers`, `openingDue`, `staffMessages`, `placeOrder`,
  `changePayment`, `submitReceipt`, `cancelWaitingOrder`, `endHolds`, `telegramWebhook` → sample orders on `hika-dev`, Build guiding one step at a time: a cash
  order left alone → 5 and 10 minutes, then «بدء التحضير» → gone · one with a short time left → late, «تأخير 15» → gone, late again later · a receipt left
  alone → its alert opens the picture · a rejected one → after 30 minutes · a slot order placed an hour early → 45 minutes before · two by phone orders
  with `closedNow` on, then off → two alerts within a minute, the fee of one → only the other stays
- **Done when:** the user said «تمام» on the alerts · the logs of the functions have no error · the rating push is checked on the phone in 12
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 09.

**For 04:** `rateOrder` writes `rating` with the new `dueAt` (the rating moment closes) · the customer cancel goes through
`cancelOrder` (`dueAt` deleted there) · attempts 2 and 3 go through `submitReceipt` (`reviewLateAt` deleted there). **For 06:** the
late alert from `lateAt`, `ReviewLong` from `reviewLateAt`, never from the phone's clock. **For E11:** fold `resetSoldOut` and
`endHolds` into `orderTimers` if the billing account should stay at 3 jobs with prod.
