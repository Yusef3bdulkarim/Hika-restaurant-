# Wallet / 02 — Balance expiry

_Status: **approved** · 2026-12-26 · P1 = (a) · assumptions B1-B14 confirmed (user). Built on `00-breakdown.md` (A8-A13: «A…» here) and `01-loyalty_backend.md` («M…»)._

- **Goal:** a balance whose last day has passed goes to 0 with its row in the history, and the customer gets one push at 6:00 م, 5 days before.
- **Branch:** `feat/balance-expiry` (from `develop`)
- **API:** `orderTimers` (orders/03) runs both · FCM through the sender of orders/02
- **Out of scope:** the tap that opens the wallet and the orange lines in the app (03-05) · the switch that stops this push (E10) · its row in the notifications list
  (E11) · anything on prod
- **Decision points for the user:** resolved (P1)
- **Starts after:** wallet/01 is merged and deployed on `hika-dev` (so orders/02, 03, 12 and 14 are too)

## Decisions (user)

- **P1 The Android channel of this push** ✓ (a) «رصيد النقاط», «تذكير قبل انتهاء رصيدك» (user, 2026-12-26). Android lets the customer mute one kind of notification of an app, by its channel. Today there is one, «الطلبات».
  Example: Ahmed gets «رصيدك ينتهي قريبا», does not want it, holds it and turns it off. With one channel he turned off «الطلبات», so tomorrow
  «طلبك في الطريق» does not come.
  (a) a channel of its own, «رصيد النقاط», with the line «تذكير قبل انتهاء رصيدك»: the server names it from now, wallet/05 makes it on the phone with a few lines.
  Until then Android shows the push in «الطلبات» · (b) everything in «الطلبات», nothing to build. **My pick: (a)**

## Assumptions (user confirmed, 2026-12-26)

**The end of a balance**
- B1 From 4:00 to 4:59 ص, each minute, one query: `balanceEndsOn` before today (Cairo). Example: last day 21 November → it can be used until 3:59 ص of the 22nd, and it goes at
  4:00 ص (A9)
- B2 No mark that the run was done: a balance that ended has no end day any more, so the next minute does not find it. What failed is found again in the next
  minute, and what the whole hour missed is found the next night (A11)
- B3 Each customer in a transaction of their own, read again inside it: an order delivered in between moved the day → nothing is touched. An order that uses the balance in
  the same second → one of the two wins, never both
- B4 Written: `balance` 0, no `balanceEndsOn`, and the row «انتهت صلاحية الرصيد» with what was left. `spent` and the level stay. A balance that is 0 already → only
  the end day goes, no row
- B5 The row has the time of the run. Example: the last day is 30 November → the row is on 1 December, under «ديسمبر»
- B6 The date is fixed at the delivery. If the owner changes 30 to 60 days, a customer gets the 60 from their next delivered order
- B7 **Known, nothing is built:** an order that is still open at 4:00 ص after the last day does not keep the balance. Example: the last day is 30 December, Ahmed orders that
  night for tomorrow 2:00 م and does not use his 9 ج.م → they go at 4:00 ص, and the delivery starts a new balance with its own points. The same when «تم التوصيل» is
  tapped the next morning. Few customers: the last day, with an open order, with a balance they did not use

**The push**
- B8 From 6:00 to 6:59 م, once a day: customers whose `balanceEndsOn` is today + `alertDays`, with a balance above 0. Example: ends 30 December → 25 December, 6:00 م
- B9 The day is marked done (`staff_state/balance-{date}`) after the customers were found and before the first push. So a failed read is tried again in the next minute, and no one gets
  it twice. A push that failed is not sent again: the app shows the same alert (A19)
- B10 Under the minimum too. Example: 9 ج.م cannot be used yet, but an order delivered before the day renews it
- B11 If the owner changes `alertDays`, for a few days a customer can get a second push or none. Nothing is built for it
- B12 The same message as the order pushes (sound, high), but it waits 24 hours for a phone with no internet, not 1 hour: its words have the date, so they are still right.
  A new one takes the place of an old one. Its data is `{ type: 'balance' }` with no order, so the app of today opens where it was, 05 opens the wallet
- B13 Paused points stop neither of the two (A6)

**Failures**
- B14 A failure of one never stops the order timers, the report or the other one. A bad account is logged (uid and `config-user`) and the others go on. Never an amount or a
  token in a log

## Texts

| Push | Title | Body |
|---|---|---|
| Balance ends (A10, approved) | «رصيدك ينتهي قريبا» | «رصيدك 25 ج.م ينتهي يوم 30 ديسمبر اطلب قبلها» |

## How it works

```
orderTimers, every minute ─▶ the due orders (orders/03) ─▶ the report (orders/14) ─▶ runBalanceDay
  4:00-4:59 ص ─▶ users, balanceEndsOn < today ─▶ each, one transaction: balance 0 · no end day · row «expired»
  6:00-6:59 م ─▶ staff_state/balance-{date} there? stop
                 config/app.alertDays ─▶ users, balanceEndsOn == today + 5 ─▶ mark the day ─▶ balance above 0 ─▶ sendPush, 10 at a time
```

```
users/{uid}/wallet_transactions/expired_{end day}    { kind: 'expired', at, amount }        a day ends once, so the row is never there twice
staff_state/balance-{YYYY-MM-DD}                     { at }                                 server only, closed by the rules since orders/14
```

New files: `functions/src/push/balance-push.ts` · `functions/src/wallet/{end-balances,alert-balances,balance-day}.ts`. No new package, secret, scheduled job or index
(`balanceEndsOn` is a single field, made by Firestore on its own).

## Server calls

Free limits: Firestore 50,000 reads and 20,000 writes a day. No more function calls: both are inside `orderTimers`.

| Moment | Reads | Writes |
|---|---|---|
| 4:00-4:59 ص | 60 (an empty query counts 1) · 2 for each balance that ends | 2 for each, 1 when it was 0 |
| 6:00-6:59 م | 60 of the mark · 1 config · 1 for each customer of that day · 1 for each of their phones | 1 |

30 customers in each run ≈ 240 reads and 60 writes a day.

---

## 01 — The words of the push

- **Layer:** backend (pure TS)
- **Goal:** an account and its end day → the push of «Texts».
- **Touch:** create `functions/src/push/balance-push.ts` (`balancePush({ balance, endsOn })` → title and body) · `functions/src/core/format.ts` (`dayText('2026-12-30')` →
  «30 ديسمبر», with the month names that move here) · `functions/src/staff/daily-report.ts` (uses them) · create `functions/test/unit/push/balance-push.test.ts` ·
  `functions/test/unit/core/format.test.ts`
- **Do NOT touch:** the text of the report
- **Done when:** tests: the whole title and body · 1,250 ج.م · the 12 months, a day of one digit · no tashkeel and no punctuation but `ج.م` and numbers · the tests of
  the report pass unchanged · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — A push that is not about an order

- **Layer:** backend (Firestore + FCM)
- **Goal:** one sender for every push, the order pushes stay as they are (B12, P1).
- **Touch:** `functions/src/push/send-push.ts` (`sendPush(db, messaging, { uid, type, title, body, data, channelId, tag, ttl })`, `sendOrderPush` goes through it) ·
  `functions/test/functions/send-push.test.ts`
- **Do NOT touch:** the callers of `sendOrderPush` and what it sends
- **Done when:** Emulator tests with a fake messaging: the order pushes send the same message as before, tests unchanged · a balance push → every phone of the account, data
  `{ type: 'balance' }` only, its channel (P1), tag `balance`, 24 hours · no phone → no call · a dead token → deleted · FCM throws → logged, nothing thrown · no uid,
  token or word in the log · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — The end of a balance

- **Layer:** backend
- **Goal:** every balance whose day has passed goes, once, with its row (B1-B5).
- **Touch:** `functions/src/wallet/rows.ts` (the kind `expired`) · create `functions/src/wallet/end-balances.ts` (`endBalances(db, now)` → how many) ·
  `functions/test/functions/wallet-rows.test.ts` · create `functions/test/functions/end-balances.test.ts`
- **Do NOT touch:** the other kinds · `cancelOrder` (A12)
- **Done when:** Emulator tests: last day yesterday, 25 ج.م → 0, no end day, the row with 25, `spent` and the level as they were · last day today → untouched · 3 days ago
  (missed nights) → ended · balance 0 → only the end day goes · no end day → untouched (A13) · run twice, and two runs at once → one row · an order delivered between the
  query and the transaction → untouched · `placeOrder` with the balance at the same time → used or ended, never both, never below 0 · a bad account → logged, the
  next one ends · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — The push 5 days before

- **Layer:** backend
- **Goal:** each customer of the day gets it once (B8-B11).
- **Touch:** create `functions/src/wallet/alert-balances.ts` (`alertBalances(db, messaging, now)`) · create `functions/test/functions/alert-balances.test.ts`
- **Do NOT touch:** `loyalty.ts`, `account.ts`
- **Done when:** Emulator tests with a fake messaging: ends in 5 days → one push with the balance and the date · in 4 or 6 → none · balance 0 → none · 9 ج.م → sent · `alertDays` 3 in
  the config → the day follows it · the next minute → nothing, and only the mark is read · nobody that day → marked too · the query fails → no mark, the next minute
  sends · one push fails → the others go · 25 customers → 25 pushes · broken numbers → `ConfigError('app')`, no mark, nothing sent · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — Inside `orderTimers`

- **Layer:** backend (scheduled function)
- **Goal:** each run at its hour, and its failure stays its own (B1, B8, B14).
- **Touch:** create `functions/src/wallet/balance-day.ts` (`runBalanceDay(db, messaging, now)`: which hour, errors caught and logged) · `functions/src/index.ts` (called last in
  `orderTimers`) · create `functions/test/functions/balance-day.test.ts` · `functions/test/unit/index.test.ts`
- **Do NOT touch:** `order-timers.ts`, `run-report.ts` · the schedule of `orderTimers`
- **Done when:** Emulator tests: 4:00 and 4:59 ص → the end run only · 6:00 and 6:59 م → the push run only · 3:59 ص, 5:00 ص, 5:59 م, 7:00 م → no read at all · the same hours in
  summer and winter time · a run that throws → logged with its code, nothing thrown · a failed report → the balances still end · build, lint, `test:unit`,
  `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — A test customer near the end day

- **Layer:** backend (seed script)
- **Goal:** both runs can be tried on `hika-dev` in one day, and the alerts of 04 and 05 on the phone.
- **Touch:** `functions/seed/seed-test-user.ts` (`--ends-in <days>`: writes `balanceEndsOn` = today in Cairo + the days, a number below 0 is allowed; without it the day stays)
- **Do NOT touch:** the other options and seeds
- **Done when:** on the Emulator: `--balance 25 --ends-in 5` → that day · `--ends-in=-1` → yesterday · no `--ends-in` → untouched · `--ends-in 1.5` → refused, nothing written · build,
  lint clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — Review

- **Layer:** wiring
- **Goal:** no balance goes early, twice or without its row.
- **Touch:** none (Build's progress files only)
- **Steps:** `@code-reviewer` opus on the whole branch: the day and the hour in Cairo, two runs at once, an order in the same second, one push a customer, the order pushes
  unchanged, nothing personal in a log · PR
- **Done when:** the major findings are fixed · all suites pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — Merge, deploy, try

- **Layer:** wiring
- **Goal:** the user gets the real push, and sees a balance end.
- **Touch:** none (Build's progress files only)
- **Steps:** the user okays the merge on the review and the tests → from `develop`: deploy `orderTimers`, and every function that sends a push (`telegramWebhook`, `endHolds`) → Build
  guides one step at a time: before 6:00 م `seed:test-user` with `--balance 25 --ends-in 5` on the user's test account, the app closed → 6:00 م «رصيدك ينتهي قريبا» on the
  phone, once → then `--balance 25 --ends-in=-1` → the next morning Build shows the account at 0 and its row → an order push still comes as before
- **Done when:** the user said «تمام» · the logs of that evening and that night have no error
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 08.

**For 03:** the row `expired` has no order and no points · an ended balance has no `balanceEndsOn`. **For 04 and 05:** `--ends-in` shows the alerts on the phone. **For 05:** the
push data is `{ type: 'balance' }`, its tap opens the wallet · the channel of P1 is made in `MainActivity.kt`. **For E10:** the switch that stops this push.
