# Orders / 09 — Orders list

_Status: **approved** · 2026-12-23 · P1-P5 = (a), P6 texts as listed · assumptions M1-M24 confirmed (user) · changed 2026-12-25: a scheduled card shows
its slot (M7, user) · changed 2026-12-26: a weak connection, M15, M16 (W7 of `app_shell/00-weak-connection.md`)._

- **Goal:** the «طلباتي» tab: one list with «الحالية» from the running stream and «السابقة» 10 at a time, each card with its status, its
  items, its day and total, and the one button that fits (track, upload the receipt, rate). A tap opens the order page with no new read.
- **Branch:** `feat/orders-list` (from `develop`)
- **API:** Firestore `orders` through 05 (`WatchMyOrders` in `MyOrdersBloc` of 06, `LoadPastOrders`) · no callable · menu pictures from
  the order lines (`imageUrl`, written by E7 02), cached on the phone by `HikaNetworkImage`
- **Design:** `M6-22-Orders` variants `list` `past` `loadmore` `waiting` `none` `loading` `refresh` `offline` `error` · guest →
  `M2-07-Auth-Orders` (built in E3) · `M6-00-States`, `HO-00-Decisions` module 6
- **Out of scope:** «إعادة الطلب» on the cards and its action (10, as 07 P1) · the dot on the tab and its rules (11, M22) · the Home
  cards (11) · the push and its tap (12) · any `functions/` or Rules change · new packages (none needed)
- **Decision points for the user:** resolved (P1-P6)
- **Starts after:** orders/08 is merged in `develop` (07 brings the rating rules, 08 the rejected route) · orders/01-04 on `hika-dev`
  for the phone run

## Decisions (user, 2026-12-23: P1-P5 = (a), P6 texts as listed)

- **P1 The pictures on a card.** Each card draws up to 3 round pictures of its items (the design: a pizza, a crepe, and a word for an
  item with no picture). 05 does not read the line pictures (K1: «the order page draws none»), but the server stores `imageUrl` on
  every line (E7 02).
  Example: order 1003 of 5 أكتوبر had «بيتزا بسطرمة». Today the restaurant took it off the menu.
  (a) the picture of the line, read from the order (05 reads one more field per line, nullable): the card shows what was ordered that
  day, also for an item that is gone, 0 reads · (b) today's menu picture by item id: no change to the order, but a gone item has no
  picture and the list needs the menu loaded · (c) no pictures, the names only: a change of the design. **My pick: (a)**
- **P2 «تحميل المزيد».** The review wrote «تحميل المزيد» (C1), the design draws a spinner «جار تحميل المزيد» at the end of the list
  (`loadmore`), no button.
  Example: Ahmed has 25 past orders. He scrolls «السابقة» to order 10.
  (a) as drawn: when the end comes into view the next 10 load by themselves, with the spinner row · (b) a button «تحميل المزيد» at the
  end, the next 10 only on a tap: an undrawn part. Both read 10 per page and only when the customer reaches the end. **My pick: (a)**
- **P3 «التقييم» after a rating from the order page.** A past card shows «التقييم» while the rating is open (review C). The past page
  is the server's copy; 07 P2 keeps a sent rating only for an order that ended while the app ran.
  Example: order 1019 was delivered yesterday. Ahmed opens «طلباتي», taps «التقييم», gives 4 stars on the order page, goes back: the
  card still says «التقييم», and a tap opens a page with 5 empty stars.
  (a) `MyOrdersBloc` keeps every rating sent in this session by order id, not only the ended ones, and the list and the order page
  apply it to their copy: 0 reads (one change to the 07 event) · (b) the list reads its first page again after a rating: 10 reads ·
  (c) leave it until the next refresh. **My pick: (a)**
- **P4 Opening a past order from the list.** 06 J20 reads a past order once (`GetOrder`) when its page opens; the breakdown counted 0
  reads from the list.
  Example: Ahmed opens 5 past orders one after the other to find the one with the shrimp pizza: 5 reads.
  (a) the card hands its order to the page (with the number in the `extra`), the page shows it at once with no read; the running
  stream still wins for a running order. The copy is the one of the list (read when the list loaded or refreshed) · (b) as 06:
  `GetOrder` on every open, 1 read, always fresh. **My pick: (a)**: a past order rarely changes (a refund collected later is the only
  case, and pull to refresh brings it)
- **P5 «السابقة» fails while an order runs.** The design draws the error as the whole page (`error`).
  Example: order 1024 is on the way. Ahmed opens «طلباتي» and the read of «السابقة» fails on the server.
  (a) «الحالية» with 1024 stays, and in place of «السابقة» the error block with the drawn words and «إعادة المحاولة» (the app's
  `InlineErrorBlock`) · (b) the full error page as drawn, 1024 only from Home. **My pick: (a)**. The full page stays for no running
  order
- **P6 Texts the design does not have.** **My pick:**

  | Case | Text |
  |---|---|
  | status on a card: `received` · scheduled (a slot while `received`) · `underReview` · `onTheWay` · `ready` · pickup handed over | «تم استلام الطلب» · «طلب مجدول» · «قيد المراجعة» · «في الطريق» · «جاهز للاستلام» · «تم الاستلام» |
  | status on a card, locked after 3 rejections (its button is «تتبع الطلب», the order page has the call, 08 N21) | «الرفع متوقف» |
  | day of a running card: yesterday · older (the time stays) | «أمس 9:05 م» · «20 أكتوبر 9:05 م» |
  | the day line of a scheduled card, its slot (M7) | «غدا بين 9:30 و 10:00 م» · «اليوم بين 6:15 و 6:45 م» · «الخميس 22 أكتوبر بين 6:15 و 6:45 م» |
  | day of a past card from another year | «24 أكتوبر 2025» |
  | the next 10 failed, row at the end | «تعذر تحميل المزيد» with «إعادة المحاولة» |
  | no connection and nothing saved on the phone (the app's `OfflineFullScreen`) | «اتصل بالإنترنت لعرض طلباتك» |
  | screen readers, a whole card | «طلب #1024 قيد التحضير اليوم 9:05 م 403 ج.م بيتزا ميكس لحوم وصاروخ فراخ وصوص رانش» |

## Assumptions (user confirmed, 2026-12-23)

**The list (review C1, C3)**
- M1 One scroll: the title «الحالية» and the running orders, then the title «السابقة» and the past ones. No running order → it starts
  with «السابقة». Running and no past → «الحالية» only. Neither, live → `none`: «طلبك الأول بانتظارك», «ستظهر هنا كل طلباتك ويمكن
  إعادة أي طلب بضغطة واحدة», «تصفح القائمة» → the menu tab
- M2 «الحالية» = `MyOrdersBloc.running` (06 J19), newest first by `createdAt`, no read of its own. Which card first on Home is 11 (E1)
- M3 «السابقة» = the pages of `LoadPastOrders` (05 K12) plus the orders that ended in this session (`MyOrdersBloc.ended`), one list
  newest first by `createdAt`, each id once. The ended copy wins over a page copy (it is the newest the app knows), and a rating sent
  in this session wins over both (P3). An ended id that could not be read (`unread`, 05 K9) is in neither part until a refresh
- M4 An order that ends while the list is open leaves «الحالية» and comes into «السابقة» at its place, with no read (05 P1 read it)

**A card (design `list`, `waiting`, `past`)**
- M5 Top: «طلب #1024» and the status chip. Running chips in the primary tint, delivered in the success tint, cancelled «ملغي» in the
  neutral one (as drawn); the words of the design and P6
- M6 The items: up to 3 round pictures of the order's lines, in the order of the lines, one per item (a second line of the same item
  adds none). A line with no picture shows the first word of its name in the round (drawn «كريب», «رانش»). Beside them one line of
  the item names joined with «و», each name once, cut with «…» when long. The names of the day of the order (05 K3)
- M7 Under them the day and the total: running «اليوم 9:05 م» (P6 for the others), past «24 أكتوبر» with no time; the day by the
  phone's calendar from `createdAt`. A scheduled card (a slot while `received`, chip «طلب مجدول») shows its slot in place of the day
  it was ordered: the day word of `orderDayOf` (E7 07) and `timeBetween` (user, 2026-12-25: the order page has no time, A25, and
  Home shows one order only). The other cards, a slot order after «بدء التحضير» too, keep `createdAt`. The total is `Order.total` (a by phone order after its fee: the new total, 05 K4)
- M8 One button, outlined, full width: running → «تتبع الطلب» · `awaitingReceipt` and `receiptRejected` attempts 1 and 2 → «رفع
  الإيصال» (secondary, not red, review C3) → `/transfer/:id` (08 N1) · locked → «تتبع الطلب» · delivered while `canRate` (no stars, 12
  hours from `stageAt.delivered`, 05) → «التقييم» → the order page, where the stars are (07) · any other past card → no button row
- M9 A tap anywhere else on the card opens the order page `/track/:id` (C3), with its order (P4)
- M10 The rating hours are counted when the list is built, with no ticker (06 J22): a list left open past them changes at its next
  build, and the server still refuses (04 H12)
- M11 Pure rule in the domain: `orderCardOf(order, now)` (chip, pictures, names, day kind, button) and `ordersListOf(...)` (M2, M3).
  The widgets only draw them

**Reads and states (A21, free tier)**
- M12 The first page is read when the tab opens for the first time for this account in this run of the app. Back to the tab later →
  the same list, no read. A tab built again by the shell keeps its bloc (one app-lifetime bloc, like `MyOrdersBloc`)
- M13 Pull to refresh (`HikaRefresh`, drawn `refresh`) reads the first page again and drops the pages after it; the running part
  needs no refresh (the stream). One refresh at a time (`droppable`)
- M14 P2 (a): the next page loads when the end of the list comes into view and the last page was full and live (05 K12). One at a
  time. The tap that finds nothing costs 1 read and ends the list
- M15 Loading (W7, 2026-12-26): the drawn skeleton (3 cards, «جار تحميل الطلبات» for screen readers) until the stream answered: 3 seconds at most, then the copy of the phone (05 K8). It never waits
  for the past orders:
  - running orders → «الحالية» shows at once, and under «السابقة» the skeleton cards until the first page answered, 10 seconds at most (05 K14)
  - no running order → the skeleton stays until the first page answered
  - `none` only when both answers are the server's
- M16 No network at all (W7, 2026-12-26: from `ConnectivityBloc`, not from `isLive`) → the copy at once with the drawn bar «لا
  يوجد اتصال بالإنترنت وهذه آخر نسخة محفوظة من طلباتك» (`OfflineBar`). A copy on a weak connection shows with no bar and no words (accepted by the user). A page from the copy never ends the list: at the end the
  failed row of P6. No network with nothing saved at all → `OfflineFullScreen` (P6), its button tries again. A network, no answer in 10 seconds and
  nothing saved → the weak screen of `app_shell/05` in the place where M17 puts the error
- M17 Errors: the first page fails with no running order → the drawn `error` page «تعذر تحميل الطلبات», «يمكن المحاولة مرة أخرى بعد
  لحظات», «إعادة المحاولة» · with running orders → P5 · the next page fails → the row of P6, the cards stay · the stream fails → the
  error of `MyOrdersBloc` (06), the past part stays
- M18 Sign out or another account: the list is dropped (no copy of another account's orders on screen), a new account reads its first
  page when the tab opens. A guest never gets here: the tab asks for an account (`M2-07-Auth-Orders`, built)

**The order page (P3, P4)**
- M19 `/track/:id` takes `extra` = the number and, from the list, the order. `OrderPageBloc` starts with that order as ready (no
  `GetOrder`); the running stream replaces it when it has the id (06 J20); a retry reads as before
- M20 The order page applies a rating sent in this session to a copy that has none (P3), so the page opened again from the list shows
  the stars

**Other**
- M21 Nothing here costs a server call: the list only reads
- M22 The dot on the tab stays out: its rules need the newest delivered order (05 K13) and the waiting transfer, both moved to the
  stream in 11 (breakdown 11 «the dot rules»). `hasActiveOrder` stays false until then
- M23 Every new text in `app_ar.arb` + `app_en.arb`, `flutter gen-l10n` in the task that uses it, no tashkeel, no punctuation
- M24 360 × 640 at 130 % font: no overflow, the chip never cuts the number, the names line cuts with «…», the buttons grow in height

## How it works

```
AuthBloc ─▶ OrdersListAccountListener ─▶ OrdersListBloc (app) ── LoadPastOrders(uid, after?) ─▶ pages · hasMore · isLive · more state
MyOrdersBloc (06) ─ running · ended · sentRatings (P3) ─┐
                                                        ▼
«طلباتي» tab ─▶ OrdersPage ─ ordersListOf(running, ended, pages, sentRatings) ─▶ «الحالية» · «السابقة»
                 each card: orderCardOf(order, now) ─▶ chip · pictures · names · day · total · button
                 tap ─▶ /track/:id (number, order) ─▶ OrderPageBloc starts ready (P4)
                 «رفع الإيصال» ─▶ /transfer/:id (08) · «التقييم» ─▶ /track/:id · end in view ─▶ next 10 · pull ─▶ first 10 again
```

## Shape

```
lib/features/orders/domain
  entities/order.dart            OrderLine + imageUrl? (P1)
  utils/order_card_view.dart     OrderCardView(number, chip: OrderChip, pictures: List<CardPicture>, names, day: CardDay, total,
                                 action: track | upload | rate | none) · CardPicture = PictureUrl(url) | PictureWord(word)
                                 CardDay = Today(at) | Yesterday(at) | OnDate(at, withTime, withYear) | Slot(day, from, to) ·
                                 orderCardOf(order, now)
  utils/orders_list_view.dart    OrdersListView(current, past) · ordersListOf(running, ended, pages, sentRatings)
lib/features/orders/data
  models/order_model.dart        reads `imageUrl` per line (blank → null)
lib/features/orders/presentation
  bloc/my_orders_{bloc,state}.dart        + sentRatings by id (P3)
  bloc/orders_list_{bloc,event,state}.dart  OrdersListAccountChanged(uid?) · OrdersListOpened · OrdersListRefreshed ·
                                            OrdersListMoreWanted · OrdersListRetried
                                            state: uid? · pages · hasMore · isLive · first: idle | loading | ready | failed(f: offline, weak, other) ·
                                            more: idle | loading | failed
  bloc/order_page_{bloc,event}.dart       OrderPageStarted + order? (P4) · a sent rating applied (M20)
  orders_list_account_listener.dart
  widgets/order_list_card.dart · order_card_pictures.dart · orders_list_skeleton.dart
  pages/orders_page.dart
```

## Server calls

Free limits: Firestore 50,000 reads a day. Pictures are files from Storage or the menu's address, cached on disk, not Firestore.

| Moment | Reads | Notes |
|---|---|---|
| «طلباتي» opens the first time in a run | 10 (1 when empty) | the running part is the stream (05), 0 more |
| back to the tab | 0 | M12 |
| pull to refresh | 10 | M13 |
| the next 10 | 10 · the last empty one 1 | only when the end comes into view (P2) |
| an order ends while the list is open | 0 more | 05 P1 read it |
| a card opens its order page | 0 | P4 (a) · (b) would be 1 |
| a rating sent, the list again | 0 | P3 (a) · (b) would be 10 |

A customer who opens «طلباتي» 3 times a day and looks at 2 past orders: 10 reads a day. Far under the limits.

---

## 01 — Line picture

- **Layer:** domain + data
- **Goal:** each order line gives its picture (P1).
- **Touch:** `lib/features/orders/domain/entities/order.dart` (`OrderLine.imageUrl`, nullable) · `lib/features/orders/data/models/
  order_model.dart` (reads `imageUrl` of item and meal lines, missing, null or blank → null) · `test/helpers/order_samples.dart` ·
  `order_test.dart`, `order_model_test.dart`
- **Do NOT touch:** the rest of `Order`, the cart line, the E7 readers of other fields
- **Done when:** tests: an item line and a meal line with a picture · null, blank and missing → null · not a string → `FormatException`
  · equality includes it · every 05-08 test of the order still passes · analyze clean · tests pass · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — Card rule

- **Layer:** domain (pure)
- **Goal:** what a card says and which button it has (M5-M8, M10, P6).
- **Touch:** create `lib/features/orders/domain/utils/order_card_view.dart` (`orderCardOf(order, now)`) · its test
- **Do NOT touch:** the entities, `orderDayOf`, `order_rules.dart` (its `canRate` is used as it is)
- **Done when:** tests: every status to its chip, scheduled, pickup handed over, locked · pictures: 3 lines with pictures, 4 lines → 3,
  the same item twice → once, a line with no picture → its first word, a meal line · names joined with «و», each once · day: today,
  yesterday, older with time, past with no time, past of another year,
  scheduled → its slot (today, tomorrow, another day, delayed → the moved slot), the same order `preparing` → `createdAt` · button: running → track, awaiting and rejected 1-2 → upload,
  locked → track, delivered open → rate, rated or 12 hours over → none, cancelled → none, delivered with no `stageAt.delivered` → none
  · analyze clean · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — List rule

- **Layer:** domain (pure)
- **Goal:** the two parts of the list from the stream, the ended orders, the pages and the sent ratings (M1-M4, P3).
- **Touch:** create `lib/features/orders/domain/utils/orders_list_view.dart` (`ordersListOf(...)`) · its test
- **Do NOT touch:** the use cases
- **Done when:** tests: running newest first · pages and ended merged newest first, an id in both once with the ended copy · a sent
  rating on a page copy and on an ended copy · a rating on an id that is not there → nothing · an order that left the running part and
  is in `ended` → only in past · empty parts · analyze clean · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — `MyOrdersBloc` keeps every sent rating

- **Layer:** presentation (bloc)
- **Goal:** a rating sent from any order page is known for the session, by id (P3 (a)).
- **Touch:** `lib/features/orders/presentation/bloc/my_orders_{bloc,state}.dart` (`MyOrdersOrderRated` also fills `sentRatings` for an
  id that is not in `ended`) · its test
- **Do NOT touch:** the stream, the event's callers (`OrderRatingListener` of 07)
- **Done when:** tests: an ended id → its copy has the rating as before (07 test unchanged) · a past id not in the stream → in
  `sentRatings` · a running id → in `sentRatings`, the running copy unchanged · a second rating for the same id (stars, then the
  comment) → the newest · another account → cleared · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — `OrdersListBloc`

- **Layer:** presentation (bloc)
- **Goal:** the past pages for one account: first, refresh, more, offline, failures (M12-M18).
- **Touch:** create `lib/features/orders/presentation/bloc/orders_list_{bloc,event,state}.dart` (`LoadPastOrders`) · its test
- **Do NOT touch:** `MyOrdersBloc`, the use case
- **Done when:** tests: opened → one read, a second open → none · refresh → the first page again, later pages dropped · more → `after`
  = the last order, appended, only after a full live page, one at a time (`droppable`) · the empty page → `hasMore` false · a page from
  the copy → `isLive` false and `hasMore` kept · first page fails → failed with its kind, retry reads once · more fails → `more` failed, the pages
  stay · another account → cleared, nothing read until opened · signed out → cleared · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — Order card

- **Layer:** presentation (widgets)
- **Goal:** one card of the design, from `OrderCardView` (M5-M9, P1, P6).
- **Touch:** create `lib/features/orders/presentation/widgets/order_list_card.dart` · `order_card_pictures.dart` (3 rounds, 40, overlap
  as drawn, `HikaNetworkImage` small, the word round) · ARB · their tests
- **Do NOT touch:** `HikaNetworkImage`, `HikaButton`
- **Done when:** tests: every chip word and its colour family · 1, 2 and 3 rounds, a word round, a picture that fails → the word round ·
  the names cut on one line · the day texts, the slot of a scheduled card · each button and its callback once, no row when none · a tap on the card → its callback
  once · read as one node with the P6 sentence, the button its own node · 360 wide at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — Orders page

- **Layer:** presentation (page)
- **Goal:** page 22 with every state of the design (M1, M13-M17, P2, P5).
- **Touch:** create `lib/features/orders/presentation/pages/orders_page.dart` · `widgets/orders_list_skeleton.dart` · ARB · their tests
- **Do NOT touch:** the blocs, `OfflineBar`, `HikaRefresh`, `state_views.dart`
- **Done when:** tests with mocked blocs: `list` · `past` (no running) · running only · `waiting` (upload and new picture cards) ·
  `none` and «تصفح القائمة» → the menu tab, not from a copy · `loading` until the stream answered · a running order while the past loads → its card at once, the skeleton under «السابقة» · `refresh` → one refresh event · `loadmore`: the end in view
  → one more event, the spinner row, the failed row and its retry · `offline` bar with no network only, none for a copy on a weak connection · nothing saved offline
  → the full screen · nothing saved on a weak connection → the weak screen · `error` page with no running order, the block under «الحالية» with one (P5) · an order ending moves to «السابقة»
  · taps go to `/track/:id` with the order, `/transfer/:id` · 360 × 640 at 130 %, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — The order page takes the list's order

- **Layer:** presentation (bloc + page)
- **Goal:** no read when a card opens its page, and the sent rating on the copy (P4, M19, M20).
- **Touch:** `lib/features/orders/presentation/bloc/order_page_{bloc,event}.dart` (`OrderPageStarted` + `order?`, the sent rating of
  the source applied) · `order_page_listener.dart` (gives the sent rating) · `pages/order_page.dart` (reads the `extra`) · their tests
- **Do NOT touch:** `MyOrdersBloc`, the parts of the page
- **Done when:** tests: started with an order → ready with no `GetOrder` · the stream has the id → the stream wins · started with no
  order → as 06 · a sent rating for this id on a copy with none → the copy gets it, the server's rating is never replaced · retry →
  one read · every 06-08 test of the bloc still passes · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — Wiring

- **Layer:** wiring
- **Goal:** the tab with the real router and the account (M12, M18, M19).
- **Touch:** create `lib/features/orders/presentation/orders_list_account_listener.dart` · `lib/app.dart` (`OrdersListBloc` and its
  listener) · `lib/core/di/injection.dart` (`OrdersListBloc` lazy singleton) · `lib/core/router/app_router.dart` (`/orders` opens
  `OrdersPage` in place of the placeholder; `/track/:id` reads the order in its `extra`) · their tests, `app_router_test.dart`,
  `injection_test.dart`
- **Do NOT touch:** the blocs, the other routes, the bottom nav
- **Done when:** tests with the real router: guest taps the tab → Auth with the orders reason, signs in → the list · the first open
  reads once, back to the tab reads nothing · a card → the order page with no read · a running card → the page follows the stream ·
  «رفع الإيصال» → page 18 or 21 · a 4 star rating on a past order page → back on the list, no «التقييم», open it again → the stars ·
  an order delivered while the list is open → in «السابقة» · sign out → the list is gone, another account → its own · analyze clean ·
  all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 10 — Phone run

- **Layer:** check
- **Goal:** the list with real orders on `hika-dev`.
- **Before:** orders/01-04 deployed on `hika-dev` · the test account with more than 10 past orders (delivered and cancelled, made in
  the phone runs before or by the user in the test group)
- **Steps (check list for the user):** as a guest tap «طلباتي» → the Auth page · sign in → the skeleton, then the list · a running cash
  order in «الحالية», its pictures and names, «اليوم» and the time · an order booked for tomorrow → «طلب مجدول» with
  its slot, not the time it was ordered · «تم التوصيل» in the orders group → it moves to «السابقة» with «التقييم» ·
  tap «التقييم» → 4 stars → back → the button is gone · a transfer waiting → «رفع الإيصال» opens page 18, a rejected one page 21 ·
  scroll to the end → the next 10 load · pull to refresh · airplane mode → the offline bar and the saved list · answers held (the proxy of `app_shell/05` task 17) → the running order after 3 seconds, the past ones after 10, no bar · a past card opens its
  page at once · a delivered order older than 12 hours has no button · 130 % font
- **Done when:** the user says «تمام» or names a difference (a new task)
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → … → 09 → `@code-reviewer` opus → PR → 10 (phone run) → «تمام» → merge. No `hika-dev` deploy (no backend change).
10 tasks (breakdown said 10).

**For 10:** «إعادة الطلب» goes on the past cards (delivered and cancelled), beside «التقييم» when both show, as drawn.
**For 11:** the dot on «طلباتي» (M22) · Home's «طلب آخر» opens this tab · «طلبك السابق» can use the first loaded page when it is there
(05 K13).
