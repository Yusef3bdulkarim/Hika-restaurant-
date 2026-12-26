# Wallet / 01 — Loyalty backend

_Status: **approved** · 2026-12-26 · P1 = (a) · assumptions M1-M14 confirmed (user). Built on `00-breakdown.md` (D1-D4, A1-A24: «A…» and «D…» here)._

- **Goal:** «تم التوصيل» adds the points of the order to the balance, moves the level and renews the balance for 30 days. A used and a returned balance
  leave a row in the history, a new account gets its gift, and the owner sees every night what the points cost.
- **Branch:** `feat/loyalty-backend` (from `develop`)
- **API:** `previewCart`, `placeOrder` (the same requests and answers, the customer's own rate) · `completeProfile` (the answer gets `gift`) · `telegramWebhook`
  («تم التوصيل», «تم التسليم») · every cancel · `orderTimers` (one line of the report) · `firestore.rules`
- **Out of scope:** the end of a balance and its push (02) · any Flutter code (03-05) · the account deletion (E10) · the real numbers and anything on prod (E11)
- **Decision points for the user:** resolved (P1)
- **Starts after:** orders/01-04 and orders/13-15 are merged, `checkout_payment/11` and `menu/10` too

## Decisions (user)

- **P1 The mark that a phone took its gift** ✓ (a) (user, 2026-12-26) (D1 (a) says «a hash»). Example: Ahmed deletes his account. His orders and his number go, and one mark stays, so the same
  number gets no second gift. An Egyptian number has only a billion forms, so whoever holds the database can try them all on a plain hash in seconds and
  know the number again. Clients never read the mark in both ways.
  (a) a plain hash (SHA-256): free, nothing to keep safe. The privacy text of E10 says that a mark of the number stays · (b) a hash with a secret key: the
  database alone tells nothing. A 4th secret: 8 active versions with prod, 6 are free, so about $0.12 a month, and a lost key gives every number its gift again.
  **My pick: (a)**: only the owner and the developer can open the database, and they see the numbers of all the open accounts there anyway

## Assumptions (user confirmed, 2026-12-26)

**The numbers**
- M1 `config/app.loyalty` is read whole and strictly: `pointsPerPound` ≥ 1 · `minBalanceUse` ≥ 0 · `expiryDays` ≥ 1 · `alertDays` from 1 to under `expiryDays` ·
  `welcomeGift` ≥ 0 · bronze, silver and gold once each, a rate of 1 to 100, `from` 0 for bronze and rising after it. All whole numbers
- M2 A broken number stops what needs it, and nothing is written: the cart, the order, the sign-up and «تم التوصيل» fail with the log `config-app`. Example: the
  owner types «4%» in place of 4 → the cashier sees «حصل خطأ جرب تاني», the number is fixed, the same tap works. Never a guessed number, never lost points
- M3 `config/loyalty` goes from the code and the seed in this plan, and from `hika-dev` after the deploy (15)

**The rate**
- M4 The rate comes from the level stored on the account, bronze when there is none. `previewCart` sends it in `earn` (`checkout_payment/11`), `placeOrder` writes the
  points with it (A1)
- M5 Example: the level moves to silver while a cart is on the phone. The cart can show 13 ج.م with the kept 3 % until its next answer, the order is written with 4 %, 17 ج.م.
  Points are not compared at the confirm (as today), so no alert comes. 03 gives the cart the live rate

**«تم التوصيل»**
- M6 One transaction, after the check that the status did not move (orders/01 T1): order, account and config read, all written or nothing. Two taps at once add once
- M7 `spent` += `bill.total` − `bill.deliveryFee` (A3). Example: items 445, code 50, balance 17, fee 25 → paid 403, `spent` +378
- M8 The new level is the highest one whose `from` is reached, never under the stored one. A big order can jump from bronze to gold: one row, one `tierReached`
- M9 No points in the order (paused or under 1 ج.م): no `earned` row and the balance stays, but `spent`, the level and the end day are written
- M10 The account was deleted: the order is delivered, nothing else is read or written (A7)

**The history rows**
- M11 One writer for every row, with `create`: a row that is there already fails the whole transaction, so money never moves without its row or twice. `amount` is always
  above 0, the app gives the sign by `kind`. Points are on `earned` only (W2)
- M12 The level row and the earned row of one order have the same time. Newest first, the level comes above, as drawn (`_tier` is after `_earned` by name)

**The gift**
- M13 Four docs in one transaction: the profile, the phone, the mark, the row. The answer is `{ uid, gift }`, 0 when the number took one before or the config says 0. With 0 in
  the config no mark is written. Accounts made before E9 (test accounts) get none
- M14 No log holds the phone, the mark or an amount: the uid or the order id, and a code

## How it works

```
completeProfile ─▶ user · phone_index · config/app · welcome_gifts/{mark} ─▶ profile { balance 15, balanceEndsOn } + phone + mark + row «gift» ─▶ { uid, gift: 15 }
previewCart, placeOrder ─▶ readCart: account.tier ─▶ rate ─▶ points of the bill            placeOrder with a balance ─▶ −17 + row «used»
any cancel (customer, hold, restaurant, «لم يستلم») ─▶ cancelOrder ─▶ +17 + row «returned»
«تم التوصيل» ─▶ runStaffAction ─▶ order · users/{uid} · config/app ─▶ deliveredWallet (pure) ─▶ order { delivered, tierReached? }
                                                                                            └▶ user { balance, spent, tier?, balanceEndsOn } · rows «earned», «tier»
orderTimers, 4:00 ص ─▶ dailyReport ─▶ «رصيد مستخدم 85 ج.م · نقاط اتضافت 340 ج.م»
```

```
config/app.loyalty   { pointsPaused false, pointsPerPound 20, minBalanceUse 15, expiryDays 30, alertDays 5, welcomeGift 15,
                       tiers [{ key: 'bronze', rate: 3, from: 0 }, { 'silver', 4, 25000 }, { 'gold', 5, 50000 }] }                 test values
users/{uid}          + spent? int ≥ 0 · tier? 'bronze' | 'silver' | 'gold' · balanceEndsOn? 'YYYY-MM-DD' (Cairo)      absent = 0, bronze, no end day
users/{uid}/wallet_transactions/{id}                                                    owner read, server write
  gift                  { kind, at, amount }
  {orderId}_earned      { kind, at, amount, points, orderNumber, orderId }
  {orderId}_used        { kind, at, amount, orderNumber, orderId }          {orderId}_returned: the same fields
  {orderId}_tier        { kind, at, tier }
orders/{id}          + tierReached? { key: 'silver' | 'gold', rate }                    only on the order that moved the level
welcome_gifts/{mark} { at }                                                              server only
```

New files: `functions/src/wallet/{loyalty,account,rows,delivered,welcome-gift}.ts`. No new package, no new secret, no new index (`at` is a single field).

## Server calls

Free limits: Firestore 50,000 reads and 20,000 writes a day. No new function and no more calls.

| Moment | Today | After |
|---|---|---|
| `previewCart` / `placeOrder` | 4 / about 8 reads | 3 / about 7 · +1 write with a used balance |
| a cancel of an order that used a balance | 2 reads, 2-3 writes | +1 write |
| «تم التوصيل» | 1 read, 1 write | 3 reads, 3 writes · 4 when the level moves |
| a new account | 2 reads, 2 writes | 4 reads, 4 writes |
| the daily report | — | 0 more |

100 orders a day ≈ 200 reads and 250 writes more, less 1 read for each cart and each order.

---

## 01 — The loyalty numbers

- **Layer:** backend (pure TS)
- **Goal:** `config/app.loyalty` read strictly, and the level of an amount (M1, M8).
- **Touch:** create `functions/src/wallet/loyalty.ts` (`TierKey`, `Loyalty`, `readLoyalty(appData)` → or `ConfigError('app')`, `rateOf(loyalty, tier)`,
  `tierFor(loyalty, spent, current)`) · `functions/seed/config-data.ts` (`appData.loyalty`) · create `functions/test/unit/wallet/loyalty.test.ts` ·
  `functions/test/unit/seed/config-data.test.ts`
- **Do NOT touch:** `readLoyalty` of `cart/config-docs.ts` and `loyaltyData` (they go in 03)
- **Done when:** tests: the seeded numbers read back · no `loyalty` map, each number missing, a string, a fraction, out of its limits → `ConfigError('app')` ·
  a level missing, twice, unknown, `from` not rising, bronze not from 0 → `ConfigError('app')` · 24,999 → bronze, 25,000 → silver, 50,000 → gold · 1,200 with
  silver stored → silver · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — The account of points

- **Layer:** backend (pure TS)
- **Goal:** the four fields of `users/{uid}` read in one place.
- **Touch:** create `functions/src/wallet/account.ts` (`readAccount(userData)` → `{ balance, spent, tier, endsOn }`, or `ConfigError('user')`) · create
  `functions/test/unit/wallet/account.test.ts`
- **Do NOT touch:** `readBalance` (goes in 03)
- **Done when:** tests: an account of before E9 → 0, bronze, no end day · all four read back · a balance or `spent` below 0 or a fraction, an unknown level, a date
  that is not on the calendar → `ConfigError('user')` · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — The customer's own rate

- **Layer:** backend
- **Goal:** the cart and the order use the rate of the level, from `config/app` (M3-M5).
- **Touch:** `functions/src/cart/read-cart.ts` (no read of `config/loyalty`) · `functions/src/cart/bill.ts` (`bronzeRate` becomes `rate`, comment B7) ·
  `functions/src/cart/config-docs.ts` (`readLoyalty` and `readBalance` go) · `functions/src/core/errors.ts` (`'loyalty'` goes) ·
  `functions/seed/config-data.ts` (`loyaltyData` goes) · `functions/test/unit/cart/{bill,config-docs}.test.ts` · `functions/test/unit/core/errors.test.ts` ·
  `functions/test/unit/seed/config-data.test.ts` ·
  `functions/test/functions/{preview-cart,place-order,place-order-guards,cancel-order,cancel-waiting-order,end-holds}.test.ts`, and any other test that writes
  `config/loyalty` by then
- **Size:** over 150 lines, nearly all of it test docs that move from `config/loyalty` to `config/app`
- **Do NOT touch:** the amounts of the bill · `functions/test/fixtures/bill-cases.json`: the Dart suite reads it too, its cases keep their shape
- **Done when:** tests: 445 ج.م → bronze 13, silver 17, gold 22 ج.م, in `previewCart` (`points` and `earn.rate`) and in the stored order · no level → bronze · the read
  paths are exactly the user, `config/app`, `public/catalog`, and the code with its redemption · no `loyalty` map → `internal`, the log `config-app` · no
  `config/loyalty` left in `functions/` but in the rules (11) · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — The history rows

- **Layer:** backend
- **Goal:** one writer for every row (M11).
- **Touch:** create `functions/src/wallet/rows.ts` (`WalletRow`: gift, earned, used, returned, tier · `createRow(tx, uid, row)`) · create
  `functions/test/functions/wallet-rows.test.ts`
- **Do NOT touch:** the kind `expired` (02)
- **Done when:** Emulator tests: the id and the exact fields of each kind · the same row again → the transaction fails and its other writes are not there · an amount of 0 →
  throws · by `at`, newest first, the level row of an order is above its earned row · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — A used balance leaves a row

- **Layer:** backend
- **Goal:** `placeOrder` writes `{orderId}_used` with the balance it takes.
- **Touch:** `functions/src/orders/place-order.ts` · `functions/test/functions/{place-order,place-order-guards}.test.ts`
- **Do NOT touch:** the answer · the order of the checks
- **Done when:** Emulator tests: 17 ج.م used → balance −17 and the row with the order number · no balance used → no row · `changed` or refused → no row · the same id five
  times at once → one row · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — The order reads its points

- **Layer:** backend (pure TS)
- **Goal:** what the cancel and the delivery need from the stored order.
- **Touch:** `functions/src/orders/order-doc.ts` (`number` moves to `readOrder` · `points` and `tierReached` in `readFullOrder`) ·
  `functions/test/unit/orders/order-doc.test.ts` · the tests whose stored order has no `points` or `number`
- **Do NOT touch:** `build-order.ts` (`points` is written since E7) · the card and `cardKey`
- **Done when:** tests: points with a value, `null` → none · a missing key, a value or points under 1 → `ConfigError('order')` · `tierReached` silver and gold, none · bronze,
  an unknown level, a rate out of 1-100, on an order that is not delivered → `ConfigError('order')` · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — A returned balance leaves a row

- **Layer:** backend
- **Goal:** `cancelOrder` writes `{orderId}_returned`, for every way to cancel.
- **Touch:** `functions/src/orders/cancel-order.ts` ·
  `functions/test/functions/{cancel-order,cancel-waiting-order,end-holds,transfer-guards,run-action}.test.ts`
- **Do NOT touch:** the callers of `cancelOrder` · `balanceEndsOn` (A12)
- **Done when:** Emulator tests: the customer, the hold, the restaurant and «لم يستلم» → balance +17 and one row with the order number · no balance used → no row · the account
  deleted → the order is cancelled, no row · two cancels at once → one row, the balance back once · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — What a delivery adds

- **Layer:** backend (pure TS)
- **Goal:** order + account + numbers + now → the new account, the rows, the level reached (M7-M9, A8).
- **Touch:** create `functions/src/wallet/delivered.ts` (`deliveredWallet({ orderId, order, account, loyalty, now })`) · create
  `functions/test/unit/wallet/delivered.test.ts`
- **Do NOT touch:** anything that reads or writes
- **Done when:** tests: the example of M7 with 13 ج.م of points · a pickup, a free delivery, a by phone order after its fee · all paid from the balance → `spent` +0, the end day
  moves · no points → no `earned` row, the rest written · 24,900 + 378 → silver, its row, `tierReached` 4 % · bronze to gold in one order · gold stays gold · the
  points are those of the order, not of the new level · points paused now, but written in the order → added (A6) · delivered 22 October 11:50 م → 21
  November, 23 October 12:10 ص → 22 November, over the night the clock changes too · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — «تم التوصيل» adds them

- **Layer:** backend
- **Goal:** the tap writes the order and the account in one transaction (M2, M6, M10).
- **Touch:** `functions/src/staff/run-action.ts` · `functions/test/functions/run-action.test.ts`
- **Do NOT touch:** `staff-updates.ts`, `status-rules.ts` · the other actions: they read nothing more · the pushes (none for delivered)
- **Done when:** Emulator tests: a delivery and a pickup → order, account and rows as 08 says · two taps at once → added once, the second is `changed` · two orders of one
  customer delivered at once → both added · used balance on another order at the same second → nothing lost, never below 0 · the account deleted → delivered, no
  user doc made · broken numbers → an error, the order still `onTheWay`, the log has the order id and `config-app` only, fixed → the same tap works · «خرج للتوصيل» reads
  the order only · build, lint, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 10 — The welcome gift

- **Layer:** backend
- **Goal:** a new account starts with its gift, once per phone number (M13, P1, A14, A15).
- **Touch:** create `functions/src/wallet/welcome-gift.ts` (the mark of a phone) · `functions/src/auth/save-profile.ts` (returns the gift) ·
  `functions/src/auth/complete-profile.ts` (`now`, the answer) · create `functions/test/unit/wallet/welcome-gift.test.ts` ·
  `functions/test/functions/{save-profile,complete-profile}.test.ts`
- **Do NOT touch:** the refusals and their order (`profile`, then `phone`) · the app: it does not read the answer until 05
- **Done when:** tests: the same phone → the same mark, another → another, the mark does not hold the number · a new account → 15 ج.م, its end day, the row, the mark, `gift: 15` ·
  the profile and phone docs deleted, the same phone with another account → a profile with no balance, no row, `gift: 0` · 0 in the config → no mark, no
  row, `gift: 0` · points paused → the gift comes · refused → nothing written · the same call twice at once → one gift · broken numbers → `internal`, no profile ·
  build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 11 — Rules

- **Layer:** backend (rules)
- **Goal:** the customer reads their own history, nothing else opens.
- **Touch:** `firestore.rules` (`users/{uid}/wallet_transactions/{id}`: get and list for the owner, no write · the comment of `config` without `config/loyalty`) ·
  `functions/test/rules/firestore.rules.test.ts` (the «sub-collection of own profile» test moves to a path that stays closed)
- **Do NOT touch:** the other paths
- **Done when:** rules tests: own row and own list (`at` descending, `limit 10`, `startAfter`) → allowed · another account's, a guest's → refused · create, update, delete of
  an own row → refused · an update of own `spent`, `tier`, `balanceEndsOn` → refused · `welcome_gifts` get, list, write → refused to all · `test:rules` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 12 — The line of the daily report

- **Layer:** backend (pure TS)
- **Goal:** the owner sees what the points cost (D4).
- **Touch:** `functions/src/staff/daily-report.ts` · `functions/test/unit/staff/daily-report.test.ts`
- **Do NOT touch:** `run-report.ts`: the orders are read already
- **Text:** «رصيد مستخدم 85 ج.م · نقاط اتضافت 340 ج.م», under «عروض الأصناف … · أكواد …», from the delivered orders. A part that is 0 is left out, both 0 → no line
- **Done when:** tests, the whole text: both · one only, each way · none → the report of orders/14 as it was · a cancelled order that used a balance is not in it · build,
  lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 13 — A test customer near a level

- **Layer:** backend (seed script)
- **Goal:** the next level is one order away, for the try here and the phone runs of 04 and 05.
- **Touch:** `functions/seed/seed-test-user.ts` (`--spent 24900`: writes `spent` and the level of that amount by the numbers of `config-data.ts`; without it both stay as they are)
- **Do NOT touch:** the other seeds · `--balance` and the used code
- **Done when:** on the Emulator: `--spent 24900` → bronze, `--spent 25000` → silver, no `--spent` → untouched, `--spent 1.5` → refused, nothing written · build, lint clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 14 — Review

- **Layer:** wiring
- **Goal:** no amount is added, taken or returned twice.
- **Touch:** none (Build's progress files only)
- **Steps:** `@code-reviewer` opus on the whole branch: each amount once and with its row, never below 0, two taps and two orders at once, the gift once per number, nothing
  personal in a log, nothing new open in the rules · PR
- **Done when:** the major findings are fixed · all suites pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 15 — Merge, deploy, try

- **Layer:** wiring
- **Goal:** `hika-dev` adds points for real.
- **Touch:** none (Build's progress files only)
- **Steps:** the user okays the merge on the review and the tests → from `develop`, in this order: `seed:config -- --dev` (adds `loyalty` to `config/app`, the rest stays) → the rules → all
  the functions → one `previewCart` works → `config/loyalty` is deleted → `seed:test-user` with `--spent 24900` on the user's test account → Build guides one step at a
  time: an order that uses a balance, cancelled → two rows · an order moved to «تم التوصيل» by the user in the orders group → Build shows the account and the rows
  before and after, silver reached · the next cart earns 4 % · the next morning the line is in the owner's report
- **Done when:** the user said «تمام» · the logs have no error
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 15.

**For 02:** the row `expired` · `readAccount` gives the end day · `expiryDays` and `alertDays` are read already. **For 03:** `config/app.loyalty`, the four fields of the account, the
rows and `tierReached` as in «How it works» · the cart takes the live rate and balance (M5). **For 04:** a history of more than 10 rows on `hika-dev` for the phone run.
**For 05:** `completeProfile` answers `gift`; a lost answer comes back as `already-exists` with no gift in it · to try the gift again on `hika-dev`, Build deletes the test
account's docs and its mark. **For E10:** the deletion takes the history rows and leaves the mark, the privacy text says so (P1).
