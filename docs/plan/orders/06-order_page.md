# Orders / 06 — Order page

_Status: **approved** · 2026-12-23 · P1-P3 = (a), P3 texts as listed · assumptions J1-J26 confirmed (user) · changed 2026-12-25 for A25, no time on the order page (user) · changed 2026-12-26: a weak connection, J16, J19, J20 (W7 of `app_shell/00-weak-connection.md`)._

- **Goal:** one page `«طلب #1024»` for a running order: the 4 stages, the alerts of each case, the delivery or the branch, the items
  folded and open, the bill, the payment, the call and WhatsApp. No arrival time on it (A25). It follows the
  running stream of 05 with no listener of its own, and reads a past order once. Page 19 says the arrival as a range.
- **Branch:** `feat/order-page` (from `develop`)
- **API:** Firestore `orders` through 05 (`WatchMyOrders`, `GetOrder`) · `config/app` (`restaurantPhone`, new `whatsappPhone`,
  `branch`) · no callable
- **Design:** `M6-20-Track` variants `preparing` `full` `itemsopen` `received` `ontheway` `ready` `scheduled` `hold` `review`
  `reviewlong` `rejected` `late` `delayed` `byphone` `byphonefee` `offline` `loading` `error` · `M5-19-Confirm` `cash` (A3, A5) ·
  `M6-00-States`, `HO-00-Decisions` module 6
- **Out of scope:** «إلغاء الطلب», its dialog and its answers · the delivered, rated and cancelled tops, the rating, «مشكلة في
  الطلب», the sticky «إعادة الطلب», the points line (07, E9) · page 21 and the «رفع صورة جديدة» button (08) · «طلباتي» (09) ·
  reorder (10) · the Home cards, the dot, the in-app notice, moving the E7 08 waiting transfer to the stream (11) · the push tap
  (12) · any `functions/src` or Rules change · new packages (none needed)
- **Decision points for the user:** resolved (P1-P3)
- **Starts after:** orders/05 is merged in `develop` (it needs all of E7) · orders/01-04 on `hika-dev` for the phone run

## Decisions (user, 2026-12-23: P1-P3 = (a), P3 texts as listed)

- **P1 The WhatsApp number.** The page has «واتساب» next to «اتصال» (review A6), and nothing in the app knows a WhatsApp number.
  Example: the restaurant's number for calls is the landline `088 234 5678`. WhatsApp cannot open a chat with it, so «واتساب»
  would fail on every order.
  (a) a new field `config/app.whatsappPhone`, a mobile `01xxxxxxxxx` like the account phone, null until the restaurant gives it:
  the button stays and a tap says «تعذر فتح واتساب» · (b) WhatsApp uses `restaurantPhone`: no new field, but it works only when
  the call number is a mobile with WhatsApp. **My pick: (a)**
- **P2 The name of the address.** The design is not the same on two pages: `preparing` shows the area and the description only,
  `byphone` shows «بيت العائلة» first. The checkout and «عناويني» always show the name.
  Example: Ahmed has «المنزل» in [منطقة ج] and «بيت العائلة» in [قرية د]. On the order page he should see at once which one the
  courier goes to.
  (a) the name always: «المنزل», «العمل» or the typed name, then the area, the description, the phone, as in the checkout · (b) the
  typed name only, «المنزل» and «العمل» hidden · (c) never the name. **My pick: (a)**, the order copies the label already
- **P3 Texts the design does not have.** **My pick:**

  | Case | Text |
  |---|---|
  | rejected receipt, the line under the title, the 3 reasons that are not drawn on this page | «المبلغ الواصل أقل من المطلوب» · «التحويل غير ظاهر لدينا» · «الإيصال مرتبط بطلب آخر» |
  | the message WhatsApp opens with | «استفسار عن الطلب #1024» |
  | WhatsApp did not open, snackbar | «تعذر فتح واتساب» |
  | the title before the order and its number are known | «طلب» |

## Assumptions (user confirmed, 2026-12-23)

**What the page shows**
- J1 One route `/track/:id` (breakdown A22), the number as `extra` when the caller knows it (page 19, later the list and Home). The
  title is «طلب #1024» as soon as the number is known, «طلب» before
- J2 Parts in the order of the design: alert (only when there is one) · 4 stages · «التوصيل» or «الاستلام من الفرع» ·
  «الأصناف» folded · «الحساب» · «الدفع» · «اتصال» and «واتساب» side by side. The phone icon on top calls at once. No help sheet
- J3 No status card and no arrival time on the page (A25): no range, no pickup time, no «جاهز من», no title over the stages. The
  times that stay are the drawn ones: the done stages (J10), the hold end in its alert (J7), the accept in «الدفع» (J14), «آخر
  تحديث» offline (J16). The arrival range is on page 19 (J23) and on the Home card (11)
- J4 Scheduled = a slot order while `received`: the page looks like any `received` order, with no day and no slot (as drawn)
- J5 A delay (`time.delayedAt`) changes nothing on the page: its push says the new time (02). Late (`lateAt`) adds the alert only.
  The app never decides «late» from its own clock (E7 A17)
- J6 Dropped with the status card (A25): the page has no title of its own state, the stages say it
- J7 One alert at a time, the first that applies: hold (`awaitingReceipt`: «بانتظار صورة الإيصال», «الطلب محجوز حتى 10:05 م»,
  «رفع الإيصال» → page 18 of E7 08) · rejected («نحتاج صورة أخرى للإيصال» with the reason, J9) · review too long (`reviewLateAt`
  while `underReview`, with the call) · review («الدفع قيد المراجعة», «نراجع الدفع خلال 10 دقائق عادة» from `reviewMinutes`) ·
  late (with the call) · by phone before the fee («يتصل بك المطعم لتحديد رسوم التوصيل ووقت الوصول»; an order with `waitsForOpening`
  says the sentence of page 19 in its place: «يتصل بك المطعم بعد الساعة 11:00 ص …», closed by hand «… بعد الفتح …»,
  checkout_payment/10 P2, 2026-12-25)
- J8 Dropped with the status card (A25): the hold end is in its alert (J7), the rejected alert has the reason only (J9)
- J9 The rejected alert has the reason only (P3), no button: «رفع صورة جديدة» and page 21 are 08. Until 08 a rejected order is
  answered by a call (the phone icon, «اتصال»)
- J10 The stages, always 4 (A4): delivery «تم استلام الطلب» «قيد التحضير» «في الطريق» «تم التوصيل», pickup with «جاهز للاستلام»
  «تم الاستلام». A transfer has «تأكيد الدفع» in place of the first: current until the payment is accepted, then done with
  `payment.confirmedAt`. Stages before the current one are done with their time from `stageAt`; the current one is marked with no
  time; the first is done with `createdAt` while it is the current one (`received`, scheduled), as drawn. «رجوع خطوة» removes a time:
  the stage is not done any more
- J11 «التوصيل»: the address name (P2), the area, the description, the phone of the order (`contact.phone`, in `0112 345 6789`
  groups). Pickup: «الاستلام من الفرع», the branch of the config and «فتح في الخرائط»; what the config does not have is not shown
  (E7 Q13). The phone and the address never in a log or a `toString` (E7 U23)
- J12 «الأصناف»: «3 أصناف» counts the lines as page 19 (E7 Z27). Folded while running, a tap opens it in place and closes it
  (local state, `setState`). Each line: «1×», the name, the size, the add-on, flavor and meal pick names stored on the order (05 K3),
  «ملاحظة» with the note, the line price. The names of the day of the order, never today's menu
- J13 «الحساب»: «المجموع», «خصم الكود» only when used, «رسوم التوصيل» (pickup: no row · free: «مجانا» · by phone before the
  fee: «تحدد بالهاتف» and «الإجمالي» with «بدون التوصيل» · after it: the fee and the new total, A5), «الرصيد» only when used,
  «الإجمالي». All from `Order.bill` (05), never priced again
- J14 «الدفع»: cash «الدفع نقدا» with «للمندوب عند الاستلام» or «في الفرع عند الاستلام» · a transfer: the method name, then
  «بانتظار الإيصال» · «قيد المراجعة» · «الإيصال مرفوض» · «تم تأكيد الدفع 9:16 م». No receipt picture on this page
- J15 «اتصال» and the phone icon: `restaurantPhone` with `dialPhone` (a missing number → «تعذر فتح الاتصال», as E7). «واتساب»:
  `https://wa.me/20…` with the message of P3, opened outside the app; a missing or bad number → «تعذر فتح واتساب» (P1)
- J16 Loading: the bars of `loading` (the stages card and one block, no status card) with «جار تحميل حالة الطلب» for screen readers
  · error: «تعذر تحميل حالة الطلب»,
  «يمكن المحاولة مرة أخرى بعد لحظات», «إعادة المحاولة» (a missing order too: it is never a page a customer opens by hand) ·
  no network at all: the page stays with «لا يوجد اتصال بالإنترنت» and «آخر تحديث 9:12 م» = the last live answer; never live on this page →
  no second line.
  **A weak connection (W7, 2026-12-26):** a running order shows the bars 3 seconds at most, then the copy of the phone, which corrects itself when the answer comes. Nothing says that it
  is the copy, and no bar shows (accepted by the user). An order that the stream already has shows with no wait. No answer and no copy → the weak screen of
  `app_shell/05` with its retry
- J17 Cancel is 07. The design draws «إلغاء الطلب» on `review`, `reviewlong` and `rejected`, but the rule (A19, D5) is a transfer
  until its receipt is sent: 07 follows the rule (`canCustomerCancel` of 05), not these three pictures
- J18 An order that is `delivered` or `cancelled` (a past one, or one that ends while the page is open): in 06 the page shows the
  delivery, the items open, the bill, the payment and the call, with no alert and no stages. 07 adds its tops. No temporary code
  that 07 has to remove

**Where the order comes from (05 P1, D3)**
- J19 One app-lifetime `MyOrdersBloc` on `WatchMyOrders(uid)`, started for a signed-in account by `MyOrdersAccountListener` next to
  `CartAccountListener`, stopped for a guest. It keeps the running list, every order that ended in this session by id, the unread
  ids, live or copy, waiting (05 K8), and the time of the last live answer. 09, 11 and 12 read the same bloc
- J20 `OrderPageBloc` (one per page) gets what the stream knows of its id from `OrderPageListener`: running → that order, followed
  with no read · ended → that order, final · unread → error with «إعادة المحاولة» = `GetOrder` · not in the stream once it has
  answered, from the server or from the copy → `GetOrder` once (a past order, another phone), 10 seconds at most (05 K14). A `GetOrder` answer is replaced by the stream when the stream brings the
  same order running
- J21 The account signs out while the page is open → the page closes to Home
- J22 No clock in the blocs except the time of the last live answer. The page has no ticker

**Page 19 (A3, A5)**
- J23 `placedAsap` becomes «وصل طلبك إلى المطعم والوصول المتوقع بين 9:30 و 9:50 م», the row label «الوصول المتوقع» and the
  value «9:30 – 9:50 م»: 10 minutes before and after the server's `expectedAt`, seconds dropped first (A3). The two texts
  come from `timeBetween` and `slotRange`, already in the app. Slot, pickup and by phone texts of E7 07 do not change. Plan
  checkout_payment/07 is not edited (breakdown «Doc updates»)

**Config and checks**
- J24 `whatsappPhone` (P1) is read like `restaurantPhone`: blank = null, the seed writes `null` only where the key is missing, so a
  number typed on `hika-dev` survives a re-run. The user gives a test number for `hika-dev` before the phone run, never written in
  a file
- J25 Every new text in `app_ar.arb` + `app_en.arb`, `flutter gen-l10n` in the task that uses it, no tashkeel, no punctuation
- J26 360 × 640 at 130 % font: no overflow, the page scrolls, «اتصال» and «واتساب» stay side by side (two lines of text inside a
  button when needed)

## How it works

```
AuthBloc ─▶ MyOrdersAccountListener ─▶ MyOrdersBloc (app) ─ WatchMyOrders(uid) ─▶ running · ended · unread · isLive · lastLiveAt
                                              │
/track/:id (number?) ─▶ OrderPage ─ OrderPageListener ─▶ OrderPageBloc(id) ── not in the stream ─▶ GetOrder(id) once
                                                              │
                         order ─▶ alertOf · stagesOf (pure, domain) ─▶ the parts of the page
page 19 ─▶ arrivalRangeOf(expectedAt) ─▶ «بين 9:30 و 9:50 م»
```

## Shape

```
lib/features/orders/domain
  Order              + contactPhone · DeliveredTo + label: AddressLabel (address domain)
  utils/order_arrival.dart   arrivalRangeOf(expectedAt) → (from, to)
  utils/order_stages_view.dart   StageStep(kind, state: done(at) | current | todo) · stagesOf(order) → 4 steps
                                 StageKind received · confirmPayment · preparing · onTheWay · ready · delivered · pickedUp
  utils/order_alert_view.dart    alertOf(order) → OrderAlert hold · rejected(reason) · reviewLong · review
                                 · late · byPhone(waitsForOpening?) · none
lib/features/app_config   AppConfig + whatsappPhone
lib/core/launcher          UrlLauncherService.openWhatsApp(phone, text) · openWhatsApp(context, …) helper
lib/features/orders/presentation
  bloc/my_orders_{bloc,event,state}.dart   MyOrdersAccountChanged(uid?) · MyOrdersRetried
                                           state: uid? · running · ended (by id) · unread · isLive · lastLiveAt? · load: waiting(hasCopy) | ready | failed
  bloc/order_page_{bloc,event,state}.dart  OrderPageStarted(id, number?) · OrderPageSourceChanged(source) · OrderPageRetried
                                           state: id · number? · order? · load: loading | ready | offline | weak | failed · isOffline · lastLiveAt?
  my_orders_account_listener.dart · order_page_listener.dart
  pages/order_page.dart · widgets/order_{alert,stages,place_section,items_section,bill_section,payment_section,contact_row}.dart
```

The blocs know no other bloc (as E7). The listeners connect them.

## Server calls

Free limits: Firestore 50,000 reads a day.

| Moment | Reads | Notes |
|---|---|---|
| the page of a running order | 0 | the order is in the stream (05), one read per change is already counted there |
| the page of a past order, or one not in the stream | 1 | `GetOrder`, once; no answer in 10 seconds or no network → the phone's copy |
| an order that ends while the page is open | 0 more | 05 P1 read it once already |
| call, WhatsApp, the config | 0 | the config is read by the app already |
| until 11 | +1 per change of a waiting transfer | E7 08 still follows its own order beside the stream; 11 removes it |

A customer who opens the page of a running order 10 times reads nothing more. Far under the limits.

---

## 01 — Address name and contact phone

- **Layer:** domain + data
- **Goal:** the order gives the address label and the contact phone (P2, J11).
- **Touch:** `lib/features/orders/domain/entities/order.dart` (`DeliveredTo.label`, `Order.contactPhone`; neither in `toString`) ·
  `lib/features/orders/data/models/order_model.dart` · `lib/features/address/data/models/address_model.dart` (its label reader made
  public, `readAddressLabel(map)`, no change of behavior) · `test/helpers/order_samples.dart` · `order_test.dart`,
  `order_model_test.dart`, `address_model_test.dart`
- **Do NOT touch:** `AddressLabel`, the rest of `Order`
- **Done when:** tests: home, work, other with its name · a missing or unknown label, a name on home → the E7 errors · the phone read
  · a missing or bad phone → `FormatException` · pickup has no label · `toString` shows neither · address tests unchanged · analyze
  clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — WhatsApp number in the config

- **Layer:** data (config) + seed
- **Goal:** `config/app.whatsappPhone` (P1, J24).
- **Touch:** `lib/features/app_config/domain/entities/app_config.dart` (`whatsappPhone`, blank = null) · its test ·
  `functions/seed/config-data.ts` (`whatsappPhone: null`) · `functions/test/unit/seed/config-data.test.ts`
- **Do NOT touch:** the other config keys, `functions/src`, Rules
- **Done when:** tests: a number read · null, blank and missing → null · the seed adds the key only when it is missing · analyze
  clean · `flutter test` and `npm test` in `functions/` pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — WhatsApp link

- **Layer:** core
- **Goal:** open a WhatsApp chat with a ready message (J15, P3).
- **Touch:** `lib/core/launcher/url_launcher_service.dart` (`openWhatsApp(phone, text)`: `01` + 9 digits after `normalizePhone` →
  `https://wa.me/20{10 digits}?text=…`, outside the app) · create `lib/core/launcher/open_whatsapp.dart` (snackbar «تعذر فتح
  واتساب» on failure, like `dial_phone.dart`) · ARB · their tests
- **Do NOT touch:** `dial`, `openStore`, `openWebPage`
- **Done when:** tests: the exact link, the text encoded · spaces and Arabic digits accepted · null, blank, a landline, a wrong
  length → `LaunchFailure`, nothing launched · `launch` false → `LaunchFailure` · the helper shows the snackbar once · analyze clean
  · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — Arrival range rule

- **Layer:** domain (pure)
- **Goal:** the range around the server's time, for page 19 (J23) and later the Home card (11).
- **Touch:** create `lib/features/orders/domain/utils/order_arrival.dart` (`arrivalRangeOf(expectedAt)` → `from`, `to`) · its test
- **Do NOT touch:** the entities
- **Done when:** tests: 9:40 م → 9:30-9:50 · seconds dropped · 11:55 م → 11:45 م-12:05 ص of the next day · analyze clean · no
  `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — Stages rule

- **Layer:** domain (pure)
- **Goal:** the 4 steps with done, current and todo (J10).
- **Touch:** create `lib/features/orders/domain/utils/order_stages_view.dart` (`stagesOf(order)`) · its test
- **Do NOT touch:** `OrderStages` (05)
- **Done when:** tests: delivery and pickup in each running status · a transfer waiting, under review, rejected → «تأكيد الدفع»
  current · accepted → done at `confirmedAt` · scheduled → the first done · back a step → that stage todo again · always 4 · analyze
  clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — Alert rule

- **Layer:** domain (pure)
- **Goal:** which one alert (J7).
- **Touch:** create `lib/features/orders/domain/utils/order_alert_view.dart` (`alertOf(order)`) · its test
- **Do NOT touch:** the entities
- **Done when:** tests: each alert of J7 from its order · the order of J7 when two apply (rejected and
  late, review too long and late, by phone and late) · the 4 rejection reasons · by phone after the fee, a delay, scheduled →
  none · by phone waiting for the opening, with and without its hour · `delivered`, `cancelled` → none · analyze clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — `MyOrdersBloc`

- **Layer:** presentation (bloc)
- **Goal:** the running stream for the whole app (J19).
- **Touch:** create `lib/features/orders/presentation/bloc/my_orders_{bloc,event,state}.dart` (`WatchMyOrders`, a clock injected for
  `lastLiveAt`) · its test
- **Do NOT touch:** the use cases
- **Done when:** tests (`bloc_test`): an account → loading → the list · waiting with and without a running order in the copy · a copy, then the server's list → both, `lastLiveAt` from the second only · ended orders kept by id across emissions, the same id running
  again (another phone) → back in running · unread kept until retried · live and copy, `lastLiveAt` only from live ones · a failure
  item → failed, the next list → ready · another account → the old stream cancelled, everything cleared · null → idle, no stream ·
  closed → the stream cancelled · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — `OrderPageBloc`

- **Layer:** presentation (bloc)
- **Goal:** one order for its page, from the stream or one read (J20, J21).
- **Touch:** create `lib/features/orders/presentation/bloc/order_page_{bloc,event,state}.dart` (`GetOrder`) · its test
- **Do NOT touch:** `MyOrdersBloc`
- **Done when:** tests: running → ready with no read · the stream moves it → the new order · ended → that order, no read · unread
  → failed · not in an answered stream → one `GetOrder` · a stream that has not answered → waits, no read · `NetworkFailure` →
  offline, `WeakConnectionFailure` → weak, others → failed · a copy of the stream → ready, not marked · the network gone and back → `isOffline` on and off, the order stays · retry → one read at a time (`droppable`) · the stream brings it running after a read → follows the
  stream · the number from the order replaces the `extra` · signed out → `closed` · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — Alert

- **Layer:** presentation (widgets)
- **Goal:** the alert of each case, at the top of the page (J7, J9).
- **Touch:** create `lib/features/orders/presentation/widgets/order_alert.dart` · ARB · its test
- **Do NOT touch:** `InlineAlert` (used as it is)
- **Done when:** widget tests with the texts and numbers of `hold`, `review`, `reviewlong`, `rejected` (each reason), `late`,
  `byphone` and its two waiting sentences · no alert → nothing drawn, no gap · the call action of late and review too long, «رفع الإيصال» → their callbacks once ·
  360 wide at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 10 — Stages

- **Layer:** presentation (widget)
- **Goal:** the 4 steps as drawn (J10).
- **Touch:** create `lib/features/orders/presentation/widgets/order_stages.dart` · ARB · its test
- **Do NOT touch:** the rule (05)
- **Done when:** tests: the words of delivery, pickup and transfer · done with the time, current marked, todo empty · «مراحل الطلب»
  for screen readers, each step read with its state · 360 wide at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 11 — Delivery and items

- **Layer:** presentation (widgets)
- **Goal:** «التوصيل» or «الاستلام من الفرع», and «الأصناف» folded and open (J11, J12).
- **Touch:** create `lib/features/orders/presentation/widgets/order_place_section.dart` · `order_items_section.dart` · ARB · tests
  mirrored
- **Do NOT touch:** the cart and checkout widgets (copy their look, not their code, when it does not fit)
- **Done when:** tests: name, area, description, phone in groups · pickup with the branch and the map link, missing parts not shown,
  a map that fails → snackbar · folded «3 أصناف», a tap opens, a tap closes, the state read by screen readers · each line kind: item
  with size and add-ons, flavors with counts, a meal with its picks, a note, quantity 2 · 360 wide at 130 % · analyze clean · tests
  pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 12 — Bill and payment

- **Layer:** presentation (widgets)
- **Goal:** «الحساب» and «الدفع» (J13, J14). The payment row has the small `PaymentMark` of `checkout_payment/12` (24), for cash too, in place of the line
  icon (`checkout_payment/00-payment-logos.md` L4, L6, user, 2026-12-26).
- **Touch:** create `lib/features/orders/presentation/widgets/order_bill_section.dart` · `order_payment_section.dart` · ARB · tests
  mirrored
- **Do NOT touch:** `Order`
- **Done when:** tests: the sample bill 445, −50, 25, −17, 403 · no code, no balance → no rows · free · pickup · by phone before
  (378 «بدون التوصيل») and after (40, 418) · cash delivery and pickup · Vodafone Cash and InstaPay in each transfer state, with the
  time of the accept · the mark of each method · 360 wide at 130 % · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 13 — The order page

- **Layer:** presentation (page)
- **Goal:** the whole page with its states (J1, J2, J15-J18, J26).
- **Touch:** create `lib/features/orders/presentation/pages/order_page.dart` · `widgets/order_contact_row.dart` ·
  `widgets/order_page_skeleton.dart` · ARB · tests mirrored
- **Do NOT touch:** the blocs, the parts of 09-12
- **Done when:** tests with a mocked `OrderPageBloc`: the parts in the order of J2 for a running order · no arrival time for a
  running, a scheduled, a delayed, a pickup and a `ready` order (A25) · a past one with no top (J18)
  · loading bars · error and retry · no network with «آخر تحديث 9:12 م» and without it · the copy on a weak connection → no bar · the weak screen and its retry · the phone icon, «اتصال» → the dialer, «واتساب»
  → the link with the order number · a launch failure → its snackbar · title «طلب» then «طلب #1024» · back → its callback · 360 ×
  640 at 130 %: scrolls, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 14 — Page 19 says the range

- **Layer:** presentation (orders)
- **Goal:** the cash confirmation as `M5-19-Confirm` `cash` (A3, A5, J23).
- **Touch:** `lib/features/orders/presentation/order_placed_text.dart` · `widgets/order_placed_card.dart` · ARB (`placedAsap`,
  `placedArrival`) · their tests. The range from `arrivalRangeOf` (04)
- **Do NOT touch:** the slot, pickup and by phone texts · `order_placed_page.dart` · `timeBetween`, `slotRange` (used as they are)
- **Done when:** tests: «وصل طلبك إلى المطعم والوصول المتوقع بين 9:30 و 9:50 م» · the row «الوصول المتوقع» «9:30 – 9:50 م» ·
  across midnight «11:45 م – 12:05 ص» · the other variants unchanged · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 15 — Wiring

- **Layer:** wiring
- **Goal:** the page behind `/track/:id` with the real router and the app-lifetime stream (J1, J19-J21).
- **Touch:** create `lib/features/orders/presentation/my_orders_account_listener.dart` · `order_page_listener.dart` · `lib/app.dart`
  (`MyOrdersBloc` and its listener; `OrderPageListener` gives `OrderPageBloc` «no network at all» from `ConnectivityBloc`) · `lib/core/di/injection.dart` (`MyOrdersBloc` lazy singleton, `OrderPageBloc` factory, the
  launcher if not there) · `lib/core/router/app_{router,routes}.dart` (`/track/:id` opens `OrderPage`, the number as `extra`; the
  temporary page of E7 07 goes) · their tests, `app_router_test.dart`, `injection_test.dart`
- **Do NOT touch:** the blocs, the other routes, `WaitingTransferBloc` (11)
- **Done when:** tests with the real router: page 19 «تتبع الطلب» → the page with its number · the stream moves the order → the page
  follows with no read · a past id → one read · the order ends while open → its end, no second read · sign out → Home · guest → no
  stream · another account → a new stream · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 16 — Phone run

- **Layer:** check
- **Goal:** the page with real orders and real taps on `hika-dev`.
- **Before:** orders/01-04 and 13 deployed on `hika-dev` · the user's test WhatsApp number in `config/app.whatsappPhone` on `hika-dev`
  (J24, guided one step at a time)
- **Steps (check list for the user):** a cash order → page 19 says the range → «تتبع الطلب» · the page starts with the
  stages, no time over them · taps in the orders group: «بدء التحضير», «خرج للتوصيل», «تم التوصيل» → the page follows each without
  leaving it · «تأخير 15» → nothing changes on the page · items open and close · call and WhatsApp ·
  airplane mode → the offline bar · answers held (the proxy of `app_shell/05` task 17) → the page after 3 seconds with no bar, then the new stage by itself · a pickup order, «خلص» in the kitchen group → «جاهز للاستلام» · a transfer: hold, receipt sent, review, accepted · a rejected
  receipt (reason only, no button until 08) · a by phone area → the alert, then the fee tap → 418 · a delivered order → no top until 07
- **Done when:** the user says «تمام» or names a difference (a new task)
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → … → 15 → `@code-reviewer` opus → PR → 16 (phone run) → «تمام» → merge → `hika-dev`: `seed:config` from `develop`
(the new key). 16 tasks (breakdown said 15: the WhatsApp number and link got their own tasks).

**For 07:** the tops of `delivered` and `cancelled` sit where J18 leaves room · «إلغاء الطلب» under «اتصال» and «واتساب» with
`canCustomerCancel` · the delivered page opens the items.
**For 08:** the rejected alert of 09 gets «رفع صورة جديدة» → page 21 · the reason texts of P3 are reused there.
**For 09:** `MyOrdersBloc` gives «الحالية» · a card opens `/track/:id` with the number as `extra`.
**For 11:** `arrivalRangeOf` gives the Home card range, the titles and the other times are 11's own · `MyOrdersBloc` replaces the E7
  08 follow.
**For 12:** a push tap opens `/track/:id` with no number.
