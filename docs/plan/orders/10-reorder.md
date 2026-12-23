# Orders / 10 — Reorder

_Status: **approved** · 2026-12-24 · P1-P4 = (a), P5 texts as listed · assumptions V1-V22 confirmed (user)._

- **Goal:** «إعادة الطلب» on Home («طلبك السابق»), on the past cards of «طلباتي» and on the order page: the order's lines at today's menu
  and prices go into the cart, a line that cannot be made the same way is left out and named, the cart opens.
- **Branch:** `feat/reorder` (from `develop`)
- **API:** no callable · Firestore `orders` only for Home's «طلبك السابق» through 05 (`LoadLastDelivered`, K13) · the live menu of the app
  (`WatchMenu`, 0 more reads) · the cart on the phone (`CartLocalDataSource`) · the cart page prices it as always (`previewCart`, cart/01)
- **Design:** `M3-08-Reorder` (Home, the dialog when the cart has items) · `M3-08-Unavailable` (Home, the snackbar when nothing can be
  added) · `M5-15-Reordered` (the cart after it, the snackbar of a left-out line) · `M3-08-Home` `later` («طلبك السابق») · the past
  card of `M6-22-Orders` `past` · the bottom bar of `M6-20-Delivered` `-Cancelled`
- **Out of scope:** the Home order cards, which card first, «طلب آخر», the dot on «طلباتي» and the rating dot (11) · the push (12) ·
  any `functions/` or Rules change · a promo code in a reorder (05 P2 (a)) · the empty-cart reorder card (cart redesign took it out) ·
  new packages (none needed)
- **Decision points for the user:** resolved (P1-P5)
- **Starts after:** orders/09 is merged in `develop` (09 brings the past card and `OrderLine.imageUrl`, 07 the bottom bar, 05
  `buildReorder` and `LoadLastDelivered`, E7 08 `ReturnLines` and `CartOrderReturned`)

## Decisions (user, 2026-12-24: P1-P4 = (a), P5 texts as listed)

- **P1 Who builds «طلبك السابق» on Home.** The breakdown has «إعادة الطلب» from Home in 10, and «طلبك السابق only when no order runs» in
  11. Home has no «طلبك السابق» today.
  Example: Ahmed got order 1024 yesterday. Today he opens the app and wants the same again. In the phone run of 10 he can only do it
  from «طلباتي», because the Home card comes one sub-feature later.
  (a) 10 builds the card with its button and its rule (the newest delivered order, hidden while an order runs, from the running stream
  of 06); 11 only puts the order cards above it · (b) 10 gives the action to the list and the order page only, 11 builds the Home card
  and puts the button on it. **My pick: (a)**: the drawn reorder pages are Home pages, and the phone run of 10 checks them as drawn
- **P2 The menu is not there when the customer taps.** The reorder needs today's menu (05 K19). The app listens to it from the start
  (0 reads), but on a slow first start it may not have arrived yet, or it failed.
  Example: Ahmed opens the app on a weak connection, Home shows «طلبك السابق» from the phone's copy and he taps «إعادة الطلب» at once.
  (a) the button turns into a small spinner and waits for the menu up to 10 seconds; it comes → the reorder goes on; it fails or the
  time ends → the snackbar «تعذر تحميل القائمة» (the app's text), the cart unchanged · (b) no wait: no menu → the snackbar at once,
  the customer taps again. **My pick: (a)**: the tap is not lost when the menu is a second late
- **P3 The words of a left-out line.** The design draws «بيتزا ميكس لحوم تغيرت اختياراتها لذلك لم تتم إضافتها». «اختياراتها» fits a
  feminine name only, and a line can also be left out because the item is gone or sold out, not because its choices changed.
  Example: order 1003 had «بيتزا ميكس لحوم» and «صاروخ فراخ». Today the size of the pizza is gone and «صاروخ فراخ» is sold out.
  (a) one text that fits any name and any reason, the names joined with «و»: one line «لم تتم إضافة بيتزا ميكس لحوم لأن الصنف تغير أو
  لم يعد متاحا» · two or more «لم تتم إضافة بيتزا ميكس لحوم وصاروخ فراخ لأن هذه الأصناف تغيرت أو لم تعد متاحة» · (b) the drawn text
  for every line, «اختياراتها» also for a masculine name, and two lines in two snackbars one after the other · (c) a text per reason
  (choices changed, gone, sold out): `buildReorder` of 05 must say the reason of each line, so plan 05 changes. **My pick: (a)**, no
  change to the design's look (one snackbar on the cart, as drawn), only its words
- **P4 «استبدال السلة» has no undo.** The dialog of `M3-08-Reorder` gives «إضافة إلى السلة» and «استبدال السلة». Emptying the cart by
  hand has «تم إفراغ السلة» with «تراجع» (cart/03), the replace has nothing drawn.
  Example: Ahmed has 3 items in the cart, taps «إعادة الطلب» on order 1024, then «استبدال السلة» by mistake: his 3 items are gone.
  (a) as drawn: no undo, the dialog itself is the question · (b) the cart opens with «تم استبدال السلة» and «تراجع» (the undo of
  cart/03 brings the old lines back): an undrawn snackbar, and with a left-out line two snackbars one after the other.
  **My pick: (a)**: the dialog already asks, and (b) stacks two snackbars on most reorders
- **P5 Texts the design does not have.** **My pick:**

  | Case | Text |
  |---|---|
  | one line left out · two or more (P3 (a)) | «لم تتم إضافة {name} لأن الصنف تغير أو لم يعد متاحا» · «لم تتم إضافة {names} لأن هذه الأصناف تغيرت أو لم تعد متاحة» |
  | the menu did not come (P2) · the cart could not be saved | «تعذر تحميل القائمة» · «تعذر تحديث السلة» (both are the app's texts) |
  | the day on «طلبك السابق» in another year | «الخميس 22 أكتوبر 2025» |
  | screen readers, the button while it waits (P2) | «جار إعادة الطلب» |
  | screen readers, the whole «طلبك السابق» card | «طلبك السابق بيتزا ميكس لحوم وصاروخ فراخ الخميس 22 أكتوبر 610 ج.م» |

## Assumptions (user confirmed, 2026-12-24)

**What goes into the cart (A20, review C2, 05 K19 K20)**
- V1 Any past order can be reordered: delivered and cancelled (by the customer, the restaurant or a hold over, 07 «For 10»). A running
  order has no button
- V2 The lines come from `buildReorder(order, menu, now)` of 05, as it is: today's price and discount, the note and the quantity kept,
  a line kept only when it can still be made the same way. The cart prices them again when it opens, as always (cart/01)
- V3 No promo code moves (05 P2 (a)): «إضافة» and «استبدال» keep the cart's own code, an empty cart stays with its code or none
- V4 Nothing can be added → the snackbar «أصناف هذا الطلب غير متاحة الآن» on the page of the tap (drawn on Home), the cart unchanged,
  no dialog, the cart does not open
- V5 The cart is empty → the lines go in with no question, then the cart opens. The cart has items → the drawn dialog first
- V6 «إضافة إلى السلة» joins the lines to the cart: the same line (same key, E7 U16) adds its quantity, 20 at most a line (the cart's
  max, `CartCappedNotice` as for any add). «استبدال السلة» puts the lines in place of the cart's lines. One save each. A tap outside
  the dialog or back → nothing changes
- V7 The order of the lines is the order's. The cart page opens (the cart tab, `context.go`), also from the order page; back from the
  cart is the cart tab's own back
- V8 Lines left out → one snackbar on the cart page with their names (P3), shown after the cart opened, 6 seconds (long names). None
  left out → no snackbar
- V9 The cart could not be saved → «تعذر تحديث السلة», the cart does not open, nothing changed
- V10 One reorder at a time for the whole app: a second tap while one runs does nothing (`droppable`). The dialog belongs to the tap
  that opened it
- V11 A guest and an account that still needs a phone never see a past order, so no button (the tab asks for an account, E3)

**Where the button is**
- V12 The order page: red «إعادة الطلب» first in the bottom bar of a delivered and a cancelled order, with «مشكلة في الطلب» beside it
  while that one shows (07 «For 10», `order_bottom_bar.dart`)
- V13 A past card of «طلباتي»: outlined «إعادة الطلب», with «التقييم» beside it while the rating is open (09 «For 10»). The card's
  other taps stay (09 M8, M9)
- V14 Home «طلبك السابق» (P1 (a)): the title, up to 3 pictures as rounded squares of 44 (09 M6 picks them), the names joined with «و» on
  one line, the day «الخميس 22 أكتوبر» and the total, the outlined button with its icon, as drawn. A tap on the card opens the order
  page with the order (09 P4, 0 reads)
- V15 Which order: the newest `delivered` one (A20). Hidden while any order runs (review E, `MyOrdersBloc.running` of 06). A cancelled
  order is never «طلبك السابق». Nothing delivered yet → no section
- V16 Read once per account and run of the app (`LoadLastDelivered`, 1 read, also when empty). An order delivered while the app runs
  becomes «طلبك السابق» from `MyOrdersBloc.ended` with no read. Another account or sign out → dropped, the new account reads its own.
  The read fails or comes from the phone's copy → the section shows the copy, or nothing; Home never shows an error for it
- V17 Where on Home: under the points card and above «الأقسام», as drawn in `later`
- V18 Pure rules in the domain: `previousOrderOf(running, ended, lastDelivered)` (V15, V16) and the Home day (P5). The widgets only draw

**Other**
- V19 0 reads and 0 server calls for the reorder itself: the menu is the app's live one, the cart is on the phone
- V20 11 takes «طلبك السابق» as built here and only adds the order cards above it and the rating dot
- V21 Every new text in `app_ar.arb` + `app_en.arb`, `flutter gen-l10n` in the task that uses it, no tashkeel, no punctuation
- V22 360 × 640 at 130 % font: no overflow, the names line cuts with «…», two buttons side by side on a past card grow in height, the
  dialog buttons are full width

## How it works

```
«إعادة الطلب» (Home card · past card · order page bar) ──▶ ReorderBloc.ReorderRequested(order, cartHasItems)
   PrepareReorder(order) ── the live menu (wait ≤ 10 s, P2) ──▶ buildReorder(order, menu, now) (05) ──▶ ReorderLines { lines, leftOut }
   no lines            ──▶ ReorderUnavailable ──▶ snackbar «أصناف هذا الطلب غير متاحة الآن»
   menu failed         ──▶ ReorderFailed      ──▶ snackbar «تعذر تحميل القائمة»
   cart empty          ──▶ ReorderReady(join) ─┐
   cart has items      ──▶ ReorderAsk ──▶ dialog ──▶ «إضافة» (join) · «استبدال» (replace) · dismiss (nothing)
                                                   ▼
   ReorderListener ──▶ CartBloc.CartOrderReturned(orderId, lines, mode) ──▶ CartReturnedNotice(orderId)
                       returned ──▶ /cart ──▶ snackbar of the left-out names (P3) · failed ──▶ «تعذر تحديث السلة»

Home: LastDeliveredBloc (1 read a run) + MyOrdersBloc (running, ended) ──▶ previousOrderOf(...) ──▶ «طلبك السابق» or nothing
```

## Shape

```
lib/features/orders/domain
  usecases/prepare_reorder.dart      PrepareReorder(order) → ApiResult<ReorderLines> (WatchMenu + StartMenuSync, 10 s, buildReorder)
  utils/previous_order.dart          previousOrderOf(running, ended, lastDelivered) → Order? · previousOrderDayOf(order, now)
lib/features/cart/domain
  usecases/return_lines.dart         ReturnMode { ifEmpty, join, replace } in place of `onlyIfEmpty` (E7 08)
lib/features/cart/presentation/bloc
  cart_{bloc,event}.dart             CartOrderReturned(orderId, lines, promoCode?, mode)
lib/features/orders/presentation
  bloc/reorder_{bloc,event,state}.dart       ReorderRequested(order, cartHasItems) · ReorderChosen(mode) · ReorderDismissed
                                             state: idle · preparing(orderId) · ask(orderId, lines, leftOut) ·
                                             ready(orderId, lines, leftOut, mode) · unavailable(seq) · failed(seq)
  bloc/last_delivered_{bloc,event,state}.dart  LastDeliveredAccountChanged(uid?) · LastDeliveredEnded(order) · state: order?
  reorder_listener.dart · last_delivered_account_listener.dart
  widgets/reorder_dialog.dart · reorder_button.dart (the spinner of P2) · previous_order_card.dart
```

## Server calls

Free limits: Firestore 50,000 reads a day. The cart is on the phone.

| Moment | Reads | Calls | Notes |
|---|---|---|---|
| a tap on «إعادة الطلب» | 0 | 0 | the live menu (V19) |
| the cart opens after it | 0 | 1 `previewCart` | as on every cart open (cart/01), not new |
| Home «طلبك السابق», first Home of a run | 1 (also when empty) | 0 | V16 · 11's rating dot uses the same read |
| an order delivered while the app runs | 0 more | 0 | from `ended` (05 P1 read it) |
| a tap on the card | 0 | 0 | the order page takes the order (09 P4) |

A customer who opens the app 3 times a day and reorders once: 3 reads and 1 `previewCart` a day. Far under the limits.

---

## 01 — `PrepareReorder`

- **Layer:** domain (use case)
- **Goal:** today's lines of an order from the live menu, with the wait of P2.
- **Touch:** create `lib/features/orders/domain/usecases/prepare_reorder.dart` (starts the menu sync, the first menu or failure of
  `WatchMenu` within 10 seconds, then `buildReorder`) · its test
- **Do NOT touch:** `buildReorder`, `WatchMenu`, `StartMenuSync`, the menu repository
- **Done when:** tests (fake clock and fake streams, deterministic): a menu at once → the lines and the left-out ones · the menu after
  3 seconds → the same · a failure first → `ApiFailure` with it · nothing in 10 seconds → `NetworkFailure` (or the app's timeout
  failure if it has one) · nothing kept → empty lines, every line left out · the sync is started once · analyze clean · no
  `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — The cart joins or replaces

- **Layer:** domain + presentation (cart)
- **Goal:** the two choices of the dialog through the E7 08 return (V3, V6, V9).
- **Touch:** `lib/features/cart/domain/usecases/return_lines.dart` (`ReturnMode`: `ifEmpty` as `onlyIfEmpty` today, `join`, `replace`
  = the lines in place of the cart's, the code kept) · `lib/features/cart/presentation/bloc/cart_{bloc,event}.dart`
  (`CartOrderReturned.mode`) · the E7 08 callers of `CartOrderReturned` (`onlyIfEmpty: true` → `ifEmpty`, the add button → `join`) ·
  their tests
- **Do NOT touch:** `RestoreCart`, the undo of `CartCleared`, `CartReturnedNotice`, the shell
- **Done when:** tests: `replace` with items → only the new lines, the old code kept, one save · `replace` into an empty cart → the lines
  · `join` → same line 15 + 8 → 20 with the capped notice, new lines after the old · no code moves with `join` or `replace` and
  `promoCode` null · save fails → `failed`, the cart unchanged · every E7 08 test of the return still passes · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — `ReorderBloc`

- **Layer:** presentation (bloc)
- **Goal:** one reorder at a time, from the tap to the lines ready for the cart (V4, V5, V10, P2).
- **Touch:** create `lib/features/orders/presentation/bloc/reorder_{bloc,event,state}.dart` (`PrepareReorder`) · its test
- **Do NOT touch:** `CartBloc`, the use case
- **Done when:** tests: cart empty → preparing → ready with `join` · cart with items → ask, then chosen join → ready join, chosen
  replace → ready replace, dismissed → idle · no lines → unavailable · failure → failed · a second request while preparing or asking
  → nothing (`droppable`) · a choice with no ask → nothing · after ready, unavailable or failed → idle for the next tap · analyze clean ·
  tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — Dialog, button and listener

- **Layer:** presentation (widgets)
- **Goal:** the drawn dialog, the button with its wait, and what happens after the bloc answers (V4-V9, P3, P5).
- **Touch:** create `lib/features/orders/presentation/widgets/reorder_dialog.dart` (`M3-08-Reorder`: title, line, «إضافة إلى السلة»
  primary, «استبدال السلة» outlined) · `widgets/reorder_button.dart` (red or outlined, the spinner while its order prepares, sends
  `ReorderRequested` with the cart's state) · create `lib/features/orders/presentation/reorder_listener.dart` (dialog on ask, the cart
  event on ready, `/cart` and the left-out snackbar on `returned` for this order, the failure snackbars) · ARB · their tests
- **Do NOT touch:** `CartBloc`, `shell_page.dart` (it shows nothing for `CartReturnedNotice`), the cart page
- **Done when:** tests with mocked blocs: the dialog's texts and both buttons → their choice once, back → dismissed · the button: tap →
  one request with `cartHasItems`, the spinner only on the order that prepares, read as «جار إعادة الطلب» · ready → one
  `CartOrderReturned` with the mode · returned → the cart opens, then one snackbar with one name, with two names joined with «و», none
  when nothing is left out · unavailable, failed, save failed → their snackbar, no navigation · a notice of another order → nothing ·
  360 × 640 at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — The button on the order page and the past card

- **Layer:** presentation (widgets)
- **Goal:** «إعادة الطلب» where 07 and 09 left a place for it (V1, V12, V13).
- **Touch:** `lib/features/orders/presentation/widgets/order_bottom_bar.dart` (red first on delivered and cancelled) ·
  `lib/features/orders/domain/utils/order_card_view.dart` (`canReorder` on a past card, beside the action) · `widgets/order_list_card.dart`
  (two outlined buttons when both show) · their tests
- **Do NOT touch:** `ReorderBloc`, the order page bloc, the list bloc
- **Done when:** tests: the bar of a delivered order with and without «مشكلة في الطلب», of a cancelled one (each cancel), none on a
  running one · the card rule: delivered and cancelled → `canReorder`, running → not · the card: reorder alone, reorder and «التقييم»
  side by side, each tap once · every 07 and 09 test of the bar and the card still passes · 360 × 640 at 130 % · analyze clean · tests
  pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — «طلبك السابق» rule and bloc

- **Layer:** domain (pure) + presentation (bloc)
- **Goal:** which order Home shows, read once a run (V15, V16, V18, P5).
- **Touch:** create `lib/features/orders/domain/utils/previous_order.dart` (`previousOrderOf`, `previousOrderDayOf`) · create
  `lib/features/orders/presentation/bloc/last_delivered_{bloc,event,state}.dart` (`LoadLastDelivered`) · their tests
- **Do NOT touch:** `MyOrdersBloc`, the use case
- **Done when:** tests: rule: any running order → null · nothing delivered → null · the read one · a delivered `ended` newer than the
  read one → it · a cancelled `ended` → not taken · day: this year «الخميس 22 أكتوبر», another year with the year · bloc: an account →
  one read, the same account again → none · ended delivered → it with no read · failure → null, no error state · copy → the copy ·
  another account → cleared, then its own read · signed out → cleared · analyze clean · no `package:flutter` import in the domain ·
  tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — «طلبك السابق» on Home

- **Layer:** presentation (widget + page)
- **Goal:** the drawn section of `M3-08-Home` `later` (V14, V17, P5).
- **Touch:** create `lib/features/orders/presentation/widgets/previous_order_card.dart` (44 rounded squares from the card rule of 09,
  names, day, total, `ReorderButton` outlined) · `lib/features/home/presentation/pages/home_page.dart` (the section under the points
  card, from `LastDeliveredBloc` and `MyOrdersBloc` through `previousOrderOf`) · ARB · their tests
- **Do NOT touch:** `HomeBloc`, the other Home sections, the order cards of 11
- **Done when:** tests: the section with 1, 2 and 3 pictures and a word picture · names cut with «…» · the day · the button sends the
  request, the card tap opens `/track/:id` with the order · hidden while an order runs, back when it ends delivered · no section with
  no order · guest: no section · read as one node with the P5 sentence, the button its own node · the `unavailable` snackbar on Home ·
  360 × 640 at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — Wiring

- **Layer:** wiring
- **Goal:** the reorder with the real router, cart and account.
- **Touch:** create `lib/features/orders/presentation/last_delivered_account_listener.dart` (account and `MyOrdersBloc.ended` →
  `LastDeliveredBloc`) · `lib/app.dart` (`ReorderBloc`, `LastDeliveredBloc`, their listeners, `ReorderListener` under the router) ·
  `lib/core/di/injection.dart` (`PrepareReorder`, `ReorderBloc` and `LastDeliveredBloc` lazy singletons) · their tests,
  `injection_test.dart`, `app_router_test.dart`
- **Do NOT touch:** the blocs, the routes, the bottom nav
- **Done when:** tests with the real router and a fake menu: from Home with an empty cart → the cart opens with the lines · from the
  list with items → the dialog → «إضافة» → joined, «استبدال» → replaced · from the order page → the cart tab · a gone item → named on
  the cart · nothing left → the snackbar, still on the page · the menu late → the spinner, then the cart · Home after a delivery in the
  session → «طلبك السابق» with no read · sign out → no section, another account → its own · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — Phone run

- **Layer:** check
- **Goal:** the reorder with real orders and the real menu on `hika-dev`.
- **Before:** orders/01-04 deployed on `hika-dev` · the test account with delivered and cancelled orders · a way to change the menu of
  `hika-dev` for the test (an item sold out, a size removed), guided one step at a time and put back after
- **Steps (check list for the user):** Home with a delivered order → «طلبك السابق» with its pictures, names, day and total · an order
  running → the section is gone, delivered in the group → it comes back with that order · empty cart, «إعادة الطلب» on Home → the cart
  with the lines at today's prices · cart with items → the dialog → «إضافة» → the lines joined · again → «استبدال» → only the order's
  lines · an item sold out in `hika-dev` → named on the cart · every item out → «أصناف هذا الطلب غير متاحة الآن» · from a past card and
  from the order page of a cancelled order · the cart's own code stays · 130 % font
- **Done when:** the user says «تمام» or names a difference (a new task)
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → … → 08 → `@code-reviewer` opus → PR → 09 (phone run) → «تمام» → merge. No `hika-dev` deploy (no backend change).
9 tasks (breakdown said 8: P1 (a) adds the Home section).

**For 11:** «طلبك السابق» is here (P1 (a)): 11 puts the order cards above it, and the rating dot can read `LastDeliveredBloc` with no
new read · the `M3-08-Home` order variants hide «طلبك السابق» already (V15).
