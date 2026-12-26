# E9 wallet · Design review

_Started 2026-12-24. Step 1 of E9: agree design changes here → Claude Design prompt → re-pull → breakdown._

Scope: `M7-25-Wallet` (10 variants: wallet, full, history, first, maxtier, paused, loading, loadmore, offline, error) · the Home points
card (`M1-Loyalty` short version, `M3-08-Home`, `M3-08-Blocks`, `Loyalty-Tiers`) · the points line on the delivered order
(`M6-20-Track` delivered) · `M5-19-Confirm` points line (already built, checked only).
Skipped: `M2-GS-Loyalty` (obsolete, cart review K1) · the full loyalty card of `M7-26-Account` and `M7-29-Delete` (E10) · the points
pushes of `M3-10-Notifs` (in-app list is E11).
Local pages = artifact version `1797904111-a697` (compared by content 2026-12-24, no change). Not rendered: the runtime `support.js` is
only in the artifact; the layout was read from the page source.
Input: overview L42, roadmap E9, cart breakdown D3 (balance and `config/loyalty` built in E5), checkout_payment A9 (points written in the
order, balance taken at the order), orders breakdown «Moved out of E8», menu 08-home K3 (the Home card opens nothing until E9).

---

## Current design

- **Card:** medal 52 · «نقاطك» + tier chip · «340 نقطة =» and «17 ج.م» big in green · progress bar to the next tier (80 %) ·
  «تبقى 5,000 ج.م للوصول إلى المستوى الفضي»
- Green line «الرصيد جاهز للاستخدام في طلبك القادم» · orange alert «تنتهي صلاحية 5 ج.م يوم 25 أكتوبر» with «تصفح القائمة»
- **«مستويات هيكا»:** 3 rows (bronze up to 24,999 · 3 % · silver from 25,000 · 4 % · gold from 50,000 · 5 %), the current one with a
  border and «مستواك الحالي», the next one with «تبقى 5,000 ج.م»
- **«كيف يعمل»:** 5 fixed rules (3 % in bronze · 20 points = 1 ج.م · added after delivery · usable from 15 ج.م · valid 90 days)
- **«السجل»:** by month · rows: refund from a cancelled order (+ ج.م) · used in an order (− ج.م) · earned from an order (+ points, ج.م
  under it) · gift from Hika (+ ج.م) · expired (− ج.م) · `history` adds a row «مستواك الآن فضي»
- **States:** first (0 points, «تبدأ نقاطك مع أول طلب», empty history with «تصفح القائمة») · maxtier (gold, «هذا أعلى مستوى», no history) ·
  paused («كسب النقاط متوقف حاليا يمكن استخدام الرصيد الحالي كالمعتاد», no history) · loading · loadmore · offline (last saved copy) ·
  error with retry

## Research (2026-12-24)

### Checked sources (page opened)

| Finding | Source | Type |
|---|---|---|
| Effort rises as the goal gets near (about 20 % less time between buys from first to last stamp) · people who never get close do not speed up · show progress often | [Kivetz, Urminsky, Zheng 2006](https://www.chicagobooth.edu/review/going-goal) | peer-reviewed (review article) |
| Far from a goal, showing what was already done motivates more · near it, showing what is left does | [Koo, Fishbach 2012](https://www.eurekalert.org/news-releases/791944) | peer-reviewed (press release) |
| Bigger units feel like more progress: 800 of 1,000 points feels far ahead of 200, 80 of 100 vs 20 does not | [Bagchi, Li 2011](https://www.eurekalert.org/news-releases/612316) | peer-reviewed (press release) |
| Three levels satisfy more than two, even people with no status · a bigger middle tier makes the top one feel less special | [Drèze, Nunes 2009](https://faculty.wharton.upenn.edu/wp-content/uploads/2012/04/Feeling-Superior-final-8-20-08.pdf) | peer-reviewed |
| Losing a tier hurts more than gaining one helps: after demotion revenue −17.9 %, transactions −21.5 %, below people who never had status | [Wagner, Hennig-Thurau, Rudolph 2009](https://www.marketingcenter.de/sites/mcm/files/downloads/research/lmm/literature/wagner_et._al_2009_jm_does_customer_demotation_jeopardize_loyalty.pdf) | peer-reviewed |
| Expiry raises buying only for customers who can adapt (heavy, flexible) | [Breugelmans, Liu-Thompkins 2017](https://ideas.repec.org/a/kap/mktlet/v28y2017i4d10.1007_s11002-017-9438-1.html) | peer-reviewed (abstract) |
| Without knowing what points are worth, users join less (Essential) | [Baymard #2946](https://baymard.com/guidelines/2946-the-value-of-loyalty-points) | tested UX |
| Users want to see how points were earned and used · a tester could not tell which order gave which points · Starbucks' list of transactions worked | [Baymard #3141](https://baymard.com/guidelines/3141-showing-a-history-of-users-points-earning-and-redemption) | tested UX |
| Dining: 46 % joined, 25 % redeem often · non-members say they «don't spend enough» (39 %), only 6 % do not understand | [TPG / YouGov 2026](https://thepointsguy.com/state-of-loyalty-2026) | survey, US |
| The 4th visit is the habit point (95 % come back after it) | [Paytronix 2026](https://www.restaurantdive.com/news/paytronix-2026-loyalty-report-points-based-ai-innovation/816729) | vendor report |
| Starbucks: levels by Stars in 12 months, a level that is not kept drops · Green Stars expire after 6 months, Gold and Reserve never · two counters: level and spendable · oldest used first · expiry dates in the app | [Starbucks 2026 press](https://investor.starbucks.com/news/financial-releases/news-details/2026/Starbucks-Unveils-Reimagined-Loyalty-Program-to-Deliver-More-Meaningful-Value-Personalization-and-Engagement-for-Members/default.aspx), [terms](https://www.starbucks.com/rewards/terms-coming-soon/) | press, terms |
| Papa Johns: every 20 points turn into Papa Dough money by themselves · valid 6 months from the last earn or use (UK) · a tracker to the next reward and a full register of point activity · base points never expire, bonus points can | [Papa Johns CA FAQ](https://www.papajohns.ca/papa-rewards-faqs.html), [MSE 2026](https://www.moneysavingexpert.com/news/2026/09/papajohns-rewards-change/) | help page, press |
| Chipotle: a progress bar to the next reward replaced the static balance, all rewards in one place, «tucked away» before | [Restaurant Dive](https://www.restaurantdive.com/news/chipotles-loyalty-relaunch-customer-behavior/817929/) | press |
| McDonald's: points expire on the 1st of the month after 6 months · rewards picked from a catalogue · no tiers | [TPG](https://thepointsguy.com/loyalty-programs/mymcdonalds-rewards/) | review |
| Uber Cash (Egypt page): applied first by itself · money added never expires, promo credit can | [Uber](https://www.uber.com/en-EG/ride/how-it-works/uber-cash/) | help page |
| Kudu: members join at sign up, 10 points per SAR on delivery | [App Store](https://apps.apple.com/us/app/kudu-restaurant-saudi-arabia/id1338917203) | store listing |

### Seen in search results only (page not opened)

- Subway MVP: levels by spend in a calendar year, the cash must be used within 90 days · Taco Bell: points expire 6 months after the month
  earned · Domino's: 180 days with no order
- talabat: each credit's expiry in a «statement», compensation credit 14 days with an email before · a complaint asks for an «expiring
  next month» view · Deliveroo: credit applied by itself, its expiry listed under Account
- Dunkin' moved to a fixed 12 months in 2025, a customer lost 260 $ of rewards (news) · Buffalo Burger reviews complain about points
  that cannot be used
- Nunes, Drèze 2006 (endowed progress, car wash) · Chun, Hamilton 2024: a fixed points to money rate is redeemed more · New York asks for
  notice before expiry, Ontario bans expiry by time alone

### Not found

Talabat, McDonald's, KFC, Deliveroo, Careem help pages refused the fetch (403). No loyalty in Mo'men, Cook Door, Pizza King, Dushka,
Shawarma Reem, Noon Food. No study on the lead time of an expiry alert, or on expiry per earning vs the whole balance. No study on
single-branch restaurants. Egypt law 181/2018: no clause on points found.

### Hika vs the apps

- **Ahead:** money value always next to the points (Baymard) · tiers never drop (Wagner) · the rules on the screen · every earning names
  its order · paused, first time and offline drawn
- **Behind:** the only goal shown is a tier about 60 orders away (Kivetz, Koo) · the history mixes points and pounds · «كيف يعمل» says
  3 % for everyone · no history in maxtier and paused · who gives «هدية من هيكا», with no admin panel

## Points (discussed one by one)

| # | Point | My pick | Decision |
|---|---|---|---|
| **25 wallet** | | | |
| W1 | **Points or pounds**: the balance is whole pounds, so points are always the balance × 20 · the cart, checkout, confirm and Home already say «260 نقطة بقيمة 13 ج.م» | keep both, pounds big, points second (as now) | ✓ (a), as now: pounds big in green, points next to them · no change in cart, checkout, confirm, Home (user, 2026-12-24) |
| W2 | **History units**: earnings in points, all other rows in pounds | pounds on every row, points small under an earning | ✓ (a): «من الطلب #1024 · +13 ج.م» with «260 نقطة» small under it · only earnings carry points · + in green, used in the text color, expired gray · no running balance (user, 2026-12-24) |
| W3 | **The goal on the card**: a tier ~60 orders away | far: what was done · near the tier: what is left | ✓ (c): far «طلبت من هيكا بـ 1,200 ج.م», the bar shows what was done · last 20 % before a tier (from 20,000 for silver, 45,000 for gold) «تبقى 5,000 ج.م للوصول إلى المستوى الفضي» · balance under the minimum «باقي 6 ج.م وتقدر تستخدم رصيدك», at the minimum the green «الرصيد جاهز» line · same on the Home card (H1) · «مستويات هيكا» keeps «تبقى X» on the next tier (user, 2026-12-24) |
| W4 | **«Never drops»** is not said anywhere | one line under the tiers | (c): not written anywhere (user, 2026-12-24) |
| W5 | **How the balance expires**: 90 days per earning, oldest used first | 90 days from the last delivered order | ✓ (b): every delivered order moves the whole balance to 90 days later · one date, one alert, one field on the server · no batches · changes overview L42 «balance expires 90 days» per earning (user, 2026-12-24) |
| W6 | **The expiry alert**: where and when | push 10 days before + wallet + Home | ✓ (b): one push 10 days before the end, at 6:00 م, «رصيدك 25 ج.م ينتهي يوم 30 ديسمبر اطلب قبلها», opens the wallet · the orange alert in the wallet and an orange line on the Home card (in place of the goal line) in the same 10 days · a new order renews it (W5) and the alert goes · one daily job reads only the customers whose date ends (user, 2026-12-24) |
| W7 | **«هدية من هيكا»**: who gives it, no admin panel | a bot button for the admin | (a): no gift in v1 · the row goes from the history · back with the admin panel (user, 2026-12-24) |
| W8 | **«كيف يعمل» for every tier**: the 3 % is fixed, «من قيمته» reads as with the delivery | the customer's own rate | ✓ (a): «كل طلب يمنحك 5% من قيمة الأصناف نقاطا» with the customer's rate · **a higher tier gives a higher rate only (3 / 4 / 5 %), no other perk** (user) · no text hints at other perks: «ومميزاته شغالة على كل طلب» becomes «5% على كل طلب» (user, 2026-12-24) |
| W9 | **No history in maxtier and paused** | history in every state that has data | ✓ (a): history in every state with rows (maxtier, paused, offline) · only «first» has none, with its empty look (user, 2026-12-24) |
| W10 | **Welcome gift** (new, user): no gift anywhere today, the signup snackbar says «تبدأ نقاطك مع أول طلب» | a gift when the phone is saved | ✓ 15 ج.م (300 points), test value from `config/loyalty` · given once, when the phone is saved (`completeProfile`, the phone is unique) · history row «هدية الترحيب +15 ج.م» · 90 days from the gift, then W5 · signup snackbar «حسابك جاهز ومعاك 15 ج.م هدية في رصيدك» · the Home «first time» card goes · the guest card says «اعمل حساب وخد 15 ج.م هدية» (texts set in the breakdown) (user, 2026-12-25) |
| **Home and order** | | | |
| H1 | **Home card**: real tiers, the tap opens the wallet (K3), one line under the bar for several messages | one line by priority | ✓ (a): the whole card opens the wallet, with «›» · one line: expiry (orange, W6) → paused (gray «كسب النقاط متوقف حاليا») → under the minimum → the tier goal (W3) · no extra read, all in `users/{uid}` · **balance 0 → no points card on Home** (user, 2026-12-25) |
| H2 | **Delivered order**: «أضيفت 260 نقطة بقيمة 13 ج.م» · paused or cancelled · a tier reached says nothing | the line + a tier line once | ✓ (b): «أضيفت 260 نقطة بقيمة 13 ج.م» › opens the wallet · on the one order that moved the tier also «مستواك الآن فضي 4% على كل طلب» in the tier color · no line for cancelled, paused at order time or 0 ج.م · the server adds the points written in the order (E7 A9) · no new push (user, 2026-12-25) |

## Older decisions to apply (no discussion)

- Copy: no tashkeel, no punctuation (exceptions: ج.م, numbers, times, #1024) · «تبقى», «نقاطا», «بدءا», «صالحا», «يوما», «حاليا»,
  «تعذر», «جار» · no «؟» in «كيف يعمل» · no «·» or «.» in the texts
- Points rounded down to the whole pound: «+260 نقطة» «13 ج.م», not 267 / 13.35 · no 7.5 ج.م (cart K2)
- Points paused: the points line hides, the balance stays usable (cart Q4) · `M2-GS-*` obsolete (cart K1)

## Needed from the user

| What | Before |
|---|---|
| **Loyalty numbers task, user + Claude, before the deploy:** a setup the restaurant does not lose on, then the owner sets it. Every number comes from `config/loyalty`, never from the code: points per pound, tier limits and rates, minimum use, expiry days, welcome gift. Today's numbers are test values (user, 2026-12-25) | E11 release, before prod |

## Decisions in short (user, 2026-12-24 to 2026-12-25)

Pounds big, points second, everywhere (W1, W2) · the card shows what was done far from a tier and what is left near it, the balance
under the minimum says what is left (W3) · «never drops» is not written (W4) · the balance ends 90 days after the last delivered order
(W5) · one push 10 days before, at 6:00 م (W6) · no restaurant gift in v1 (W7) · a tier gives a higher rate only (W8) · history in every
state with rows (W9) · a 15 ج.م welcome gift when the phone is saved (W10) · Home card: one line by priority, no card with a 0 balance
(H1) · the order that moves a tier says it (H2) · every number from `config/loyalty`, set with the restaurant before the deploy.

### Claude Design prompt · M7-25 v2

```
Update the wallet screen 25 (M7-25-Wallet and all its variants), the points card (M1-Loyalty short version and the guest card, Loyalty-Tiers), the Home points card (M3-08-Home, M3-08-Blocks, M3-08-New), the delivered order (M6-20-Track) and the phone done snackbar (M2-08-Phone-Done). Do not change any other screen. Keep the look, colors, spacing and components as they are, only change what is written here.

Copy rule for every text: no tashkeel and no punctuation (no ، . ؟ ! : « » ( ) ·). Allowed: ج.م, numbers like 5,000 and 13, dates, #1024, and the sign = in «340 نقطة = 17 ج.م». Points are always rounded down to the whole pound: 445 ج.م at 3% gives 13 ج.م = 260 points, never 267 or 13.35. No 7.5 ج.م anywhere.

Rules behind the samples: a tier only gives a higher rate (bronze 3%, silver 4%, gold 5%), nothing else. The balance stays valid 90 days after the last delivered order; every delivered order renews the whole balance. A new account gets a welcome gift of 15 ج.م (300 points) when the phone is saved. There is no other gift from the restaurant.

1. Wallet card (M7-25, every variant with a card)
- Keep «نقاطك», the tier chip, «340 نقطة =» and the money big in green, the bar.
- The line under the bar depends on how far the next tier is:
  - Far (less than 80% of the way): what was done, «طلبت من هيكا بـ 1,200 ج.م». The bar shows that part (5%).
  - Near (the last 20%, from 20,000 for silver and 45,000 for gold): what is left, «تبقى 4,000 ج.م للوصول إلى المستوى الفضي».
  - Gold: «هذا أعلى مستوى 5% على كل طلب», full bar.
- Under the card, one line about the balance: 15 ج.م or more, the green «الرصيد جاهز للاستخدام في طلبك القادم» as now. Under 15 ج.م, in the same place and style but in the secondary text color: «باقي 6 ج.م وتقدر تستخدم رصيدك».

2. Alerts under the card (M7-25)
- Expiry, the orange alert as now, for the whole balance: «ينتهي رصيدك 17 ج.م يوم 20 يناير اطلب قبلها» with the button «تصفح القائمة».
- Paused, the existing alert with the text «كسب النقاط متوقف حاليا ويمكنك استخدام رصيدك كالمعتاد».

3. «مستويات هيكا» (M7-25)
- Rows as now: «حتى 24,999 ج.م 3% من كل طلب», «من 25,000 ج.م 4% من كل طلب», «من 50,000 ج.م 5% من كل طلب». Keep «مستواك الحالي» and «تبقى ... ج.م» on the next tier.

4. «كيف يعمل» (M7-25), title without «؟». Five rules, the first one uses the customer's own rate:
- «كل طلب يمنحك 3% من قيمة الأصناف نقاطا» (4% for a silver customer, 5% for gold)
- «كل 20 نقطة = 1 ج.م من الرصيد»
- «تضاف النقاط بعد توصيل الطلب»
- «يستخدم الرصيد بدءا من 15 ج.م في أي طلب»
- «يبقى رصيدك صالحا 90 يوما من آخر طلب»

5. «السجل» (M7-25)
- Every row shows its amount in ج.م as the big number: + in green, − in the text color, an expired balance in gray. Only a row that earned points also shows the points, small, under the amount («260 نقطة»).
- Remove «هدية من هيكا» everywhere.
- Main frame samples, newest first:
  - أكتوبر 2026: «مسترد من الطلب الملغي #1031» 24 أكتوبر +17 ج.م · «في الطلب #1031» 24 أكتوبر −17 ج.م · «من الطلب #1024» 22 أكتوبر +13 ج.م with 260 نقطة
  - سبتمبر 2026: «من الطلب #0981» 12 سبتمبر +4 ج.م with 80 نقطة · «في الطلب #0981» 12 سبتمبر −15 ج.م · «هدية الترحيب» 1 سبتمبر +15 ج.م (gift icon, green)
- The «history» variant (a silver customer) also shows the tier row «مستواك الآن فضي» and one expired row «انتهت صلاحية الرصيد» −12 ج.م after a gap of more than 90 days.
- History shows in every variant that has rows: the main one, full, history, maxtier, paused, offline, loadmore.

6. Variants (M7-25)
- Main frame: a bronze customer far from silver, 340 نقطة = 17 ج.م, «طلبت من هيكا بـ 1,200 ج.م», the expiry alert.
- New variant «near» (M7-25-Near): bronze, 21,000 spent, «تبقى 4,000 ج.م للوصول إلى المستوى الفضي», balance 9 ج.م with «باقي 6 ج.م وتقدر تستخدم رصيدك», no alert.
- «first» becomes the new account with the welcome gift: 300 نقطة = 15 ج.م, «طلبت من هيكا بـ 0 ج.م» is not shown, the line under the bar says «هديتك جاهزة لأول طلب», the green «الرصيد جاهز» line, history with one row «هدية الترحيب» +15 ج.م.
- maxtier: gold, «هذا أعلى مستوى 5% على كل طلب», the first rule says 5%, with history.
- paused: the paused alert, with history.
- Keep loading, loadmore, offline (with history), error.

7. Points card on Home (M1-Loyalty short version, M3-08-Home, M3-08-Blocks, M3-08-New)
- The whole card opens the wallet: add a chevron «›» at its end.
- One line under the bar, the first that applies: expiry in orange «ينتهي رصيدك 17 ج.م يوم 20 يناير» → paused in gray «كسب النقاط متوقف حاليا» → under 15 ج.م «باقي 6 ج.م وتقدر تستخدم رصيدك» → the tier line of the wallet card (far, near or gold) → for a new account with no order yet «هديتك جاهزة لأول طلب».
- With a balance of 0 ج.م there is no card on Home: note it in M3-08-Blocks, and remove the «first time 0 نقطة» card everywhere.
- Guest card text «أنشئ حسابك واحصل على 15 ج.م هدية» with the secondary button «إنشاء حساب».
- M3-08-New shows the new account card (15 ج.م, «هديتك جاهزة لأول طلب»). M3-08-Blocks shows every variant: guest, new account, far, near, gold, under 15, expiry, paused.
- Loyalty-Tiers: same texts as above, the gold card says «هذا أعلى مستوى 5% على كل طلب» (no «مميزاته»).

8. Delivered order (M6-20-Track, the delivered variant)
- Under the bill keep «أضيفت 260 نقطة بقيمة 13 ج.م» and make it a row that opens the wallet, with a chevron.
- New variant M6-20-DeliveredTier: the same order when it moved the customer to the next tier. Under the points row add «مستواك الآن فضي 4% على كل طلب» with the silver medal and the silver tier color.

9. M2-08-Phone-Done: the snackbar says «حسابك جاهز وفي رصيدك 15 ج.م هدية».
```

## Change (user, 2026-12-26)

The balance stays **30 days**, not 90 (W5, W10 and every text above): from the last delivered order, the gift from its day. The push and the
alerts come **5 days** before, not 10 (W6). The numbers come from the config, so the pages keep their samples.

## Re-pull (2026-12-25)

Artifact version `1798159271-0586`: 11 pages changed, 2 new (`M7-25-Near`, `M6-20-DeliveredTier`). Checked from the page source.

- ✓ wallet: pounds big, points small under earnings only · far / near / gold lines · «باقي 6 ج.م وتقدر تستخدم رصيدك» · whole balance expiry
  «ينتهي رصيدك 17 ج.م يوم 20 يناير اطلب قبلها» · paused alert · the customer's rate in «كيف يعمل» (3 / 4 / 5 %) · «يبقى رصيدك صالحا 90 يوما من
  آخر طلب» · no «هدية من هيكا» · «هدية الترحيب» +15 · history in every state with rows · tier row and one expired row in `history` ·
  samples rounded and adding up · no tashkeel, no punctuation
- ✓ Home card and `M1-Loyalty`: chevron, one line by priority (written in `M3-08-Blocks`), no card at 0 ج.م, new account «هديتك جاهزة لأول طلب»,
  guest «أنشئ حسابك واحصل على 15 ج.م هدية» · `Loyalty-Tiers` «هذا أعلى مستوى 5% على كل طلب»
- ✓ `M2-08-Phone-Done` «حسابك جاهز وفي رصيدك 15 ج.م هدية» · ✓ `M6-20-DeliveredTier` «مستواك الآن فضي 4% على كل طلب» under the points row
- Nit: `first` shows «هديتك جاهزة لأول طلب» and the green «الرصيد جاهز» line, saying the same twice (as the prompt asked) · Home writes
  «300 نقطة تساوي» and the wallet «300 نقطة =» (as before)
- **Outside E9, by the user in Claude Design:** the top status card of the order page (title, the time range «9:30 – 9:50 م الوصول
  المتوقع», «تم تحديث الوقت», the scheduled day, the pickup time) is gone from every `M6-20-Track` variant. Page 20 now starts with «طلب
  #1024» and the stages. Affects E8 review A2, A3, A5 and plans orders/06 (and the late / delayed texts of 03, 04). Build has not reached E8
  → ✓ the user: no time on the page at all, recorded as A25 in `docs/plan/orders/00-design-review.md` (2026-12-25)
