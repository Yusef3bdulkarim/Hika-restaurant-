# Checkout and payment / 07 — Confirm order

_Status: **approved** · 2026-12-20 · P1-P3 = (a), P4 texts as listed · assumptions Z1-Z30 confirmed (user)._

- **Goal:** «تأكيد الطلب» sends a real cash order, once and never twice. Whatever changed is named before anything is sent, a lost answer is
  checked before the app says the order failed, and the customer ends on the stamp with the order number.
- **Branch:** `feat/confirm-order` (from `develop`)
- **API:** callables `placeOrder` and `checkoutOptions` · Firestore `orders/{id}` (own order), all in the app since 05 · no new call
- **Design:** `M5-16-Checkout` `-Offline` `-Sending` `-SendError` `-CPrice` `-COut` `-CFee` `-CCode` `-CBalance` `-CInstant` `-CSlot` `-CArea` `-CAllOut`
  `-CNetCheck` `-CNetFail` · `M5-19-Confirm` `-Cash` `-Scheduled` `-Pickup` `-OutRange` `-Story` `-Reduced`
- **Out of scope:** sending a transfer order, page 18, the sheet of a waiting transfer, `M5-19-Transfer` (08) · notifications sheet (09) · tracking, orders tab,
  cancelling, the names of add-ons in an order (E8) · any `functions/` or Rules change · new packages (none needed)
- **Decision points for the user:** resolved (P1-P4)
- **Starts after:** 06 is merged, 02 is on `hika-dev` (04 too, to see the messages in the test group)

## Decisions (user, 2026-12-20: P1-P3 = (a), P4 texts as listed)

- **P1 The server is slow.** The call may take up to 60 seconds before it gives up (05 U5). The design has «جار إرسال الطلب» and «جار التأكد», not the moment between them.
  (a) after 10 seconds the page says «جار التأكد من وصول طلبك» and asks once for the order itself: it is there → the confirmation at once, not there yet → it keeps
  waiting for the call · (b) «جار إرسال الطلب» for the whole minute. **My pick: (a)**: on a weak connection the order often arrives and only the answer gets lost
- **P2 Back while the order is being sent.**
  (a) back does nothing during «جار إرسال الطلب» (a second or two, 10 at most). From «جار التأكد» on the customer can leave: the app goes on by itself and says the
  result in a message · (b) back works all the time. **My pick: (a)**: with (b) a customer who goes back believes that the order was stopped, and it was not
- **P3 The order was sent, then the connection went away.** Nobody knows if it arrived, so «لم يصل الطلب» would be a guess.
  (a) a gray alert says that the app will check when the connection is back, and it does so by itself. The button is «إعادة المحاولة»: it checks first, and sends only if the
  order is not there · (b) the spinner stays until the connection is back. **My pick: (a)**
- **P4 Texts the design does not have.** **My pick:**

  | Case | Text |
  |---|---|
  | P3, gray alert, two lines | «لا يوجد اتصال بالإنترنت» · «سنتأكد من وصول طلبك عند عودة الاتصال» |
  | the order was found later, or after the page was left, message + «عرض الطلب» | «وصل طلبك إلى المطعم» |
  | the page was left and the order is not there, message | «لم يصل طلبك ويمكن إرساله من السلة» |
  | a whole meal is out | «نفدت وجبة الفرد اليوم وأزيلت من الطلب» |
  | a part of a meal is out · its name is not known | «نفد صاروخ الجمبري اليوم وأزيلت وجبة الفرد من الطلب» · «نفد صنف من وجبة الفرد اليوم وأزيلت من الطلب» |
  | an item · a meal left the menu | «لم يعد صاروخ الجمبري متاحا وأزيل من الطلب» · «لم تعد وجبة الفرد متاحة وأزيلت من الطلب» |
  | the delivery became free | «أصبح التوصيل إلى [منطقة ج] مجانيا» |
  | the same code takes off another amount | «أصبح خصم الكود 40 ج.م» |
  | a lower balance that can still be used · no balance any more | «رصيدك الآن 16 ج.م» · «لم يعد لديك رصيد متاح» |
  | no time left for the transfer, over the payment cards | «لم يعد الوقت يكفي للتحويل وأصبح الدفع نقدا» |
  | the restaurant switched the method off (open since 02) | «لم يعد الدفع عبر Vodafone Cash متاحا وأصبح الدفع نقدا» |
  | the address was deleted from another phone, message | «لم يعد هذا العنوان موجودا» |
  | the details of the confirmation did not load, box + «إعادة المحاولة» | «تعذر تحميل تفاصيل الطلب» |
  | set time on pickup | «موعد الاستلام غدا بين 10:00 و 10:30 م» |

## Server calls

Reads of `placeOrder` are an estimate from plan 02: the pricing of the cart (about 10, one more for each item), and about 5 for the order itself.

| Moment | Calls | Firestore |
|---|---|---|
| a normal order | 1 `placeOrder` | about 15 reads and 1 for each item · 2 to 4 writes |
| the confirmation page | 0 | 1 read, the order is read once and not followed |
| something changed | 1 `placeOrder`, and 1 `checkoutOptions` only when the area, the time or the transfer changed | as above, no writes |
| the cart after that | 1 `previewCart` on its next visit | as any pricing |
| no answer | 0 | 1 read for each check |
| the app starts | 0 | 0, or 1 when an order was sent and its answer never came |

200 orders a day are about 4,000 of the 50,000 free reads and 800 of the 20,000 free writes.

## Assumptions (user confirmed, 2026-12-20)

**Sending**
- Z1 One tap, one order: the button has its spinner and «جار إرسال الطلب», and everything on the page is locked until the answer
- Z2 Known offline → nothing is sent, snackbar «لا يوجد اتصال بالإنترنت» with «إعادة المحاولة». The order was surely not made → «تعذر إرسال الطلب» with the same button
- Z3 «لم يصل الطلب» only when the call has ended and the server says that the order is not there. It stays until the next tap or the next change on the page
- Z4 As long as an older order has no sure answer, a tap asks about it first and sends only if it is not there (05, For 07)
- Z5 The sending belongs to the app, not to the page: it ends well when the page is closed
- Z6 Vodafone Cash and InstaPay are not sent yet: «متابعة إلى التحويل» keeps the temporary page of 06 until 08. The alerts of a lost transfer are built and tested here, 08 makes them real

**An order that arrived**
- Z7 The whole cart is emptied, sold out lines and code included, with no undo and no «تم إفراغ السلة»
- Z8 Found later with the same items still in the cart → emptied, with the message of P4. Items changed since → the cart is not touched, only the message (05 P3)
- Z9 A tap that finds the older order while the cart has other items → the message. The new order needs one more tap: the customer has to know that there are two
- Z10 The cart cannot be saved as empty on the phone → it is empty on the screen all the same, and the next app start finds the order and empties it
- Z11 The app starts and an older order is not there → no message, the cart is still full

**Something changed**
- Z12 All the alerts of one answer come together, in the order of the page, one for each change. The page scrolls to the first one
- Z13 Two sold out items are two alerts with their names. The item count opens to what is left, as built in 06
- Z14 The yellow row: a price or an item → «المجموع» · the fee → its row · the code, the balance → «الإجمالي» · the time → the choice that is gone
- Z15 A fee that became «by phone» has no alert of its own: the page scrolls to the note under the address, which says it, and the fee row is yellow
- Z16 The new bill is the one the server sent, with no new pricing. The alerts over the bill go with the next tap, or when the method, the address or the cart changes
- Z17 After a change in the area, the time or the transfer the times are read again before the alerts show, so the page never offers a time that is gone
- Z18 The cart is priced once on its next visit after a `changed`, so it says the same as the checkout

**Refusals**
- Z19 No profile → the phone step, then back to the checkout, and the customer taps again
- Z20 Maintenance or an old version → the config is read again, then the existing page opens. The cart stays
- Z21 The address is gone → the message, then «التوصيل إلى»

**Confirmation**
- Z22 The page shows the order as the server stored it, never the cart. The stamp starts at once with the number, the card comes when the order is read (usually before the stamp ends)
- Z23 The number is written `#1024`, as drawn, and the stamp is 120 wide here (168 stays for the delivered one)
- Z24 Motion: the stamp as built (0.4 s wait, 0.45 s, one vibration), then title, card and buttons fade in over 0.2 s. Reduced motion: one fade, the vibration stays
- Z25 «جار التحضير والوصول المتوقع 9:40 م» for as soon as possible · «موعد الوصول غدا بين 10:00 و 10:30 م» for a set time. The expected time is the server's
- Z26 The day word is the one of the tab the customer picked: 1:00 ص counts with the evening before it. A page opened on a later day shows the date
- Z27 «الأصناف» counts the lines, as in the checkout · no points → no line
- Z28 Pickup: the branch comes from the config, what is missing is not shown (06 Q13) · «فتح في الخرائط»
- Z29 «تتبع الطلب» opens a temporary page until E8 (breakdown A22). «العودة إلى الرئيسية» and the system back go home, never to the checkout
- Z30 Pickup says «وسيصلك إشعار عند تجهيزه» as drawn: the notifications come in E8, before any release

## Texts (ARB, `app_ar.arb` + `app_en.arb` + `flutter gen-l10n` in the task that uses them)

**Sending:** `orderSending` جار إرسال الطلب · `orderChecking` جار التأكد · `orderCheckingTitle` جار التأكد من وصول طلبك · `orderMissingTitle` لم يصل الطلب · `orderMissingMessage` لم يسجل
الطلب ولم يخصم أي مبلغ · `orderSendFailed` تعذر إرسال الطلب · `orderUnknownMessage`, `orderArrived`, `orderArrivedShow`, `orderLeftMissing`, `addressGone` (P4)
**Changes:** `changePrice` = `cartPriceChanged`, reused · `changeItemOut` «نفد صاروخ الجمبري اليوم وأزيل من الطلب» · `changeFee` «أصبحت رسوم التوصيل إلى [منطقة ج] 20 ج.م» · `changeCodeLost` «لم يعد الكود
HIKA20 متاحا وأزيل من الطلب» · `changeBalanceLow` «رصيدك الآن 5 ج.م ويستخدم الرصيد بدءا من 15 ج.م» · `changeMealOut`, `changeMealPartOut`, `changeMealPartOutUnknown`, `changeItemGone`,
`changeMealGone`, `changeFeeFree`, `changeDiscount`, `changeBalance`, `changeBalanceNone`, `changeTransferTime`, `changeTransferOff` (P4) · a code that is under its minimum now: `cartCodeBelowMin`
**Confirmation:** `placedTitle` تم تسجيل طلبك · `placedTitleSlot` تم حجز طلبك · `placedAsap` «جار التحضير والوصول المتوقع 9:40 م» · `placedPickup` «سيكون جاهزا حوالي 9:20 م وسيصلك إشعار عند تجهيزه» ·
`placedByPhone` يتواصل المطعم معك لتحديد رسوم التوصيل ووقت الوصول · `placedSlot` «موعد الوصول غدا بين 10:00 و 10:30 م» · `placedSlotPickup` (P4) · `placedBetween` «بين 10:00 و 10:30 م», «بين 11:30 م و 12:00 ص» ·
`placedArrival` وقت الوصول المتوقع · `placedPickupTime` وقت الاستلام المتوقع · `placedArrivalSlot` موعد الوصول · `placedPickupSlot` موعد الاستلام · `placedItems` الأصناف · `placedCashBranch` نقدا في الفرع ·
`placedTrack` تتبع الطلب · `placedHome` العودة إلى الرئيسية · `placedLoadFailed` (P4)
Reused: `offlineTitle`, `retry`, `checkoutAddress`, `checkoutBranch`, `checkoutBranchName`, `checkoutBranchMap`, `checkoutItems`, `checkoutPayment`, `payCash`, `cartTotal`, `cartDeliveryFee`,
`cartDeliveryFeeByPhone`, `cartPoints`, `checkoutPointsPickup`, `slotTonight`, `slotToday`, `slotTomorrow`, `mealPickWithSize`, `mapsOpenFailed`.

## Shape

```
OrderSendBloc (checkout, lives as long as the app)
  OrderSendAccountChanged(uid) · OrderSendOnlineChanged(online) · OrderSendRequested(uid, cart, preview, draft, options)
  OrderSendLeft (the page closed) · OrderSendDismissed (a choice changed) · OrderSendSettled(id) (the cart was handled)
sealed OrderSendState
  OrderSendIdle · OrderSending (the first 10 s) · OrderSendChecking · OrderSendUnknown (sent, no connection) · OrderSendMissing(isWatched)
  OrderSendRejected(reason: offline | failed, seq) · OrderSendChanged(request, answer, seq) · OrderSendRefused(refusal, seq)
  OrderSendArrived(sent: SentOrder, number?, isWatched)          isWatched = the page that sent it is still open
CheckoutEvent   + CheckoutAnswerReceived(request, answer)
CheckoutState   + changes: List<OrderChange>
CartEvent       + CartOrdered(orderId)        CartNotice + CartOrderedNotice(seq, orderId)
CartPageEvent   + CartBillOutdated            the kept bill is not trusted any more
OrderPlacedBloc (orders)   state: order? · load: loading | ready | offline | failed
OrderDay (orders)          tonight | today | tomorrow | date
```

`OrderSendBloc` is global because an order outlives the page that sent it: page closed, app closed, connection lost. It knows no other bloc. `SentOrderListener`, next to `CartAccountListener`,
connects it to the cart: cart loaded for an account → `OrderSendAccountChanged` · arrived and `isStillIn` → `CartOrdered`, then `OrderSendSettled` on its notice · arrived and not → `OrderSendSettled` at once ·
the cart could not be read → nothing, the next app start does it.

---

## 01 — Button text while it works

- **Layer:** presentation (core)
- **Goal:** spinner and text together, as in `sending` and `cnetcheck`.
- **Touch:** `lib/core/widgets/hika_button.dart` (`HikaButton.primary`: optional `loadingLabel`, shown next to the spinner, centered, no price) · `lib/core/dev/design_gallery/control_sections.dart` · their tests
- **Do NOT touch:** the look of today, the callers and their tests
- **Done when:** tests: text and spinner shown, no tap, read as «جار إرسال الطلب» once · without `loadingLabel` as today · the width does not change · 130 % font at 360 wide, no overflow · old tests
  unchanged · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `loadingLabel` was already on `HikaButton.primary` (34e2589) and matches `sending` / `cnetcheck`: a doc note only, a gallery sample and 8 tests for the
  price case. Open: with a price the side padding stays 14, not the design's 20, while loading (seen only when the text wraps)

## 02 — Stamp of the confirmation page

- **Layer:** presentation (core)
- **Goal:** the 120 stamp with `#1024`, and a sign when it is done (Z23, Z24).
- **Touch:** `lib/core/widgets/hika_stamp.dart` (`HikaStamp.placed({number, animate, onDone})`: logo 46, number 23, no small text · `onDone` once, after the motion or the fade, at once with `animate: false`) ·
  `lib/core/dev/design_gallery/media_sections.dart` · `test/core/widgets/hika_stamp_test.dart`
- **Do NOT touch:** `HikaStamp.order` and `HikaStamp.delivered`, their tests
- **Done when:** tests: size, number left to right, read as «رقم الطلب 1024» · the same keyframes and one vibration · `onDone` at 850 ms, at 600 ms with reduced motion, once, never after the widget is gone · old tests unchanged ·
  analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `HikaStamp.placed` (120, word 46, `#1024` at 23, read with `stampOrderNumber`), gallery sample (11 tests). `onDone` when the stamp first reaches its end
  (850 / 600 ms); with `animate: false` right after the first frame, not in build. `order` and `delivered` got `onDone = null` only

## 03 — The cart after an order

- **Layer:** presentation (cart)
- **Goal:** empty the cart for a sent order, and price it again after a `changed` (Z7, Z10, Z18).
- **Touch:** `lib/features/cart/presentation/bloc/cart_{bloc,event,state}.dart` (`CartOrdered`, `CartOrderedNotice`: the whole cart is saved as `Cart.empty`) · `cart_page_{bloc,event}.dart` (`CartBillOutdated`) ·
  `lib/features/cart/domain/usecases/empty_cart.dart` · `lib/core/di/injection.dart` · `lib/core/router/shell_page.dart` (no message for this notice) · their tests
- **Rules:** `CartOrdered` with a failed save → the state is empty, no notice · `CartBillOutdated` makes no call by itself: the next `CartPageOpened` or `CartPageRetried` prices once, also when the bill is `ready`
- **Do NOT touch:** `ClearCart` and its undo, the pricing rules of 06 task 04b
- **Done when:** tests: lines and code gone, notice with the order id, no undo after it · failed save · no account → nothing · an add right after it → one line · outdated: opened → one call, opened again → none · a cart change
  before the visit → one call in all · no message in the shell · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `CartOrdered` through the new `EmptyCart` (`Cart.empty` saved, no undo, `CartOrderedNotice(seq, orderId)`; a failed save → empty, no notice). `CartBillOutdated` is a
  flag cleared once a pricing calls the server; outdated during a pricing → the next open prices again (15 tests). Outside the list: the new `CartBloc` argument in
  `app_router_test`, `add_to_cart_test`, `use_promo_code_test` (one line each)

## 04 — Day and time of an order

- **Layer:** domain (orders) + core
- **Goal:** «غدا بين 10:00 و 10:30 م», with the day word of the tab (Z25, Z26).
- **Touch:** create `lib/features/orders/domain/utils/order_day.dart` (`OrderDay orderDayOf(DateTime from, DateTime now)`: before 6:00 ص counts with the day before, the limit of 05 task 07) ·
  `lib/core/utils/formatters.dart` (`timeBetween(from, to)`) · ARB · their tests
- **Do NOT touch:** `slotRange`, `time`
- **Done when:** tests: 9:00 م for tonight's 10:00 and for 1:00 ص → today · tomorrow 10:00 م and the 1:00 ص after it → tomorrow · now 1:00 ص: 1:30 ص → tonight, 12:00 م → today · a day that passed, two days ahead → its date ·
  end of a month and of a year · «بين 10:00 و 10:30 م» · «بين 11:30 ص و 12:00 م» · «بين 11:30 م و 12:00 ص» · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** sealed `OrderDay` (tonight, today, tomorrow, date), `orderDayOf` (before 6:00 ص = the evening before), `timeBetween` with `placedBetween` (24 tests).
  The slot's working day is compared with the calendar date of now: after midnight a next-day slot is «غدا», as the server's tab; `OrderDayDate` holds
  the working day (1:00 ص on 2 Dec → 1 Dec). Open: `_withPeriod` repeats the local `period` of `slotRange` (not to be touched here)

## 05 — `OrderSendBloc`: the answer

- **Layer:** presentation (bloc)
- **Goal:** a tap becomes one order or one clear answer (Z1, Z2, Z5).
- **Touch:** create `lib/features/checkout/presentation/bloc/order_send_{bloc,event,state}.dart` (`OrderIdFor`, `buildOrderRequest`, `PlaceOrder`, `ForgetSentOrder`) · create its test
- **Rules:** known offline → `Rejected(offline)`, nothing is written or sent · `OrderPlaced` → `Arrived` with the number · `OrderSendSettled` forgets the id, only for the same order and account · a sure failure → `Rejected(failed)` ·
  a tap while one is on its way is dropped · another account or none → `Idle`, the late answer is ignored and its id stays on the phone
- **Do NOT touch:** the use cases of 05
- **Done when:** tests: every answer of 05 → its state · the same id after `changed`, a refusal and a failure, a new one after `Settled` · two taps → one call · the same rejection twice → two states · account changed during the call →
  `Idle`, nothing is forgotten · a failed `ForgetSentOrder` → no error on the screen · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `OrderSendBloc` with the events and states of the Shape, `droppable` taps, an account counter drops late answers (39 tests). `OrderUnsure` → `Unknown` as a
  placeholder for 06; `Dismissed` turns `Rejected`, `Changed`, `Refused`, `Missing` into `Idle`. Added: a failed forget is tried again on the next tap
  (failing again → `Rejected(failed)`, nothing sent); a draft refused by `buildOrderRequest` → `Rejected(failed)`, never a locked page

## 06 — `OrderSendBloc`: no answer

- **Layer:** presentation (bloc)
- **Goal:** never say «لم يصل» without knowing it (Z3, Z4, Z8, Z11, P1, P3).
- **Touch:** the three files of 05 (`CheckSentOrder`; the 10 seconds are injected) · the bloc test
- **Rules:** 10 s with no answer → `Checking` and one `CheckSentOrder`: there → `Arrived`, the late answer is ignored · not there, or no connection → nothing yet, the call decides · `OrderUnsure` → `Checking`, one check: there → `Arrived` · not there →
  `Missing` · no connection → `Unknown` · connection back in `Unknown` → checks by itself · a tap in `Unknown` → checks, then sends if it is not there · account loaded → one check if an id is kept: not there or offline → `Idle`, and
  offline is asked again when the connection is back or at the next tap · `Left` in `Checking` or `Unknown` → goes on with `isWatched: false`
- **Do NOT touch:** the behavior of 05 (its tests pass unchanged)
- **Done when:** tests: each rule alone · answer at 9.9 s → no check · `placed` after the check found it → one `Arrived` · `changed` at 20 s → `Changed` · the check never counts as «not there» while the call runs · connection lost and back twice → one check each ·
  nothing kept → no read at start · a sure «not there» is not asked again in this run · tap in `Unknown`: there → nothing is sent; still offline → `Unknown` again · left, then missing → `isWatched: false` · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `CheckSentOrder` and an injected `checkAfter` (10 s); the no-answer rules with guards against late answers (38 tests, the 05 placeholder test
  now checks then `Unknown`). Every failed check counts as no connection (Z3); an order found by a check is `Arrived` with `number: null`; a known-offline tap
  while an order is in doubt → `Rejected(offline)` then `Unknown` again; an empty kept id after a send → `Unknown`, the next tap sends the same id

## 07 — `CheckoutBloc`: the answer in the page

- **Layer:** presentation (bloc)
- **Goal:** the new bill, the lost choices and the list of changes (Z12, Z16, Z17).
- **Touch:** `lib/features/checkout/presentation/bloc/checkout_{bloc,event,state}.dart` (`CheckoutAnswerReceived`, `orderChangesOf`, `GetCheckoutOptions` with `fresh`) · the bloc test
- **Rules:** the bill of the answer takes the place of the one of this method, with no pricing call, until the cart, the place or the method changes or the cart sends a newer priced bill · the bill of the other method is not trusted: pickup is priced again, delivery asks through
  `retryCartBill` · a time, area or transfer change → the draft takes the loss from the answer at once, then fresh times and `settleDraft` · the fresh times failed → the times box with its retry, the alerts stay · a line that is not in the
  bill counts as not billed
- **Do NOT touch:** `order_changes.dart`, `draft_rules.dart`, the behavior of 06 (its tests pass unchanged)
- **Done when:** tests: numbers of the design 403 → 413, 253, 398, 453, 420 with no `PreviewCart` · a price alone → no `checkoutOptions` · as soon as possible ended, slot gone, area closed, by phone now, transfer lost → one fresh call each, cash chosen when it was a
  transfer · second tap → a request with the new numbers, without the lines that are out · changes go on a new tap, method, place, cart · a second `changed` replaces the first · every item out → its block · to pickup and back after a `changed` → fresh
  bills · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `CheckoutAnswerReceived`: the answer's bill with no pricing, `changes` from `orderChangesOf`, the loss in the draft at once, then fresh times (42 tests).
  Another address in the same area keeps the answer's bill. Back to delivery with an older cart bill → `retryCartBill` with no tap: 11 must send
  `CartBillOutdated` on `Changed`, and its offline or failed snackbar can show with no tap. A tap keeps the alerts while busy, all out, or by phone and closed

## 08 — Alerts over the bill

- **Layer:** presentation
- **Goal:** `cprice`, `cout`, `cfee`, `ccode`, `cbalance`, alone or stacked, with their yellow row (Z12-Z15).
- **Touch:** create `lib/features/checkout/presentation/widgets/checkout_change_alerts.dart` (the texts by change, names from the cart lines and the menu) · `lib/features/cart/presentation/widgets/cart_bill_card.dart` (`CartBillRows`: optional set of marked rows) ·
  `checkout_summary.dart` · ARB · their tests
- **Do NOT touch:** the cart's bill (no marked rows there) · `InlineAlert`
- **Done when:** tests: each text of the table and of the design · a size only when the item has more than one · name of a part with and without the menu · the code under its minimum · two items and a fee → three alerts in page order · marked rows: «المجموع», the fee, «الإجمالي» ·
  each alert is announced · 130 % font at 360 wide, no overflow · old tests unchanged · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `CheckoutChangeAlerts` (one alert per change, page order), `markedBillRowsOf` (Z14), `CartBillRows(marked:)`, `CheckoutSummary(changes, cart,
  areaName)`, 13 `change*` keys (64 tests). 11 must pass `state.changes`, `state.cart` and the area name. Open: no area name → no fee alert, only the yellow
  row · `InlineAlert` title 500 (design 600) · the name with its size is a copy of the one in `CartPriceAlert`
  Phone run (user, 2026-12-23): 4 above and under a marked row, the design draws none (1 test)

## 09 — Alerts over the time and the payment

- **Layer:** presentation
- **Goal:** the yellow choice of `cinstant` and `cslot`, and a transfer that was lost (Z14, Z15, P4).
- **Touch:** `lib/features/checkout/presentation/widgets/checkout_time_part.dart` (the lost choice is yellow) · `checkout_payment_part.dart` (alert over the cards) · ARB · their tests
- **Do NOT touch:** the other states of both parts and their tests
- **Done when:** tests: as soon as possible ended and slot gone → yellow row with the alert of 06; goes once a time is chosen · no time, Vodafone Cash off, InstaPay off → its text, cash chosen · by phone → no alert over the cards · 130 % font at 360
  wide, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `CheckoutPaymentPart(transferLost:)` with its alert over the cards, 2 ARB keys; the time part already had the yellow lost row since 06: tests only (12 tests).
  11 passes `transferLost` from the `TransferLost` change and the method of `OrderSendChanged.request.payment`. No time left → the alert and the reason line
  under the cards both show. The design has no drawing of this alert: the place and style of the time alert of 06

## 10 — Sending in the summary and the button

- **Layer:** presentation
- **Goal:** `sending`, `cnetcheck`, `cnetfail` and the alert of P3.
- **Touch:** create `lib/features/checkout/presentation/widgets/order_send_alert.dart` · `checkout_footer.dart` (takes the send state) · ARB · their tests
- **Do NOT touch:** `HikaButton`, `InlineAlert`
- **Done when:** tests: each state → its alert and button text; idle, changed, rejected → no alert · checking and unknown gray, missing red with its second line · «إعادة المحاولة» has no price and one tap · announced · 130 % font at 360 wide, no overflow ·
  analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `OrderSendAlert` (checking gray with a spinner, unknown gray with `offlineTitle`, missing red), `CheckoutFooter(send:)` (sending, checking, arrived keep the
  spinner; unknown, missing → «إعادة المحاولة» with no price), 6 ARB keys (41 tests). The design puts the alert under «ملخص الطلب»: 11 adds it to
  `checkout_summary.dart` (not in its Touch) and passes `send:`. The checking alert is a private box (`InlineAlert` has no spinner); unknown uses the `offline` icon

## 11 — The checkout sends

- **Layer:** presentation
- **Goal:** the button of 06 sends, and the page follows the answer (Z1-Z3, Z12, Z19-Z21, P2).
- **Touch:** `lib/features/checkout/presentation/pages/checkout_page.dart` · its test
- **Rules:** `confirmed` with cash → `OrderSendRequested`; with a transfer → the temporary page (Z6) · locked and back off in `Sending`, locked with back on in `Checking`, free otherwise · a choice changed → `OrderSendDismissed` · closed → `OrderSendLeft` · `Changed` →
  `CheckoutAnswerReceived`, `CartBillOutdated`, `CartFeeChangeSeen`, and the scroll to the first alert once the times are there · `Arrived` and watched, decided when it comes: the same cart → the confirmation page in place of this one; another cart → the message of the shell · the cart gets empty in any other way → home · refusals of
  Z19-Z21 · nothing is opened over Auth, Phone or a sheet: it waits until the page is the top one
- **Do NOT touch:** the blocs and widgets of 05-10 (a bug found → its own commit, say so in `Result:`)
- **Done when:** tests: every variant of the design list at its scroll · reduced motion → a jump · a tap on a locked part → nothing · back in each state · two changes → the first alert is on the screen · offline snackbar, its retry sends; after the page is closed
  it does nothing · no profile → phone step → back, no second order by itself · maintenance, update → the config is read first · address gone → message and sheet · session lost while sending → no crash, the order is found after the sign-in · 360 × 640 at 130 %
  font, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** cash → `OrderSendRequested`, locks and back by state, `Changed` → answer, `CartBillOutdated`, `CartFeeChangeSeen` and the scroll, `Arrived` with the same cart →
  `onPlaced`, refusals Z19-Z21, `OrderSendAlert` placed in `checkout_summary.dart` (orchestrator), `ensureVisualUpdate` for the post-frame moves (70 tests).
  Outside the list: `onPlaced` → `/checkout/confirm` in `app_router.dart` and its test until 15. 15 provides `OrderSendBloc` (the app has none until then). Open:
  all out while `Unknown` / `Missing` → «إعادة المحاولة» goes to the cart; the page scrolls to the summary on checking, unknown, missing

## 12 — `OrderPlacedBloc`

- **Layer:** presentation (bloc, orders)
- **Goal:** the stored order, read once (Z22).
- **Touch:** create `lib/features/orders/presentation/bloc/order_placed_{bloc,event,state}.dart` (`WatchOrder` until the first order, then it stops) · create its test
- **Do NOT touch:** the domain and data of orders
- **Done when:** tests: order → ready, the listener is closed · offline first, then the order → ready by itself · `NetworkFailure` → offline, `NotFoundFailure` and others → failed · retry → a new listener, one at a time · closed while loading → no error ·
  analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `OrderPlacedBloc(WatchOrder)`: `OrderPlacedStarted(orderId)`, `OrderPlacedRetried`, one state `{load, order}`; followed until the first result that is not a
  `NetworkFailure` (18 tests). Any other failure ends the listener too, only the retry reads again; a retry before the start or after `ready` does nothing.
  The listener ends through a `StreamTransformer`: an `async*` kept a waiting listener after a retry or a close

## 13 — Card of the confirmation

- **Layer:** presentation (orders)
- **Goal:** the rows of `cash`, `scheduled`, `pickup`, `outrange` (Z25-Z28).
- **Touch:** create `lib/features/orders/presentation/widgets/order_placed_card.dart` · `order_placed_skeleton.dart` · `lib/features/orders/presentation/order_placed_text.dart` (title, line, time row by order) · ARB · tests mirrored
- **Do NOT touch:** `Order`, `AppConfig`
- **Done when:** tests: title, line and rows of each variant, with the numbers of the design · pickup with a set time · by phone: fee row, no time row · branch missing, without a map link → no button · count 1, 2, 3, 11 · points after delivery, after pickup, none ·
  each row is one node for screen readers · 130 % font at 360 wide, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `order_placed_text.dart` (title, line, `PlacedTimeRow`, fee, payment, points), `OrderPlacedCard({order, branch, now, onOpenMap})`, `OrderPlacedFrame`,
  `OrderPlacedSkeleton`, 13 ARB keys (52 tests). A pickup with a set time has «تم حجز طلبك». The cash design draws «وصل طلبك» and a range: Z25 kept
  (`placedAsap`, one expected time). The skeleton has no drawing (bars of `CartBillSkeleton`); a transfer shows its method name until 08

## 14 — The confirmation page

- **Layer:** presentation (orders)
- **Goal:** page 19 with its motion (Z22-Z24, Z29).
- **Touch:** create `lib/features/orders/presentation/pages/order_placed_page.dart` (takes the number when it is known) · ARB · its test
- **Do NOT touch:** `HikaStamp`
- **Done when:** tests: the stamp starts with the number before the order is here; without a number it waits for it · the rest fades in after the stamp, gray bars while the order is not here · failed and offline → the box, the stamp and both buttons stay; retry · reduced motion · «تتبع الطلب», «العودة
  إلى الرئيسية», system back → its callback once · map that fails → snackbar · 360 × 640 at 130 % font: scrolls, both buttons reachable, the stamp is not cut · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `OrderPlacedPage({number, launcher, onTrack, onHome})`: the stamp at once or when the number comes, the fade on `onDone`, skeleton, `InlineErrorBlock` with retry,
  `PopScope` → home, buttons take no tap before they show, 3 ARB keys (22 tests). No `orderId`: 15 starts the bloc and `onTrack` holds the id. Open:
  `HikaStamp` controllers use the default `AnimationBehavior`, so with the phone's reduced motion the 600 ms run about 30 ms (fix: `preserve`)

## 15 — Wiring

- **Layer:** wiring
- **Goal:** from the cart to the stamp with the real router (Z5, Z7-Z11, Z29).
- **Touch:** create `lib/features/checkout/presentation/sent_order_listener.dart` · `lib/app.dart` (the bloc and its listener, the connection) · `lib/core/di/injection.dart` (`OrderSendBloc` lazy singleton, `OrderPlacedBloc` factory) ·
  `lib/core/router/app_{router,routes}.dart` (`/order-placed/:id`, the number as `extra` · temporary `/track/:id` · `/checkout/confirm` stays for transfers only) · `lib/core/router/shell_page.dart` (messages of P4, only when not watched, or when the cart is another one) ·
  their tests, `app_router_test.dart`, `injection_test.dart`
- **Do NOT touch:** the blocs, the other routes
- **Done when:** tests with the real router: cart → checkout → confirm → the stamp, empty cart, the id is forgotten, one `placeOrder`, one order read, no `previewCart` · back and «العودة إلى الرئيسية» → home, and back from there never opens the checkout · left while
  checking: arrived → message, «عرض الطلب» → the page; missing → its message · app start with a kept id: there and the same cart → emptied and the message; another cart → only the message; not there → nothing; no id → no read · cart not read from the phone →
  nothing is emptied or forgotten · signed out while sending, then the same account → found · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `SentOrderListener` (account, connection, `CartOrdered` then `Settled`, uses `SentOrder.isStillIn`), `OrderSendBloc` in `app.dart` and DI, `/order-placed/:id`
  replaces the checkout, temporary `/track/:id`, shell messages (arrived: success, missing: error), 3 ARB keys (41 tests). Outside the list: one line each in
  `not_found_page_test`, `cart_area_listener_test`. Open: at app start the check can end under the splash, before the shell, and its message is lost

## 16 — Phone run: the first real order

- **Layer:** check
- **Goal:** real orders on `hika-dev`, and nothing sent twice.
- **Before it:** Claude checks on `hika-dev`: `counters/orders`, the branch, the areas, and that the bot of 04 sends to the test group
- **Steps (check list for the user):**
  - a cash order → the stamp, the vibration, the number · the same number in the test group · the cart is empty · back → home
  - a set time for tomorrow · pickup, with the map · قرية د
  - the page is open and Claude changes `hika-dev`, one at a time, then the tap: a price · an item out · the fee · the code · the balance · the chosen time · the area → the alert is on the screen, nothing in the group, the second tap sends
  - two changes together · every item out → «العودة إلى السلة»
  - airplane mode, then the tap → snackbar · the tap, then airplane mode at once → the gray alert → connection back → the right answer by itself, one order in the group
  - the tap, then close the app at once → open it: the message and an empty cart, or a full cart and no message, and never two orders
  - Claude switches the maintenance on → the tap → its page → off again → the cart is still there
  - biggest font · TalkBack on an alert and on the confirmation · «تقليل الحركة»
  - Claude puts all of `hika-dev` back as it was
- **Do NOT touch:** prod
- **Done when:** the user says «تمام»
- **Model:** Opus
- **Owner:** Shared
- **Status:** done
- **Result:** run on RMX2001, 2026-12-23, user's «تمام»: orders 1003-1015, none twice, every change case, offline, maintenance. The 4 around a marked bill row
  came from it. Later (user, `known-issues.md`): the tap then the app closed at once, biggest font, TalkBack, «تقليل الحركة». `hika-dev` put back

---

**Order:** 01 → … → 15 → `@code-reviewer` opus → PR → 16 (phone run) → «تمام» → merge. No `hika-dev` deploy (no backend change). 16 tasks (breakdown said 14: the sending has its own
bloc, in two tasks, and the cart got one).

**For 08:** `OrderSendRequested` for a transfer, `Arrived` with `awaitingReceipt` opens page 18 in place of 19, `TransferWaiting(orderId)` opens its sheet · `M5-19-Transfer` is one more variant of task 13 · `/checkout/confirm` goes.
**For 09:** `onDone` of the stamp starts the second of waiting before the sheet.
**For E8:** `/track/:id` becomes the tracking page · `orderDayOf` for the order cards · «جار التحضير» here and «تم الاستلام» in tracking must not clash (review O1).
**For E9:** the balance switch of the cart stays on after an order.
