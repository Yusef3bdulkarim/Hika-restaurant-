# Orders / 07 — Order end

_Status: **approved** · 2026-12-23 · P1-P3 = (a), P4 texts as listed · assumptions R1-R24 confirmed (user) · changed 2026-12-25 for A25, no time on the order page (user) · 2026-12-26: a pickup nobody
collected has its own words (`00-staff-bot.md` T28) · a weak connection, R3, R14, R16 (W5 of `app_shell/00-weak-connection.md`)._

- **Goal:** the order page knows how an order ends. The customer cancels while it is allowed, with an optional reason, and hears at
  once when the restaurant started first. A cancelled order says who cancelled, why, and what comes back. A delivered order folds
  its stages, takes the stars with one tap, then tags and a comment, and offers «مشكلة في الطلب» for 24 hours.
- **Branch:** `feat/order-end` (from `develop`)
- **API:** callables `cancelWaitingOrder` (with `reason`, 04) and `rateOrder` (04) through 05 (`CancelOrder`, `RateOrder`,
  `AddRatingComment`) · `GetOrder` (05) once, only after the answer `rated` · `config/app` (`restaurantPhone`, `whatsappPhone`, 06)
- **Design:** `M6-20-Track` variants `canceldialog` `canceldialognone` `cancelstarted` `cancelfail` `cancelled` `refunded`
  `usercancelled` `holdover` `delivered` `rated` `ratedfull` `problem` `latepast` `transfer` · `M6-24-Rate` variants `five` `two`
  `pickup` `badsent` `sending` `failed` `expired` · `M6-00-States`, `HO-00-Decisions` module 6
- **Out of scope:** «إعادة الطلب» and its action (10, P1) · the points line «أضيفت 260 نقطة» (E9) · page 21 and «رفع صورة جديدة»
  (08) · «طلباتي» and its «التقييم» button (09) · the Home delivered card and the rating dot (11) · the rating push and its tap (03,
  12) · any `functions/src` or Rules change · new packages (none needed)
- **Decision points for the user:** resolved (P1-P4)
- **Starts after:** orders/06 is merged in `develop` · orders/01-04 on `hika-dev` for the phone run

## Decisions (user, 2026-12-23: P1-P3 = (a), P4 texts as listed)

- **P1 «إعادة الطلب» on the order page.** The breakdown puts the sticky button in 07 and its action in 10.
  Example: Ahmed's order 1024 was delivered. In the phone run of 07 he taps the red «إعادة الطلب» at the bottom and nothing happens,
  because the action comes 3 sub-features later.
  (a) 10 adds the button with its action, on the order page as on Home and in the list. In 07 the delivered page has only «مشكلة في
  الطلب» at the bottom, and a cancelled page has no bottom bar until 10 · (b) 07 draws the button and 10 gives it the action: a dead
  button in the phone runs of 07, 08 and 09. **My pick: (a)**
- **P2 The stars after a send, when the page opens again.** The order that ended while the app was open is kept as it was at its end
  (05 P1). The callable answers `{}` and the app does not read the order again (05 K15).
  Example: Ahmed taps 4 stars at 10:00 م, goes back to Home, and opens order 1024 again at 10:02 م. The page shows the copy from 9:38 م:
  5 empty stars, as if he never rated.
  (a) the app keeps what it sent: the kept order gets the stars, tags and comment, 0 reads · (b) the page reads the order again each
  time it opens after a send: 1 read per open. **My pick: (a)**
- **P3 Balance and code on a cancelled card.** The design writes «أعيد الرصيد وكود الخصم إلى حسابك» on the customer's own cancel
  only. The server gives them back on every cancel (04 H5, 01 T13).
  Example: Ahmed used 17 ج.م of his balance and the code `HIKA20`. The restaurant cancels for «صنف غير متوفر». His card says why and
  that he can take 403 ج.م from the branch, but not that the 17 ج.م and the code are back.
  (a) the line on every cancelled card whose order used them, under the money line · (b) only on the customer's own cancel, as
  drawn. **My pick: (a)**
- **P4 Texts the design does not have.** **My pick:**

  | Case | Text |
  |---|---|
  | pickup handed over, the folded stage row | «تم الاستلام 9:38 م» |
  | cancelled by the restaurant, under «السبب» | itemOut «صنف غير متوفر» · noAnswer «تعذر الاتصال بك» · customerAsked «بناء على طلبك» · cannotDeliver «تعذر التوصيل إلى عنوانك», on a pickup «لم يتم استلام الطلب من الفرع» · other: the typed text, none typed → «سبب آخر» |
  | money line, a receipt was sent and the staff have not said what arrived | «سيتواصل المطعم معك بخصوص المبلغ المحول» |
  | money line, nothing arrived | «لم يصل مبلغ التحويل إلى المطعم» |
  | cancel dialog, only one of the two was used | «سيعاد الرصيد إلى حسابك» · «سيعاد كود الخصم إلى حسابك» |
  | cancelled card, only one of the two was used | «أعيد الرصيد إلى حسابك» · «أعيد كود الخصم إلى حسابك» |
  | payment of a cancelled transfer: receipt sent and not accepted · last receipt rejected | «تم إرسال الإيصال» · «الإيصال مرفوض» |
  | the stars of the card could not be sent, snackbar | «تعذر إرسال التقييم» with «إعادة المحاولة» (the sheet's words) |
  | comment hint, 1 to 3 stars (4 and 5 keep the drawn «كانت البيتزا ممتازة») | «وصلت البيتزا باردة» |
  | WhatsApp message from «مشكلة في الطلب» | «مشكلة في الطلب #1024 صنف ناقص» · «أمر آخر» → «مشكلة في الطلب #1024» |
  | WhatsApp message from «واتساب المطعم» after 1 or 2 stars | «بخصوص تقييم الطلب #1024» |

## Assumptions (user confirmed, 2026-12-23)

**Cancel by the customer (A19, review A7)**
- R1 «إلغاء الطلب» is a red text button under «اتصال» and «واتساب», only while `canCustomerCancel(order)` (05): cash while `received`,
  a transfer while `awaitingReceipt`. The design draws it on `review`, `reviewlong` and `rejected` too: the rule wins (06 J17)
- R2 The dialog «إلغاء الطلب #1024»: the line of what comes back only for what was used (P4), then «سبب الإلغاء» «اختياري» with 3
  chips «الوقت طويل» «خطأ في الطلب» «سبب آخر», none chosen, one at most, a second tap clears it. «إلغاء الطلب» (red) and «رجوع».
  Back closes it as «رجوع», the scrim does nothing (as `showHikaDialog`)
- R3 «إلغاء الطلب» in the dialog closes it at once and sends `CancelOrder(id, reason)`. While it runs the page button shows a spinner
  and takes no tap (`droppable`). The answers:
  - done → snackbar «تم إلغاء الطلب #1024». The running stream brings the cancel and the page turns into `usercancelled` by itself
    (05 K15), no read of its own
  - `notWaiting` → snackbar «بدأ تحضير الطلب ولإلغائه اتصل بالمطعم» with «اتصال» (the dialer). The stream shows preparing
  - `holdOver` (the hold ended in the same second) → no snackbar, the stream brings «انتهى وقت التحويل»
  - no answer in the two tries of 15 seconds (05 K25) → snackbar «الاتصال ضعيف حاول مرة أخرى» · no network at all → «لا يوجد اتصال بالإنترنت» · any other failure → «تعذر إلغاء الطلب».
    All three with «إعادة المحاولة», which sends the same reason again (W5, 2026-12-26)
- R4 A transfer cancelled from this page is the E7 08 `TransferDropped`: nothing goes back to the cart (only a hold over does)

**Cancelled (review A8, A9)**
- R5 One card in place of the alert and the stages; no cancel button. The title by who: «ألغى المطعم طلبك» ·
  «ألغيت طلبك» · «انتهى وقت التحويل». Under it the day and time of `cancel.at`: «الخميس 22 أكتوبر» «9:12 م» (`weekdayAndDate`,
  `time`)
- R6 The why: restaurant → «السبب» and its words (P4) · hold → «ألغي الطلب لعدم وصول صورة الإيصال» · customer → nothing (its reason
  is for the staff only, as drawn)
- R7 The money line, only for a transfer whose receipt was sent or accepted (A4): no answer yet → P4 · `refund.amount` 0 → P4 · more
  than 0 → «يمكنك استلام 403 ج.م نقدا من الفرع في أي وقت» · collected → «استلمت 403 ج.م من الفرع يوم 23 أكتوبر» (`dayMonth` of
  `collectedAt`). The sum is what arrived, never the total. A cash order and a transfer with no receipt have no money line
- R8 Balance and code line (P3): «أعيد الرصيد وكود الخصم إلى حسابك», or one of them (P4), when the bill has «الرصيد» or «خصم الكود»
- R9 Payment of a cancelled order: cash as 06 · a transfer: accepted «تم تأكيد الدفع 9:06 م» · receipt sent, not accepted «تم إرسال
  الإيصال» · last one rejected «الإيصال مرفوض» · none sent «لم يصل الإيصال» (drawn, `holdover`)
- R10 «اتصال» and «واتساب» stay on a cancelled page (drawn). The items stay open as 06 J18 (the drawing has them folded)

**Delivered (review A1, D2, A11)**
- R11 The 4 stages fold into one done row, «تم التوصيل» with the time of `stageAt.delivered` «9:38 م» (pickup: P4), at the top of the
  page. No status card over it (A25, as drawn). No alert, no cancel, no «اتصال» and «واتساب» row: the phone icon on top and the
  «مشكلة في الطلب»
  sheet keep the call (drawn)
- R12 A delivered order with no `stageAt.delivered` (a test order written before orders/01): the row with no time, no rating card,
  no «مشكلة في الطلب»
- R13 The rating card, one of 4, by `canRate` and `canComment` (05) at the time the page is built (06 J22):
  - no stars, open → «كيف كان طلب #1024», 5 empty stars, «يصل التقييم إلى المطعم فقط»
  - stars, the comment still open → the stars fixed, «شكرا على تقييمك», «أضف تعليقا»
  - stars, the 12 hours over → the stars fixed and «شكرا على تقييمك»
  - stars with tags or a comment → «تقييمك», the stars, the tags as chips, the comment (`ratedfull`)
  - no stars and the 12 hours over, or cancelled → no card. `latepast` draws «أضف تعليقا» after 24 hours: the rule wins, the
    «انتهت مدة تقييم هذا الطلب» sheet comes only when the server answers `expired`
- R14 A star tap sends `RateOrder(id, n)` at once (review D2): the stars fill to n and take no tap while it runs. Done → «شكرا على
  تقييمك» · 1 or 2 stars → the `badsent` sheet right after: «وصلنا تقييمك وسيتواصل المطعم معك على رقمك إذا احتاج إلى تفاصيل»,
  «واتساب المطعم» (P4 message), «إغلاق» · failure → the stars empty again and the snackbar of P4, or the words of R3 for a weak connection and for no network · `expired` → the `expired` sheet,
  the card goes · `rated` (stars sent from another phone) → one `GetOrder`, the card shows the server's stars
- R15 «أضف تعليقا» opens the sheet «أضف تعليقا على طلب #1024»: the stars small and fixed with their word («ممتاز», the `ratingStarN`
  words already in the app), «ما الذي أعجبك» for 4-5 or «ما الذي يمكن تحسينه» for 1-3, the chips of `tagsFor(stars, isPickup)`
  (05, the words of 04 «Texts»), «تعليق» «اختياري» with the 300 counter, «إرسال». «إرسال» is off until a tag or a comment that is
  not blank (04 H9). Chips and text are local state of the sheet
- R16 «إرسال» → `AddRatingComment`: «جار الإرسال», the sheet cannot close while it runs · done → the sheet closes, the card is
  `ratedfull` · failure → the inline «تعذر إرسال التقييم» «يمكن المحاولة مرة أخرى بعد لحظات» «إعادة المحاولة», the choices kept; its title is that of R3 for a weak connection and for no network ·
  `expired` → the sheet closes and the `expired` sheet opens · `rated` → as R14
- R17 What was sent is shown at once, never read again (05 K15). P2 (a): the order kept for the session gets the sent rating, so the
  page opened again shows it. A past order from `GetOrder` reads again only when its page opens again, as today
- R18 «مشكلة في الطلب» is a text button in the bottom bar while `canReportProblem` (24 hours after `stageAt.delivered`, 05). It opens
  the drawn sheet: «تفتح محادثة واتساب برسالة جاهزة فيها رقم الطلب والمشكلة», 5 rows «صنف ناقص» «صنف خاطئ» «وصل الطعام باردا»
  «مشكلة في الدفع» «أمر آخر», then «الاتصال بالمطعم». A row closes the sheet and opens WhatsApp with the P4 message (06 `openWhatsApp`,
  «تعذر فتح واتساب» on failure). A pickup order has the same 5 rows
- R19 After 24 hours the bottom bar has nothing in 07 (P1 (a)), so it is not shown

**Where it lives**
- R20 Pure rules in the domain: `cancelViewOf(order)` (who, when, the why, the money line, what comes back) and `ratingCardOf(order,
  now)` (R13). The widgets only draw them
- R21 Two blocs per page, like `OrderPageBloc`: `OrderCancelBloc` (R3) and `OrderRatingBloc` (R14, R16, R17). They know no other bloc:
  `OrderRatingListener` gives the rating bloc the order's rating when the page's order changes, and gives `MyOrdersBloc` the sent
  rating (P2). No clock in the blocs except the time of a sent rating (`OrderRating.at`, injected)
- R22 The page's 24 hours and 12 hours are counted at its build, with no ticker (06 J22): a page left open past them changes at the
  next build, and the server still refuses (04 H12)
- R23 Every new text in `app_ar.arb` + `app_en.arb`, `flutter gen-l10n` in the task that uses it, no tashkeel, no punctuation
- R24 360 × 640 at 130 % font: no overflow in the cancelled card, the rating card, the dialog and the three sheets; the chips wrap

## How it works

```
order page (06) ── order ──▶ running: «إلغاء الطلب» while canCustomerCancel ──▶ dialog ──▶ OrderCancelBloc ── CancelOrder(id, reason?)
                   │                                                             done → snackbar, the stream turns the page
                   ├─▶ cancelled: cancelViewOf(order) ──▶ one card (who, when, why, money, balance and code)
                   └─▶ delivered: folded stage row + ratingCardOf(order, now)
                                   stars ──▶ OrderRatingBloc ── RateOrder ──▶ 1-2: badsent · expired · rated → GetOrder once
                                   «أضف تعليقا» sheet ── AddRatingComment
                                   «مشكلة في الطلب» sheet ──▶ WhatsApp · call
OrderRatingListener: OrderPageBloc order ──▶ OrderRatingBloc · OrderRatingBloc sent ──▶ MyOrdersBloc (the ended copy, P2)
```

## Shape

```
lib/features/orders/domain
  entities/order.dart              + withRating(OrderRating) (P2)
  utils/order_cancel_view.dart     CancelView(by, at, why: RestaurantWhy(reason, note?) | HoldWhy | none,
                                   money: MoneyWaiting | MoneyNothing | MoneyReady(amount) | MoneyCollected(amount, at) | none,
                                   back: (balance, code)) · cancelViewOf(order) · usedBackOf(order) (the dialog line)
  utils/order_rating_view.dart     sealed RatingCard  RatingOpen · RatingThanks(stars, canComment) · RatingFull(rating) · RatingNone
                                   ratingCardOf(order, now)
lib/features/orders/presentation
  bloc/order_cancel_{bloc,event,state}.dart   OrderCancelRequested(id, reason?) · OrderCancelRetried
                                              state: idle | sending | done(seq) | started(seq) | failed(seq, reason?)
  bloc/order_rating_{bloc,event,state}.dart   OrderRatingSourceChanged(id, rating?) · OrderStarsTapped(n) · OrderCommentSent(tags, comment?)
                                              state: id · rating? · stars: idle | sending(n) | failed(seq) · comment: idle | sending | failed
                                              · expired(seq) · badSent(seq)
  bloc/my_orders_bloc.dart          + MyOrdersOrderRated(id, rating) (P2)
  order_rating_listener.dart
  widgets/order_cancel_{button,dialog}.dart · order_cancelled_card.dart · order_delivered_row.dart · order_rating_card.dart
  widgets/rating_comment_sheet.dart · rating_notice_sheets.dart (badsent, expired) · order_problem_sheet.dart · order_bottom_bar.dart
```

## Server calls

Free limits: Firestore 50,000 reads a day, functions 2M calls a month.

| Moment | Reads | Calls |
|---|---|---|
| cancel | 0 more: the stream brings it (1 change + 1 end read, counted in 05) | 1, 2 at most on a weak connection |
| stars · comment | 0 | 1 each, 2 at most |
| the page opened again after a send (P2 (a)) | 0 | — |
| `rated` answer (stars from another phone) | 1 | — |
| «مشكلة في الطلب», WhatsApp, call | 0 | — |

One order, cancelled or rated with a comment: 1 to 2 calls, no read of its own. Far under the limits.

---

## 01 — Cancelled view rule

- **Layer:** domain (pure)
- **Goal:** what a cancelled card says, and what the dialog says comes back (R5-R8, P3, P4).
- **Touch:** create `lib/features/orders/domain/utils/order_cancel_view.dart` (`cancelViewOf(order)`, `usedBackOf(order)`) · its test
- **Do NOT touch:** the entities
- **Done when:** tests: restaurant with each reason, `cannotDeliver` of a delivery and of a pickup, «سبب آخر» with a note and with none · hold · customer with and without a reason →
  no why · money: cash none, transfer with no receipt none, receipt sent and no refund → waiting, 0 → nothing, 353 → ready 353,
  collected → with its time, accepted and refunded · back: both, balance only, code only, none · a running order → `ArgumentError` ·
  analyze clean · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — Rating card rule

- **Layer:** domain (pure)
- **Goal:** which rating card a delivered order shows (R12, R13), and an order with a sent rating (P2).
- **Touch:** create `lib/features/orders/domain/utils/order_rating_view.dart` (`ratingCardOf(order, now)`) ·
  `lib/features/orders/domain/entities/order.dart` (`withRating`) · their tests
- **Do NOT touch:** `order_rules.dart` (used as it is)
- **Done when:** tests: no stars at 11:59 after delivery → open, at 12:00 → none · stars with the comment open → thanks with the
  button, after 12 hours → without · stars with tags, with a comment only → full · no delivered time → none · cancelled, running →
  none · `withRating` keeps every other field and equality · analyze clean · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — `OrderCancelBloc`

- **Layer:** presentation (bloc)
- **Goal:** one cancel at a time with a clear end (R3).
- **Touch:** create `lib/features/orders/presentation/bloc/order_cancel_{bloc,event,state}.dart` (`CancelOrder`) · its test
- **Do NOT touch:** `CancelWaitingOrder` (E7 08 keeps it)
- **Done when:** tests (`bloc_test`): the reason sent as chosen and null · done · `notWaiting` → started · `holdOver` → idle, no
  message · weak, no network and others → failed with its kind and the reason kept · retry sends the same reason · a second tap while sending →
  nothing (`droppable`) · each end has its own `seq`, so the same end twice shows twice · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — `OrderRatingBloc`

- **Layer:** presentation (bloc)
- **Goal:** the stars and the comment, sent once, shown at once (R14, R16, R17).
- **Touch:** create `lib/features/orders/presentation/bloc/order_rating_{bloc,event,state}.dart` (`RateOrder`, `AddRatingComment`,
  `GetOrder`, a clock for `OrderRating.at`) · its test
- **Do NOT touch:** the use cases
- **Done when:** tests: the source rating shown · stars sending → the rating with those stars and the clock's time · 1 and 2 → badSent,
  3 → not · failure → back to no stars, failed with its kind (weak, no network, other) · `expired` on stars and on the comment → expired · `rated` → one `GetOrder`, its rating
  shown, its failure → failed · comment → the rating with tags and comment · a newer source rating replaces a sent one, an older or
  null source does not erase it · a tap while sending → nothing · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — `MyOrdersBloc` keeps a sent rating

- **Layer:** presentation (bloc)
- **Goal:** the ended copy gets the stars, tags and comment that were sent (P2 (a), R17).
- **Touch:** `lib/features/orders/presentation/bloc/my_orders_{bloc,event}.dart` (`MyOrdersOrderRated(id, rating)`) · its test
- **Do NOT touch:** the stream and the rest of the state
- **Done when:** tests: an ended id → its copy has the rating, nothing else changes · an id not in `ended` → no change · a running id →
  no change · another account → cleared as before · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — Cancel button and dialog

- **Layer:** presentation (widgets)
- **Goal:** «إلغاء الطلب» and its dialog (R1, R2).
- **Touch:** create `lib/features/orders/presentation/widgets/order_cancel_button.dart` · `order_cancel_dialog.dart`
  (`showOrderCancelDialog` → `null` for «رجوع», else the reason or none) · ARB · tests mirrored
- **Do NOT touch:** `showHikaDialog` (this dialog has chips: its own widget, the same look)
- **Done when:** tests: the line with both, balance only, code only, none · no chip chosen at first, one at a time, a second tap clears
  · «إلغاء الطلب» with and without a reason, «رجوع» and back → null · the button's spinner and no tap while sending · the dialog read by
  screen readers with its title · 360 wide at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — Cancelled card and its payment

- **Layer:** presentation (widgets)
- **Goal:** the four cancelled cards and the refund (R5-R10).
- **Touch:** create `lib/features/orders/presentation/widgets/order_cancelled_card.dart` · `order_payment_section.dart` (the
  cancelled transfer lines of R9) · ARB · tests mirrored
- **Do NOT touch:** the rule (01), the running payment lines
- **Done when:** widget tests with the texts and numbers of `cancelled`, `refunded`, `usercancelled`, `holdover` · each restaurant
  reason, a typed one, none typed · money waiting and nothing · the balance and code line of P3 · payment accepted, sent, rejected,
  none · the card is one node for screen readers · 360 wide at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — Delivered row and rating card

- **Layer:** presentation (widgets)
- **Goal:** the top of a delivered order (R11-R14).
- **Touch:** create `lib/features/orders/presentation/widgets/order_delivered_row.dart` (the folded stage row) ·
  `order_rating_card.dart` (`StarRating` as it is, read-only once sent) · ARB · tests mirrored
- **Do NOT touch:** `StarRating`, the running stages (06)
- **Done when:** tests: «تم التوصيل» and «تم الاستلام» with the time · no time (R12) · the 4 cards of R13 · a star tap → its callback once
  with n · stars sending take no tap · «أضف تعليقا» → its callback · tags and comment in `ratedfull` · read by screen readers · 360
  wide at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — Comment sheet

- **Layer:** presentation (widget)
- **Goal:** «أضف تعليقا» with its states (R15, R16).
- **Touch:** create `lib/features/orders/presentation/widgets/rating_comment_sheet.dart` (`HikaBottomSheet`, `HikaToggleChip`,
  `HikaMultilineField`; the controller and focus node made and disposed in its state) · ARB · its test
- **Do NOT touch:** the bloc (04)
- **Done when:** tests: `five`, `two`, `pickup` chips and titles · the hint of each group · «إرسال» off with nothing, on with a tag, on
  with a comment, off with spaces only · sending: «جار الإرسال», no close · failed: the inline block, choices kept, retry → its
  callback · the counter at 300 · 360 wide at 130 % with the keyboard open · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 10 — Notice sheets and problem sheet

- **Layer:** presentation (widgets)
- **Goal:** `badsent`, `expired` and «مشكلة في الطلب» (R14, R18).
- **Touch:** create `lib/features/orders/presentation/widgets/rating_notice_sheets.dart` (`showRatingBadSentSheet`,
  `showRatingExpiredSheet`) · `order_problem_sheet.dart` · ARB · tests mirrored
- **Do NOT touch:** `openWhatsApp`, `dialPhone` (used as they are)
- **Done when:** tests: badsent text, «واتساب المطعم» → WhatsApp with the P4 message, «إغلاق» · expired text and «إغلاق» · problem: the
  5 rows each → the sheet closes and WhatsApp opens with its P4 message, «الاتصال بالمطعم» → the dialer, a WhatsApp failure → «تعذر فتح
  واتساب» · 360 wide at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 11 — The page grows

- **Layer:** presentation (page)
- **Goal:** the order page shows the ends and runs the actions (R1, R3, R5, R10, R11, R14, R16, R18, R19).
- **Touch:** `lib/features/orders/presentation/pages/order_page.dart` (the tops of `delivered` and `cancelled` where 06 J18 leaves
  room, the cancel button, no contact row on a delivered order, the bottom bar, the snackbars and sheets from the two blocs) · create
  `widgets/order_bottom_bar.dart` · ARB · tests mirrored
- **Do NOT touch:** the blocs, the parts of 06 not named here
- **Done when:** tests with mocked blocs: running cash `received` → the cancel button, `preparing` → none · the dialog → the bloc gets the
  reason · done, started (with «اتصال»), failed (retry) snackbars, holdOver none · each cancelled kind: the card, no stages, «اتصال» and
  «واتساب» · delivered: the folded row, the rating card, no contact row, «مشكلة في الطلب» inside 24 hours and no bar after · a star
  tap → the
  bloc, badSent → the sheet once, expired → the sheet once · «أضف تعليقا» → the sheet · 360 × 640 at 130 %: scrolls, no overflow ·
  analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 12 — Wiring

- **Layer:** wiring
- **Goal:** the two blocs behind `/track/:id`, the rating listener, the real router (R21, P2).
- **Touch:** create `lib/features/orders/presentation/order_rating_listener.dart` · `lib/core/di/injection.dart` (`OrderCancelBloc`,
  `OrderRatingBloc` factories) · `lib/core/router/app_router.dart` (the two providers on the order route) · their tests,
  `app_router_test.dart`, `injection_test.dart`
- **Do NOT touch:** the blocs, the other routes
- **Done when:** tests with the real router: a running cash order cancelled → the snackbar, the stream ends it → `usercancelled` with
  no read of the page · an order delivered while open → the rating card · 4 stars → back → open again → the stars still there, 0 reads
  (P2) · a past order rated → its page · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 13 — Phone run

- **Layer:** check
- **Goal:** the ends with real orders and real taps on `hika-dev`.
- **Before:** orders/01-04 and 13 deployed on `hika-dev` · the test WhatsApp number in `config/app.whatsappPhone` (06)
- **Steps (check list for the user):** a cash order → «إلغاء الطلب» → the dialog with a reason → «تم إلغاء الطلب» and the cancelled
  card · a second cash order → «بدء التحضير» in the orders group → cancel from the page (still open) → «بدأ تحضير الطلب» with «اتصال» ·
  airplane mode → cancel → «تعذر إلغاء الطلب» → back online → «إعادة المحاولة» · a cash order cancelled in the orders group with «صنف غير
  متوفر» · a pickup ended with «لم يستلم» · a transfer accepted with «قبول بس», then cancelled in the group, «وصل كله», then «تم رد المبلغ» → the two money lines · a transfer left to
  its hold → «انتهى وقت التحويل» · an order taken to «تم التوصيل» with the page open → the delivered page · 2 stars → `badsent` →
  WhatsApp · «أضف تعليقا» with tags and a comment → the full card, the alerts group gets one alert that grows · back and open again → still there ·
  a pickup order → its words and tags · «مشكلة في الطلب» → WhatsApp with the message
- **Done when:** the user says «تمام» or names a difference (a new task)
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → … → 12 → `@code-reviewer` opus → PR → 13 (phone run) → «تمام» → merge. No `hika-dev` deploy (no backend change).
13 tasks (breakdown said 13).

**For 08:** the cancelled card of a rejected transfer says «الإيصال مرفوض» in the payment (R9) · a locked order (attempt 3) is cancelled
by an admin and gets the money line of R7.
**For 09:** a past card's «التقييم» opens the order page, where the stars are · a past page of the list is the server's copy: a rating
sent this session is in `MyOrdersBloc` only for orders that ended in this session (P2).
**For 10:** «إعادة الطلب» goes into `order_bottom_bar.dart`, first and red, on a delivered and a cancelled order, with or without «مشكلة
في الطلب» (P1).
**For 11:** «طلبك السابق» and the rating dot use `ratingCardOf` · a cancel from Home does not exist: the card opens the page.
