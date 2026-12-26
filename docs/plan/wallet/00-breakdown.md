# E9 — Wallet · Breakdown

_Status: **approved** · 2026-12-26 · D1-D4 = (a) · A1-A24 confirmed · the balance stays 30 days, the alert comes 5 days before (user).
Built on the design review `00-design-review.md` (W1-W10, H1, H2, artifact version `1798159271-0586`), the E8 plans (`orders/01`-`15`) and
`app_shell/00-weak-connection.md`._

Goal: a delivered order adds its points to the balance, moves the level, and renews the balance for 30 days. The customer sees all of it in the
wallet, on Home and on the delivered order, gets a gift with a new account, and one push before the balance ends. Milestone **M4, full
lifecycle**, with E8.

## Flow

```
phone saved (completeProfile) ──▶ gift +15 ج.م ──▶ snackbar «حسابك جاهز وفي رصيدك 15 ج.م هدية»
placeOrder with the balance on ──▶ −17 ج.م, row «في الطلب #1031»          the points are written in the order with the customer's own rate
any cancel ──▶ +17 ج.م, row «مسترد من الطلب الملغي #1031»
«تم التوصيل» in the orders group ──▶ one transaction: order delivered · balance +13 · row «من الطلب #1024» · spent + · level up? · ends 30 days from today
orderTimers (E8) ─┬▶ 6:00 م: ends in 5 days ──▶ one push ──▶ wallet
                  └▶ after 4:00 ص: the end day has passed ──▶ balance 0, row «انتهت صلاحية الرصيد»

users/{uid}, one live listener ──▶ Home card ──tap──▶ wallet «المحفظة» ◀──tap── points line of the delivered order · push
```

## Design sources (`docs/brief/design/project/`)

| Part | Pages | In E9 |
|---|---|---|
| Wallet | `M7-25-Wallet` `-Full` `-Near` `-History` `-First` `-MaxTier` `-Paused` `-Loading` `-LoadMore` `-Offline` `-Error` | 04 |
| Home points card | `M3-08-Home` `M3-08-Blocks` `M3-08-New` `M3-08-Guest` · `M1-Loyalty` (short version) · `Loyalty-Tiers` | 05 |
| Delivered order | `M6-20-Track` (delivered) · `M6-20-DeliveredTier` | 05 |
| After the phone step | `M2-08-Phone-Done` | 05 |
| Not in E9 | the full card of `M7-26-Account`, `M7-29-Delete` (E10) · the points rows of `M3-10-Notifs` (E11) · `M2-GS-Loyalty` (obsolete) | — |

## Sub-features (in order)

| # | Sub-feature | Branch | Contents | Depends on | ~Tasks |
|---|---|---|---|---|---|
| 01 | `loyalty_backend` (backend) | `feat/loyalty-backend` | the loyalty numbers in their new place (D3), read strictly · the customer's own rate in `previewCart` and `placeOrder` · one writer of the history rows · rows for a used and a returned balance · «تم التوصيل» adds points, spent, level and the end day in its own transaction · welcome gift in `completeProfile` (D1) · rules · seeds and a test customer near a level · the line of the daily report (D4) | E8 01-04, 14 | 13 |
| 02 | `balance_expiry` (backend) | `feat/balance-expiry` | the end of a balance and the push 5 days before, both inside `orderTimers` · a push that is not about an order | 01, E8 02, 03 | 6 |
| 03 | `wallet_data` (app domain + data) | `feat/wallet-data` | `AppConfig.loyalty` · the live account of points (D2) · history pages of 10 · the level reached on `Order` · the pure rules: which line on the card, how full the bar is, when the alert shows | 01, E8 05, app_shell/05 | 9 |
| 04 | `wallet_screen` | `feat/wallet-screen` | page `/wallet`: card, balance line, alerts, «مستويات هيكا», «كيف يعمل», «السجل» by month, load more, first, paused, gold, loading, offline, error | 03 | 9 |
| 05 | `wallet_links` | `feat/wallet-links` | Home card with its one line and its tap, no card at 0 · guest card with the gift · snackbar after the phone step · points line and level line on the delivered order · the tap on the expiry push · the balance switch goes off after an order | 04, E8 07, 11, 12 | 9 |

**Total ≈ 46 tasks.** 01 and 02 are backend only. Phone run after 04 and 05.

## Backend shape (draft: the final one is in plans 01 and 02)

```
config/app.loyalty (D3)         { pointsPaused, pointsPerPound 20, minBalanceUse 15, expiryDays 30, alertDays 5, welcomeGift 15,
                                  tiers [{ key: bronze, rate 3, from 0 }, { silver, 4, 25000 }, { gold, 5, 50000 }] }      test values
users/{uid}                     + spent int · tier 'bronze' | 'silver' | 'gold' · balanceEndsOn 'YYYY-MM-DD' (Cairo)      server written
                                  absent = 0, bronze, no end day
users/{uid}/wallet_transactions/{id}      owner read, server write
  { kind: gift | earned | used | returned | expired | tier, at, amount?, points?, orderNumber?, orderId?, tier? }
  id: gift · {orderId}_earned · {orderId}_used · {orderId}_returned · {orderId}_tier · expired_{day}      so a row is never written twice
orders/{id}                     + tierReached { key, rate }      only on the order that moved the level (H2)
welcome_gifts/{hash of the phone}         { at }      server only (D1)
```

## Server calls and reads (free tier)

| Moment | Today | After |
|---|---|---|
| a start, signed in | 1 read of `users/{uid}` | the same 1: the listener takes the place of the read behind the start (D2) |
| the balance or the level changes while the app is open | 0, and the app does not know | 1 read |
| the wallet opens | — | 10 rows the first time · 0 again until the account changes · 10 more at the end of the list |
| Home card, points line of an order | — | 0 |
| `previewCart` / `placeOrder` | 4 / about 8 reads | 3 / about 7 (D3) · a used balance writes 1 row |
| «تم التوصيل» | 1 read, 1 write | 3 reads (order, user, config), 3 writes, 4 when the level moves |
| a new account | 2 reads, 2 writes | 4 reads, 4 writes |
| expiry, a day | — | 2 queries, 1 read for each customer whose day it is (1 when none) · 1 or 2 writes each |

100 orders a day ≈ 200 reads and 250 writes more, against 50,000 and 20,000 free. No new scheduled job: the 3 free ones are taken.

## Decisions (user)

- **D1 The gift and an account that is deleted** ✓ (a) (user, 2026-12-26). W10 gives the gift once, when the phone is saved, and the phone is unique. E10 brings «حذف الحساب»,
  which frees the phone. Example: Ahmed signs up, uses his 15 ج.م, deletes the account, signs up again with the same number: 15 ج.م again, every time.
  (a) one gift per phone number for good: the server keeps a mark of the phone (a hash, no name, no account) that stays after the deletion; the second
  time the account opens with no gift · (b) nothing is built: the gift comes again after a deletion. **My pick: (a)**: 1 read and 1 write at the sign-up.
  Known and not solved by both: the phone has no OTP, so a made up number gets a gift too
- **D2 How the app knows the balance** ✓ (a) (user, 2026-12-26). Example: Ahmed has Home open when the staff tap «تم التوصيل» and he earned 13 ج.م.
  (a) one live listener on `users/{uid}` while signed in: Home and the wallet change by themselves · 1 read at the start in place of the one there today,
  and 1 per change (1 or 2 an order) · (b) read at the start and when the wallet opens: Home shows the old balance until then, 1 read per opening.
  **My pick: (a)**
- **D3 Where the loyalty numbers live** ✓ (a) (user, 2026-12-26). Home and the wallet need the levels, the minimum and «paused», and `config/loyalty` is closed to the app (cart D3).
  (a) they move into `config/app`, which the app and the server read already: 0 reads more in the app, 1 less in every `previewCart` and `placeOrder`,
  `config/loyalty` goes. The app can read them all, and the wallet shows them anyway · (b) `config/loyalty` opens to the app: 1 read more every start.
  **My pick: (a)**. It changes P2 of `checkout_payment/11` («server only») in this one thing, the bill rules stay
- **D4 The owner's daily report** ✓ (a) (user, 2026-12-26). The revenue there is what was paid, so a used balance is not in it. Example: 37 orders delivered, 5 customers used
  85 ج.م of balance, and 340 ج.م of points were added.
  (a) one line «رصيد مستخدم 85 ج.م · نقاط اتضافت 340 ج.م», from the orders the report reads already: 0 reads, left out when both are 0. Gifts and ended balances are not in it · (b) nothing.
  **My pick: (a)**: the owner sees every day what the points cost

## Assumptions

**Points and level**
- A1 The points of an order are written when it is made, with the customer's rate at that moment (E7 A9), and added as written at «تم التوصيل» or «تم
  التسليم». Example: a bronze order that is still on the way when another one makes the customer silver adds 3 %
- A2 They are added in the transaction that writes `delivered`. A delivered order never goes back (E8 A2), so nothing takes points back
- A3 `spent` grows with what was paid for the items: `bill.total` − the delivery fee, so after the code and the balance. Also while points are paused, and
  for an order that earns 0
- A4 The level is stored and only goes up: a limit that the owner raises later never lowers a customer. It is worked out at each delivery
- A5 The first order after the level moved earns with the new rate. `previewCart` gives it, no rule of the bill changes
- A6 Paused: no points on new orders, orders made before the pause still add theirs. The balance, the end day and the level go on
- A7 An account that was deleted before the delivery: the order is delivered, nothing is added

**The end of the balance (W5, W6)**
- A8 Every delivered order sets the end day to its Cairo day + 30 (user, 2026-12-26, was 90), also with 0 points. Example: delivered 22 October → 21
  November. The gift: its day + 30. The pages draw 90 days and 20 January: samples, the app writes the number of the config, no Claude Design round
- A9 The balance can be used all through its last day and the night of it. It goes after 4:00 ص of the next day, so `previewCart` and `placeOrder` need no
  check of the date
- A10 The push goes once, at 6:00 م, 5 days before (user, 2026-12-26, was 10), only with a balance above 0: title «رصيدك ينتهي قريبا», body «رصيدك 25 ج.م ينتهي يوم 30 ديسمبر اطلب
  قبلها». Its tap opens the wallet
- A11 Both runs are inside `orderTimers`, as the report is: once a day, tried again each minute inside their hour. A failure of one never stops the order timers.
  A missed end run is caught up the next night, a missed push is not sent late
- A12 A cancelled order gives the balance back after its day has passed: it stays with no end day until the next delivered order. Rare, nothing is built for it
- A13 An account with a balance and no end day (test accounts made before E9) never ends until its next delivered order

**Welcome gift (W10)**
- A14 It is written with the profile in one transaction, so a lost answer never gives it twice. `completeProfile` answers how much was given
- A15 `welcomeGift` 0 in the config → no gift and no row, the snackbar says «حسابك جاهز», the guest card keeps the text of today. Paused points do not stop the gift

**The app**
- A16 The wallet is for a signed-in customer: `/wallet`, opened from Home, the delivered order and the push. The account page adds its own way in E10
- A17 The bar = spent ÷ the limit of the next level (1,200 of 25,000 = 5 %, 25,600 of 50,000 = 51 %, as drawn), full for gold. «Near» = the last 20 % between two
  levels: from 20,000 and from 45,000 (W3)
- A18 The line under the bar with nothing spent yet: «هديتك جاهزة لأول طلب» with a balance, «تبدأ نقاطك مع أول طلب» without one
- A19 The alert and the orange Home line show from 5 days before to the last day, with a balance above 0, by the Cairo day. Expiry and paused together: the wallet
  shows both, expiry first · Home only the first (H1)
- A20 Start and weak connection as the orders (W7): the server has 3 seconds, with a gray card in place when the copy has a balance, then the copy. Never an
  old balance that jumps on a good connection. The first load of the wallet with no copy: gray bars, 30 seconds, then the error (the history part alone: 10 seconds, `03` C21, user, 2026-12-26)
- A21 The offline line «لا يوجد اتصال بالإنترنت وهذه آخر نسخة محفوظة من المحفظة» only with no network at all, as in «طلباتي»
- A22 History: newest first, by month, 10 a page, the next 10 load by themselves at the end, a failed page has «إعادة المحاولة» (as `orders/09`). It is read again only
  when the account changed. A row of an order opens nothing: not drawn
- A23 The balance switch of the cart goes off after an order is placed (left open by `checkout_payment/07`)
- A24 New packages: none. New texts not in the design go to the user in the plan that uses them

## Needed from the user

| What | Before |
|---|---|
| The loyalty numbers with the restaurant (user + Claude): points, limits, rates, minimum, days, gift. Today's are test values | E11, before prod |
| A few «تم التوصيل» taps in the test group with the wallet open | 05 phone run |

## Moved out of E9

- **E10:** the points card and the way to the wallet on the account page · what is lost in «حذف الحساب», its deletion of the history rows, and the mark of D1 in the
  privacy text · which switch of the settings stops the expiry push (until then it goes to every phone with notifications on)
- **E11:** the points rows of the notifications list, the real numbers on prod
- **Not built:** «هدية من هيكا» (W7) · a push when points are added or a level is reached (H2) · a running balance in the history (W2)

## Doc updates on approval (✓ done 2026-12-26)

- `00-roadmap.md` E9 row: whole balance, 30 days after the last delivered order · welcome gift · Home points card in place of «points line in the header»
- `00-architecture.md` §5: `config/app.loyalty` in place of `config/loyalty`, the new fields of `users/{uid}`, `welcome_gifts`, balance expiry inside `orderTimers`
- `00-project-overview.md`: W5, W8, W10, 30 days, the alert 5 days before

## Review

`@code-reviewer` **opus** for every sub-feature. 01 and 02 move money: each amount once, never below 0, two taps or two runs at once, tested on the Emulator. On
`hika-dev` the order of 01 is: the new numbers in `config/app`, the rules, the functions, then `config/loyalty` is deleted.
