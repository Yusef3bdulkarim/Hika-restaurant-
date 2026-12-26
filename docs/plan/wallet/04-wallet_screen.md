# Wallet / 04 — Wallet screen

_Status: **approved** · 2026-12-26 · P1, P2 = (a), P3 texts as listed · assumptions S1-S24 confirmed (user). Built on `00-breakdown.md` (D1-D4, A1-A24: «A…» and «D…» here) and `03-wallet_data.md` («C…»)._

- **Goal:** the page «المحفظة»: the card with the balance and the level, the balance line, the alerts, «مستويات هيكا», «كيف يعمل» and «السجل» by month, 10 rows at a time. It changes by
  itself when an order is delivered or cancelled.
- **Branch:** `feat/wallet-screen` (from `develop`)
- **API:** no callable · `users/{uid}` and `config/app` through the blocs that follow them already (03) · `users/{uid}/wallet_transactions` through `LoadWalletHistory` (03)
- **Design:** `M7-25-Wallet` and its variants `full` `near` `history` `first` `maxtier` `paused` `loading` `loadmore` `offline` `error`
- **Out of scope:** the new Home card and the guest card, the delivered order, the snackbar, the push and its tap, the balance switch after an order (05) · the way in from the account page (E10) ·
  any `functions/` or Rules change · new packages (none needed)
- **Decision points for the user:** resolved (P1-P3)
- **Starts after:** wallet/03 is merged (wallet/01 and 02 are on `hika-dev` by then)

## Decisions (user)

- **P1 A history with no rows** ✓ (a) (user, 2026-12-26). Not drawn: every variant has at least «هدية الترحيب». It happens for real.
  Example: Ahmed deletes his account and signs up again with the same number. No second gift (D1), so his wallet has 0 ج.م and not one row.
  (a) no «السجل» part at all until the first row. The card already says «تبدأ نقاطك مع أول طلب» · (b) the title «السجل» with one gray line «ستظهر هنا كل حركة على رصيدك».
  **My pick: (a)**: nothing new to draw, and nothing looks missing
- **P2 The icons** ✓ (a) (user, 2026-12-26). The page draws three icons that are not in the app's set (`M1-Icons`): the coins of «كل 20 نقطة», the two arrows of «مسترد من الطلب الملغي», and the arrow up of «مستواك الآن فضي».
  Its star, gift and wallet are other drawings of icons the set has.
  Example: the row «مسترد من الطلب الملغي #1031»: the page draws two arrows in a circle, the set has one arrow in a circle.
  (a) the nearest icon of the set for all of them (coins → `points`, returned → `refresh`, level → `tier`): the same icon means the same thing in the whole app, no new file · (b) three new files
  with the exact drawing of the page, the rest from the set. **My pick: (a)**
- **P3 Texts the design does not have** ✓ as listed (user, 2026-12-26):

  | Case | Text |
  |---|---|
  | the alert on the last day itself (the drawn one says «يوم 30 ديسمبر اطلب قبلها», wrong on the 30th) | «ينتهي رصيدك 17 ج.م اليوم» |
  | the rows could not be loaded, in place of the history, with «إعادة المحاولة» | «تعذر تحميل السجل» |
  | the next 10 failed, row at the end, with «إعادة المحاولة» (as «طلباتي») | «تعذر تحميل المزيد» |
  | no network at all and nothing saved, full page | «ستظهر المحفظة عند عودة الاتصال» |
  | screen readers, the card | «340 نقطة بقيمة 17 ج.م المستوى البرونزي طلبت من هيكا بـ 1,200 ج.م» |
  | screen readers, a row: added · taken | «من الطلب #1024 يوم 22 أكتوبر أضيف 13 ج.م 260 نقطة» · «في الطلب #1031 يوم 24 أكتوبر خصم 17 ج.م» |
  | screen readers, the history is loading | «جار تحميل السجل» |

## Assumptions (user confirmed, 2026-12-26)

**The page**
- S1 `/wallet`, over the tabs with no bottom bar, back goes to where it was opened from. Nobody signed in, or the phone step not done → Home, as the addresses page. A sign-out while it is open → Home
- S2 The order of the page is the drawn one: card, balance line, alerts, «مستويات هيكا», «كيف يعمل», «السجل». One scroll, the bar with the title stays
- S3 No pull to refresh, not drawn: the balance is live (C3) and the history follows it (S13). Example: Ahmed has the wallet open, the staff tap «تم التوصيل»: 17 ج.م becomes 30 ج.م and the row
  «من الطلب #1024» comes on top, with no touch
- S4 **The way in until 05:** the Home card of today («0 نقطة») opens the wallet with a tap, for the phone run. It still says 0 until 05 draws the new one. Only on `develop`, no customer sees it

**The card and the lines** (the rules are in 03: `walletCardOf`, `tierRowsOf`)
- S5 The mark is the Hika logo in red for every level, as drawn and as on Home. The level shows in the chip, the bar and its row
- S6 The chip and the bar have the colour of the level, the bar of gold is the yellow of the stars, as drawn
- S7 The points word follows the number («20 نقطة», «5 نقاط» if the owner changes the rate), the days too («30 يوما», «10 أيام»)
- S8 A balance of 0 → the card with «0 نقطة = 0 ج.م», and «باقي 15 ج.م وتقدر تستخدم رصيدك» (C16)
- S9 «تصفح القائمة» in the expiry alert → the menu tab. On the last day too (P3)
- S10 Expiry and paused together: both alerts, expiry first (A19)
- S11 «كيف يعمل»: five rules, every number from the config, the first with the customer's rate. It stays as it is while points are paused, as drawn: the alert above says it
- S12 No animation when a number changes: not drawn

**The history**
- S13 Read when the wallet opens for the first time in this run of the app, then kept. It is read again only after the account changed (A22): at once when the wallet is open, at its next opening when not. One
  read brings the new rows on top, and the older ones that are on the screen stay in place, since a row never changes
- S14 10 or more new rows since the last read → the list starts again from the newest 10, so no row is missing in the middle
- S15 The next 10 load by themselves when the end comes into view, with «جار تحميل المزيد» (as `orders/09` P2). One page at a time
- S16 While the first rows load: the title «السجل» with 3 gray rows, the rest of the page is there already
- S17 A failed first load → the block of P3 in place of the history, the card stays (C21). A failed next page → the row of P3, the rows stay. A failed silent read → the old rows stay, with no words
- S18 The rows of the phone's copy show with no words, as the orders. At their end comes the row of P3, not the next page: its retry reads the newest 10 from the server. A copy may miss rows, so the server's
  answer takes its place whole
- S19 The network came back with the wallet open → a history that is a copy, or failed, is read again by itself
- S20 A row opens nothing (A22). Its day has no year, the month title has it. Days and months in Cairo time (C23)

**States and the rest**
- S21 The page waits for the account and the config: gray page as drawn. The account failed with nothing saved → no network: the offline page, no answer in 30 seconds: the weak page of `app_shell/05`, anything
  else: «تعذر تحميل المحفظة». A late answer opens it by itself (C6). The config failed → the same pages. «إعادة المحاولة» asks again for what failed
- S22 The offline line shows over the page only with no network at all (A21)
- S23 Another account → its own history, nothing left of the last one
- S24 Every new text in `app_ar.arb` and `app_en.arb`, no tashkeel, no punctuation, «#1024» and «=» as drawn. 360 × 640 at 130 % font: no overflow, the amount never cuts, the title of a row wraps

## How it works

```
PointsBloc (03, app) ───────┐
AppConfigBloc.loyalty ──────┼─▶ WalletPage ─ walletCardOf · tierRowsOf ─▶ card · line · alerts · levels · rules
WalletHistoryBloc (app) ────┘                walletMonthsOf ─▶ «السجل»
   ▲ opened · end in view · retry · network back
   └── WalletHistoryListener ◀── AuthBloc (uid) · PointsBloc (the account changed ─▶ the history is old)
        LoadWalletHistory(uid) ─▶ 10 rows ─▶ withNewestPage(rows on the screen, page)
```

## Shape

```
lib/core/utils/formatters.dart                     moneyAdded(15) → «+15 ج.م», beside moneyOff
lib/features/wallet/domain/utils/newest_page.dart  withNewestPage(current: WalletPage, newest: WalletPage) → WalletPage
lib/features/wallet/presentation
  bloc/wallet_history_{bloc,event,state}.dart      WalletHistoryAccountChanged(uid?) · WalletHistoryOutdated · WalletHistoryOpened · WalletHistoryMoreWanted · WalletHistoryRetried
                                                   state: uid? · page: WalletPage? · isOutdated · first: idle | loading | ready | failed · more: idle | loading | failed
  wallet_history_listener.dart
  tier_look.dart                                   TierKey → name, colour, tint, bar colour
  widgets/tier_chip.dart · points_card.dart · wallet_alerts.dart · tier_rows.dart · points_rules.dart · wallet_history.dart · wallet_row_tile.dart · wallet_skeleton.dart
  pages/wallet_page.dart
```

## Server calls

Free limits: Firestore 50,000 reads a day.

| Moment | Reads |
|---|---|
| the wallet opens the first time in a run | 10, or as many as there are, 1 when empty |
| opened again, nothing changed | 0 |
| the account changed | 10, at once with the wallet open, else at its next opening |
| the end of the list | 10 more, 1 for the last empty one |
| the card, the levels, the rules | 0: 03 and the config have them |

100 orders a day, each customer opens the wallet once after it ≈ 1,000 reads a day, 2 % of the free limit. No callable, no write.

---

## 01 — New rows on top

- **Layer:** domain (pure)
- **Goal:** the newest page joins the rows that are on the screen (S13, S14, S18).
- **Touch:** create `lib/features/wallet/domain/utils/newest_page.dart` · its test
- **Do NOT touch:** the entities and the use cases of 03
- **Done when:** tests: 25 rows, 1 new → 26, newest first, none twice, `hasMore` as it was · nothing new → the same page · a page with no row in common → the new page alone, its own `hasMore` · the rows on
  the screen are a copy → the new page alone · no rows before → the new page · the new page is a copy and the rows are live → the rows stay · analyze clean · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — `WalletHistoryBloc`

- **Layer:** presentation (bloc)
- **Goal:** the rows of one account: first, more, new ones, failures (S13-S19, S23).
- **Touch:** create `lib/features/wallet/presentation/bloc/wallet_history_{bloc,event,state}.dart` · its test
- **Do NOT touch:** `PointsBloc` · `LoadWalletHistory`
- **Done when:** tests: opened → one read, opened again → none · outdated, then opened → one read, the rows stay on the screen meanwhile · outdated during a read, then opened → a second read after it ·
  a silent read that fails → the old rows, no second read by itself, the next opening reads · more → `after` = the last row, only after a full live page, one at a time (`droppable`) · a next page of a list that
  was replaced meanwhile → dropped · rows of a copy → more reads nothing and `more` is failed, the retry reads the newest · the first load fails → failed, the retry reads once · opened after a failure or with a
  copy → reads · another account, signed out → empty, an answer of the old one is dropped · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — The look of a level

- **Layer:** core + presentation
- **Goal:** names and colours of the three levels in one place, and the amount with a plus (S5-S7).
- **Touch:** `lib/core/utils/formatters.dart` (`moneyAdded`) · create `lib/features/wallet/presentation/{tier_look.dart,widgets/tier_chip.dart}` · ARB + the generated files · their tests,
  `test/core/utils/formatters_test.dart`
- **Do NOT touch:** `moneyOff` · `HikaBadge` · the private chip of `home_points_card.dart` (05 deletes it)
- **Done when:** tests: «+15 ج.م» with the plus on the left of the number, as the minus · each level: name, «المستوى الفضي» form, colour, tint, bar colour, gold's bar is `star` · the chip at 130 % font · points
  and days in every plural form (1, 2, 5, 20, 100) · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — The card, its line and the alerts

- **Layer:** presentation (widgets)
- **Goal:** the top of the page from `walletCardOf` (S5-S10, P3).
- **Touch:** create `lib/features/wallet/presentation/widgets/{points_card,wallet_alerts}.dart` (the balance line is in `points_card.dart`) · ARB + the generated files · their tests
- **Do NOT touch:** `points_card.dart` of the domain · `InlineAlert` · `home_points_card.dart`
- **Done when:** tests: each `LevelLine` and `BalanceLine` with its words · the bar at 0, 0.05, 0.84 and full, from the right · «340 نقطة =» and «17 ج.م» wrap on a narrow screen, never cut · expiry with its day and
  its button once · the last day → the words of P3 · paused · both, expiry first · none → no gap · the card is one node with the words of P3 · 360 wide at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — «مستويات هيكا» and «كيف يعمل»

- **Layer:** presentation (widgets)
- **Goal:** the three levels and the five rules, every number from the config (S7, S11, P2).
- **Touch:** create `lib/features/wallet/presentation/widgets/{tier_rows,points_rules}.dart` · ARB + the generated files · their tests
- **Do NOT touch:** `tierRowsOf` · `SectionTitle`
- **Done when:** tests: bronze, silver, gold customer: the border and «مستواك الحالي» on one row, «تبقى» on the next only, none for gold · «حتى 24,999 ج.م», «من 25,000 ج.م» · other numbers in the config → every
  text follows · the rate of the first rule for each level · each row is one node · 360 wide at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — «السجل»

- **Layer:** presentation (widgets)
- **Goal:** the rows by month with their end (S15-S18, S20, P1-P3).
- **Touch:** create `lib/features/wallet/presentation/widgets/{wallet_history,wallet_row_tile}.dart` · ARB + the generated files · their tests
- **Do NOT touch:** `walletMonthsOf` · `InlineErrorBlock`
- **Done when:** tests: the six kinds: words, icon, colour, sign, points under an earning only · the level row in the tint of silver and of gold · two months, one title each with its year · 1 December 12:01 ص Cairo with
  the phone in another time zone → «ديسمبر» · no rows → P1 · loading → 3 gray rows · the failed block and the failed end, each retry once · the spinner row · a long title wraps, the amount stays whole ·
  each row is one node with the words of P3 · 360 wide at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — The page

- **Layer:** presentation (page)
- **Goal:** page 25 with every state of the design (S1-S3, S9, S13, S15, S19, S21, S22).
- **Touch:** create `lib/features/wallet/presentation/pages/wallet_page.dart` · `lib/features/wallet/presentation/widgets/wallet_skeleton.dart` · ARB + the generated files · their tests
- **Do NOT touch:** the blocs · `OfflineBar`, `state_views.dart`
- **Done when:** tests with mocked blocs: every variant of the design · the account waits, or the config → the gray page · failed: offline, weak, other, each with its page, and its retry asks for what failed only
  · a late answer → the page by itself · the first opening → one `WalletHistoryOpened`, only once the account is there · outdated with the page open → one more · the network back → one more, not at the start ·
  the end in view → one event, rows that do not fill the screen too · a new balance → the card changes, the place of the scroll stays · the offline line with no network only · «تصفح القائمة» → its callback ·
  no account any more → its callback · 360 × 640 at 130 %, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — Wiring

- **Layer:** wiring
- **Goal:** `/wallet` with the real router, account and Home (S1, S4, S13, S23).
- **Touch:** create `lib/features/wallet/presentation/wallet_history_listener.dart` · create `test/helpers/mock_wallet_history_bloc.dart` · `lib/app.dart` · `lib/core/di/injection.dart` (`WalletHistoryBloc` lazy
  singleton) · `lib/core/router/{app_routes,app_router}.dart` · `lib/features/home/presentation/pages/home_page.dart` (`onOpenWallet`) · `lib/features/home/presentation/widgets/home_points_card.dart`
  (the signed-in card gets its tap) · their tests, `test/app_test.dart`
- **Do NOT touch:** the look and the words of the Home card (05) · the guest card
- **Done when:** tests with the real router: the Home card → the wallet, back → Home · a guest or no phone at `/wallet` → Home · signed out on it → Home · the first opening reads once, the second nothing · the balance changes with
  the wallet closed → nothing read, the next opening reads once · changes with it open → one read, the new row on top · the first answer of the account after a start is not a change · another account → its own rows ·
  «تصفح القائمة» → the menu tab · the Home card is read as a button · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — Phone run

- **Layer:** check
- **Goal:** the wallet with real orders on `hika-dev`.
- **Before:** the user's test account through `seed:test-user` with `--balance 17 --spent 24900` · Build adds 14 sample rows to its history from a throwaway script (not committed) and deletes them after the
  run: their sum does not follow the balance, only the list is tried with them
- **Steps (check list for the user, one step at a time):** Home card → the wallet: 17 ج.م, near silver, the green line · scroll: levels, rules, the months, the next rows load by themselves · an order that uses the
  balance → back to the wallet: 0 ج.م and its row · cancel it → 17 ج.م back and «مسترد» · a new order, the wallet open, «تم التوصيل» in the orders group → the balance, the row, and silver by themselves · the cart open with
  the switch on during another «تم التوصيل» → its total changes by itself (C9) · `--ends-in 5` → the orange alert, `--ends-in 0` → «اليوم» · points paused on `hika-dev` → the blue alert, then back · airplane mode →
  the offline line and the saved copy, back on → it goes · answers held (the proxy of `app_shell/05` task 17) → the copy after 3 seconds · the app data cleared and answers held → the gray page, the weak page at
  30 seconds, answers let go → it opens · 130 % font · TalkBack on the card and two rows
- **Done when:** the user says «تمام» or names a difference (a new task) · the sample rows are deleted · points are not paused
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → … → 08 → `@code-reviewer` opus → PR → 09 (phone run) → «تمام» → merge. No `hika-dev` deploy (no backend change). 9 tasks (breakdown said 9).

**For 05:** the frame of the card, the chip and the words of the level lines are here (`points_card.dart`, `tier_chip.dart`, `tier_look.dart`): the Home card is built from them, with its «›» and its one line · the last day says
«اليوم» there too (P3) · `onOpenWallet` is wired, `HomePointsCard.firstTime` goes · the delivered order and the push open `AppRoutes.wallet`.
**For E10:** the account page opens the same route.
