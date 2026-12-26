# Orders / 13 — Kitchen and alerts groups

_Status: **approved** · 2026-12-26 · assumptions Q1-Q16 confirmed (user) · built on `00-staff-bot.md` T1-T28 («bot T…» here). Runs right after 01 and before 02: the number
is only the next free one._

- **Goal:** the kitchen sees an order only once the cashier started it, taps «خلص» when the food is done, and never sees a name, a phone or money. The
  alerts group shows only what still waits for the cashier: an alert comes with sound, opens the card of its order, and goes by itself when it is handled.
  The first alert is «طلب 1024 جاهز» with the words for the courier.
- **Branch:** `feat/kitchen-and-alerts` (from `develop`)
- **API:** the trigger `staffMessages` sends to three groups · `telegramWebhook` (01) takes the taps of the kitchen group · no new function
- **Out of scope:** the alerts of time (not started, late, review, rejected, scheduled, the opening: 03) · the bad rating (04) · the daily report (14) · the
  shift panel (15) · the push of «خلص» for a pickup (02) · any Flutter code · anything on prod
- **Decision points for the user:** none, all in `00-staff-bot.md`
- **Starts after:** orders/01 is merged and its four test groups are set (01 task 17)

## Assumptions (user confirmed, 2026-12-26)

**«خلص»**
- Q1 Delivery: «خلص» writes `kitchenDoneAt` = now, the status stays `preparing` and the customer sees nothing new (bot T4b). The card in the orders group
  says «قيد التحضير · الأكل جاهز», and the cashier taps «خرج للتوصيل» when the courier leaves
- Q2 Pickup: «خلص» writes `ready`, `stageAt.ready` and `kitchenDoneAt`: the customer gets «طلبك جاهز» at once
- Q3 The kitchen forgot «خلص»: the cashier is never stuck. «خرج للتوصيل» works without it, and a pickup keeps «جاهز للاستلام» on its card, which writes
  the same as Q2. Example: Sara stands at the counter with her feteer in front of her
- Q4 «رجوع» on the done line of the kitchen takes Q1 or Q2 back (a pickup: `preparing` again). No «متأكد» for both. A push that went is not taken back (S3)
- Q5 «رجوع خطوة» of the cashier: from `preparing` or from a pickup `ready` it deletes `kitchenDoneAt` · from `onTheWay` it keeps it, the food is still done

**The kitchen group**
- Q6 The card (bot T17), with sound, when the order becomes `preparing`: number, delivery or pickup, the time, items with choices and notes, «خلص». A by phone
  order has no time line. Too long for one message: its items go in messages of their own, as in E7 (Y7)
- Q7 A delay changes the time on the card with no sound
- Q8 Done → the card becomes «طلب 1024 خلص 9:20 م» with «رجوع», its item messages go. `onTheWay`, `delivered` or cancelled → it is deleted
- Q9 Back to `received` → the card is deleted and «وقف طلب 1024» comes with sound. It stays until the order starts again, then it goes
- Q10 Only «خلص» and «رجوع» are taken from the kitchen group, and only there

**The alerts group**
- Q11 The alerts of an order are worked out from the order as it is now (pure): the ones that should be there and are not are sent with sound, the ones that
  should not be there any more are deleted, a text that changed is edited with no sound. So a retry never sends one twice, and nothing has to
  remember to delete. 03 and 04 only add their kinds
- Q12 «افتح الطلب» is a link button to the card of the order in the orders group (`t.me/c/…`); no call to our server
- Q13 Telegram deletes a message for 48 hours only. Later the alert is edited to «طلب 1024 · خلاص» with no button. Only a bad rating or a locked receipt
  nobody touched for 2 days gets there
- Q14 «طلب 1024 جاهز» (bot T10) comes when the food is done, and goes at «خرج للتوصيل», «تم التسليم», «لم يستلم» or a step back. The cashier copies it for
  the courier, so the map is a plain link in the text: a link hidden under words is lost in a copy. A pickup: name, phone and what to collect
- Q15 «المطلوب تحصيله» = the total of a cash order · a transfer → «مدفوع · لا يحصل شيء» · a cash total of 0 (the balance paid it) → «لا يحصل شيء»
- Q16 The order of one run: the orders group, then the kitchen, then the alerts. A group that does not answer is tried again as in E7 (Y10). One run at a time,
  as today: with 100 orders a day nobody waits

## Texts

| Part | Text |
|---|---|
| Kitchen, button | «خلص» · after it «رجوع» |
| Kitchen, done · stop | «طلب 1024 خلص 9:20 م» · «وقف طلب 1024» |
| Orders card, state line | «قيد التحضير · الأكل جاهز» |
| Alert button | «افتح الطلب» |
| An alert older than 48 hours, handled | «طلب 1024 · خلاص» |

```
kitchen                                 alerts, delivery                          alerts, pickup

طلب 1024 · توصيل                        طلب 1024 جاهز                             طلب 1025 جاهز · استلام من الفرع
الوصول 9:40 م                           أحمد                                      سارة
                                        +201123456789                             +201023456789
1× بيتزا ميكس لحوم · متوسط              منطقة ج                                   المطلوب تحصيله 120 ج.م
   بطاطس بالجبن                         بجوار مسجد النور                          [ افتح الطلب ]
   ملاحظة · بدون بصل                    https://maps.google.com/?q=27,29
1× صاروخ فراخ                           المطلوب تحصيله 403 ج.م
[ خلص ]                                 [ افتح الطلب ]
```

## How it works

```
«بدء التحضير» (orders) ──▶ order preparing ──▶ staffMessages ──▶ kitchen card + sound
«خلص» (kitchen) ──▶ webhook ──▶ kitchenDoneAt (pickup: ready) ──▶ staffMessages ──▶ kitchen: one line · alerts: «طلب 1024 جاهز» + sound
«خرج للتوصيل» (orders) ──▶ onTheWay ──▶ staffMessages ──▶ kitchen line and alert deleted
```

```
orders/{id}.kitchenDoneAt?      Timestamp, server written, means nothing to the app
staff_messages/{orderId}
  + kitchen? { ids: int[], key: string, stopId?: int }      the messages in the kitchen group and what they show
  + alerts?  { [name]: { id: int, key: string } }           what is in the alerts group now · names: ready (13) · 03 and 04 add theirs
```

New files: `functions/src/staff/{kitchen-card,kitchen-steps,alerts,ready-alert}.ts`. No new package, no new secret.

## Server calls

| Moment | Function calls | Firestore | Telegram |
|---|---|---|---|
| «خلص» or its «رجوع» | 1 webhook + 1 trigger | 1 read, 1 write · trigger 2 reads, 1-3 writes | answer, 1-2 edits, 1 alert |
| every other tap of 01 | none more | 1-2 writes more of the record | the kitchen message, the alert |

About 2 calls, 3 reads and 4 writes more an order: 100 orders a day ≈ 300 reads and 400 writes, far under the limits.

---

## 01 — «خلص» on the order

- **Layer:** backend (pure TS)
- **Goal:** the field, who may write it and from where (Q1-Q5, Q10).
- **Touch:** `functions/src/orders/order-doc.ts` (`kitchenDoneAt`) · `functions/src/orders/status-rules.ts` (`kitchenDone`, `kitchenBack`, the group of each
  action) · `functions/src/orders/staff-updates.ts` · their three tests in `functions/test/unit/orders/`
- **Do NOT touch:** `run-action.ts` (it writes what `staffUpdate` gives)
- **Done when:** tests: done and back, delivery and pickup · done twice → not allowed · every status in and out · «جاهز للاستلام» writes `kitchenDoneAt` · each
  step back of Q5 · «خرج للتوصيل» without «خلص» allowed · a bad `kitchenDoneAt` → `ConfigError` · the 01 tests still pass · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — The kitchen's words

- **Layer:** backend (pure TS)
- **Goal:** the card, the done line and the stop line of the kitchen (Q6, Q8, Q9), and the new state line of the orders card (Q1).
- **Touch:** create `functions/src/staff/kitchen-card.ts` (`kitchenView(order)` → card, done or none, with its button) · `functions/src/staff/order-card.ts`
  (export its item lines and time line, the state line) · `functions/src/staff/callback-data.ts` and `keyboards.ts` (the two buttons) · their tests in
  `functions/test/unit/staff/`
- **Do NOT touch:** the other texts of the orders card
- **Done when:** tests, the whole text: delivery, pickup, slot, by phone, delayed, an item with choices and a note, a meal, over 4096 characters · no name,
  phone, address or amount in any of them · done with its time · each status → card, done or none · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — The trigger keeps the kitchen group

- **Layer:** backend
- **Goal:** the kitchen group shows what Q6-Q9 say, whatever happened in between.
- **Touch:** create `functions/src/staff/kitchen-steps.ts` (order + record → send, edit, delete, stop) · `functions/src/staff/sync-order.ts` (the kitchen's
  client, the record) · `functions/src/index.ts` (one Telegram client per group) · `functions/test/unit/staff/kitchen-steps.test.ts` ·
  `functions/test/functions/sync-order.test.ts`
- **Do NOT touch:** the steps of the orders group
- **Done when:** Emulator tests with a fake Telegram: `preparing` → one card with sound, a second run → none · delay → a silent edit · done → one line, its item
  messages gone · back → the card again · `onTheWay` → deleted · back to `received` → deleted and the stop line with sound, started again → a new card
  and the stop line gone · a transfer accepted and started in one tap → one card · the kitchen group down → thrown, tried again, the orders group not
  sent twice · an order of before the deploy that is `preparing` → its card on its next change · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — «طلب 1024 جاهز»

- **Layer:** backend (pure TS)
- **Goal:** which alerts an order should have now, and the words of the first one (Q11, Q12, Q14, Q15).
- **Touch:** create `functions/src/staff/alerts.ts` (`Alert { name, text, buttons }`, `wantedAlerts(order)`, `alertSteps(wanted, record)`, `cardLink(groups,
  cardId)`) · create `functions/src/staff/ready-alert.ts` · `functions/test/unit/staff/alerts.test.ts` · `functions/test/unit/staff/ready-alert.test.ts`
- **Do NOT touch:** anything that sends
- **Done when:** tests, the whole text: delivery cash, transfer, total 0, no map, no name, `<` in a name · pickup · wanted only while the food is done and still here ·
  steps: send, keep, edit, delete, two at once · the link of a `-100…` id · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — The trigger keeps the alerts group

- **Layer:** backend
- **Goal:** alerts are sent, edited and deleted once each (Q11, Q13, Q16).
- **Touch:** `functions/src/staff/sync-order.ts` · `functions/src/staff/telegram.ts` (what a refused delete means) · `functions/test/functions/sync-order.test.ts` ·
  `functions/test/unit/staff/telegram.test.ts`
- **Do NOT touch:** the kitchen steps
- **Done when:** Emulator tests with a fake Telegram: done → one alert with sound and its link, a second run → none · «خرج للتوصيل» → deleted · back a step, done
  again → a new one · the message already gone → forgotten, no error · older than 48 hours → edited to «خلاص» · the alerts group down → tried again, the
  other two not sent twice · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — The kitchen taps

- **Layer:** backend
- **Goal:** the webhook takes «خلص» and «رجوع» from the kitchen group only (Q10).
- **Touch:** `functions/src/staff/handle-tap.ts` · `functions/test/functions/handle-tap.test.ts` · `functions/test/functions/webhook.test.ts`
- **Do NOT touch:** the taps of the orders group
- **Done when:** Emulator tests: «خلص» for a delivery and a pickup → written, toast «تم» · two people at the same second → once, the second «الطلب اتغير» · «رجوع» after
  the courier left → «الطلب اتغير» · «خلص» sent from the orders group, «إلغاء» sent from the kitchen group → nothing written · build, lint,
  `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — Review, merge, deploy, try in the groups

- **Layer:** wiring
- **Goal:** the three groups work together on `hika-dev`.
- **Touch:** none (Build's progress files only)
- **Steps:** `@code-reviewer` opus on the whole branch: no name, phone or money in the kitchen, which group a tap comes from, never twice, no text or id in a log · PR ·
  the user okays the merge on the review and the tests → from `develop`: deploy `staffMessages` and `telegramWebhook` → sample orders on `hika-dev`,
  Build guiding one step at a time: a cash delivery to «تم التوصيل» · a pickup · a wrong «خلص» and «رجوع» · «رجوع خطوة» → «وقف طلب» · «افتح الطلب» opens the
  card · the courier's words copied to WhatsApp, the map link still in them
- **Done when:** the user said «تمام» on the groups · the logs have no error
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 07.

**For 02:** «خلص» of a pickup sends the push of «جاهز للاستلام», «خلص» of a delivery and both «رجوع» send none. **For 03 and 04:** a new alert = its rule and its words
in `wantedAlerts`, nothing else. **For 05:** `kitchenDoneAt` is ignored by the app.
