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
| W1 | **Points or pounds**: the balance is whole pounds, so points are always the balance × 20 · the cart, checkout, confirm and Home already say «260 نقطة بقيمة 13 ج.م» | keep both, pounds big, points second (as now) | |
| W2 | **History units**: earnings in points, all other rows in pounds | pounds on every row, points small under an earning | |
| W3 | **The goal on the card**: a tier ~60 orders away | far: what was done · near the tier: what is left | |
| W4 | **«Never drops»** is not said anywhere | one line under the tiers | |
| W5 | **How the balance expires**: 90 days per earning | | |
| W6 | **The expiry alert**: where and when | | |
| W7 | **«هدية من هيكا»**: who gives it | | |
| W8 | **«كيف يعمل» for every tier**: the 3 % is fixed | the customer's own rate | |
| W9 | **No history in maxtier and paused** | history in every state that has data | |
| **Home and order** | | | |
| H1 | **Home card**: real tiers, the tap opens the wallet (K3) | | |
| H2 | **Delivered order**: «أضيفت 260 نقطة بقيمة 13 ج.م» · paused or cancelled | | |

## Older decisions to apply (no discussion)

- Copy: no tashkeel, no punctuation (exceptions: ج.م, numbers, times, #1024) · «تبقى», «نقاطا», «بدءا», «صالحا», «يوما», «حاليا»,
  «تعذر», «جار» · no «؟» in «كيف يعمل» · no «·» or «.» in the texts
- Points rounded down to the whole pound: «+260 نقطة» «13 ج.م», not 267 / 13.35 · no 7.5 ج.م (cart K2)
- Points paused: the points line hides, the balance stays usable (cart Q4) · `M2-GS-*` obsolete (cart K1)

## Needed from the user

| What | Before |
|---|---|
| Real tier limits, rates, points per pound, minimum use and expiry days from the restaurant (test values until then) | E11 release |
