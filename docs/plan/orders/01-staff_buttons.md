# Orders / 01 — Staff buttons

_Status: **approved** · 2026-12-22 · P1-P3 = (a), P4 texts · assumptions T1-T24 confirmed (user).
Changes of the breakdown: A9 (no «رجوع» button on a question, P1), A11 (no timer, P2; the fee asks «متأكد» too, P3), A4 (T15).
**Changed 2026-12-26** on the four groups (`00-staff-bot.md` T1-T28, «bot T…» here), approved (user, 2026-12-26): no admins, cancel before preparing only, «لم يستلم»,
«قبول وبدء التحضير», accept and reject under the picture, one secret for the four groups._

- **Goal:** the cashier moves every order from the orders group: the 3 stage taps and «رجوع خطوة», accept or reject a receipt,
  cancel, «لم يستلم», the fee of a by phone order, a delay, the refund. Every tap is checked against the order as it is now, and the card in the
  group always shows the last state with the buttons that are allowed from it.
- **Branch:** `feat/staff-buttons` (from `develop`)
- **API:** new HTTPS function `telegramWebhook` (`onRequest`, public, refused without the secret header) · the trigger
  `staffMessages` of E7 04 grows (buttons on the card) · Telegram Bot API: `answerCallbackQuery`, `editMessageReplyMarkup`,
  `sendMessage` with `reply_markup`, `deleteMessage`, `setWebhook` (script)
- **Out of scope:** the kitchen group, «خلص» and the alerts group (13, right after this one) · the shift panel (15) · the daily report (14) ·
  every push to the customer (02: the writers here leave one place for it) · `dueAt`, late, reminders (03) · the customer cancel with a reason, cash cancel by the customer, rating, attempts 2 and 3 of the upload
  (04) · any Flutter code (05-12) · anything on prod
- **Decision points for the user:** resolved (P1-P4)
- **Starts after:** E7 04 is merged (✓ PR #92, deployed to `hika-dev`), `checkout_payment/11` and `menu/10` too

## Decisions (user, 2026-12-22: P1-P3 = (a), P4 texts as written)

- **P1 «رجوع» on a typed question.** Telegram puts one kind of keyboard on a message: either the typing box that opens by itself
  (`ForceReply`) or buttons under it, never both (Bot API `sendMessage.reply_markup`). Example: the cashier taps «رفض» → «المبلغ
  ناقص», the bot asks «اكتب المبلغ اللي وصل من 403 ج.م», and then changes their mind.
  (a) `ForceReply` for the asker only, no button: the typing box opens on their phone. To back out they just do not answer:
  nothing changes, the question is dropped after 30 minutes, a new tap asks again. Typing «رجوع» closes it too · (b) a «رجوع» button
  and no `ForceReply`: they have to swipe the question to answer it; a plain message is never seen by the bot (privacy mode),
  so the answer is lost with no word · (c) both, in two messages: the group gets two messages per question. **My pick: (a)**
- **P2 The «متأكد» card after 60 seconds** (breakdown A11 says it goes back by itself). A function cannot wait a minute without
  paying for it, and after it answers Telegram it may be stopped.
  (a) it goes back on the next touch: a «متأكد» tapped after 60 seconds answers «انتهى الوقت اضغط تاني» and the card goes back, and
  any change of the order redraws it too. No timer, no read · (b) the webhook waits 60 seconds, then redraws: a minute of function
  time per «متأكد», and not sure to run · (c) the `orderTimers` job of 03 redraws the open ones every minute: a record of every open
  «متأكد» and its reads. **My pick: (a)**
- **P3 «متأكد» before the fee of a by phone order** (A11 does not list it). Example: the staff type 400 in place of 40. The fee is
  written once (A5) and the customer gets the push «رسوم التوصيل 400 ج.م والإجمالي 778 ج.م» (02).
  (a) after the number, one message «التوصيل 40 ج.م · الإجمالي 418 ج.م» with «متأكد» and «رجوع» · (b) written as typed, as A11.
  **My pick: (a)**
- **P4 Texts:** the table «Texts» below (buttons, questions, answers, the new lines of the card)

## Assumptions (user confirmed, 2026-12-22)

**Taps**
- T1 Every button carries the status its card showed: `{action}:{status}:{orderId}` (≤ 64 bytes). A tap whose status is not the
  order's status now answers «الطلب اتغير» and the card is redrawn, nothing is written. So two people tapping «رجوع خطوة» at the same
  second move the order back once, not twice
- T2 Every tap gets `answerCallbackQuery` before the handler returns: «تم», «الطلب اتغير», «انتهى الوقت اضغط تاني»,
  «حصل خطأ جرب تاني». A small note on the tapper's screen, the group sees nothing
- T3 The write is one transaction: read the order, check T1 and the rules table, write. The card is redrawn by the E7 trigger
  (one path for the card, breakdown A10). The push of 02 goes right after the write
- T4 A menu (reject reasons, cancel reasons, refund) and a «متأكد» change the buttons of the card itself
  (`editMessageReplyMarkup`), or of the picture for accept and reject: the group sees them while the cashier chooses. «رجوع» puts the buttons of the order back
- T5 No admins (bot T5): everybody in the orders group may tap everything on its cards, people are added and removed in Telegram itself. The bot is
  an admin of no group. A tap counts only from the group its button belongs to: here the orders group
- T6 «متأكد» buttons carry the second they were shown: after 60 seconds → P2
- T7 Webhook: the header `X-Telegram-Bot-Api-Secret-Token` compared in constant time, else 403 and one log line · an update from a
  chat that is not one of the four groups is ignored · the answer is always 200 after the secret check, also when our side failed (logged, the staff tap again):
  Telegram sends a refused update again and again
- T8 Logs hold the order id, the action and an error code. Never the token, the secrets, a chat id, a name, a typed text

**What each tap writes**
- T9 The rules, one module, the table below. The app's own rules (04, 05) follow the same table
- T10 Stage taps write `status` and `stageAt.{stage}` = now. «رجوع خطوة» deletes the time of the stage it leaves (A2)
- T11 Accept (A7): `received`, `payment.confirmedAt` = now; as soon as possible → `expectedAt` = now + (old `expectedAt` −
  `createdAt`); a slot keeps its slot. From `underReview`, and from `receiptRejected` (accepted by phone after a call, B2)
- T11b «قبول» opens «قبول وبدء التحضير» · «قبول بس» · «رجوع» in place of «متأكد» (bot T24). The first one writes T11 and «بدء التحضير» in one
  write (`preparing`, `stageAt.preparing`). A slot order shows «قبول بس» and «رجوع» only. The 60 seconds of P2 hold here too
- T11c «قبول» and «رفض» are under the picture (bot T15), not on the card: `staff_messages.receiptId` keeps its message, and the buttons go when the
  order leaves `underReview`. After a rejection «قبول» is on the card. A picture that is no longer in Storage: the same buttons under its words
- T12 Reject (A8): `receiptRejected`, `payment.receipt.rejected` = `{ reason, received, at }`, `received` only for «المبلغ ناقص»
  (1 to total − 1), else null. Attempt unchanged. Attempt 3 rejected: only accept and cancel stay on the card
- T13 Cancel by the restaurant (A3), only before preparing starts (bot T7): `received`, `awaitingReceipt`, `underReview`, `receiptRejected`. Later:
  «رجوع خطوة» first (rare). `cancelOrder` of E7 03 with `by: 'restaurant'`, `reason` one of 4 keys, `note` the typed
  text of «سبب آخر» (≤ 150, trimmed, one line) or null. Balance and code go back as for the other cancels
- T13b «لم يستلم» (bot T8): `onTheWay` or `ready` → the same `cancelOrder` with `cannotDeliver`, which no menu shows any more. Not in the
  revenue, no points, balance and code go back, a transfer gets «المبلغ الواصل» (T15)
- T14 The name of who cancelled is kept in `staff_messages/{orderId}.cancelledBy`, server only, written in the same transaction,
  never on the order: the customer can read the order. The E7 cancel notice shows it. The
  same for who tapped «تم رد المبلغ»: `refundedBy` (the daily report, 14)
- T15 Refund (A4, A9): the cancelled card of a transfer with a receipt sent shows «المبلغ الواصل», no question comes by itself: the
  cashier taps it when they know. Menu: «وصل كله 403 ج.م» · «مبلغ آخر» (typed, 1 to total) · «لم يصل شيء» → `refund.amount`, once.
  More than 0 → «تم رد المبلغ» on the card → `refund.collectedAt`, once
- T16 Fee (A5, S6): only a delivery with no time (by phone) and no fee yet, while `received`. A whole number 1 to 999, typed by
  anyone, then P3. `bill.deliveryFee` = the fee, `bill.total` += the fee. «بدء التحضير» shows only after it
- T17 Delay (A6): `expectedAt` + 15 or 30 for as soon as possible, `from` and `to` + 15 or 30 for a slot, `time.delayedAt` = now.
  From `received` to `ready`, never with no time. Can be tapped again (15 then 30 = 45). `lateAt` and `dueAt` are 03's: 03 adds them
  to this write

**Typed answers**
- T18 The question is a reply to the card that names the asker and opens the typing box for them only (`ForceReply`
  `selective` with a mention). `staff_questions/{chatId}_{messageId}` = `{ orderId, kind, status, by, name, askedAt }`, server only
- T19 An answer counts when it replies to the question: from the asker → checked and the next step; from someone else → «السؤال موجه
  لـ {name}»; after 30 minutes → «السؤال انتهى اضغط الزرار تاني» and the question goes. A bad value → the reason, the question stays
- T20 A good answer deletes the question and sends a «متأكد» message (P3, reject amount, «سبب آخر», refund sum). «متأكد» there writes
  and deletes that message, «رجوع» deletes it. A question left alone stays as a doc (a few bytes); the nightly run of 14 clears them
- T21 A question whose order changed status in between: the answer gets «الطلب اتغير» (T1)

**The card**
- T22 The card gets its buttons from the order (pure), on the first send and on every edit; `cardKey` hashes the buttons too. An order
  of before the deploy gets its buttons on its next change
- T23 New lines on the card (Texts): the reason of a rejection, the delay, the fee after the call, the confirmed payment, the cancel
  by the restaurant with its reason, the refund. The rest of the E7 card stays

**Setup**
- T24 `setWebhook` from a seed script with the deployed address, the secret and `allowed_updates: message, callback_query,
  my_chat_member`; it prints what Telegram says, never the token or the secret. `my_chat_member` logs the group id and its name when
  the bot is added to a group (A12). E7's `telegram:groups` stops working after it (a webhook and `getUpdates` never work together)
- T25 One secret `TELEGRAM_GROUPS` = `{ orders, alerts, kitchen, owner }`, each a supergroup id (`-100…`), in place of `TELEGRAM_GROUP_ID`. Four
  secrets of their own would pass the free 6 active versions of the billing account, prod included; now it is 3 a project. A bad or missing
  id fails loudly at the first use, never a message to the wrong group
- T26 The four groups are supergroups from the start: only they have links to a message (13), and their id does not change later. The
  setup makes them so («سجل المحادثة» visible to new members) and the script refuses an id without `-100`

## Rules

| Action | From | To | «متأكد» |
|---|---|---|---|
| «بدء التحضير» | `received`, not a by phone order still without its fee | `preparing` | — |
| «خرج للتوصيل» / «جاهز للاستلام» | `preparing`, delivery / pickup | `onTheWay` / `ready` | — |
| «تم التوصيل» / «تم التسليم» | `onTheWay` / `ready` | `delivered` | ✓ |
| «لم يستلم» | `onTheWay` / `ready` | `cancelled` | ✓ |
| «رجوع خطوة» | `preparing` · `onTheWay`, `ready` | `received` · `preparing` | — |
| «تأخير 15» «تأخير 30» | `received` to `ready`, with a time | same | — |
| «رسوم التوصيل» | `received`, delivery, no time, no fee | same | ✓ (P3) |
| «قبول بس» | `underReview`, `receiptRejected` | `received` | the menu (T11b) |
| «قبول وبدء التحضير» | the same, not a slot | `preparing` | the menu (T11b) |
| «رفض» + reason | `underReview` | `receiptRejected` | ✓ |
| «إلغاء الطلب» + reason | `received`, `awaitingReceipt`, `underReview`, `receiptRejected` | `cancelled` | ✓ |
| «المبلغ الواصل» | `cancelled` by the restaurant, transfer, receipt sent, no refund yet | same | ✓ |
| «تم رد المبلغ» | refund more than 0, not collected | same | ✓ |

Buttons on the card, by status: `received` → the stage (or «رسوم التوصيل»), the two delays, cancel · `preparing` →
the next stage, «رجوع خطوة», the two delays · `onTheWay`, `ready` → the same and «لم يستلم» · `awaitingReceipt` → cancel ·
`underReview` → cancel, with accept and reject under the picture · `receiptRejected` → accept, cancel · `delivered` → none · `cancelled` → the refund button while one is open.

## Texts

Words of the staff group: no tashkeel, `·` between two things on one line (E7 04 Y8). The customer's words come with 02 and 06.

| Part | Texts |
|---|---|
| Stage buttons | «بدء التحضير» · «خرج للتوصيل» · «جاهز للاستلام» · «تم التوصيل» · «تم التسليم» · «لم يستلم» · «رجوع خطوة» |
| Other buttons | «تأخير 15» · «تأخير 30» · «رسوم التوصيل» · «قبول» · «رفض» · «إلغاء الطلب» · «المبلغ الواصل» · «تم رد المبلغ» · «رجوع» |
| «متأكد» on the card | «متأكد · تم التوصيل» · «متأكد · لم يستلم» · «متأكد · رفض» · «متأكد · إلغاء» · «متأكد · تم رد المبلغ» next to «رجوع» |
| After «قبول» | «قبول وبدء التحضير» · «قبول بس» · «رجوع» |
| Reject reasons | «الصورة غير واضحة» · «المبلغ ناقص» · «التحويل غير ظاهر» · «إيصال لطلب آخر» |
| Cancel reasons | «صنف غير متوفر» · «تعذر الاتصال بالعميل» · «بناء على طلب العميل» · «سبب آخر» |
| «لم يستلم», card and notice | «ملغي · ألغاه المطعم · تعذر التوصيل» · pickup «ملغي · ألغاه المطعم · لم يستلم» |
| Refund menu | «وصل كله 403 ج.م» · «مبلغ آخر» · «لم يصل شيء» |
| Questions | «{name} اكتب رسوم التوصيل بالجنيه» · «{name} اكتب المبلغ اللي وصل من 403 ج.م» · «{name} اكتب سبب الإلغاء في 150 حرف بالكتير» · «{name} اكتب المبلغ اللي وصل» |
| Bad answers | «اكتب رقم من 1 إلى 999» · «اكتب رقم أقل من 403» · «اكتب رقم من 1 إلى 403» · «السبب أطول من 150 حرف» · «السؤال موجه لـ {name}» · «السؤال انتهى اضغط الزرار تاني» |
| «متأكد» messages | «التوصيل 40 ج.م · الإجمالي 418 ج.م» · «وصل 353 ج.م من 403 ج.م · الباقي 50 ج.م» · «إلغاء طلب 1024 · {reason}» · «وصل 250 ج.م من 403 ج.م» |
| Toasts (T2) | «تم» · «الطلب اتغير» · «انتهى الوقت اضغط تاني» · «حصل خطأ جرب تاني» |
| Card, time line | delayed «الوصول 9:55 م · بعد التأخير» (slot: «الخميس 22 أكتوبر · 6:15 م إلى 6:45 م · بعد التأخير») · by phone after the call «الرسوم اتحددت بالتليفون» |
| Card, payment line | accepted «الدفع Vodafone Cash · مؤكد» |
| Card, state line | rejected «الإيصال اترفض · الصورة غير واضحة» · «الإيصال اترفض · المبلغ ناقص · وصل 353 ج.م» · cancelled «ملغي · ألغاه المطعم · صنف غير متوفر» or «ملغي · ألغاه المطعم · {the typed reason}» |
| Card, refund line | «وصل 403 ج.م · لم يرد بعد» · «تم رد 403 ج.م» · «لم يصل شيء» |
| Card, bill after the fee | «التوصيل 40 ج.م» · «الإجمالي 418 ج.م» (the «من غير التوصيل» words go) |
| Cancel notice (E7) | «طلب 1024 ملغي · ألغاه المطعم · صنف غير متوفر · {name}» |

## How it works

```
tap in the orders group ──▶ telegramWebhook (secret header) ──▶ parse the update
   tap:    decode {action, status, orderId} ─▶ menu / «متأكد» → edit the buttons of the tapped message
                                             └▶ write → one transaction (rules, T1) → toast
   answer: staff_questions/{chat}_{msg} ─▶ owner, 30 minutes, value ─▶ «متأكد» message ─▶ write
orders/{id} written ──▶ staffMessages (E7) ──▶ card text + buttons, cardKey ──▶ edit · notices
```

```
orders/{id}  + these fields, written by the webhook only
  stageAt { preparing?, onTheWay?, ready?, delivered? }      Timestamp
  time.delayedAt?                                            Timestamp
  bill.deliveryFee, bill.total                               the fee of a by phone order, once
  payment.confirmedAt?                                       Timestamp
  payment.receipt.rejected? { reason, received, at }         reason: unclear | amountShort | notFound | otherOrder
  cancel { by: 'restaurant', reason, note, at }              reason: itemOut | noAnswer | customerAsked | cannotDeliver | other
  refund? { amount, collectedAt }                            collectedAt null until «تم رد المبلغ»
staff_messages/{orderId}   + cancelledBy? · refundedBy?     string, the first name of who tapped (T14)
                           + receiptId?                     int, the message of the last picture (T11c)
staff_questions/{chatId}_{messageId}    { orderId, kind, status, by, name, askedAt }      server only
secrets: TELEGRAM_BOT_TOKEN · TELEGRAM_GROUPS (new, TELEGRAM_GROUP_ID goes, T25) · TELEGRAM_WEBHOOK_SECRET (new)
```

New files: `functions/src/orders/{status-rules,staff-updates}.ts` · `functions/src/staff/{groups,run-action,callback-data,keyboards,update,
questions,handle-tap,handle-answer,webhook}.ts` · `functions/seed/{firebase-secret,telegram-webhook}.ts`. No new package.

## Server calls

Free limits: functions 2M calls a month, Firestore 50,000 reads and 20,000 writes a day.

| Moment | Function calls | Firestore | Telegram |
|---|---|---|---|
| a stage tap, a delay | 1 webhook + 1 trigger | 1 read, 1 write · trigger 2 reads, 1 write | answer, card edit |
| a menu or «رجوع» | 1 webhook | 1 read (the buttons of the order now) | answer, buttons edit |
| a write behind «متأكد» | 1 webhook + 1 trigger | 2 reads (order, user on cancel), 1-3 writes · trigger as above | answer, card edit |
| a typed answer | 2 webhooks (question, answer) | 1 write, 1 read, 1 delete | question, «متأكد» message, delete × 2 |

A cash delivery: 3 stage taps + «متأكد» ≈ 4 webhook calls, 10 reads, 7 writes. 100 orders a day ≈ 1,000 reads and 700 writes: far
under the limits. Telegram calls cost nothing.

---

## 01 — The order reads the E8 fields

- **Layer:** backend (pure TS)
- **Goal:** `readOrder` and `readFullOrder` read what the taps write, strictly.
- **Touch:** `functions/src/orders/order-doc.ts` (`stageAt`, `time.delayedAt`, `payment.confirmedAt`, `receipt.rejected`, `refund` on
  `StoredOrder`; a missing field = none, a bad one = `ConfigError('order')`) · `functions/test/unit/orders/order-doc.test.ts`
- **Do NOT touch:** `cancel` (02) · `build-order.ts`
- **Done when:** tests: an E7 order still reads the same · each new field read back · each one wrong (not a date, unknown reason,
  received above the total, refund above the total, `collectedAt` with amount 0, `rejected` on a status other than
  `receiptRejected`) → `ConfigError` · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — Cancel by the restaurant

- **Layer:** backend
- **Goal:** `cancelOrder` takes the restaurant with its reason (T13).
- **Touch:** `functions/src/orders/cancel-order.ts` (`CancelledBy` + `'restaurant'`, `reason` and `note` only with it) ·
  `functions/src/orders/order-doc.ts` (`readCancel`) · `functions/test/unit/orders/order-doc.test.ts` ·
  `functions/test/functions/cancel-order.test.ts`
- **Do NOT touch:** the callers (`cancelWaitingOrder`, `endHolds`): their calls stay the same
- **Done when:** tests: restaurant with each reason, «سبب آخر» with its note · a note on another reason or on `customer` → refused at
  build time (types) and at read (`ConfigError`) · balance and code back as before · the E7 cancels unchanged · build, lint, both
  test commands clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — Status rules

- **Layer:** backend (pure TS)
- **Goal:** the table «Rules» as code, for the webhook now and the callables of 04.
- **Touch:** create `functions/src/orders/status-rules.ts` (`StaffAction`, `allowed(action, order) → boolean`, `nextStage(order)`,
  `previousStage(status)`, `needsConfirm(action)`) · `functions/test/unit/orders/status-rules.test.ts`
- **Do NOT touch:** anything that writes
- **Done when:** tests: every action against every status, delivery and pickup, by phone with and without the fee, attempt 3, cancel
  refused from `preparing` on, «لم يستلم» from `onTheWay` and `ready` only, «قبول وبدء التحضير» refused for a slot,
  refund open, done and none · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — What a tap writes

- **Layer:** backend (pure TS)
- **Goal:** order + action + now → the fields to write (T10-T12, T11b, T15-T17).
- **Touch:** create `functions/src/orders/staff-updates.ts` (`staffUpdate(order, action, now)` → field map, `FieldValue.delete()`
  for «رجوع خطوة») · `functions/test/unit/orders/staff-updates.test.ts`
- **Do NOT touch:** `cancel-order.ts` (cancel and «لم يستلم» go through it, task 05)
- **Done when:** tests: each stage and back · accept as soon as possible (40 minutes of the area kept from now) and slot (kept) · accept and start: the fields of both taps in one · each
  reject reason, the short amount · delay 15, 30, twice, as soon as possible and slot · fee 40 on 378 → 418 · refund all, a sum, none,
  collected · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — Run a staff action

- **Layer:** backend (Firestore)
- **Goal:** one transaction per action (T1, T3, T13, T14).
- **Touch:** create `functions/src/staff/run-action.ts` (`runStaffAction(db, { orderId, action, status, value?, staffName, now })` →
  `done` | `changed` | `missing`) · `functions/test/functions/run-action.test.ts`
- **Do NOT touch:** `orders/{id}` fields other than the action's · the trigger
- **Done when:** Emulator tests: each row of «Rules» writes its fields · a status that moved → `changed`, nothing written · two back
  taps at once → one step back · cancel and «لم يستلم» give the balance and the code back and write `cancelledBy` · «تم رد المبلغ» writes `refundedBy` · a missing order, a bad one →
  `missing`, logged · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — Telegram client grows

- **Layer:** backend
- **Goal:** the calls the buttons need, typed as E7's.
- **Touch:** `functions/src/staff/telegram.ts` (buttons on `sendText` and `editText` · `editButtons` · `sendQuestion` with
  `ForceReply` `selective` · `deleteMessage` · `answerTap` · buttons on `sendPicture`) · create `functions/src/staff/groups.ts` (`readGroups(secret)`,
  strict, T25) · `functions/test/unit/staff/telegram.test.ts` · `functions/test/unit/staff/groups.test.ts`
- **Do NOT touch:** the answers table of E7 and what the trigger already calls
- **Done when:** tests with a fake `fetch`: the body of each new call · buttons on send and edit · «not modified» on a buttons edit ·
  the four groups read · a missing one, an id without `-100`, two groups with one id, not JSON → refused with no id in the error · no result
  holds the token or a text · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — Button data

- **Layer:** backend (pure TS)
- **Goal:** `{action}:{status}:{orderId}` and the «متأكد» forms with a value and the second, ≤ 64 bytes, read strictly (T1, T6).
- **Touch:** create `functions/src/staff/callback-data.ts` (`encodeTap`, `decodeTap`) · `functions/test/unit/staff/callback-data.test.ts`
- **Do NOT touch:** anything else
- **Done when:** tests: every action and status round trip · the longest one (refund sum with a 36-character id and the second) ≤ 64
  bytes · unknown action, bad id, extra parts → refused · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — Keyboards

- **Layer:** backend (pure TS)
- **Goal:** the buttons of a card by status, the menus and the «متأكد» rows (Texts).
- **Touch:** create `functions/src/staff/keyboards.ts` (`cardButtons(order)`, `receiptButtons(order)`, `menuButtons(menu, order, now)`,
  `confirmButtons(action, order, value, now)`) · `functions/test/unit/staff/keyboards.test.ts`
- **Do NOT touch:** `order-card.ts`
- **Done when:** tests: the line «Buttons on the card» for every status, delivery and pickup, by phone before and after the fee,
  attempt 3, refund open · the picture: accept and reject in `underReview` only · the accept menu as soon as possible and slot · each menu · every button's data decodes back (07) · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — The card shows what the taps wrote

- **Layer:** backend (pure TS)
- **Goal:** the new lines of the card and the cancel notice with the name (T14, T23).
- **Touch:** `functions/src/staff/order-card.ts` (time, payment, state, refund and bill lines of Texts) · `functions/src/staff/notices.ts`
  (`cancelNotice(order, hasPicture, cancelledBy)`) · `functions/test/unit/staff/order-card.test.ts` ·
  `functions/test/unit/staff/notices.test.ts`
- **Do NOT touch:** the E7 texts that do not change
- **Done when:** tests, each the whole text: delayed as soon as possible and slot · by phone after the fee (418) · accepted · each
  reject reason, the short amount · cancelled with each reason, «لم يستلم» delivery and pickup, and a typed one with `<b>` in it · refund open, collected, none · the
  E7 tests still pass · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 10 — The card carries its buttons

- **Layer:** backend
- **Goal:** the trigger sends and edits the card with `cardButtons`, `cardKey` changes with them (T22), and the picture carries its own (T11c).
- **Touch:** `functions/src/staff/order-card.ts` (`cardKey` hashes the buttons) · `functions/src/staff/sync-order.ts` (buttons on
  card and edit · the record written with `merge`, `cancelledBy` read and passed to the notice, `receiptId` kept, the picture's buttons taken off) · `functions/src/staff/steps.ts`
  (the cancelled notice for `restaurant` too) · `functions/test/unit/staff/steps.test.ts` · `functions/test/functions/sync-order.test.ts`
- **Do NOT touch:** the items messages (no buttons on them) · `index.ts`
- **Done when:** Emulator tests with a fake Telegram: a new order's card has its buttons · each status change edits text and buttons
  · a picture has accept and reject, none after the order left `underReview`, a second attempt has its own · a card of before (old key) gets its buttons on the next change · `cancelledBy` and `refundedBy` survive the record write · the E7 tests still
  pass · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 11 — Read a Telegram update

- **Layer:** backend (pure TS)
- **Goal:** the JSON of an update → a tap, an answer, the bot added to a group, or nothing, strictly.
- **Touch:** create `functions/src/staff/update.ts` (`readUpdate(body, groups)`, which group it came from) · `functions/test/unit/staff/update.test.ts`
- **Do NOT touch:** anything else
- **Done when:** tests on sample updates: a tap (id, the person's id and first name, the message, the data) · a reply to a message
  of the bot · added, removed, moved · another chat → nothing · a private message → nothing · bad JSON, missing parts → nothing ·
  build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 12 — Typed questions

- **Layer:** backend (Firestore)
- **Goal:** ask, then take the answer of the asker only (T18-T21).
- **Touch:** create `functions/src/staff/questions.ts` (`ask`, `takeAnswer` → value | the reason it is refused, the checks of each
  kind) · `functions/test/functions/questions.test.ts` · `functions/test/rules/firestore.rules.test.ts` (`staff_questions` refused to
  everyone)
- **Do NOT touch:** `firestore.rules` (deny all already closes it: the test proves it)
- **Done when:** Emulator tests: each kind, a good and a bad value · someone else · after 30 minutes · «رجوع» typed · the order moved
  · the asked text names the asker with a mention · build, lint, `test:functions`, `test:rules` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 13 — Taps: stages, delay, menus

- **Layer:** backend
- **Goal:** the taps that write at once, and the menus opening and closing (T2, T4).
- **Touch:** create `functions/src/staff/handle-tap.ts` (`handleTap(context, tap, now)`) · `functions/test/functions/handle-tap.test.ts`
- **Do NOT touch:** the accept menu, «متأكد» and the answers (14)
- **Done when:** Emulator tests with a fake Telegram: each stage, back, delay → written, toast «تم» · a stale status → «الطلب اتغير»
  and the buttons redrawn · «رسوم التوصيل» → the question · a menu opens and «رجوع» closes it, on the card and under the picture · «تم التوصيل» asks «متأكد» · a tap of the orders group's buttons from another group → nothing written · an error
  of Firestore → «حصل خطأ جرب تاني», logged · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 14 — Taps: accept, «متأكد», answers

- **Layer:** backend
- **Goal:** accept with its two choices, reject, cancel, «لم يستلم», refund, and the typed answers that lead to a «متأكد» (T6, T11b, T13b, T15,
  T19, T20, P1-P3).
- **Touch:** `functions/src/staff/handle-tap.ts` · create `functions/src/staff/handle-answer.ts` · `functions/test/functions/handle-tap.test.ts`
  · `functions/test/functions/handle-answer.test.ts`
- **Do NOT touch:** `run-action.ts` (it is called, not changed)
- **Done when:** Emulator tests: «قبول بس», «قبول وبدء التحضير», a slot · «لم يستلم» · «متأكد» and the accept menu at 59 and 61
  seconds · reject with «المبلغ ناقص» from the tap to the write · cancel with «سبب آخر» · fee 40 with «متأكد» · refund all, a sum,
  none, then collected · the «متأكد» message deleted after the write and after «رجوع» · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 15 — Webhook

- **Layer:** backend (HTTPS function)
- **Goal:** `telegramWebhook`: the secret, the groups, the route, always 200 (T7, T8, T24).
- **Touch:** create `functions/src/staff/webhook.ts` (`handleWebhook(request, context)`) · `functions/src/index.ts` (`onRequest`,
  `TELEGRAM_WEBHOOK_SECRET`, `TELEGRAM_BOT_TOKEN` and `TELEGRAM_GROUPS` bound to it, 60 seconds; `staffMessages` takes `TELEGRAM_GROUPS`
  and sends to `orders`) · `functions/test/unit/index.test.ts` ·
  `functions/test/functions/webhook.test.ts`
- **Do NOT touch:** the options of the other functions
- **Done when:** tests: no header, a wrong one → 403, one log · a right one → 200 for a tap, an answer, another chat, junk · the bot
  added to a group → the log line with its id and name · secrets bound to the right functions only · no secret in the repo (`git grep`)
  · build, lint, the three test commands clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 16 — setWebhook script

- **Layer:** backend (setup script)
- **Goal:** point the bot at the webhook of `hika-dev` with the secret, without anybody seeing the token or the secret (T24).
- **Touch:** create `functions/seed/firebase-secret.ts` (`readSecret(name)`, the token reader of `telegram-groups.ts` moved here) ·
  `functions/seed/telegram-groups.ts` (uses it, and says next to each group whether its id starts with `-100`, T26) · create `functions/seed/telegram-webhook.ts` · `functions/package.json`
  (`telegram:webhook`) · `functions/test/unit/seed/telegram-webhook.test.ts`
- **Do NOT touch:** the other seeds
- **Done when:** tests on sample answers: set, refused, Telegram down, the info after it · the address of `hika-dev` built from the
  project id · `telegram-groups` tests still pass · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 17 — Review, test group, deploy

- **Layer:** wiring
- **Goal:** the user taps every button in the real orders group, then `hika-dev` runs it.
- **Touch:** none (Build's progress files only)
- **User first, Build guiding one step at a time and checking each (prep.md «Open decisions»):**
  1. Four test groups: «هيكا تجربة» becomes the orders group, three new ones for the alerts, the kitchen and the owner, the bot added to each · in each: «سجل
     المحادثة» visible to new members, a message, then `telegram:groups` → four ids with `-100` → Build sets `TELEGRAM_GROUPS` with `--data-file`
     (before the webhook, T24), and destroys the old secret `TELEGRAM_GROUP_ID` after the deploy
  2. In a terminal in `F:\work\hika\hika_app`, the webhook secret, made and set without being seen:
     `node -e "process.stdout.write(require('crypto').randomBytes(32).toString('hex'))" | firebase functions:secrets:set TELEGRAM_WEBHOOK_SECRET --data-file - --project hika-dev-3fb2e`
- **Steps:** `@code-reviewer` opus on the whole branch: money, status moves, which group a tap comes from, the secrets and data in logs first · PR · the
  webhook needs a public address, so before the merge the try is the Emulator tests (breakdown «Review») → the user okays the merge → from `develop`:
  deploy `telegramWebhook` and `staffMessages` → `telegram:webhook` → sample orders on `hika-dev` (cash delivery, pickup, by phone, a
  transfer to accept each way, one to reject with «المبلغ ناقص», one to cancel with a refund, one «لم يستلم») → the user taps every row of
  «Rules» → «تمام»
- **Done when:** the user said «تمام» on the taps · the logs of both functions have no error
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 17.

**For 13:** `status-rules.ts`, `staff-updates.ts` and the webhook take «خلص» · `readGroups` has the four ids. **For 02:** every write of `run-action.ts` returns what happened, so the push goes right after it · no push for «رجوع خطوة», delivered,
refund. **For 03:** delay and accept write `lateAt` deleted and the new `dueAt`. **For 14:** `staff_questions` older than a day go in the nightly run · `refundedBy`.
**For 04:** `status-rules.ts` decides the customer cancel too. **For E11:** the bot of prod gets its own webhook secret.
