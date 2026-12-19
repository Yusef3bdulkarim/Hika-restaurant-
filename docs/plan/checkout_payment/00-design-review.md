# E7 checkout_payment · Design review

_Started 2026-12-19. Step 1 of E7: agree design changes here → Claude Design prompt → re-pull → breakdown._

Scope: `M5-16-Checkout` (20 variants) · `M5-17-Time` (7) · `M5-18-Transfer` (13) · `M5-19-Confirm` (8) + `M5-19-Story`.
Skipped: `M2-GS-Checkout` (guest sheet, obsolete by cart review K1). Receipt rejected (`M6-21`) is E8.

---

## Current design

- **16 checkout**, one page, about 1560 px with everything: delivery / pickup switch · address card («تغيير») · time (as soon
  as possible about 45 minutes / a set time) · phone («تغيير») · payment, 3 cards (cash, Vodafone Cash, InstaPay) · notes
  for the courier · summary (items folded, bill, points) · «تعديل السلة» · sticky «تأكيد الطلب · 403 ج.م», or «متابعة إلى
  التحويل» for a transfer
  - first time: the old address form sits inside the page, with the switch «حفظ هذا العنوان»
  - changes at confirm: price, sold out, as soon as possible ended, fee, code, balance → alert above the bill, the row
    is highlighted, the button has the new total · no answer from the server: «جارٍ التأكد من وصول طلبك» → «لم يصل الطلب»
- **17 time sheet**: tabs today / tomorrow, 30-minute slots in 3 columns («المساء», «بعد منتصف الليل»), full slots
  disabled «مكتمل», then «تأكيد الوقت»
- **18 transfer**: the order exists already (#1024) and is held until 10:05 م · step 1: amount + copy, wallet number or
  InstaPay address + copy · step 2: receipt picture (camera / gallery), optional sender number · «الدفع نقداً بدلاً من
  التحويل» · «إرسال الإيصال» · back opens a sheet · hold over: order cancelled, items go back to the cart
- **19 confirmation**: stamp with the order number, one line, card (arrival, address, total, payment), points, «تتبع الطلب»,
  «العودة إلى الرئيسية», bottom nav · first order: notification permission sheet

Approved rules that stay: hold 1 hour (admin) · one picture at a time, 3 attempts · hold is extended while a picture
uploads · slots of 30 minutes, today and tomorrow · no question about change for cash · stamp motion · server prices decide.

## Research (2026-12-19)

### Checked sources (page opened)

| Finding | Source | Type |
|---|---|---|
| Time choice: one long list of dates and times was hard, day first then time worked. A user missed that the times had moved to another day | [Baymard 2022](https://baymard.com/blog/food-delivery-takeout-launch) | tested |
| 55 % order within 15 minutes of deciding → keep the day and time choice short | [Baymard 2026 survey](https://baymard.com/research-articles/food-delivery-and-takeout-quantitative-ux-insights-2026) | survey, US, 1,113 |
| Unexpected fees would stop an order for 54 % · no new cross-sells in checkout | same | survey · advice |
| In 8 food apps «fulfillment timing and tipping were presented without the detail needed to commit» | [Baymard 2026 benchmark](https://baymard.com/research-articles/food-delivery-and-takeout-ux-benchmark-2026) | expert review |
| People ask what happens after ordering: who calls, how to reach the courier (the phone case was a grocery app) | Baymard 2022 | tested |
| Changing delivery to pickup did not save, and back cleared the order (Domino's) | Baymard 2022 | tested |
| Optional fields slow people: 30 % stopped at «Address Line 2» · most sites need 8 fields only | [Baymard forms](https://baymard.com/blog/checkout-flow-average-form-fields) | tested · benchmark |
| Confirmation page: order summary and expected arrival always shown | [Baymard confirmation](https://baymard.com/research-articles/order-confirmation-page) | advice |
| Ask for notifications where the reason is clear | [Apple](https://developer.apple.com/tutorials/data/documentation/usernotifications/asking-permission-to-use-notifications.md) | platform advice |
| A transfer cannot be cancelled after it succeeds · InstaPay can share a link or QR that fills in the receiver | [Egyptian Streets 2026](https://egyptianstreets.com/2026/01/04/inside-egypts-instapay-economy-how-instant-payments-are-changing-access-for-a-new-generation/) | press |
| InstaPay fee 0.1 %, from 0.50 to 20 ج.م | [Egyptian Streets 2025](https://egyptianstreets.com/2025/04/03/instapay-now-charging-transfer-fees) | press |
| The sender pays it · InstaPay can send to a Vodafone Cash number · wallet to an InstaPay address is not confirmed | [Kareem Wallet](https://www.kareemwallet.com/2026/11/instapay-vs-vodafone-cash.html) | blog |
| Vodafone Cash fee 1 ج.م to a Vodafone wallet, 0.5 % up to 15 ج.م to another wallet | [Banks Egypt](https://banksegypt.com/vodafone-cash) | blog |
| The picture is not proof: staff must see the money in the wallet or bank app, match the amount, and watch for edited or old screenshots | [Beealy](https://beealy.com/blog/instapay-wallet-transfer-screenshot) | vendor blog |
| Restaurant app in Egypt: cash, card or mobile wallet | [Roma Pizza](https://apps.apple.com/app/id6743348266) | store listing |

### Seen in search results only (page not opened)

- honestbee: only 1 user managed to change the address in checkout → edit button on the address itself
- Google Play: an app with a rare need for photos must use the system photo picker, which needs no permission

### Not found

Talabat FAQ and the Medium / UX Collective case studies refused the fetch (403). No public study of the Talabat, Pizza Hut
or Domino's Egypt checkout. Whether InstaPay shows the receiver's name before sending: not found.

### What the apps do (from knowledge of the apps, not re-checked today)

| Part | Talabat | Uber Eats / DoorDash | Domino's / Pizza Hut |
|---|---|---|---|
| Shape | one page | one page | several steps |
| Delivery or pickup | before or in the cart | switch on top | first step |
| Time | as soon as possible, schedule in some places | standard / schedule as two choices | now / later |
| Payment | one row with the chosen method, «change» opens the list | same | list |
| Bill | at the end, total in or above the button | same | same |

### Hika vs the apps

- **Ahead:** fees, code and balance settled in the cart · every change at confirm is named and highlighted · a lost
  connection is checked before saying the order failed · day first, then time (what Baymard's test favours)
- **Behind:** long page with the payment out of sight while the confirm button is already active · two optional text
  fields · the confirmation has no items · the transfer step trusts the picture alone

## Points (discussed one by one)

### 16 checkout

| # | Point | My pick | Decision |
|---|---|---|---|
| L1 | **Long page (about 1560 px)**: the confirm button is active before the customer sees the payment method or the bill | one page still, shorter: payment as one row («الدفع نقدا» + «تغيير» → sheet with the 3 methods), phone as a row inside the address card, no notes (L3) → about 1.2 screens | (b): stays as drawn |
| L2 | **First address**: the old form is drawn inside checkout, and E6 changed the form | no form in the page: card «إضافة عنوان التوصيل» opens the E6 page (7C) and comes back with the address chosen · only an area was chosen in the cart → the card shows it with «إكمال العنوان» · «تغيير» opens the E6 sheet «التوصيل إلى» | ✓ |
| L3 | **Notes for the courier** repeat «وصف المكان», which E6 A3 made the courier note | drop the field | ✓ |
| L4 | **Phone «تغيير»**: for this order or for the account? not defined, not drawn | this order only, small sheet with one field, the account phone is the default | ✓ |
| L5 | **Changes at confirm**: the alert is down in the summary, the customer may not see it | scroll to the alert, nothing is sent until a second tap · add the missing cases: below the minimum after a sold out line, all lines sold out, area closed, set time gone | ✓ |
| L6 | **Pickup**: minimum order (open since cart review C2) · payment text says «للمندوب» · the phone line says «يتصل المندوب» | no minimum on pickup · «في الفرع عند الاستلام» · «يتصل المطعم» | ✓ |

### 17 time

| # | Point | My pick | Decision |
|---|---|---|---|
| S1 | **First slot**: closed variant offers 11:00 ص, the opening minute, but the food needs 45 minutes | first slot = opening + the area time (pickup: the pickup time), rounded up to the half hour · last slot ends at closing | ✓ |
| S2 | **«مكتمل» slots** need a number of orders per slot that nobody has set, and a counter on the server | drop it in v1 | ✓ |
| S3 | **Tomorrow is not drawn**: up to 32 slots from 11:00 ص to 3:00 ص | three titles «الظهر» «المساء» «بعد منتصف الليل», one scrolling list | ✓ |

### 18 transfer

| # | Point | My pick | Decision |
|---|---|---|---|
| T1 | **Hold of 1 hour near closing or near the set time**: ordered at 2:40 ص, held until 3:40 ص, the restaurant is closed | the hold ends at the earliest of: 1 hour · closing · the last moment that still makes the set time | ✓ |
| T2 | **Sender number is optional**, and a picture alone proves nothing | Vodafone Cash: required, one tap fills in the account phone · InstaPay: sender name or address, optional | ✓ |
| T3 | **Transfer fee** is not mentioned, so less than the total may arrive | line «رسوم التحويل على المرسل ويجب أن يصل المبلغ كاملا» | no fee line, text stays |
| T4 | **«فتح InstaPay»** has no known way to open the app on the right page | the restaurant's InstaPay payment link from the admin config · no link → no button | ✓ |
| T5 | **«يستمر الرفع حتى لو أُغلقت الصفحة»** cannot be promised once the system closes the app · «الصورة كبيرة» will almost never happen, the app compresses the picture first | drop the sentence and the «toobig» variant · upload goes on inside the app, and starts again when the app opens | ✓ |
| T6 | **Wrong method chosen**: only cash is offered instead, no way from Vodafone Cash to InstaPay | «تغيير طريقة الدفع» → sheet with the other two methods | ✓ |
| T7 | **Hold over, items return to the cart**: not defined when the cart has new items | cart empty → they return · cart has items → it stays as it is, button «إضافة الأصناف إلى السلة» | ✓ |
| T8 | **A second order while one waits for its transfer** | one waiting transfer at a time: the confirm button leads to it | ✓ changed: blocks a second transfer only |

### 19 confirmation

| # | Point | My pick | Decision |
|---|---|---|---|
| O1 | **«جارٍ التحضير»** right after sending, before the restaurant has seen the order | «وصل طلبك إلى المطعم» | (b): text stays |
| O2 | **No items**, and pickup has no way to the branch | row with the number of items · pickup: «فتح في الخرائط» | ✓ |
| O3 | **Bottom nav with a «0» badge** on a page that has its own two exits | no nav, as on the tracking page | ✓ |
| O4 | **Permission sheet** covers the stamp | opens after the stamp ends, once, only when the permission is not given yet | (b): twice at most, new look |

### Conflicts with approved rules

| # | Design | Rule | Fix | Decision |
|---|---|---|---|---|
| K1 | offline banner and a disabled button | offline policy 2026-12-10 · cart: button active, snackbar on tap | no banner · snackbar «لا يوجد اتصال بالإنترنت» + «إعادة المحاولة» | |
| K2 | kilometers, «الموقع محدد», «خارج نطاق التوصيل», apartment samples | E6 D2, D4, L3, A3 | E6 card and «يحددها المطعم عند التواصل» | |
| K3 | 267 points (13.35) · the code row still shows −50 after the code was removed | points rounded down to the pound: 260 points, 13 ج.م | fix the numbers in every variant | |
| K4 | «·» in the button, tashkeel, «؟» «،» «( )» «...» | app text rule · cart button W6 (total inside) | copy list in the prompt | |

## For the breakdown

- The transfer sheet says the receipt can be uploaded later «من الرئيسية», and «تتبع الطلب» opens tracking: both are E8
- The permission sheet promises notifications, order push is E8

## Agreed changes

Discussed one by one with the user (from 2026-12-19).

- **L1** ✓ (b), not my pick: the page keeps its current shape · the 3 payment methods stay open as cards, the phone keeps its
  own card · no payment sheet in checkout
- **L2** ✓ no address form inside checkout: one form in the whole app, the E6 page (7C) · no address: card «إضافة عنوان
  التوصيل» opens 7C, saving comes back with the new address chosen · only an area chosen in the cart: the card shows the
  area and its fee with «إكمال العنوان», which opens 7C with the area filled in · saved addresses: «تغيير» opens the E6
  sheet «التوصيل إلى» · the switch «حفظ هذا العنوان» goes, the address is always saved · `M5-16-FirstTime` and `-Missing`
  are redrawn with the card
- **L3** ✓ the field «ملاحظات للمندوب» is removed from checkout · «وصف المكان» in the address is the only courier note
  (E6 A3) · a note for one order only has no place in the app, the courier calls
- **L4** ✓ «تغيير» next to the phone changes it for this order only: small sheet with one field, same phone rules as the
  account phone (`01` + 9 digits) but a number used by another account is accepted · the account phone never changes and is
  the default again in the next order · the sheet is a new drawing
- **L5** ✓ something changed at confirm: the order is not sent, the page scrolls to the alert by itself, the changed row is
  highlighted, the button has the new total, and only a second tap sends · 4 new cases: below the minimum after a sold out
  line (the missing amount, button «تعديل السلة») · all lines sold out (button «العودة إلى السلة») · area closed (alert at
  the address, «تغيير العنوان» or pickup) · the set time is gone (alert at the time, «اختيار وقت آخر»)
- **L6** ✓ no minimum order on pickup (closes cart review C2) · pickup texts: under cash «في الفرع عند الاستلام», under the
  phone «يتصل المطعم بهذا الرقم عند الحاجة» · transfer stays available on pickup
- **S1** ✓ first slot = opening time, or now when the restaurant is open, + the area time (pickup: the branch pickup time),
  rounded up to the next half hour: 11:00 + 45 minutes → 12:00 – 12:30 · the last slot is 2:30 – 3:00 ص, deliveries go on
  until closing (user) · follows from it, told to the user: as soon as possible stops when now + the area time passes
  closing (45 minutes → 2:15 ص), this is the «انتهى استقبال الطلبات الفورية» case
- **S2** ✓ no full slots in v1: every slot shown can be chosen, «مكتمل» goes from all the variants of `M5-17`, no limit per
  slot in the admin config and no counter on the server
- **S3** ✓ one scrolling list in both days, 3 slots in a row, under three titles: «الظهر» 12:00 – 5:00, «المساء» 5:00 – 12:00,
  «بعد منتصف الليل» 12:00 – 3:00 · a title with no slots left is hidden · «تأكيد الوقت» stays at the bottom · tomorrow is a
  new drawing (30 slots for a 45 minute area)
- **T1** ✓ the hold is 1 hour (admin), but never later than the last moment the order can still be delivered: closing − the
  area time for an order as soon as possible, the start of the slot − the area time for a set time (pickup: the branch
  pickup time) · examples for 45 minutes: ordered 2:00 ص → held until 2:15 ص, ordered 9:00 م for 10:00 م → 9:15 م · less
  than 15 minutes left → the transfer methods are disabled in checkout with «الدفع نقدا فقط لضيق الوقت» (new variant)
- **T2** ✓ Vodafone Cash: «الرقم المحول منه» is required, empty at the start, text button «استخدام رقمي» fills in the account
  phone · «إرسال الإيصال» without it → error under the field «اكتب الرقم المحول منه» · InstaPay: the field is «اسم المحول أو
  عنوانه», optional · staff see it next to the picture
- **T3** ✓ not my pick: the app says nothing about transfer fees · the line under the amount stays «التحويل بالمبلغ نفسه يسرع
  المراجعة»
- **T4** ✓ «فتح InstaPay» opens the payment link of the restaurant (made once in its InstaPay app, kept in the admin config) ·
  no link in the config → no button, the customer copies the address · the link fills in the receiver, the customer types the
  amount · not tried yet: the link has to be tested on a real phone before Build relies on it
- **T5** ✓ the sentence «يستمر الرفع حتى لو أغلقت الصفحة» and the variant `M5-18-TooBig` go · the app makes the picture
  smaller before the upload · leaving the page keeps the upload going inside the app · app closed during the upload → it
  starts again by itself when the app opens, if the hold is not over · new case: a damaged file «تعذر فتح هذه الصورة» +
  «اختيار صورة أخرى» · no background upload package
- **T6** ✓ «تغيير طريقة الدفع» replaces «الدفع نقدا بدلا من التحويل» and its dialog (`M5-18-Cash`): small sheet with the
  other two methods · same order number, the hold keeps its end time · cash → the order goes on as a cash order, to the
  confirmation page · available until «إرسال الإيصال», not after
- **T7** ✓ hold over, cart empty: the items return by themselves, as drawn · cart has items: it is not touched, the page
  offers «إضافة الأصناف إلى السلة» (new variant) and the customer decides · in both cases the code and the balance used in
  the cancelled order are given back
- **T8** ✓ changed: only one order at a time can wait for its transfer (no receipt sent yet) · a second order by cash goes
  through · a second order by transfer: «متابعة إلى التحويل» opens a sheet «يوجد طلب في انتظار التحويل» with «متابعة الدفع»
  (opens the first order) and «إلغاء الطلب السابق» (new variant)
- **O1** ✓ (b), not my pick: the cash confirmation keeps «جار التحضير والوصول المتوقع 9:40 م» · for E8: tracking opens on
  the stage «تم الاستلام» until the restaurant starts, check that the two texts do not clash
- **O2** ✓ new row in the confirmation card, every variant: «الأصناف» with «3 أصناف» · pickup: «فتح في الخرائط» at the branch
  row
- **O3** ✓ no bottom nav on the confirmation page, only «تتبع الطلب» and «العودة إلى الرئيسية» · replaces the line in
  `HO-00-Decisions` (nav without an active tab, badge 0) · system back goes to the home page, never back to checkout
- **O4** ✓ (b): the permission sheet opens about a second after the stamp ends, never when the permission is already given ·
  after «ليس الآن» it opens once more, after the second order, then never again · the sheet gets a new design and a new icon
  (user), look agreed below
  - three directions drawn by Claude (`docs/brief/references/checkout/01-permission-sheet-options.png`): (a) sample
    notifications on the brand red · (b) golden kitchen bell · (c) the order steps · a sample of the real notification shows
    its value ([web.dev](https://web.dev/articles/push-notifications-permissions-ux) and opt-in guides, search results only)
  - ✓ (a): red brand panel with the rings on top, two sample notifications (faded «تم تأكيد طلبك», in front «طلبك في الطريق»
    with the delivery icon), then title, line and the two buttons · transfer variant: the front sample is «تم تأكيد الدفع»
