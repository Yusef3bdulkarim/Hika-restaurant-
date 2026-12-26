# Orders / 04 — Order actions

_Status: **approved** · 2026-12-23 · P1, P2 = (a), P3 texts · assumptions H1-H24 confirmed (user).
Changes of the breakdown: the customer's cancel reason is kept on the order (H3), the receipt keeps what arrived before (P2),
the index of the job is a single field (H22). The breakdown shape follows.
**Changed 2026-12-26** (`00-staff-bot.md` T13-T16, T20, «bot T…» here), approved (user, 2026-12-26): a bad rating is one alert with «تم التواصل»._

- **Goal:** what the customer does to an order after it is placed works on the server: cancel a cash order until preparing starts,
  with an optional reason the staff see · rate it with one tap, then add tags and a comment, inside 12 hours, a bad rating is an
  alert until somebody called · send a new receipt after a rejection, twice at most. The past orders list has its index, and the rules stay closed.
- **Branch:** `feat/order-actions` (from `develop`)
- **API:** `cancelWaitingOrder` (E7 03) grows (D5): cash orders and `reason` · new callable `rateOrder` · `startReceiptUpload` and
  `submitReceipt` (E7 03) take a rejected order · `storage.rules` · `firestore.indexes.json` · the trigger `staffMessages` (E7 04)
  sends the new messages · `telegramWebhook` (01) takes «تم التواصل» from the alerts group
- **Out of scope:** the app side of all of it (05-10) · the «مشكلة في الطلب» sheet (WhatsApp and call only, no server) · cancel by
  the restaurant, refund, reject and accept (01) · pushes (02: the customer's own cancel and a rating send none, F1) · the rating
  push (03) · anything on prod
- **Decision points for the user:** resolved (P1-P3)
- **Starts after:** orders/03 `order_timers` is built and merged (`dueAt` in every writer, `nextDueAt`; the alerts of 13)

## Decisions (user, 2026-12-23: P1, P2 = (a), P3 texts as written)

- **P1 What the group gets of a rating** (changed by bot T20: (a), as one alert with «تم التواصل»; the comment is added to it)**.** Example: order 1024 was delivered at 9:38 م. At 10:00 م the customer taps 2 stars, at
  10:05 م they open «أضف تعليقا», choose «وصل باردا» and «المندوب» and write «البيتزا وصلت باردة والمندوب اتأخر».
  (a) 1 or 2 stars → a message at 10:00 م under the order's card, with sound, «طلب 1024 · تقييم سيئ 2 من 5» and the phone to call
  (the customer was told «سيتواصل المطعم معك», `BadSent`). The tags and comment of that order follow at 10:05 م as a second
  message, silent. 3 to 5 stars send nothing · (b) as (a), and every comment of 3 to 5 stars goes too, silent: the kitchen sees
  the praise as well, a message for almost every order · (c) only the stars message: the comment stays in Firestore, nobody reads it
  until the admin panel. **My pick: (a)**
- **P2 A new receipt after «المبلغ ناقص».** Example: total 403 ج.م, the customer sent 353, the admin rejected with «المبلغ ناقص» and
  typed 353. The page told the customer «يتبقى تحويل 50 ج.م» (page 21 `Amount`). They send 50 and a picture of it. The caption of
  E7 says «403 ج.م على Vodafone Cash · المحاولة 2» next to a picture that shows 50.
  (a) the new receipt keeps what arrived before (`receipt.receivedBefore` = 353) and the caption adds «وصل قبل كده 353 ج.م · الباقي
  50 ج.م»: the admin sees the whole story under one picture · (b) nothing kept: the admin scrolls up to the rejection to know it,
  and may reject the 50 as «المبلغ ناقص» again. **My pick: (a)**
- **P3 Texts:** the table «Texts» below (the group's words, the tag and reason keys)

## Assumptions (user confirmed, 2026-12-23)

**Customer cancel (D5, A19, review A7)**
- H1 `cancelWaitingOrder` keeps its name and its answers. Allowed: a cash order while `received` (as soon as possible, slot, by
  phone before and after its fee; a transfer changed to cash too) · a transfer while `awaitingReceipt` (as E7). Everything else
  (`preparing` and after, `underReview`, `receiptRejected`, a transfer accepted) → `notWaiting`, the reason the app of E7 already
  maps: the app reads the status and shows «بدأ تحضير الطلب ولإلغائه اتصل بالمطعم» (06, 07). The rule is in `status-rules.ts` of 01
  (`customerCanCancel`). A by phone area takes no transfer (E7), so by phone is always cash
- H2 Example: placed at 9:05 م cash, the staff tap «بدء التحضير» at 9:07:10, the customer taps «إلغاء» at 9:07:11 → refused, the
  order is prepared. Both go through one transaction on the order: whoever is first wins, never both
- H3 `reason` is one of 3 keys or null: `tooLong` «الوقت طويل» · `wrongOrder` «خطأ في الطلب» · `other` «سبب آخر» (the drawn
  dialog: chips only, no typed text). Kept on the order as `cancel.reason` (the customer's own order, no secret) so the trigger
  needs no other read. A customer cancel written before (no `reason`) reads as null
- H4 The payload is `{ orderId, reason }`; a payload with no `reason` key is taken as null, so the app built in E7 08 keeps working
  until 05 sends it. The only exception to «every key is required» (E7 03)
- H5 Balance and code go back as in every cancel (`cancelOrder`), `dueAt` goes (03). No push (F1). Cancelled twice → answered as
  done (E7 R18)
- H6 The group: the card shows «ملغي · ألغاه العميل · الوقت طويل», and the cancel notice says the same as a reply. In the orders group (bot T15). A cash order
  was announced to the cashier with sound, so its cancel notice has sound too (today it is silent: E7 had only transfers with no
  receipt). The kitchen never had it: the customer cancels before preparing only. A transfer cancelled before its receipt stays silent

**Rating (A18, review D2)**
- H7 `rateOrder` has two forms: `{ orderId, stars }` (the tap in the card) and `{ orderId, tags, comment }` (the «أضف تعليقا»
  sheet). Only on a `delivered` order of this account, until `stageAt.delivered` + 12 hours
- H8 Stars: a whole number 1 to 5, once. The same stars again → done (a retry); other stars → `rated`. Writes `rating { stars, at }`
- H9 Tags and comment: once, after the stars (before → `notRated`), inside the same 12 hours. At least one tag or a comment (the
  sheet's «إرسال» is off until then: 07). The same tags and comment again → done; anything else → `rated`. Writes `rating.tags`,
  `rating.comment`, `rating.commentAt`
- H10 Tags follow the stars and the way: 4-5 stars «ما الذي أعجبك» · 1-3 stars «ما الذي يمكن تحسينه» (the sheet: 5 `ممتاز`, 3
  `مقبول` and 2 `سيئ` are drawn) · pickup has no courier tags. Lists in «Texts». A tag of another list or twice → `invalid-argument`
- H11 Comment: cleaned as every typed text (`cleanText`: one line, trimmed), 1 to 300 characters, empty → null
- H12 After 12 hours → `expired` for both forms (the sheet's `Expired`). A cancelled or running order → `notDelivered`. Another
  account's order → `orderMissing` (E7 R19)
- H13 The stars write closes the rating moment of 03: `dueAt` is written again from `nextDueAt` (the rating push never comes after
  stars). The comment write does not touch `dueAt`
- H14 No push, the customer sees what they sent: the answer is `{}` (the app shows what it sent; a past order page is read once, D3)

**New receipt after a rejection (A8, review B1, B2)**
- H15 `startReceiptUpload` takes a `receiptRejected` order while its attempt is 1 or 2: no hold check, no extension (B1: no deadline
  after a rejection). Attempt 3 rejected → `notWaiting` (the page is locked, 08)
- H16 `submitReceipt` on a `receiptRejected` order: `underReview`, a new `receipt` with `attempt` + 1, the rejection gone from it,
  `receivedBefore` = the sum of the rejection when it was «المبلغ ناقص» (P2), else the `receivedBefore` of the rejected receipt, else
  none (orders/08 P5, 2026-12-23). Vodafone Cash asks the sender number again
  (the page asks it, review). `reviewLateAt` goes (03)
- H17 The old picture stays in Storage (the group already got it), the new one has a new name. The trigger sends the new picture
  with «المحاولة 2» by itself (E7 steps: a higher attempt is a new receipt step), with sound
- H18 `changePayment` and the hold job stay on `awaitingReceipt` only: after a receipt was sent the money may have arrived, so only
  a new picture or a call (page 21 has no «تغيير طريقة الدفع»)
- H19 `storage.rules`: the upload is taken for `awaitingReceipt`, and for `receiptRejected` with attempt 1 or 2. Same file name
  check, same size and types

**The bad rating (P1, bot T20)**
- H20 1 or 2 stars → one alert in the alerts group (13): with sound, the stars, the name, the phone, «افتح الطلب» and «تم التواصل». The tags and the comment
  are added to the same alert with no sound when they come. 3 to 5 stars send nothing: the daily report (14) has the average
- H21 «تم التواصل» writes `ratingContactedAt` on the order and the name of who tapped in `staff_messages.contactedBy`: the alert goes, and the report says
  «تم التواصل · {name}». Once, no «متأكد», from the alerts group only. A comment that comes after it sends nothing, the report shows it
- H21b Nobody taps: the alert stays, also for days. After 48 hours a tap edits it to «خلاص» in place of deleting it (13 Q13)

**Lists and rules**
- H22 One composite index `orders (uid ↑, status ↑, createdAt ↓)`: «السابقة» (`uid ==`, `status in [delivered, cancelled]`, newest
  first, 10 at a time) and «طلبك السابق» (`status == delivered`, limit 1). The running stream (`uid ==`, `status in` the running
  list, no order) needs none: the same index covers it. `dueAt` is a single field (03)
- H23 The Emulator does not check indexes: the index is deployed to `hika-dev` and seen as ready in task 14; the queries themselves
  run on the phone in 05 and 09
- H24 Rules: nothing opens. Tests prove the two list queries of this account are allowed, another account's or one with no `uid`
  filter refused, and a client write of `rating` or `cancel` refused

## Texts

Words of the staff group: no tashkeel, `·` between two things on one line (E7 04 Y8). Sample order 1024.

| Part | Text |
|---|---|
| Customer cancel, card and notice | «طلب 1024 ملغي · ألغاه العميل · الوقت طويل» · no reason: «طلب 1024 ملغي · ألغاه العميل» (E7) |
| Cancel reason keys | `tooLong` «الوقت طويل» · `wrongOrder` «خطأ في الطلب» · `other` «سبب آخر» |
| Bad rating, alert | «طلب 1024 · تقييم سيئ 2 من 5» · the tags «وصل باردا · المندوب» · the comment · the name · the phone. A line with nothing is left out |
| Its buttons | «افتح الطلب» · «تم التواصل» |
| Receipt after «المبلغ ناقص» (P2) | the E7 caption + «وصل قبل كده 353 ج.م · الباقي 50 ج.م» |

Tag keys (the app shows the same words, 07):

| Key | 4-5 stars | 1-3 stars | Pickup |
|---|---|---|---|
| `taste` | «الطعم» | «الطعم» | ✓ |
| `hot` · `cold` | «وصل ساخنا» | «وصل باردا» | ✓ |
| `fast` · `late` | «سرعة التوصيل» | «تأخر الطلب» | — |
| `wrongItem` | — | «صنف ناقص أو خاطئ» | ✓ |
| `packaging` | «التغليف» | «التغليف» | ✓ |
| `courier` | «المندوب» | «المندوب» | — |
| `portion` | «الكمية» | — | ✓ |

## How it works

```
app «إلغاء» ──▶ cancelWaitingOrder { orderId, reason? } ──▶ customerCanCancel? ──▶ cancelOrder (balance, code, dueAt) ──▶ staffMessages: card + notice
app ★ tap  ──▶ rateOrder { orderId, stars }          ──▶ delivered, 12 hours ──▶ rating { stars, at } + dueAt ──▶ 1-2: the alert
app sheet  ──▶ rateOrder { orderId, tags, comment }  ──▶ after the stars      ──▶ rating.tags, comment, commentAt ──▶ 1-2: added to the alert
«تم التواصل» ──▶ webhook ──▶ ratingContactedAt ──▶ the alert is deleted
page 21    ──▶ startReceiptUpload (rejected, attempt < 3) ──▶ Storage upload ──▶ submitReceipt ──▶ underReview, attempt + 1 ──▶ the new picture
```

```
orders/{id}  + these fields, server written
  cancel { by: 'customer', reason: tooLong | wrongOrder | other | null, at }       by restaurant: 01 · by hold: E7
  rating { stars 1-5, at, tags?: string[], comment?: string | null, commentAt? }    tags, comment and commentAt come together
  payment.receipt.receivedBefore?   number   P2: the sum of the last «المبلغ ناقص», carried on by a later rejection (08 P5)
  ratingContactedAt?   Timestamp   means nothing to the app
staff_messages/{orderId}   + contactedBy? string · alerts.badRating
firestore.indexes.json             + orders (uid ↑, status ↑, createdAt ↓)
```

New files: `functions/src/orders/{rating-rules,rate-request,rate-order}.ts` · `functions/src/staff/rating-alert.ts`. No new package,
no new secret.

## Server calls

Free limits: functions 2M calls a month, Firestore 50,000 reads and 20,000 writes a day.

| Moment | Function calls | Firestore | Telegram |
|---|---|---|---|
| a customer cancel | 1 call + 1 trigger | 2 reads (order, user), 1-3 writes · trigger 2 reads, 1 write | card edit, 1 notice |
| stars | 1 call + 1 trigger | 1 read, 1 write · trigger 2 reads, 1 write (a good rating: nothing to send) | 1 alert for 1-2 stars |
| tags and comment | 1 call + 1 trigger | as the stars | 1 edit for 1-2 stars |
| «تم التواصل» | 1 webhook + 1 trigger | 1 read, 2 writes · trigger 2 reads, 1 write | answer, 1 delete |
| a new receipt | 2 calls + 1 trigger | as E7: 2 reads and 2 writes, 1 read by the Storage rule · trigger as above | the picture, card edit |
| «السابقة» | — | 10 per page (05, 09) | — |

A rated order adds ≈ 6 reads and 4 writes. 100 orders a day with half rated ≈ 300 reads: far under the limits.

---

## 01 — Rating rules

- **Layer:** backend (pure TS)
- **Goal:** the tag lists, the 12 hours, and which tags a rating may have (H7-H12, «Texts»).
- **Touch:** create `functions/src/orders/rating-rules.ts` (`RatingTag`, `tagsFor(stars, method)`, `ratingOpen(order, now)`,
  `RATING_HOURS`) · `functions/test/unit/orders/rating-rules.test.ts`
- **Do NOT touch:** anything that reads or writes
- **Done when:** tests: each star count → its list, delivery and pickup · open at 11:59 after delivery, closed at 12:00 · no
  `stageAt.delivered` → closed · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — The order reads what the customer writes

- **Layer:** backend (pure TS)
- **Goal:** `readOrder` reads `cancel.reason` of a customer, the whole `rating`, `ratingContactedAt` and `receipt.receivedBefore`, strictly (H3,
  H7-H11, H21, P2).
- **Touch:** `functions/src/orders/order-doc.ts` · `functions/test/unit/orders/order-doc.test.ts`
- **Do NOT touch:** `cancel-order.ts` (04) · the tag lists (01)
- **Done when:** tests: an order of 01-03 still reads the same · a customer cancel with each reason, with null, with no key (H3) ·
  stars only · stars with tags and comment · each wrong (stars 0 or 6, a tag of the other list, a courier tag on pickup, tags
  without `commentAt`, a comment of 301, `rating` on a status other than `delivered`, `receivedBefore` 0 or ≥ the total, `ratingContactedAt` with no rating, a reason on
  a hold cancel) → `ConfigError` · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — The rating payload

- **Layer:** backend (pure TS)
- **Goal:** the payload of `rateOrder` becomes the stars or the tags and comment, or is refused; the cancel payload takes `reason`
  (H4, H8-H11).
- **Touch:** create `functions/src/orders/rate-request.ts` (`parseRateOrder`) · `functions/src/orders/transfer-request.ts`
  (`parseCancelWaitingOrder` → `{ orderId, reason }`) · `functions/test/unit/orders/rate-request.test.ts` ·
  `functions/test/unit/orders/transfer-request.test.ts`
- **Do NOT touch:** the other parsers of `transfer-request.ts`
- **Done when:** tests: stars 1 and 5 · 0, 6, 2.5, a string → refused · tags and comment, tags only, comment only, both empty →
  refused, an unknown tag, a tag twice, 7 tags, a comment of 301 after cleaning → refused · both forms mixed, an unknown key →
  refused · cancel with each reason, null, no key, an unknown reason → refused · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — The customer cancels a cash order

- **Layer:** backend
- **Goal:** `cancelWaitingOrder` cancels a cash order while `received`, with the reason (H1-H5).
- **Touch:** `functions/src/orders/status-rules.ts` (`customerCanCancel(order)`) · `functions/src/orders/cancel-order.ts` (`reason`
  with `customer`) · `functions/src/orders/cancel-waiting-order.ts` · `functions/test/unit/orders/status-rules.test.ts` ·
  `functions/test/functions/cancel-waiting-order.test.ts` · `functions/test/functions/cancel-order.test.ts`
- **Do NOT touch:** `waiting-order.ts` (the transfer calls keep `waitingPaymentOf`) · `end-holds.ts`
- **Done when:** Emulator tests: cash `received` (as soon as possible, slot, by phone before and after the fee) → cancelled with the
  reason, balance and code back, `dueAt` gone · cash `preparing`, transfer `underReview`, `receiptRejected`, transfer `received` →
  `notWaiting` · the E7 transfer cancel still passes · no `reason` key → null · twice → done · another account → `orderMissing` ·
  build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — A new picture after a rejection

- **Layer:** backend
- **Goal:** `startReceiptUpload` names a new file for a rejected order while its attempt is 1 or 2 (H15).
- **Touch:** `functions/src/orders/waiting-order.ts` (`receiptPaymentOf`: waits for a picture, awaiting or rejected under 3) ·
  `functions/src/orders/start-receipt-upload.ts` · `functions/test/functions/start-receipt-upload.test.ts`
- **Do NOT touch:** `waitingPaymentOf` and its other callers (`changePayment`, `cancelWaitingOrder`)
- **Done when:** Emulator tests: rejected attempt 1 and 2 → a new name, no hold change even after `holdUntil` · attempt 3 →
  `notWaiting` · `underReview` → `notWaiting` · the E7 tests still pass · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — The new receipt is sent

- **Layer:** backend
- **Goal:** `submitReceipt` on a rejected order writes attempt + 1 and what arrived before (H16, P2).
- **Touch:** `functions/src/orders/submit-receipt.ts` · `functions/test/functions/submit-receipt.test.ts`
- **Do NOT touch:** `transfer-request.ts` (the sender rules stay)
- **Done when:** Emulator tests: attempt 1 rejected «المبلغ ناقص» 353 → `underReview`, attempt 2, `receivedBefore` 353, no
  `rejected` · rejected for another reason → no `receivedBefore` · attempt 2 with `receivedBefore` 353 rejected «الصورة غير واضحة» →
  attempt 3 keeps 353 (08 P5) · Vodafone Cash without a sender → refused · the same file again →
  done · a file not started → `pictureMissing` · attempt 3 rejected → `notWaiting` · the E7 tests still pass · build, lint,
  `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — Storage takes the new picture

- **Layer:** backend (rules)
- **Goal:** the upload is allowed for a rejected order under 3 attempts (H19).
- **Touch:** `storage.rules` · `functions/test/rules/storage.rules.test.ts`
- **Do NOT touch:** the other paths
- **Done when:** rules tests: rejected attempt 1 and 2 with the named file → allowed · attempt 3, `underReview`, another file name,
  another account, a PDF, 6 MB → refused · the E7 tests still pass · `test:rules` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — rateOrder, the stars

- **Layer:** backend (callable)
- **Goal:** `rateOrder` with the stars writes them once, inside 12 hours, with the new `dueAt` (H7, H8, H12-H14).
- **Touch:** create `functions/src/orders/rate-order.ts` (`handleRateOrder`) · `functions/src/index.ts` (`onCall`) · create
  `functions/test/functions/rate-order.test.ts` · `functions/test/unit/index.test.ts`
- **Do NOT touch:** `order-timers.ts` (it only reads whether `rating` is there)
- **Done when:** Emulator tests: 4 stars → written, `dueAt` without the rating moment · the same again → done · other stars →
  `rated` · after 12 hours → `expired` · cancelled, `onTheWay` → `notDelivered` · another account → `orderMissing` · signed out →
  `unauthenticated` · the logs hold the uid, the order id and a code only · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — rateOrder, tags and comment

- **Layer:** backend (callable)
- **Goal:** the second form writes the tags and the comment once, after the stars (H9-H11).
- **Touch:** `functions/src/orders/rate-order.ts` · `functions/test/functions/rate-order.test.ts`
- **Do NOT touch:** `dueAt` (H13)
- **Done when:** Emulator tests: after 2 stars, «وصل باردا» and a comment → written with `commentAt` · before the stars → `notRated` ·
  a 4-5 tag on 2 stars, a courier tag on pickup → `invalid-argument` · the same again → done · different → `rated` · after 12 hours →
  `expired` · the comment never in a log · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 10 — The group's words for cancel and receipt

- **Layer:** backend (pure TS)
- **Goal:** the customer's reason on the card and in the notice, and «وصل قبل كده» in the caption (H6, P2, «Texts»).
- **Touch:** `functions/src/staff/order-card.ts` (`cancelText`) · `functions/src/staff/notices.ts` (`receiptCaption`) ·
  `functions/test/unit/staff/order-card.test.ts` · `functions/test/unit/staff/notices.test.ts`
- **Do NOT touch:** the cancel text of the restaurant (01) and of the hold
- **Done when:** tests, the whole text: a customer cancel with each reason and with none · a caption of attempt 2 with and without
  `receivedBefore` · the E7 and 01 texts unchanged · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 11 — The bad rating alert

- **Layer:** backend (pure TS)
- **Goal:** the words of the alert and when it is there (H20, H21, «Texts»).
- **Touch:** create `functions/src/staff/rating-alert.ts` · `functions/src/staff/alerts.ts` (`wantedAlerts` + `badRating`) ·
  `functions/src/staff/keyboards.ts` and `callback-data.ts` («تم التواصل») · their tests in `functions/test/unit/staff/`
- **Do NOT touch:** `notices.ts` · the other alerts
- **Done when:** tests, the whole text: 1 and 2 stars · with tags and words, tags only, words only · no name · a comment with `<` escaped · 3 stars, contacted →
  no alert · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 12 — «تم التواصل», and the cancel with sound

- **Layer:** backend
- **Goal:** the tap ends the alert with its name kept, and a cash cancel rings (H6, H21).
- **Touch:** `functions/src/orders/status-rules.ts` · `functions/src/orders/staff-updates.ts` · `functions/src/staff/run-action.ts` (`contactedBy`) ·
  `functions/src/staff/handle-tap.ts` · `functions/src/staff/steps.ts` (the cancel sound) · their tests, and
  `functions/test/functions/sync-order.test.ts`
- **Do NOT touch:** the card text and `cardKey` · the alerts of 03
- **Done when:** Emulator tests: 2 stars → one alert with sound, a second run → none · the comment → a silent edit · «تم التواصل» → written with the name, the alert
  deleted, no push · two people at once → once · from the orders group → nothing · the comment after it → nothing sent · 4 stars with a comment → none ·
  a cash cancel by the customer → notice with sound, a transfer before its receipt → silent as before · the E7, 01, 03 and 13 tests still pass ·
  build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 13 — Index and rules

- **Layer:** backend (rules, index)
- **Goal:** the past orders index, and proof that nothing else opens (H22-H24).
- **Touch:** `firestore.indexes.json` · `functions/test/rules/firestore.rules.test.ts`
- **Do NOT touch:** `firestore.rules`
- **Done when:** rules tests: the running query and the past query (`uid ==`, `status in`, `createdAt` descending, `limit 10`,
  `startAfter`) of this account → allowed · another account's uid, no `uid` filter → refused · a client update of `rating`,
  `cancel`, `status` on its own order → refused · `firebase.json` still points to the index file · `test:rules` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 14 — Review, merge, deploy, try

- **Layer:** wiring
- **Goal:** the actions run on `hika-dev` and the user sees the messages.
- **Touch:** none (Build's progress files only)
- **Steps:** `@code-reviewer` opus on the whole branch: who can cancel what and when, the 12 hours, attempts never above 3, the
  storage rule, no comment or reason text in a log · PR · the user okays the merge on the review and the tests → from `develop`:
  deploy `cancelWaitingOrder`, `rateOrder`, `startReceiptUpload`, `submitReceipt`, `staffMessages`, `telegramWebhook`, `storage.rules`, the index; check
  the index is ready (`firebase firestore:indexes`) → in the groups, Build guiding one step at a time, with calls from the Emulator
  shell or the app of E7 where it exists: a cash order cancelled with «الوقت طويل» → the card and the notice with sound · a delivered
  sample order rated 2 stars, then a comment → one alert that grows, «تم التواصل» → gone · a transfer rejected with «المبلغ ناقص», a new picture → the caption
  with «وصل قبل كده»
- **Done when:** the user said «تمام» on the messages · the logs of the functions have no error · the app side is seen on the phone
  in 07 and 08
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 14.

**For 14:** `rating`, `ratingContactedAt`, `contactedBy`. **For 05:** the cancel use case sends `reason`, `notWaiting` with a moved order = started · `rateOrder` answers `rated`, `notRated`,
`expired`, `notDelivered` · `receipt.receivedBefore` for page 21 «المبلغ الواصل» on attempt 2 · the past query uses the index of
13. **For 07:** the tag words of «Texts», «إرسال» off until a tag or a word.
