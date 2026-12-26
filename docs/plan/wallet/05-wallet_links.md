# Wallet / 05 — Wallet links

_Status: **draft** · 2026-12-26 · P1 = (a), P2 open. Built on `00-breakdown.md` (D1-D4, A1-A24: «A…» and «D…» here), `03-wallet_data.md` («C…») and `04-wallet_screen.md` («S…»)._

- **Goal:** the balance shows where the customer already is: the real card on Home with its one line, the gift for a guest and after the phone step, what a delivered order added and the
  level it reached. The push before the end opens the wallet, and the balance switch goes off after an order.
- **Branch:** `feat/wallet-links` (from `develop`)
- **API:** `completeProfile` (its answer has `gift` since wallet/01) · no other call and no new read: `PointsBloc`, `AppConfigBloc` and the order pages have everything
- **Design:** `M3-08-Home` (`main`, `new`, `guest`), `M3-08-Blocks` «كارت النقاط», `M1-Loyalty` (short version), `Loyalty-Tiers` · `M6-20-Track` (`delivered`, `deliveredtier`, `rated`, `ratedfull`,
  `problem`, `latepast`) · `M2-08-Phone-Done`
- **Out of scope:** the wallet page (04) · the points card of the account page, the switch that stops the expiry push (E10) · the points rows of the notifications list (E11) · any `functions/` or
  Rules change · new packages (none needed)
- **Decision points for the user:** P2
- **Starts after:** wallet/04 is merged (so orders/07, 11, 12 and wallet/01-03 are too, and wallet/01 and 02 are on `hika-dev`)

## Decisions (user)

- **P1 «مستواك الآن فضي» on an old order** ✓ (a) (user, 2026-12-26). The line is on the one order that moved the level (H2), and that order stays in «طلباتي».
  Example: order 1024 made Ahmed silver in October, and he became gold in May. In June he opens 1024 again, and it says «مستواك الآن فضي 4% على كل طلب» to a gold customer who earns 5 %.
  (a) the line shows only while it is still true: his level is silver and its rate is still 4 %. Once he is gold it goes, and «أضيفت 260 نقطة بقيمة 13 ج.م» stays · (b) it stays on that order for good, as
  drawn. **My pick: (a)**: 0 reads, the app knows the level already
- **P2 A text the design does not have.** The Home card for screen readers. The design reads «المحفظة رصيدك 17 جنيه من 340 نقطة», the wallet card got other words in 04 (P3).
  **My pick:** the words of 04 with the name of the page first: «المحفظة 340 نقطة بقيمة 17 ج.م المستوى البرونزي طلبت من هيكا بـ 1,200 ج.م»

## Assumptions

**The Home card** (its rules are in 03: `homePointsOf`)
- L1 In the place of today's card, under the banners and over the categories. The whole card is one button to the wallet, with «›». It writes «340 نقطة تساوي 17 ج.م» as drawn, the wallet keeps its «=»
- L2 One line under the bar: expiry (orange) → paused → under the minimum → the level or the gift (H1, C18). On the last day «ينتهي رصيدك 17 ج.م اليوم» (P3 of 04)
- L3 A balance of 0 → no card and no gap (H1). Example: Ahmed uses all his 17 ج.م in an order: the card goes from Home, and comes back by itself at «تم التوصيل» with the new points
- L4 The account is not known yet: the copy of the phone has a balance → the gray card in its place, 3 seconds at most (A20). No copy, or a copy with 0 → nothing, and the card comes in with the answer. The
  same right after the phone step
- L5 The account failed, or the config is not there → no card. Home shows no error for the points, as for the orders (`orders/11` H9). The listener goes on, so a late answer brings the card
- L6 The day of the expiry line is worked out when the account or the config changes and when the app comes back to the front, no ticker (as `orders/11` H12)

**The guest and the gift**
- L7 The guest card says «أنشئ حسابك واحصل على 15 ج.م هدية» with the number of the config, 0 there → the text of today (A15). An account with no phone yet sees it too, and its button opens the phone step, as today.
  The sign-in page after it stays as drawn: «سجل دخولك عشان تجمع نقاطك»
- L8 After the phone step: a gift → «حسابك جاهز وفي رصيدك 15 ج.م هدية» with the number the server gave, no gift → «حسابك جاهز». The same words wherever the sign-up started (Home, cart, checkout)
- L9 A weak connection, the first answer was lost and the second one says «already saved» → «حسابك جاهز»: the app does not know the gift. The card on Home shows it a moment later. An answer whose `gift` cannot
  be read → the same: the account is saved, so it is no error for the customer

**The delivered order**
- L10 «أضيفت 260 نقطة بقيمة 13 ج.م» under «الدفع», on every delivered order that has points, pickup too, also past ones. A tap opens the wallet, back returns to the order. The numbers are those written in the order (A1)
- L11 No row for 0 points, points paused at the order, a cancelled order (H2), or one that still runs
- L12 The level line is under it, in the colour of the level, and opens nothing: not drawn as a link. An order that earned no points can move the level too (A3): then it is there alone
- L13 On `hika-dev` a delivered order of before wallet/01 says «أضيفت» though nothing was added then. Prod starts with both, nothing is built for it

**The push**
- L14 The tap on «رصيدك ينتهي قريبا» opens the wallet over the page that was open, from the background and from a cold start, with the rules of `orders/12` U14 and U16: signed in with a profile only, once a
  message, nothing new when the wallet is on top already
- L15 The app is open at 6:00 م → no message (`orders/12` U18): the orange line on Home says it
- L16 Its channel «رصيد النقاط», «تذكير قبل انتهاء رصيدك» (P1 of 02), beside «الطلبات», with the same sound and banner. Muting one leaves the other

**The balance switch**
- L17 It goes off when an order empties the cart (A23). Example: Ahmed pays 403 with 17 ج.م off, and adds a pizza the next day in the same run of the app: the switch is off, and he turns it on if he wants
- L18 The order arrived but the cart has other items by then (E7 Z9) → that cart and its switch are not touched. Emptying the cart by hand changes nothing, as today. A transfer whose time ended gives the items
  back with the switch off
- L19 It goes off with no server call

**The rest**
- L20 Every new text in `app_ar.arb` and `app_en.arb`, no tashkeel, no punctuation. The texts of today's empty bronze card go. 360 × 640 at 130 % font: no overflow, the amount never cuts, the lines wrap

## How it works

```
PointsBloc (03) + AppConfigBloc.loyalty ─▶ homePointsOf (03) ─▶ Home card ──tap──▶ /wallet
AppConfigBloc.loyalty.welcomeGift ─▶ guest card ──▶ sign in ─▶ phone step ─▶ completeProfile ─▶ gift ─▶ snackbar
Order.points · Order.tierReached + PointsBloc ─▶ orderPointsOf ─▶ rows of the delivered order ──tap──▶ /wallet
push { type: 'balance' } ─▶ PushOpenBloc (orders/12) ─▶ /wallet
OrderSendBloc arrived ─▶ CartBloc emptied by the order ─▶ SentOrderListener ─▶ CartPageBloc: switch off
```

## Shape

```
lib/features/auth        completeProfile(phone) → ApiResult<int?>      the gift in pounds, 0 none, null not known (L9)
                         PhoneSaved(gift: int?)
lib/features/orders      domain/utils/order_points_view.dart           orderPointsOf(order, account?, loyalty?) → { points?, tier? } | null
                         presentation/widgets/order_points_rows.dart
lib/features/home        presentation/widgets/home_points_card.dart    guest(gift) · points(view) · loading
                         presentation/widgets/home_points_block.dart   which of them, or nothing
lib/features/notifications   domain/entities/push_target.dart          sealed PushTarget: OrderTarget(id) · WalletTarget
                             domain/utils/push_open.dart               pushTargetOf(data) → PushTarget?      in place of pushOpenOrderIdOf
```

## Server calls

| Moment | Reads | Calls |
|---|---|---|
| Home card, guest card, the rows of an order | 0 | 0: 03 and the config have them |
| the phone step | 0 more | the same 1 |
| the wallet opened from any of them | counted in 04: 10 rows once, 0 until the account changes | 0 |
| the switch goes off | 0 | 0 |

---

## 01 — The gift in the answer

- **Layer:** domain + data
- **Goal:** the app knows how much the new account got (L8, L9).
- **Touch:** `lib/features/auth/data/data_sources/profile_remote_data_source.dart` · `lib/features/auth/data/repositories/profile_repository_impl.dart` ·
  `lib/features/auth/domain/repositories/profile_repository.dart` · `lib/features/auth/domain/usecases/complete_profile.dart` · their tests
- **Do NOT touch:** `hasProfile`, `accountPhone` · the mapping of the refusals
- **Done when:** tests: `gift` 15 → 15 · 0 → 0 · `already-exists` with `profile` → success, null · missing, a string, a fraction, below 0 → success, null · a taken or refused phone, no network → the failures of today ·
  an invalid phone never reaches the server · no phone in a log · analyze clean · tests pass · no `package:flutter` import in the domain
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — The snackbar after the phone step

- **Layer:** presentation (bloc + page)
- **Goal:** «حسابك جاهز وفي رصيدك 15 ج.م هدية», or «حسابك جاهز» (L8).
- **Touch:** `lib/features/auth/presentation/bloc/phone_{bloc,state}.dart` · `lib/features/auth/presentation/pages/phone_page.dart` · ARB (`phoneDone` changes, `phoneDoneGift` comes) + the generated files ·
  their tests, `test/core/router/app_router_test.dart` (`PhoneSaved`)
- **Do NOT touch:** where the page goes after a save · the errors
- **Done when:** tests: 15 → the gift words with the money format · 0 and null → «حسابك جاهز» · another number → it follows · one snackbar, on the page below · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — What a delivered order says

- **Layer:** domain (pure)
- **Goal:** the points and the level line of an order (L10-L12, P1).
- **Touch:** create `lib/features/orders/domain/utils/order_points_view.dart` · its test
- **Do NOT touch:** `Order` · `ratingCardOf`
- **Done when:** tests: delivered with points → them, a delivery and a pickup · no points → none · running, cancelled → null · the level reached, the account at it with the same rate → the line · the account
  at a higher level, another rate in the config, the account or the config not known → no line, the points stay · a level with no points → the line alone · analyze clean · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — The rows on the order page

- **Layer:** presentation (widget + page)
- **Goal:** the two rows under «الدفع», as `delivered` and `deliveredtier` (L10-L12).
- **Touch:** create `lib/features/orders/presentation/widgets/order_points_rows.dart` (`tier_look.dart` of 04 for the colours) · `lib/features/orders/presentation/pages/order_page.dart` (the rows from
  `PointsBloc` and `AppConfigBloc`, `onOpenWallet`) · ARB + the generated files · their tests
- **Do NOT touch:** the other parts of the page · `OrderPageBloc`
- **Done when:** tests: every delivered variant has the row, no cancelled or running one · the words in every plural form · a tap → `onOpenWallet` once · silver and gold in their colours, no tap · the account's answer
  comes later → the level line comes · the row is read as a button, the level line as a text · 360 wide at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — The Home card

- **Layer:** presentation (widget)
- **Goal:** every card of `M3-08-Blocks` «كارت النقاط» (L1, L2, L4, L7, P2).
- **Touch:** `lib/features/home/presentation/widgets/home_points_card.dart` (`firstTime` and its private chip go) · `lib/features/home/presentation/widgets/home_skeleton.dart` (its gray card is shared) ·
  `lib/features/wallet/presentation/widgets/points_card.dart` (only to open the parts Home needs, the wallet looks the same) · ARB (the `homePoints…` texts of the empty card go) + the generated files · their tests
- **Do NOT touch:** `homePointsOf` · `tier_look.dart`, `tier_chip.dart` (used as they are) · the look of `HomeSkeleton`
- **Done when:** tests: far, near, gold, new account, under the minimum, expiry, its last day, paused, each with its words, bar and colour · guest with a gift of 15, of 20, and of 0 → the text of today · the whole card
  is one button with the words of P2 · a tap → its callback once · the gray card · the tests of the wallet card pass unchanged · 360 wide at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — The card on Home

- **Layer:** presentation (widget + page)
- **Goal:** the right card, or none, from the live account (L1, L3-L7).
- **Touch:** create `lib/features/home/presentation/widgets/home_points_block.dart` · `lib/features/home/presentation/pages/home_page.dart` (it takes the place of `_PointsCard`) · their tests
- **Do NOT touch:** `HomeBloc` · the other blocks · `PointsBloc`
- **Done when:** tests with mocked blocs: guest, session not known, no phone yet → the guest card · waiting with a balance in the copy → gray, without → nothing · ready → its card · balance 0, failed, no config → nothing and
  no gap · 0 → 13 ج.م → the card comes · back to the front the next day → the line follows the day · signed out → the guest card, nothing of the last account · a tap → `onOpenWallet` · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — The switch after an order

- **Layer:** presentation (listener)
- **Goal:** the balance is not used in the next order without asking (L17-L19).
- **Touch:** `lib/features/checkout/presentation/sent_order_listener.dart` (the cart emptied by the order → `CartBalanceToggled(false)`) · its test · `cart_page_bloc_test.dart`
- **Do NOT touch:** `CartBloc`, `OrderSendBloc` · `CartPageBloc` (the event is there already)
- **Done when:** tests: an order that emptied the cart → off, 0 calls, then a new item → a bill with no balance · the order arrived over another cart → its switch stays · emptied by hand → stays · off already → nothing changes · the
  order that was sent keeps its balance · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — Where a push goes

- **Layer:** domain
- **Goal:** a push is about an order or about the balance (L14).
- **Touch:** create `lib/features/notifications/domain/entities/push_target.dart` · `lib/features/notifications/domain/utils/push_open.dart` (`pushTargetOf`) · their tests
- **Do NOT touch:** the data source and the repository of the taps
- **Done when:** tests: `{ type: 'balance' }` → the wallet, also with an `orderId` in it · every case of `orders/12` task 04 → the same order, or null · an unknown type with no order → null · analyze clean · no
  `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — The tap opens the wallet

- **Layer:** presentation (bloc + listener)
- **Goal:** the wallet at the right moment, or not at all (L14).
- **Touch:** `lib/features/notifications/presentation/bloc/push_open_{bloc,state}.dart` (`PushOpenPending(target)`) · `lib/features/notifications/presentation/push_open_listener.dart` · delete what is left of
  `pushOpenOrderIdOf` · their tests
- **Do NOT touch:** the rules of when a tap is dropped · `PushTokenBloc`
- **Done when:** tests with a test router: a balance tap on the menu page → the wallet over it, back → the menu · cold start → splash → Home → the wallet over Home · a guest, no phone yet, maintenance → nothing · the wallet on top →
  nothing new · an order tap, then a balance tap → the last · every test of `orders/12` task 07 passes · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 10 — The channel «رصيد النقاط»

- **Layer:** wiring (native)
- **Goal:** the customer can mute this push alone (L16).
- **Touch:** `android/app/src/main/kotlin/com/hika/app/MainActivity.kt` (the second channel, with the id that `functions/` of wallet/02 sends) · `android/app/src/main/res/values/strings.xml` (the two texts)
- **Do NOT touch:** the channel `orders` and its texts · `AndroidManifest.xml`
- **Done when:** `flutter build apk --flavor dev -t lib/main_dev.dart --debug` builds · the id is the same in both places (written in `Result:`) · no tashkeel, no punctuation · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 11 — Wiring

- **Layer:** wiring
- **Goal:** all the ways to the wallet with the real router and account.
- **Touch:** `lib/core/router/app_router.dart` (`onOpenWallet` of the order page) · `test/core/router/app_router_test.dart` · `test/app_test.dart`
- **Do NOT touch:** the blocs · the routes
- **Done when:** tests with the real router: guest card → sign in → phone step → the gift snackbar over Home, then the card · Home card → the wallet, back → Home · an order delivered with its page open → the points row, and
  the level line once the account says it → the wallet, back → the order · an order that used the balance → no card at 0, the switch off · another account → its own card · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 12 — Phone run

- **Layer:** check
- **Goal:** the gift, the card, the order and the push for real on `hika-dev`.
- **Before:** the user's test account through `seed:test-user` with `--balance 17 --spent 24900` · a second Google account and a number that never had a gift · the push part starts before 6:00 م
- **Steps (check list for the user, one step at a time):** a guest → «أنشئ حسابك واحصل على 15 ج.م هدية» → the second account and the new number → the snackbar with 15 ج.م, then the card «هديتك جاهزة لأول طلب» → the wallet ·
  Build deletes the docs of that account and leaves the mark of its number → the same number again → «حسابك جاهز», no card · the first account: near silver on Home · an order with the switch on → the card goes, the next
  cart has the switch off · «تم التوصيل» in the orders group with the order page open → «أضيفت», «مستواك الآن فضي», a tap → the wallet · Home → the silver card · `--balance 9` → «باقي 6 ج.م» · points paused on `hika-dev` → the
  gray line, then back · `--balance 17 --ends-in 0` → «اليوم», then `--ends-in 5` → the orange line · 6:00 م with the app closed → the push → a tap → the wallet · Build deletes the mark of the day inside the same hour → it comes
  again with the app in the background → a tap → the wallet over the open page · Android settings → two channels · an order push still opens its order · answers held (the proxy of `app_shell/05` task 17) → the gray card, then the
  card · 130 % font · TalkBack on the card and the points row
- **Done when:** the user says «تمام» or names a difference (a new task) · points are not paused
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → … → 11 → `@code-reviewer` opus → PR → 12 (phone run) → «تمام» → merge. No `hika-dev` deploy (no backend change). 12 tasks (breakdown said 9: the push and the order rows are split by layer).
After the merge E9 is done.

**For E10:** the account page opens `AppRoutes.wallet` · with a balance of 0 it is the only way in, since Home has no card then · the deletion of an account leaves the mark of the gift, so L8 says «حسابك جاهز» the next time ·
the switch that stops the expiry push. **For E11:** the points rows of the notifications list open the wallet through `PushTarget` too · the channel is Android only, iOS has none.
