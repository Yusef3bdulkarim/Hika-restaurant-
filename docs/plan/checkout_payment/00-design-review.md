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
| L7 | **Minimum order**: the cart button is disabled below the minimum of the area, so a customer who wants pickup never reaches checkout | «استلام من الفرع» in the cart, only below the minimum | ✓ changed: no minimum order at all |
| L8 | **Set time for an area with its fee by phone**: the first slot is counted from the area time, and such an area may have none | no set time for these areas | ✓ |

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
| K1 | offline banner and a disabled button | offline policy 2026-12-10 · cart: button active, snackbar on tap | no banner · snackbar «لا يوجد اتصال بالإنترنت» + «إعادة المحاولة» | ✓ |
| K2 | kilometers, «الموقع محدد», «خارج نطاق التوصيل», apartment samples | E6 D2, D4, L3, A3 | E6 card and «يحددها المطعم عند التواصل» | ✓ |
| K3 | 267 points (13.35) · the code row still shows −50 after the code was removed | points rounded down to the pound: 260 points, 13 ج.م | fix the numbers in every variant | ✓ |
| K4 | «·» in the button, tashkeel, «؟» «،» «( )» «...» | app text rule · cart button W6 (total inside) | copy list in the prompt | ✓ |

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
  **Changed 2026-12-25 (user, plan 11 P8):** the hold is always the full time and a transfer can be chosen at any time. One that comes after the
  closing: the restaurant calls, gives the money back or keeps the order for the next day. The variant `transferoff` is not used any more
- **T2** ✓ Vodafone Cash: «الرقم المحول منه» is required, empty at the start, text button «استخدام رقمي» fills in the account
  phone · «إرسال الإيصال» without it → error under the field «اكتب الرقم المحول منه» · InstaPay: the field is «اسم المحول أو
  عنوانه», optional · staff see it next to the picture
- **T3** ✓ not my pick: the app says nothing about transfer fees · the line under the amount stays «التحويل بالمبلغ نفسه يسرع
  المراجعة»
- **T4** ✓ «فتح InstaPay» opens the payment link of the restaurant (made once in its InstaPay app, kept in the admin config) ·
  no link in the config → no button, the customer copies the address · the link fills in the receiver, the customer types the
  amount · tried by the user on an iPhone with an own link, from outside the app (2026-12-20): it opens InstaPay on the
  transfer to that address, only the amount is typed · Android not tried yet: in the phone run of plan 08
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
- **L7** ✓ changed, the user's own decision (2026-12-19): **no minimum order anywhere in the app**, for delivery or pickup, the
  customer pays the delivery fee anyway · replaces cart review C2, E6 L1 and the «minimum order» part of L5 and L6 · not
  touched: the minimum of a promo code and the 15 ج.م to use the balance
  - design: no `minorder` in the cart, no «الحد الأدنى» in the 7A rows, no `cmin` here
  - plans: address/02 and address/03 (not built) change · address/01 is built, `minOrder` leaves the areas, `previewCart`
    and the `hika-dev` seed · overview, roadmap and the E6 breakdown follow
- **L8** ✓ an area with its fee by phone has no «وقت محدد», only «يحدد المطعم وقت الوصول عند التواصل»: the fee and the time are
  agreed in the same call · restaurant closed → such an order cannot be sent until it opens, the customer can change the
  address or pick up · this area has no time, so its orders are taken until closing (follows from S1) · **changed 2026-12-25 (user):** while
  closed the order is taken too and waits, the restaurant calls after the opening → plan 10
- **K1-K4** ✓ all four fixes as listed
- **Follows from the approved minimum balance (15 ج.م):** `cbalance` shows a balance that fell to 5 ج.م and still takes it
  off. Below 15 it cannot be used: no balance row, total 420 ج.م

Added by Claude in the prompt to complete the states, same patterns as the rest of the app (check them in the result): the
alert for «انتهى استقبال الطلبات الفورية» moves from the bill to the time part · the `outrangeclosed` variant · text of the «تعذر فتح هذه الصورة» case ·
texts of the phone sheet.

### Claude Design prompt · E7

```
Update the checkout and payment pages: 16 checkout (M5-16-Checkout), 17 time sheet (M5-17-Time), 18 transfer (M5-18-Transfer), 19 confirmation (M5-19-Confirm), and all their variant pages. Keep the app tokens and components (beige page, white cards, Readex Pro, Baloo Bhaijaan 2 titles, primary red, 48 px tap areas, RTL). Change only what is named here. A variant marked (new) gets its own page, named like the others (for example M5-16-PhoneSheet).

RULES FOR EVERY PAGE
- Copy: no tashkeel and no punctuation in any Arabic text, including aria labels (no ، . ؟ ! : · ( ) « » ... and no shadda, tanween or harakat). Exceptions: ج.م, numbers, times, the range «10:00 – 10:30 م», the minus in «−50 ج.م», the order number #1024, and the square brackets of the placeholder names. Use separate texts instead of «·».
- No kilometers, no «الموقع محدد» chip, no «خارج نطاق التوصيل», no apartment buildings in the samples.
- Main button as in the cart: the label at the start and the total at the other end inside the same red button, for example «تأكيد الطلب» and «403 ج.م».
- Points line: «ستكسب 260 نقطة بقيمة 13 ج.م بعد التوصيل», on pickup «بعد الاستلام», no icon next to it.
- Sample bill: «المجموع» 445 ج.م, «خصم الكود» −50 ج.م, «رسوم التوصيل» 25 ج.م, «الرصيد» −17 ج.م, «الإجمالي» 403 ج.م.

A. 16 CHECKOUT (M5-16-Checkout)
Keep one page with the same order of parts: delivery or pickup, address, time, phone, payment as three open cards, bill.
1. Remove the part «ملاحظات للمندوب» from every variant.
2. Address part
   - Saved address: the same card as in M5-15-Place: icon, name «البيت», area [منطقة ج], description on one line cut when long «بجوار مسجد النور والبوابة الخضراء», text button «تغيير» (opens the sheet M5-15-Place).
   - firsttime: remove the form. One card with the pin icon, «إضافة عنوان التوصيل» and the line «لتوصيل الطلب إلى المكان الصحيح». Tapping it opens the address page M2-07C-Address.
   - areaonly (new): the customer chose only an area in the cart. The card shows [منطقة ج], «رسوم التوصيل 25 ج.م» and the button «إكمال العنوان».
   - missing: the button was tapped without an address. The card of firsttime has a red border and under it «أضف عنوان التوصيل».
3. Phone: the number, «تغيير», and the line «يتصل المندوب بهذا الرقم عند الحاجة».
   - phonesheet (new): small bottom sheet over the page. Title «رقم التواصل لهذا الطلب», line «رقم الحساب لن يتغير», one phone field, button «حفظ», text button «استخدام رقم الحساب». Show the error «اكتب رقم موبايل صحيح» in a second drawing.
4. Payment cards: «الدفع نقدا» with «للمندوب عند الاستلام», «Vodafone Cash» and «InstaPay» with «التحويل ثم رفع صورة الإيصال».
   - transfer: the button label is «متابعة إلى التحويل» with the total.
   - transferoff (new): less than 15 minutes are left for a transfer. The two transfer cards are disabled, with the line «الدفع نقدا فقط لضيق الوقت».
   - transferwaiting (new): bottom sheet over the page. Title «يوجد طلب في انتظار التحويل», line «يمكن إرسال طلب واحد بالتحويل في المرة الواحدة», button «متابعة الدفع», text button «إلغاء الطلب السابق» in the error colour.
5. pickup
   - Branch card: «فرع هيكا», [عنوان الفرع], «يوميا من 11:00 ص حتى 3:00 ص», buttons «فتح في الخرائط» and «الاتصال بالفرع».
   - Time «في أقرب وقت» with «حوالي 20 دقيقة». Phone line «يتصل المطعم بهذا الرقم عند الحاجة». Under cash «في الفرع عند الاستلام». No fee row, total 378 ج.م. Draw the full page height, so the payment cards and the bill are seen.
6. outrange and outrangepay: the cause is an area whose fee is set by phone, never the distance. Address «بيت العائلة», [قرية د], «خلف الجمعية الزراعية البيت الأبيض». Note under it «رسوم التوصيل إلى [قرية د] يحددها المطعم عند التواصل والدفع نقدا فقط». The time part has no choices, no «وقت محدد»: one line with the clock icon «يحدد المطعم وقت الوصول عند التواصل». The transfer cards are disabled with «الدفع نقدا فقط لهذه المنطقة». Bill row «رسوم التوصيل» shows «يحددها المطعم عند التواصل», total 378 ج.م.
   - outrangeclosed (new): the same address while the restaurant is closed. In the time part: «مغلق الآن ونفتح الساعة 11:00 ص» and «يمكن إرسال الطلب إلى هذه المنطقة بعد الفتح», with the text button «استلام من الفرع». The main button is disabled.
7. closed: «في أقرب وقت» disabled with «مغلق الآن ونفتح الساعة 11:00 ص». «وقت محدد» chosen with «اليوم» and «12:00 – 12:30 م» as two texts and «تغيير».
8. offline: no banner, the button is active. After a tap: snackbar «لا يوجد اتصال بالإنترنت» with «إعادة المحاولة».
9. sending: button «جار إرسال الطلب». senderror: snackbar «تعذر إرسال الطلب» with «إعادة المحاولة».
10. Changes found when the customer confirms. The order is not sent, the page has scrolled to the alert by itself, the changed row is highlighted, the button has the new total. Draw each one scrolled to its alert.
   - cprice: «أصبح سعر بيتزا السجق المتوسطة 180 ج.م بدلا من 170 ج.م», items 455, total 413, 260 points and 13 ج.م
   - cout: «نفد صاروخ الجمبري اليوم وأزيل من الطلب», items 295, total 253, 160 points and 8 ج.م
   - cfee: «أصبحت رسوم التوصيل إلى [منطقة ج] 20 ج.م», total 398
   - ccode: «لم يعد الكود HIKA20 متاحا وأزيل من الطلب». The row «خصم الكود» is gone, total 453
   - cbalance: «رصيدك الآن 5 ج.م ويستخدم الرصيد بدءا من 15 ج.م». The row «الرصيد» is gone, total 420
   - cinstant: the alert moves to the time part: «انتهى استقبال الطلبات الفورية اليوم». «في أقرب وقت» is disabled, button in the alert «اختيار وقت محدد»
   - cslot (new), at the time part: «لم يعد الوقت المختار متاحا», button in the alert «اختيار وقت آخر»
   - carea (new), at the address part: «توقف التوصيل إلى [منطقة ج] الآن», buttons in the alert «تغيير العنوان» and «استلام من الفرع»
   - callout (new): every item sold out. «نفدت كل الأصناف في طلبك اليوم», no bill rows, the main button is «العودة إلى السلة» without a total
   - cnetcheck: «جار التأكد من وصول طلبك», button «جار التأكد»
   - cnetfail: «لم يصل الطلب» with «لم يسجل الطلب ولم يخصم أي مبلغ», button «إعادة المحاولة»

B. 17 TIME SHEET (M5-17-Time)
- Remove «مكتمل» and every disabled slot. Every slot shown can be chosen.
- The slots are in three parts, 3 in a row: «الظهر» from 12:00 to 5:00, «المساء» from 5:00 to 12:00, «بعد منتصف الليل» from 12:00 to 3:00. The last slot of the day is 2:30 – 3:00 ص. A part with no slots left is hidden.
- The list scrolls, the button «تأكيد الوقت» stays fixed at the bottom. It is disabled until a slot is chosen.
- today, selected, pickup: the first slot is 10:00 – 10:30 م.
- tomorrow (new): tab «غدا» open, all 30 slots from 12:00 – 12:30 م to 2:30 – 3:00 ص. Draw it at phone height, and once more at full height.
- midnight: tabs «الليلة» with «حتى 3:00 ص» and «اليوم» with «من 12:00 م». Slots 1:30 – 2:00 ص, 2:00 – 2:30 ص, 2:30 – 3:00 ص.
- passed: «لم تعد هذه الفترة متاحة وتوجد فترات أقرب بالأسفل». none: «انتهت فترات اليوم وتتوفر فترات غدا» with «عرض فترات الغد».

C. 18 TRANSFER (M5-18-Transfer)
- Top strip: «طلب #1024» and «محجوز حتى 10:05 م» as two texts.
- The line «التحويل بالمبلغ نفسه يسرع المراجعة» stays under the amount and the number.
- Receipt: «من المعرض» comes first, then «الكاميرا». Help line «صورة الشاشة التي تظهر المبلغ ورقم العملية والتاريخ».
- Vodafone Cash: the field «الرقم المحول منه» is required and empty, with the text button «استخدام رقمي» next to its label. Not optional any more.
- sendermissing (new): the picture is uploaded, the number is empty, «إرسال الإيصال» was tapped. Error under the field «اكتب الرقم المحول منه».
- instapay: address hika@instapay, «باسم [اسم الحساب]», button «فتح InstaPay». The last field is «اسم المحول أو عنوانه» with «اختياري» as a small separate text. Also draw instapaynolink (new): the same page without the button «فتح InstaPay».
- Remove the sentence «يستمر الرفع حتى لو أُغلقت الصفحة» from every variant.
- Delete the variant toobig and its page M5-18-TooBig. In its place badfile (new): «تعذر فتح هذه الصورة» with the button «اختيار صورة أخرى».
- «الدفع نقداً بدلاً من التحويل» becomes the text button «تغيير طريقة الدفع» in every variant, while the receipt is not sent.
- cash: replace the dialog with a bottom sheet, title «تغيير طريقة الدفع», line «رقم الطلب ووقت الحجز لن يتغيرا», and two cards: the other two methods («InstaPay» and «الدفع نقدا» on the Vodafone Cash page), button «تأكيد التغيير». Rename this variant to method.
- failed: «لم يكتمل الرفع وقد يكون الاتصال ضعيفا» with «إعادة المحاولة». denied: «الوصول إلى الكاميرا غير مسموح» and «يمكن تفعيل الإذن من إعدادات الهاتف أو اختيار الصورة من المعرض». holdextended: «جار رفع الإيصال ويبقى الطلب محجوزا حتى ينتهي الرفع».
- back sheet: title «الطلب محجوز حتى 10:05 م», line «يمكن رفع الإيصال لاحقا من الرئيسية», buttons «متابعة الدفع» and «العودة إلى الرئيسية».
- expired: «انتهت مدة الحجز», «ألغي الطلب لعدم وصول صورة الإيصال وأعيدت الأصناف إلى السلة», button «العودة إلى السلة».
- expiredcart (new): the cart already has new items. «انتهت مدة الحجز», «ألغي الطلب لعدم وصول صورة الإيصال والسلة فيها أصناف أخرى», button «إضافة الأصناف إلى السلة», text button «العودة إلى الرئيسية».

D. 19 CONFIRMATION (M5-19-Confirm)
- Remove the bottom nav from every variant. Keep the stamp, its motion, and the two buttons «تتبع الطلب» and «العودة إلى الرئيسية».
- New row in the card of every variant, after the address: «الأصناف» with «3 أصناف».
- cash: «تم تسجيل طلبك», «جار التحضير والوصول المتوقع 9:40 م». Address row: [منطقة ج] with «بجوار مسجد النور» under it.
- transfer: «تم استلام الإيصال», «نراجع الدفع خلال 10 دقائق عادة وسيصلك إشعار عند التأكيد». Payment row: «Vodafone Cash» with «قيد المراجعة» as a separate text.
- scheduled: «تم حجز طلبك», «موعد الوصول غدا بين 10:00 و 10:30 م».
- pickup: branch row with the button «فتح في الخرائط». Payment row «نقدا في الفرع». Points line «بعد الاستلام».
- outrange: [قرية د] with «خلف الجمعية الزراعية», «يتواصل المطعم معك لتحديد رسوم التوصيل ووقت الوصول», fee row «يحددها المطعم عند التواصل».

E. NEW LOOK FOR THE NOTIFICATIONS SHEET (permcash and permtransfer in M5-19)
Replace the old sheet and its line-drawn bell. It should look rich and be the most beautiful sheet in the app, with the brand at the front.
- Bottom sheet with 28 px top corners over the dimmed page, small light handle on top.
- The top part is a full width panel about 220 px high in the brand red, a soft radial gradient from #A8232F through #8E1B25 to #5C1118, with the Hika oven rings as large quiet circles behind.
- On the panel, two notification cards like the ones on a phone lock screen, white, 18 px corners, soft deep shadow. The back one is smaller, higher and faded. The front one is clear and slightly wider.
  Each card: a red rounded square with a white filled icon, a title, one line, and the time at the other end.
  permcash, back: check icon, «تم تأكيد طلبك», «المطعم بدأ تحضير الطلب», 9:02 م. Front: delivery scooter icon, «طلبك في الطريق», «المندوب خرج بالطلب الآن», 9:28 م.
  permtransfer, back: receipt icon, «تم استلام الإيصال», «المطعم يراجع الدفع», 9:07 م. Front: check icon, «تم تأكيد الدفع», «المطعم بدأ تحضير الطلب», 9:12 م.
- Under the panel, centered on white. permcash: title «إشعارات بكل خطوة في طلبك», line «تصلك الإشعارات عند تأكيد الطلب وخروجه للتوصيل». permtransfer: title «إشعار فوري عند تأكيد الدفع», line «يصلك إشعار لحظة تأكيد الدفع ثم مع كل خطوة في الطلب».
- Main button «تفعيل الإشعارات», text button «ليس الآن».
- Motion: the sheet opens about one second after the stamp ends. Then the back card slides down into place, then the front card, about 250 ms each with a soft ease out. Reduced motion: both appear with the sheet. Add a small storyboard (new page M5-19-PermStory).

F. BOARDS
- M5-00-States and M5-00-Flow: update the rows of 16, 17, 18 and 19 to the variants above.
- HO-00-Decisions, module 5: no courier note in checkout, no full slots, the sender number is required for Vodafone Cash, only one order waits for a transfer at a time, the hold gets shorter near closing or near the set time, no bottom nav on the confirmation, no minimum order in the whole app.
- Apart from part G, do not touch the cart, the address pages, M6 or M7.

G. NO MINIMUM ORDER IN THE APP
The restaurant has no minimum order any more, for delivery or pickup.
- M2-07A-Area, every variant: remove the line «الحد الأدنى 100 ج.م» (and 150) from the area rows. The row is the area name at the start, the fee and the time at the other end.
- M5-15-Cart: delete the variant minorder and its page M5-15-MinOrder. The button «إتمام الطلب» is never disabled because of the total. The strip over the button shows free delivery only.
- M5-15-Parts: delete the minimum order strip and the board line that says which strip comes first.
- M5-00-States and HO-00-Decisions: remove the minimum order of the area everywhere.
- Keep the minimum of a promo code («يطبق HIKA20 على الطلبات من 200 ج.م») and the 15 ج.م needed to use the balance. They are different rules.
```

### Re-pull check · E7 (2026-12-20)

Artifact version `1797720211-3c60`: 29 files pulled (12 changed, 17 new), `M5-15-MinOrder`, `M5-18-Cash` and `M5-18-TooBig`
deleted upstream and here · sha256 checked · text of every variant of 16-19 read, and every variant looked at as an image (own
render: the stamp ring and the oven rings on the notifications sheet do not load in it, only their code was checked).

- ✓ 16 (29 variants): no courier note, address card instead of the form, `areaonly`, phone sheet, `transferoff`,
  `transferwaiting`, pickup at full height, area with its fee by phone, `outrangeclosed`, offline as a snackbar
- ✓ 16 changes at confirm: each one scrolled to its alert, the changed row highlighted, every total and points number right
- ✓ 17 (9): no «مكتمل», three parts, tomorrow with its 30 slots, button fixed at the bottom
- ✓ 18 (15): required sender number and its error, InstaPay with and without the link, `badfile`, method sheet, `expiredcart`,
  nothing about the upload going on after the page is closed
- ✓ 19: no nav, «الأصناف» row, maps button on pickup, new notifications sheet (cash, transfer) and its storyboard
- ✓ no minimum order in 7A, the cart, the cart parts, `M5-00-States` and `HO-00-Decisions`
- ✓ copy: no tashkeel or punctuation found in the app text of 16-19 and 7A
- Stale boards, not app pages, these files win: `HO-00-States` still lists the three deleted pages and misses the new ones ·
  `HO-C-Feedback` still shows the minimum order alert
- For the plans: some rows are drawn with 4 px at the start and 16 at the end (time sheet title, snackbars, address and phone
  cards). This was there before E7 and looks like left / right padding not turned for RTL: build 16 at the start

Open for the breakdown, not settled by the drawings:

- `cinstant`: no time is chosen and «تأكيد الطلب» is active · `carea`: the area is closed and the button is active. What does a
  second tap do
- Method sheet on a pickup order: the line under cash should be «في الفرع عند الاستلام», only the delivery one is drawn

**E7 design review done, okayed by the user (2026-12-20).** Next: address plans without the minimum order → E7 breakdown.

## Home card of a waiting transfer (E7 D1)

_Status: **done** · 2026-12-20 · C1-C4 okayed by the user, drawn and re-pulled. Preview drawn by Claude: `docs/brief/references/checkout/02-home-waiting-card.png`_

The back sheet of page 18 promises «يمكن رفع الإيصال لاحقا من الرئيسية». This card is that way back. 08 builds it, E8 adds the other stages.

| # | Point | My pick | Decision |
|---|---|---|---|
| C1 | **Four states**, because the upload goes on after the customer leaves page 18 (T5) and an uploaded picture is not a sent receipt | `hold` nothing uploaded · `holdsoon` the last 10 minutes, with the countdown of page 18 · `holduploading` · `holdready` uploaded, not sent: without it the customer may think that it is done and lose the order | ✓ |
| C2 | **Colour** | blue as in `M6-20-Hold` and page 18, amber in the last 10 minutes as in `M5-18-Expiring` | ✓ |
| C3 | **No progress bars**, unlike the other order cards | the order has not started any stage, and the card stays short | ✓ |
| C4 | **Place** | between the alert strip and the banners, as the other order cards, on the Home of version 1 | ✓ |

Every button opens page 18, nothing is sent from Home.

### Claude Design prompt · Home card

```
Update the Home page M3-08-Home: add one more order card, for an order that waits for its transfer receipt. Change only what is named here. Keep every other variant and block as it is.

RULES
- Copy: no tashkeel and no punctuation in any Arabic text, including aria labels. Exceptions: ج.م, numbers and times.
- Keep the app tokens. Every text scales with the font size variable of the page, like the other order cards.

THE CARD
- Same shape as the card of the variant rejected: 20 px corners, 16 px padding, white round icon of 44 px at the start, title 16 and one line 13, «طلب 1024» at the other end, one full width button of 48 px at the bottom.
- Same place as the other order cards: under the alert strip, over the banners.
- No four progress bars in this card.
- Draw it on the version 1 page: no points line, no «طلبك السابق», and no dot on the tab «طلباتي».

FOUR NEW VARIANTS of M3-08-Home, each with its own page
1. hold (page M3-08-OrderHold): background #E8F0FE, receipt icon in #1A5FD0. Title «بانتظار صورة الإيصال», line «الطلب محجوز حتى 10:05 م», red button «رفع الإيصال».
2. holdsoon (page M3-08-OrderHoldSoon), the last 10 minutes: background #FFF1DC, clock icon in #E08A00. Same title, line and button. Under «طلب 1024» the countdown 04:12, 16 px, bold, #8A4B00, left to right, with role timer.
3. holduploading (page M3-08-OrderHoldUploading), the picture is still uploading: background #E8F0FE, receipt icon in #1A5FD0. Title «جار رفع صورة الإيصال», line «الطلب محجوز حتى 10:05 م», white button with a thin border «متابعة الدفع».
4. holdready (page M3-08-OrderHoldReady), the picture is uploaded but the receipt is not sent yet: background #E8F0FE, check icon in #1A5FD0. Title «الصورة جاهزة للإرسال», line «الطلب محجوز حتى 10:05 م», red button «متابعة الدفع».

BOARDS
- M3-08-Blocks: add the four cards to the order states.
- M3-00-States: add the four variants to the row of Home.
- Do not touch any other page.
```

### Re-pull check · Home card (2026-12-20)

Artifact version `1797730545-88e3`: 7 files pulled (3 changed, 4 new), no other page changed upstream · sha256 checked · the four variants
looked at as images, `holdsoon` also at 130 % font (own render, the photos do not load in it).

- ✓ texts, colours, icons, buttons, place, no progress bars, no points line, no dot on «طلباتي» · at 130 % the title and the line wrap, nothing is cut
- The countdown is read as «باقي 4 دقائق و12 ثانية»
- For E8: a waiting transfer next to a running cash order (T8) is not drawn, decide there which card comes first
