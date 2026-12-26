# Orders / 02 — Order push

_Status: **approved** · 2026-12-22 · P1, P2 = (a), P3 texts · assumptions G1-G13 confirmed (user).
Changes of the breakdown: the tokens live in `push_tokens/{token}` (P1), the breakdown shape and `00-architecture.md` follow.
**Changed 2026-12-26** (`00-staff-bot.md` T4b, T8, T27, T28), approved (user, 2026-12-26): one push for accept and start, «خلص» of a pickup, «لم يستلم»._

- **Goal:** the customer gets a push at the 10 steps of F1 (design review), with the words of each step, on every phone signed in
  to the account. The code that writes the order sends it right after the write (breakdown D2), and a push that fails never stops
  the tap or the job.
- **Branch:** `feat/order-push` (from `develop`)
- **API:** FCM through `firebase-admin/messaging` (`getMessaging().sendEachForMulticast`, in `firebase-admin` 14.5.1, no new
  package) · new collection `push_tokens/{token}` with its rules (P1) · `telegramWebhook` (01) and `endHolds` (E7 03) send
- **Out of scope:** the app: registration, saving the token, the Android channel, a tap that opens the order page (12) · the rating
  push is written here and sent by the `orderTimers` job (03) · the late flag sends no push (A13) · the notification switches
  (E10) · iOS: APNs key and entitlement (E11) · the in-app notifications list (E11) · anything on prod
- **Decision points for the user:** resolved (P1-P3)
- **Starts after:** orders/01 `staff_buttons` and orders/13 `kitchen_and_alerts` are built and merged (their `run-action.ts`, `staff-updates.ts`, `handle-tap.ts`,
  `handle-answer.ts`)

## Decisions (user, 2026-12-22: P1, P2 = (a), P3 texts as written)

- **P1 Where the phone's token is kept.** Example: Ahmed and his sister share one phone. Ahmed signs out with no internet, so the
  app cannot delete his token, and his sister signs in. Later Ahmed orders from his own phone: «طلبك في الطريق» shows on his
  sister's phone, and its tap opens an order she cannot read.
  (a) one doc per phone `push_tokens/{token}` = `{ uid, platform, updatedAt }`: a sign-in writes the doc with the new `uid`, so a
  phone belongs to one account only, always; the sender asks `uid == …` (1 read, as (b)) · (b) `users/{uid}/tokens/{token}` as the
  breakdown says: the token stays under the old account until the app deletes it at sign-out (12), and a delete that failed is
  never tried again. **My pick: (a)**. It changes the breakdown shape and `00-architecture.md` (one line each)
- **P2 Two pushes of the same order in the phone's list.** Example: «جار تحضير طلبك» at 9:10, «طلبك في الطريق» at 9:25.
  (a) the new one takes the place of the old one (Android `tag` = the order id): the list shows the last step of each order ·
  (b) each one stays, the list grows to 4 or 5 per order. **My pick: (a)**
- **P3 Texts:** the table «Texts» below

## Assumptions (user confirmed, 2026-12-22)

**Which push, when**
- G1 The 10 pushes of F1 and the action that sends each: «بدء التحضير» · «قبول بس» · «قبول وبدء التحضير» (one push for both, T27) · «رفض» ·
  «خرج للتوصيل» · «خلص» of a pickup or the cashier's «جاهز للاستلام» · «لم يستلم» (as a cancel, T28) ·
  «تأخير 15» and «تأخير 30» · «متأكد» of the fee · «متأكد» of «إلغاء الطلب» · `endHolds` cancels · the rating (03's job, written
  here). No push for: a new order, «تم التوصيل» and «تم التسليم», «رجوع خطوة», «خلص» of a delivery, «رجوع» of the kitchen, the refund, the customer's own
  cancel (F1)
- G2 A rejection of attempt 3 locks the page (A8): its push has its own words (Texts), not the 4 reasons
- G3 The words are built from the order as it is after the write: a delay and an accept give the new time. They come from the same
  pure functions that build the write in `staff-updates.ts` (01), so the push and the order never disagree
- G4 The time line follows the review A3: as soon as possible, delivery → a range 10 minutes before and after `expectedAt` · as soon
  as possible, pickup → one time · a slot → `from` and `to` · no time (by phone) → the order number. A Cairo clock as the staff card
  writes it (`9:40 م`, `12 ص`)
- G5 Text rules of the app: no tashkeel, no punctuation (`ج.م`, times, `#1024` are allowed), no verb to «you» that is male or
  female (HO-00 «Decisions»). The typed cancel reason of «سبب آخر» is sent as the staff typed it (≤ 150, one line, 01 T13)

**Sending**
- G6 One FCM message per push to every token of the account (`sendEachForMulticast`, 500 at most): `notification { title, body }`,
  `data { type, orderId }`, Android: `priority: high`, `channelId: 'orders'` (the channel «الطلبات» of 12), `tag` = the order id
  (P2), `ttl` 1 hour: a phone that was off for longer does not get «طلبك في الطريق» late. Before 12 made the channel, Android shows
  it in its default channel
- G7 A token that FCM calls `registration-token-not-registered` or `invalid-registration-token` is deleted; other errors are logged
  with their code and the token stays
- G8 Never twice, never blocking (D2): the push goes once, after the write is committed and after the tap's toast (`answerTap`), so
  the staff do not wait for it. Any failure (no token, FCM down, a bad doc) is logged and swallowed: the tap and the job end as they
  would without it. A lost push is not sent again; the order page shows the step anyway
- G9 No token → nothing sent, no log. An account with no tokens left after the deletes is fine
- G10 Logs: the order id, the push type, how many sent and deleted, an error code. Never a token, a uid, a name, the words

**Tokens (P1 (a))**
- G11 `push_tokens/{token}`: the doc id is the FCM token (1 to 512 characters, no `/`). Rules: create and update by a signed-in
  user when `uid` is their own, the keys are only `uid`, `platform` (`android` | `ios`), `updatedAt` = the request time · delete by
  the `uid` in the doc · no get, no list (the app never reads it). A sign-in on a phone whose token belongs to another account is an
  update to the new `uid`: that is the point of P1
- G12 The server finds the tokens with one query `uid == …` (single field index, made by Firestore on its own). The account
  deletion of E10 deletes them with the same query
- G13 orders/04 «rules: own tokens» is done here; 04 keeps «nothing else opens»

## Texts

Customer words, sample order #1024, as soon as possible delivery at 9:40 م.

| Push | Title | Body |
|---|---|---|
| Preparing | «جار تحضير طلبك» · slot: «بدأ تحضير طلبك المجدول» | the time line |
| Payment accepted | «تم تأكيد الدفع» | the time line |
| Accepted and started (T27) | «تم تأكيد الدفع وجار تحضير طلبك» | the time line |
| Receipt rejected | «نحتاج صورة أخرى للإيصال» | «الصورة غير واضحة ونحتاج صورة أوضح» · «وصل 353 ج.م من 403 ج.م والباقي 50 ج.م» · «التحويل غير ظاهر لدينا ونحتاج صورة الإيصال الصحيح» · «الإيصال لطلب آخر ونحتاج إيصال طلب #1024» |
| Attempt 3 rejected | «تعذر تأكيد الدفع» | «يرجى الاتصال بالمطعم لإكمال طلب #1024» |
| On the way | «طلبك في الطريق» | the time line |
| Ready | «طلبك جاهز» | «بانتظارك في الفرع» |
| Delay | «تم تحديث وقت الوصول» · pickup: «تم تحديث وقت الاستلام» | the new time line |
| Fee set | «تم تحديد رسوم التوصيل» | «رسوم التوصيل 40 ج.م والإجمالي 418 ج.م» |
| Cancelled by the restaurant | «ألغى المطعم طلبك» | «بسبب صنف غير متوفر» · «لتعذر الاتصال بك» · «بناء على طلبك» · «لتعذر التوصيل إلى عنوانك» · the same on a pickup (T28): «لعدم استلام الطلب من الفرع» · «سبب آخر»: the typed text |
| Hold over | «انتهى وقت التحويل» | «تم إلغاء طلب #1024 لعدم وصول الإيصال في وقته» |
| Rating (03) | «ما رأيك في طلبك» | «تقييمك لطلب #1024 يهمنا» |

**The time line (G4):** delivery «الوصول المتوقع بين 9:30 و 9:50 م» · pickup «جاهز للاستلام حوالي 9:20 م» · slot delivery
«الوصول بين 6:15 و 6:45 م» · slot pickup «الاستلام بين 6:15 و 6:45 م» · no time «طلب #1024».

## How it works

```
tap in the group ──▶ telegramWebhook ──▶ runStaffAction (01): one transaction ──▶ done + the push (pure, G3)
                                         └▶ answerTap «تم» ──▶ sendOrderPush ──▶ push_tokens uid == … ──▶ FCM ──▶ dead tokens deleted
endHolds (every minute) ──▶ cancel in its transaction ──▶ sendOrderPush (hold over)
orderTimers (03) ──▶ rating flag in its transaction ──▶ sendOrderPush (rating)
```

```
push_tokens/{token}   { uid, platform: 'android' | 'ios', updatedAt }   owner create, update, delete · no read · server read, delete
OrderPush             { orderId, uid, type, title, body }               type: preparing | paymentAccepted | acceptedPreparing | receiptRejected |
                                                                        receiptLocked | onTheWay | ready | delayed | feeSet |
                                                                        cancelled | holdOver | rating
```

New files: `functions/src/core/format.ts` · `functions/src/push/{order-push,staff-push,send-push}.ts`. No new package, no new
secret: the functions' own service account sends to FCM.

## Server calls

Free limits: functions 2M calls a month, Firestore 50,000 reads and 20,000 writes a day. FCM costs nothing.

| Moment | Function calls | Firestore | FCM |
|---|---|---|---|
| a push | none more (inside the tap or the job) | 1 query: 1 read per token, 1 read when there is none | 1 call |
| a dead token | — | 1 delete | — |

A cash delivery gets 2 pushes (preparing, on the way) + the rating; a transfer up to 4. 100 orders a day ≈ 300-400 reads: far under
the limits.

---

## 01 — Clock and money in core

- **Layer:** backend (pure TS)
- **Goal:** the push writes times and money as the staff card does, from one place (CLAUDE.md: used in 2 places → `core/`).
- **Touch:** create `functions/src/core/format.ts` (`clockText`, `money` moved as they are) · `functions/src/staff/format.ts` (the two
  go) · every file that imports the two from `staff/format.ts` (today `staff/notices.ts`, `staff/order-card.ts`, and those of 01) ·
  create `functions/test/unit/core/format.test.ts` (their tests moved) · `functions/test/unit/staff/format.test.ts`
- **Do NOT touch:** what the functions return
- **Done when:** the moved tests pass unchanged · the staff tests still pass · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — The words of a push

- **Layer:** backend (pure TS)
- **Goal:** each push of «Texts» as a function of the order (G2, G4, G5).
- **Touch:** create `functions/src/push/order-push.ts` (`OrderPush`, `timeLine(order)`, one builder per type) ·
  `functions/test/unit/push/order-push.test.ts`
- **Do NOT touch:** anything that writes or sends
- **Done when:** tests, each the whole title and body: the time line for delivery, pickup, both slots, no time, a range over
  midnight (11:50 م to 12:10 ص) · each type · each reject reason and the short amount · attempt 3 · each cancel reason, «لم يستلم» of a pickup and a typed
  one · no text has tashkeel or punctuation outside `ج.م`, times and `#` · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — Which push a staff action sends

- **Layer:** backend (pure TS)
- **Goal:** order before + action + value + now → the push or none (G1, G3).
- **Touch:** create `functions/src/push/staff-push.ts` (`staffPush(order, action, value, now)`) · `functions/src/orders/staff-updates.ts`
  (export the new time of a delay and of an accept, no change in what it writes) · `functions/test/unit/push/staff-push.test.ts`
- **Do NOT touch:** `run-action.ts` (05)
- **Done when:** tests: every action of 01's «Rules» and of 13 → its push or none · accept and start → one · a delay of 15 then 30 → the time after each · accept as
  soon as possible (the area minutes from now) and slot · fee 40 on 378 → 418 · attempt 3 rejected → locked · the push time equals
  the time `staffUpdate` writes · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — Token rules

- **Layer:** backend (rules)
- **Goal:** a phone writes its own token doc and nothing else (G11).
- **Touch:** `firestore.rules` (`match /push_tokens/{token}`) · `functions/test/rules/firestore.rules.test.ts`
- **Do NOT touch:** the other matches
- **Done when:** rules tests: create own · update to own from another uid (P1) · create with another uid, an extra key, a bad
  platform, a client time, a token over 512 → refused · delete own, another's → refused · get and list → refused · a guest → refused
  · `test:rules` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — Send a push

- **Layer:** backend (Firestore + FCM)
- **Goal:** `sendOrderPush(db, messaging, push)` to every token, dead ones deleted, never thrown (G6-G10, G12).
- **Touch:** create `functions/src/push/send-push.ts` (`PushMessaging` = the one method used, so tests give a fake) ·
  `functions/test/functions/send-push.test.ts`
- **Do NOT touch:** the callers (06, 07)
- **Done when:** Emulator tests with a fake messaging: two tokens → one call with both, the message as G6 · none → no call · one
  not registered and one invalid → both docs deleted, the others stay · another error → kept, logged · the messaging throws → logged,
  nothing thrown · a token of another uid is not sent to · the logs hold no token, uid or words · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — The staff taps send

- **Layer:** backend
- **Goal:** after the write and the toast, the tap's push goes (G8).
- **Touch:** `functions/src/staff/run-action.ts` (`done` carries `staffPush` of the order it read) · `functions/src/staff/handle-tap.ts` ·
  `functions/src/staff/handle-answer.ts` (send after `answerTap`) · `functions/src/staff/webhook.ts` and `functions/src/index.ts` (the
  messaging passed down, `getMessaging()`) · `functions/test/functions/run-action.test.ts` · `functions/test/functions/handle-tap.test.ts`
  · `functions/test/functions/handle-answer.test.ts`
- **Do NOT touch:** the rules and the writes of 01
- **Done when:** Emulator tests with a fake Telegram and a fake messaging: «بدء التحضير» → one push after the toast · «خلص» of a pickup → one, of a delivery → none ·
  «رجوع خطوة», «تم التوصيل», the refund → none · a stale tap (`changed`) → none · fee, reject with «المبلغ ناقص», cancel with «سبب آخر» → their push
  after «متأكد» · the messaging fails → the toast and the write as without it · the 01 tests still pass · build, lint,
  `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — Hold over sends

- **Layer:** backend
- **Goal:** an order cancelled by `endHolds` tells the customer (F1).
- **Touch:** `functions/src/orders/end-holds.ts` (the full order read in the same transaction, the push after it) · `functions/src/index.ts`
  (the messaging) · `functions/test/functions/end-holds.test.ts`
- **Do NOT touch:** `cancel-order.ts`, which orders the job finds
- **Done when:** Emulator tests: one cancelled → one push «انتهى وقت التحويل» · an order sent in between → no push · two over → two ·
  the messaging fails → the cancel stands, the next order goes on · the E7 tests still pass · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — Review, merge, deploy

- **Layer:** wiring
- **Goal:** the pushes are on `hika-dev`, ready for the app of 12.
- **Touch:** none (Build's progress files only)
- **Steps:** `@code-reviewer` opus on the whole branch: never twice, never blocking, the token rules, no token or uid in a log ·
  PR · nothing to see on the phone yet (no app registers a token before 12), so the user okays the merge on the review and the test
  results → from `develop`: deploy the rules, `telegramWebhook`, `endHolds` → the logs of both clean after a few taps on a sample
  order in the test group (no token yet: no push, no error)
- **Done when:** merged and deployed · the logs have no error · the real pushes are checked on the phone in 12
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 08.

**For 03:** the job sends the rating push with `sendOrderPush` after its own transaction, as 07 does. **For 12:** the channel id
is `orders`, the data is `{ type, orderId }`, the app writes `push_tokens/{token}` with `merge` on every start and on refresh and
deletes it at sign-out; a tap on a push opens `/track/:id`. **For E10:** account deletion and the notification switches use
`push_tokens` with `uid ==`.
