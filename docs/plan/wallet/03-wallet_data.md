# Wallet / 03 — Wallet data (app)

_Status: **approved** · 2026-12-26 · assumptions C1-C24 confirmed (user). Built on `00-breakdown.md` (D1-D4, A1-A24: «A…» and «D…» here), `01-loyalty_backend.md` («M…»)
and `02-balance_expiry.md` («B…»)._

- **Goal:** the app knows the loyalty numbers, follows the balance and the level live, reads the history 10 at a time, and has the rules that say what the cards show. The cart uses the
  live balance and the customer's own rate. No new screen: 04 and 05 show it.
- **Branch:** `feat/wallet-data` (from `develop`)
- **API:** Firestore only: `config/app.loyalty` (inside the doc the app reads already) · `users/{uid}` (one listener) · `users/{uid}/wallet_transactions` (pages) · `orders/{id}.tierReached`
- **Out of scope:** the wallet page and its texts (04) · Home, the delivered order, the snackbar, the tap on the push, the balance switch after an order (05) · `gift` in the answer of
  `completeProfile` (05) · any `functions/` or Rules change · new packages (none needed)
- **Decision points for the user:** none open: D2, D3, A17-A22 decided them. What is new here is in the assumptions
- **Starts after:** `checkout_payment/11` (`BillRules`, `cairo_time.dart`), `app_shell/05` (`firstAnswer`) and `orders/05` are merged, and wallet/01 is **deployed on `hika-dev`** (C2). The evening
  try of wallet/02 does not hold it

## Assumptions (user confirmed, 2026-12-26)

**The numbers**
- C1 `AppConfig.loyalty` is read whole and strictly, the same rules as the server (M1). No number is written in the app
- C2 A missing or broken number fails the whole config, as a broken free delivery does today. Example: the owner types «4%» in place of 4 → the server refuses every cart and order anyway
  (M2). A phone that has a good copy opens with it (`app_shell/05`), a first opening shows the error until the number is fixed. So `config/app` must have `loyalty` before this app is used, on
  `hika-dev` now and on prod in E11

**The balance and the level, live (D2, A20)**
- C3 One listener on `users/{uid}` for a signed-in customer with a profile, for the whole life of the app. It takes the place of the read behind the start (`app_shell/05` E6): still 1 read
- C4 Read strictly, as the server reads it: no `balance`, `spent` or `tier` = 0, 0, bronze (an account of before E9), no `balanceEndsOn` = no end day. A value that is there and wrong is an error,
  never a guess
- C5 The first answer: the server has 3 seconds, then the copy of the phone, then the server when it comes. No network at all → the copy at once. While it waits it says one thing: whether
  the copy has a balance above 0, for the gray card of Home (05)
- C6 No copy (a new phone) → 30 seconds, then the weak connection error. The listener goes on, and a late answer opens it by itself. «إعادة المحاولة» listens again
- C7 After a good answer, an error or an unreadable doc leaves the last good one on the screen. A copy that says «no account» is not believed, the server decides (the account was just made)
- C8 Another account or a sign-out → everything of the last one goes at once

**The cart (M5)**
- C9 The balance, the minimum and the rate of the bill follow the account and the config live, with no server call. Example: Ahmed has the cart open with 17 ج.م and the switch on, total 403.
  «تم التوصيل» on his morning order adds 13 → the panel says 30 ج.م and the total becomes 390 by itself, on the checkout too. The server counts the same at the confirm, so no alert comes
- C10 The points use the rate of the level: silver → 4 % from the moment the level moves. Paused → no points line
- C11 `previewCart` is asked exactly when it is today: a change of the balance alone asks nothing
- C12 When the two differ, the newest one from the server wins: a live value over an older answer, an answer over the copy of the phone. The copy wins over what the cart kept from a former run. A live value
  equal to what the cart has changes nothing, so the bill of a `changed` answer stays

**What the cards show (A17-A19, H1)**
- C13 The bar = `spent` ÷ the `from` of the next level, full for gold. Near = the last 20 % between two levels, from 20,000 and from 45,000 with today's numbers, worked out from the config
- C14 The line under the bar, the first that fits: gold → «هذا أعلى مستوى» with the rate · nothing spent yet → the gift line with a balance, «تبدأ نقاطك» without · near → what is left · far → what was done
- C15 The owner lowers a limit: the level moves at the next delivery (A4). Until then a customer who is already over it has a full bar and the line of what was done, never «تبقى 0» or a number below 0
- C16 The balance line: the minimum or more → ready, less → what is left to it, also at 0 («باقي 15 ج.م»)
- C17 The expiry alert: a balance above 0, and today in Cairo is from 5 days before the last day to the last day. Example: ends 30 December → from 25 December to 11:59 م of the 30th. From then to 4:00 ص the
  balance still works (A9) with no alert
- C18 Home has one line: expiry → paused → under the minimum → the line of C14. Balance 0 → no card. The new account with 15 ج.م gets «هديتك جاهزة لأول طلب»
- C19 «مستويات هيكا»: from the config, each with its range and rate, the current one marked, «تبقى» on the next one only

**The history (A22)**
- C20 10 a page, newest first, the level above the points of the same order (M12). The next page starts after the last row (its time and id). A full page = there may be more
- C21 A page is asked from the server, 10 seconds at most, then the copy of the phone, marked as a copy, as the past orders (`orders/05` K14). No network → the copy at once. No copy → an error of the
  history part only, the card stays. This is shorter than the 30 seconds of A20, which stay for the account (C6)
- C22 Strict: one unreadable row fails its page with `ServerFailure`. A new kind of row later (a gift from the restaurant, W7) needs a forced update of the app first
- C23 The months and the days are in Cairo time, never the time zone of the phone. Example: a balance that ended on 1 December at 4:00 ص is under «ديسمبر» everywhere

**The order**
- C24 `tierReached` is on a delivered order only, silver or gold with its rate, absent for all the others. A bad one fails the order, as every field of it (`orders/05` K2)

## How it works

```
AuthBloc ─▶ PointsAccountListener ─▶ PointsBloc (app) ─ WatchPoints(uid) ─▶ users/{uid}, 1 listener ─▶ firstAnswer(3 s, 30 s)
                                         │                                              waiting(hasBalance) · known(account, isLive) · failure
        ┌────────────────────────────────┼──────────────────────────────┐
        ▼                                ▼                              ▼
CartPointsListener (+ config)      04: wallet page                05: Home card
  ─▶ CartPageBloc: rules           walletCardOf · tierRowsOf      homePointsOf

04 ─▶ LoadWalletHistory(uid, after?) ─▶ wallet_transactions, `at` newest first, 10 ─▶ WalletPage { rows, hasMore, isLive } ─▶ walletMonthsOf
```

## Shape

```
lib/features/app_config/domain/entities/loyalty.dart
  TierKey             bronze | silver | gold
  LoyaltyTier         key · rate · from
  Loyalty             isPaused · pointsPerPound · minBalanceUse · expiryDays · alertDays · welcomeGift · tiers      tier(key) · next(key)? · pointsOf(balance)

lib/features/wallet/domain
  entities/points_account.dart    PointsAccount { balance, spent, tier, endsOn? }        endsOn: a date only (UTC midnight)
                                  sealed PointsAnswer: PointsWaiting(hasBalance) · PointsKnown(account, isLive)
  entities/wallet_row.dart        sealed WalletRow (id, at): GiftRow(amount) · EarnedRow(amount, points, orderId, orderNumber) · UsedRow, ReturnedRow(amount, orderId,
                                  orderNumber) · ExpiredRow(amount) · TierRow(tier)
  entities/wallet_page.dart       WalletPage { rows, hasMore, isLive }
  repositories/wallet_repository.dart   watchPoints(uid) → Stream<ApiResult<PointsAnswer>> · loadHistory(uid, { after }) → ApiResult<WalletPage>
  usecases/                       WatchPoints · LoadWalletHistory
  utils/points_card.dart          walletCardOf(account, loyalty, now) → { points, progress 0-1, level: LevelLine, balance: BalanceLine, endsOn? (the alert), isPaused }
                                  homePointsOf(account, loyalty, now) → { points, progress, line: HomeLine } | null      tierRowsOf(account, loyalty)
                                  sealed LevelLine: Top(rate) · GiftReady · NotStarted · Left(amount, next) · Done(spent)       sealed BalanceLine: Ready · Short(left)
  utils/wallet_months.dart        walletMonthsOf(rows) → [{ month, rows }]

lib/features/wallet/data          data_sources/wallet_remote_data_source.dart · models/{points_account,wallet_row}_model.dart · repositories/wallet_repository_impl.dart
lib/features/wallet/presentation  bloc/points_{bloc,event,state}.dart (app lifetime) · points_account_listener.dart
lib/features/cart                 domain/utils/account_rules.dart (account + loyalty → balance, minimum, rate) · presentation/cart_points_listener.dart
lib/features/orders/domain        Order.tierReached: TierReached { tier, rate }?
```

## Server calls

Free limits: Firestore 50,000 reads a day.

| Moment | Today | After |
|---|---|---|
| a start, signed in | 1 read of `users/{uid}` | the same 1 |
| the balance or the level changes while the app is open | 0 | 1 (1 or 2 an order) |
| the app was away more than 30 minutes (Firestore rule) | 0 | 1 |
| a page of the history (04 asks it) | — | 10, or as many as there are, 1 when empty |
| the cart, after a balance change | — | 0 |

100 orders a day ≈ 200 reads more. No callable, no write.

---

## 01 — Config samples for tests

- **Layer:** test (no behavior change)
- **Goal:** one place that builds a sample `AppConfig`, so 02 does not change every test that builds one.
- **Touch:** create `test/helpers/config_samples.dart` (`sampleConfig({...})`, `sampleConfigJson({...})`: every field named, with defaults) · every test file that builds an `AppConfig` or its JSON
  by hand (`git grep -lE "AppConfig\(|AppConfig\.fromJson" test/`, about 23 on 2026-12-26; list them in `Result:`)
- **Do NOT touch:** `lib/` · the cases of `app_config_test.dart` that check a missing field
- **Done when:** the same tests, the same count, all passing · no test builds an `AppConfig` by hand any more · analyze clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — The loyalty numbers

- **Layer:** domain
- **Goal:** `AppConfig.loyalty`, as strict as the server (C1, C2).
- **Touch:** create `lib/features/app_config/domain/entities/loyalty.dart` · `lib/features/app_config/domain/entities/app_config.dart` (`loyalty`, required) · `test/helpers/config_samples.dart` ·
  create `test/features/app_config/domain/entities/loyalty_test.dart` · `app_config_test.dart`
- **Do NOT touch:** the other fields · `functions/`
- **Done when:** tests, the cases of `functions/test/unit/wallet/loyalty.test.ts`: the seeded numbers read back · no map, each number missing, a string, a fraction, out of its limits → the config fails ·
  a level missing, twice, unknown, `from` not rising, bronze not from 0 → fails · the next of bronze, silver, gold (none) · 17 ج.م → 340 points · analyze clean · all tests pass · no `package:flutter`
  import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — The account of points, domain

- **Layer:** domain
- **Goal:** what the app asks for: the live account and a page of the history (C3, C5, C20).
- **Touch:** create under `lib/features/wallet/domain/`: `entities/{points_account,wallet_row,wallet_page}.dart` · `repositories/wallet_repository.dart` · `usecases/{watch_points,load_wallet_history}.dart` ·
  one test file for each entity and use case
- **Do NOT touch:** `Points` and `BalanceState` of the cart
- **Done when:** tests: each use case passes its arguments and gives the repository's answer, failures too · equality of each row kind and answer · analyze clean · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — What the cards show

- **Layer:** domain (pure)
- **Goal:** account + numbers + now → the card, its lines, the alert, the Home line, the level rows (C13-C19).
- **Touch:** create `lib/features/wallet/domain/utils/points_card.dart` · its test
- **Do NOT touch:** `cairo_time.dart` (used as it is) · any text: 04 and 05 write the words
- **Done when:** tests: spent 1,200 → 0.048 and done · 19,999 far, 20,000 near with 5,000 left · silver 44,999 far, 45,000 near · gold → full, top 5 % · nothing spent with 15 ج.م → the gift, with 0 → not
  started · a limit lowered under what was spent → full bar, done · 14 ج.م → 1 left, 15 → ready, 0 → 15 left · the alert: 6 days before no, 5 yes, the last day at 11:59 م yes, the next day at 12:01 ص
  no, balance 0 no, no end day no, the same with the phone in another time zone · Home: each step of the order wins over the next ones, 0 → null, a new account → the gift · the wallet has the
  alert and paused together · level rows for bronze, silver, gold: ranges, current, `left` on the next only · other numbers in the config → everything follows · analyze clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — The history by month

- **Layer:** domain (pure)
- **Goal:** the rows of the loaded pages under their Cairo months (C23).
- **Touch:** create `lib/features/wallet/domain/utils/wallet_months.dart` · its test
- **Do NOT touch:** the order of the rows
- **Done when:** tests: two months, newest first · a month that goes on in the next page → one part · the same month of two years → two parts · 30 November 11:59 م and 1 December 12:01 ص Cairo → two
  months, with the phone in another time zone too · no rows → empty · analyze clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — The live account, data

- **Layer:** data
- **Goal:** the listener with the wait of the weak connection (C3-C7).
- **Touch:** create under `lib/features/wallet/data/`: `data_sources/wallet_remote_data_source.dart` (`watchAccount(uid)`: metadata changes included, whether the doc exists, `fromCache`) ·
  `models/points_account_model.dart` · `repositories/wallet_repository_impl.dart` (`watchPoints`: `firstAnswer` with 3 and 30 seconds, a watch that follows a failed one reconnects first) ·
  tests mirrored
- **Do NOT touch:** `first_answer.dart` · `FirestoreProvider` · `profile_remote_data_source.dart` (09)
- **Done when:** tests: the model: an account of before E9, all four fields, a balance or `spent` below 0 or a fraction, an unknown level, a date that is not on the calendar → refused · with `fake_async`: the
  server at 2 s → only it, after a waiting with or without a balance in the copy · at 8 s → the copy at 3 s, then it · no network → the copy at once, none → `NetworkFailure` · no copy, or a copy with no
  account → waits, `WeakConnectionFailure` at 30 s, a later answer passes · no account on the server → `NotFoundFailure` · an unreadable doc → `ServerFailure`, the next good one passes · a Firebase error
  mapped · a retry → one reconnect · no amount or uid in a log · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — The history, data

- **Layer:** data
- **Goal:** a page of 10 from the server or from the copy (C20-C22).
- **Touch:** `lib/features/wallet/data/data_sources/wallet_remote_data_source.dart` (`loadHistory(uid, { after }, source)`) · create `lib/features/wallet/data/models/wallet_row_model.dart` ·
  `lib/features/wallet/data/repositories/wallet_repository_impl.dart` (`loadHistory`) · their tests
- **Do NOT touch:** `watchPoints`
- **Done when:** tests: the exact path, order (`at`, then the id, both descending), limit 10 and cursor · each of the six kinds read · a missing field, an amount under 1, points on another kind, an unknown kind or
  level → `ServerFailure` for the page · 10 rows → `hasMore`, 9 and 0 → not · answered at 9 s → live · nothing at 10 s → the copy, marked · no network → the copy at once · no copy → `WeakConnectionFailure`, or
  `NetworkFailure` with no network · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — The level an order reached

- **Layer:** domain + data
- **Goal:** `Order.tierReached` (C24).
- **Touch:** `lib/features/orders/domain/entities/order.dart` (`TierReached`, nullable) · `lib/features/orders/data/models/order_model.dart` · `test/helpers/order_samples.dart` · `order_test.dart`,
  `order_model_test.dart`
- **Do NOT touch:** `points`: read since E7
- **Done when:** tests: silver 4 % and gold 5 % · absent → null · bronze, an unknown level, a rate out of 1-100, on an order that is not delivered → `FormatException` · equality · analyze clean · all tests
  pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — One account for the whole app

- **Layer:** presentation (bloc) + data + wiring
- **Goal:** `PointsBloc` follows the signed-in account, and the read behind the start goes (C3, C6-C8).
- **Touch:** create `lib/features/wallet/presentation/bloc/points_{bloc,event,state}.dart` (`PointsUserChanged(uid?)` restartable, `PointsRetried` · state: none, waiting, ready, failed) · create
  `lib/features/wallet/presentation/points_account_listener.dart` · `lib/app.dart` · `lib/core/di/injection.dart` (lazy singleton) ·
  `lib/features/auth/data/data_sources/profile_remote_data_source.dart` (`profileExists`: a copy that exists → true, with no read behind it) · create `test/helpers/mock_points_bloc.dart` · their tests,
  `test/app_test.dart`, `test/core/di/injection_test.dart`
- **Do NOT touch:** `WatchSession` · `readProfile`: its copy is kept fresh by the listener now (its comment says so)
- **Done when:** tests: signed in → one watch · guest, phone step not done → none, the state is empty · another account → the old watch stops, nothing of it is left · the same account again → no new watch · waiting →
  ready · a failure before any answer → failed, a later answer → ready, the retry → a new watch · a failure after an answer → the answer stays · `profileExists` with a copy → no server read, with none →
  the server, as today · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 10 — The cart follows the account

- **Layer:** domain + presentation (bloc)
- **Goal:** the bill uses the live balance, minimum and rate (C9-C12).
- **Touch:** create `lib/features/cart/domain/utils/account_rules.dart` · create `lib/features/cart/presentation/cart_points_listener.dart` (from `PointsBloc` and `AppConfigBloc`) ·
  `lib/features/cart/presentation/bloc/cart_page_{bloc,event}.dart` (`CartPagePointsChanged`) · `lib/app.dart` · their tests, `test/app_test.dart`
- **Do NOT touch:** `local_bill.dart` · when `previewCart` is asked · what is kept on the phone from its answer · the look of the cart
- **Done when:** tests: 17 → 30 ج.م with the switch on → a new bill, 0 calls, in the pickup bill too · silver → 4 % · paused → no points, the balance still works · balance 0 → no panel · under the minimum →
  nothing taken off · another minimum in the config → a new bill · an answer, then a live value → the live one · an answer of this run, then the copy → the answer stays · kept from a former run, then the
  copy → the copy · the bill of a `changed` answer, then the same balance live → it stays, another balance → a new bill · a value of another account → ignored · waiting and failed → nothing changes ·
  the opening of the cart asks `previewCart` as before · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 11 — Check against the real server

- **Layer:** check (no code kept)
- **Goal:** the server and the Rules agree with what the app reads.
- **Steps:** from this branch the Firestore, Auth and Functions emulators with the seeds · in a throwaway test (not committed), through the app's data sources and models:
  - `completeProfile` → the account and its gift row · an order that uses a balance, cancelled → two rows · an order moved to `delivered` with the action of wallet/01 (`--spent 24900` first) → the listener gives the
    new balance and silver by itself, the rows, `tierReached` on the order
  - an ended balance (wallet/02) → its row, no end day · 12 rows → a page of 10, then 2, none twice, the level row above its points
  - another account's history → refused · signed out → the listener ends, nothing thrown
  - the reads of a start counted: one of `users/{uid}`
  - `previewCart` and the bill of the phone give the same balance, minimum and rate for bronze, silver and paused
  - a difference → fix the app in its own commit, say so in `Result:`
- **Do NOT touch:** Rules, `functions/` (a server bug → stop, write it in `build.md`)
- **Done when:** every answer parses to its type · `Result:` 3 lines, with no uid, phone or token
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 12 — Review and merge

- **Layer:** wiring
- **Goal:** the cart never shows a balance of another account, or one that is older than what it had.
- **Touch:** none (Build's progress files only)
- **Steps:** `@code-reviewer` opus on the whole branch: one listener, nothing left after a sign-out, C12, no number of the loyalty in the code, layers · PR · Build gives the user the test counts and the results of 11 → «تمام» →
  merge. No phone run, no deploy: the live balance of the cart is seen in the phone run of 04
- **Done when:** the major findings are fixed · all suites pass · the user said «تمام»
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 12 (the breakdown said 9: the config samples, the live balance of the cart and the Emulator check got their own tasks).

**For 04:** `PointsBloc` is the card (waiting, ready, failed with its retry) · `walletCardOf`, `tierRowsOf`, `walletMonthsOf` · its own bloc loads the pages, and reads the first one again only when the account
changed (A22) · the offline line comes from `ConnectivityBloc`, not from `isLive` (A21) · its phone run also shows C9.
**For 05:** `homePointsOf`, `PointsWaiting(hasBalance)` for the gray card, `welcomeGift` for the guest card, `Order.points` and `Order.tierReached`. **For E10:** the deletion of the account ends the listener with
«no account», which is not an error to show. **For E11:** `loyalty` is in the prod `config/app` before the first build that has this plan.
