# E8 orders · Design review

_Started 2026-12-20. Step 1 of E8: agree design changes here → Claude Design prompt → re-pull → breakdown._

Scope: `M6-20-Track` (22 variants) · `M6-21-Reject` (8) · `M6-22-Orders` (10) · `M6-23-Details` (11) · `M6-24-Rate` (8) · the order
cards, previous order and reorder of `M3-08-Home`. Skipped: `M2-GS-Orders` (obsolete, cart review K1), `M6-22-Guest` is checked against
the full Auth screen. Input: `00-staff-bot.md` (S1-S8), «Moved out of E7», the «For E8» lines of the E7 plans.
All pages were rendered and looked at (the photos and the stamp ring do not load in the render).

---

## Current design

- **20 tracking:** alert (only when there is something to say) · card with a title, the expected time in big digits · 4 stages with their
  times · address, phone, courier note · row «3 أصناف · 403 ج.م · نقدا» · «الاتصال بالمطعم» · «إلغاء الطلب» when allowed · «المساعدة» on top
  opens a sheet with call, WhatsApp and cancel again
- **21 receipt rejected:** reason, the rejected picture with «المحاولة 1 من 3», then the two steps of page 18 again
- **22 my orders:** tabs «الحالية» and «السابقة», card with number, status, pictures, names, date and total · «تتبع الطلب» or «إعادة الطلب» · rating
- **23 details:** past orders only: address, items, bill, payment, points, rating · sticky «إعادة الطلب» · «مشكلة في الطلب» → WhatsApp with a ready message
- **24 rating:** sheet, 5 stars → tags that follow the number of stars → comment · a bad one offers WhatsApp
- **Home:** one order card (the closest one, «طلب آخر») · «طلبك السابق» with «إعادة الطلب» · dialog when the cart has items

## Research (2026-12-20)

### Checked sources (page opened)

| Finding | Source | Type |
|---|---|---|
| A time range is liked more than one exact time, if it is not too wide. For 45 minutes: 35-55 worked, 15-75 did not. With it people say «late» less | [Chicago Booth 2025](https://www.chicagobooth.edu/review/late-deliveries-annoy-customers-dont-have-to) | online studies |
| 10 minutes late: almost 3 orders fewer in the next month. 10 minutes early: 0.74 more | [UCLA Anderson 2020](https://anderson-review.ucla.edu/meal-delivery) | data, 41,000 orders, one city in China |
| Every time shown becomes a promise. Bad news once is better than in small pieces. A complaint quoted there: «First it was supposed to be 6:15. Then the time jumped to 6:28» | [LSE 2023](https://blogs.lse.ac.uk/businessreview/?p=43898) | theory, anecdotes |
| People look for a past order on the home page as much as in the order history · the last order itself on Home works better than a link · picture + short description next to «order again» | [Baymard 2022](https://baymard.com/research-articles/grocery-food-delivery-orders) | tested |
| Order histories «too sparse to identify them by» in 8 food apps | [Baymard 2026](https://baymard.com/research-articles/food-delivery-and-takeout-ux-benchmark-2026) | expert review |
| A late or cancelled order: say what is happening and why | [Uber Eats 2019](https://www.uber.com/newsroom/eatsredesign) | company post |
| A listener costs one read per change of a document, and a full new read after 30 minutes offline · 50,000 reads a day are free | [Firebase](https://firebase.google.com/docs/firestore/pricing) | docs |

### Seen in search results only (page not opened)

- Uber Eats: 5 steps, and «latest arrival by» next to the expected time
- Just Eat: some customers watch the tracking page all the time, others hardly look · the time and the updates are its core
- Talabat Egypt: cancel in the first 5 minutes, not after the restaurant started · help from inside the order
- DoorDash: the tags follow the rating, food and delivery are asked apart

### Not found

Talabat, DoorDash help and the Just Eat article refused the fetch (403). No public study of rating sheets or of the tracking page of a single
restaurant with its own couriers.

### Hika vs the apps

- **Ahead:** the bad cases are drawn (rejected receipt, long review, refund) · tags follow the stars · the missing item is named in a reorder
- **Behind:** one exact time that nobody can update · the items of a running order are hidden · tabs that open on an empty page most of the time ·
  four ways to the same phone call

## Points (discussed one by one)

| # | Point | My pick | Decision |
|---|---|---|---|
| **20 tracking and 23 details** | | | |
| A1 | **One order, two pages**: a running order opens tracking with no items (the row with «›» leads nowhere, page 23 is for past orders only), and a delivered one is drawn twice | one page «طلب 1024» for its whole life: the top follows the status, under it address, items, bill, payment. After the end the stages fold away and rating and «إعادة الطلب» come in | ✓ (a), the items are folded in one row while the order runs |
| A2 | **Nobody can update the time**: «9:55 م · تم تحديث الوقت» is drawn, but the bot has no button for it (S1) | «تأخير 15 دقيقة» and «تأخير 30 دقيقة» in the bot → new time, one push, the line «تم تحديث الوقت». Nobody tapped → the alert «تأخر الطلب عن موعده» with the old time | ✓ (a), anyone in the group may tap · nobody tapped: 15 minutes after the time, and the bot tells the group too |
| A3 | **One exact time** «9:40 م» against a range | a range, «بين 9:30 و 9:50 م», here, on the Home card and on page 19 | ✓ (a): 10 minutes before and after the server's time, shown by the app only · pickup keeps one time, «جاهز حوالي 9:20 م» · a delay moves the whole range · «late» stays 15 minutes after the server's time (A2) · texts of plan checkout_payment/07 change |
| A4 | **Stages of a transfer**: 4 empty circles while the payment waits, so the order looks as if it never arrived. The same for a scheduled order | transfer: the first stage is «تأكيد الدفع», the current one · scheduled: «تم استلام الطلب» is ticked | ✓ (a), always 4 stages · ticked when the payment is accepted · scheduled by transfer: «تأكيد الدفع» first · the waiting cards on Home keep no progress bars (E7 C3) |
| A5 | **Page 19 says «جار التحضير»** (stays, E7 O1), then tracking says «تم استلام طلبك» | page 19 says «وصل طلبك إلى المطعم والوصول المتوقع بين 9:30 و 9:50 م» | ✓ (a), replaces E7 O1 (b), decided before the bot existed · «جار التحضير» appears with the tap «بدء التحضير», with a push (F1) · text of plan checkout_payment/07 changes |
| A6 | **Help**: call is on the page, in the sheet and in the alert, cancel is there twice | no sheet: call and WhatsApp side by side on the page, «إلغاء الطلب» under them | ✓ (a) · a phone icon on top in place of «المساعدة», calls at once · WhatsApp opens with the order number · the alerts keep their call button · `Help` and `HelpPaid` go |
| A7 | **Cancel by the customer**: a reason is already chosen · a failed cancel does not say why (the restaurant started a second earlier) · balance and code are named when none was used | nothing chosen · «بدأ تحضير الطلب ولا يمكن إلغاؤه من التطبيق» · the line only for what was used | ✓ (a) · the reason stays optional and goes into the bot message · started: the dialog closes, «بدأ تحضير الطلب ولإلغائه اتصل بالمطعم» with the call · no connection: «تعذر إلغاء الطلب» with «إعادة المحاولة» |
| A8 | **Cancelled**: title and alert say the same, 3 empty stages under it · «خلال 24 ساعة» can be read as a deadline for the customer | one card: who, why, what comes back · no stages · clear words for the refund | ✓ (a) · titles «ألغى المطعم طلبك» · «ألغيت طلبك» · «انتهى وقت التحويل», with day and time · «إعادة الطلب» stays · cancelled by the restaurant: the call button stays |
| A9 | **Refund**: ready and collected are drawn, nobody records them | admin button «تم رد المبلغ» in the bot · states waiting, ready, collected · the sum is what really arrived | ✓ (a): cash from the branch only, as before (a transfer back was offered, refused) · cancelling a transfer order, the bot asks the admin how much arrived: all, a typed sum, nothing · «يمكنك استلام 403 ج.م نقدا من الفرع في أي وقت» → button «تم رد المبلغ», admins only → «استلمت 403 ج.م من الفرع يوم 23 أكتوبر» · no «24 ساعة» |
| A10 | **Fee by phone** (S6): no state after the call | before: «يتصل بك المطعم لتحديد رسوم التوصيل» · after: the fee and the new total on the page, and a push | ✓ (b), with the push «رسوم التوصيل 40 ج.م والإجمالي 418 ج.م» · before: «يتصل بك المطعم لتحديد رسوم التوصيل ووقت الوصول», fee «تحدد بالهاتف», «378 ج.م بدون التوصيل» · after: no alert, fee and total, no time (S6) · the customer can cancel until preparing starts |
| A11 | **«مشكلة في الطلب»**: for how long, and on which orders | sheet for 24 hours after delivery | ✓ (a): the sheet stays, for 24 hours after delivery, then it goes · while the order runs: «اتصال» and «واتساب» (A6) · the phone icon on top stays |
| **21 receipt rejected** | | | |
| B1 | **The deadline after a rejection**: the old hold (10:05 م) may be over when the receipt is rejected, and the customer may have paid already | no automatic cancel once a receipt was sent: the staff get a reminder and decide · no deadline on the page | ✓ (a): the job cancels only orders with no receipt sent (E7) · after a rejection «أرسل صورة جديدة للإيصال» with no time · no answer in 30 minutes → the bot reminds the group, the admin calls or cancels, then the A9 question |
| B2 | **After 3 attempts** the amount and «نسخ» still ask for a transfer | only the message and the call | ✓ (a): no amount, no number, no copy buttons · the last receipt stays with «المحاولة 3 من 3» |
| B3 | **The rejected picture** has to be downloaded from Storage every time | from the phone only | ✓ (a): the picture kept on the phone (E7 05) · not there → a fixed receipt icon with «رفع 9:12 م» and the attempt · no Storage read rule, no download |
| **22 my orders** | | | |
| C1 | **Two tabs**: without a running order the page opens on «لا توجد طلبات حالية» | one list: running orders on top, past ones under a title | ✓ (a): «الحالية» only when an order runs, then «السابقة» · `NoCurrent` goes · 10 orders per read, then «تحميل المزيد» |
| C2 | **Reorder**: what if a size, an add-on or a flavor is gone, or the price changed | today's prices · a line that cannot be made the same way is not added and is named · then the cart opens | ✓ (a): size, add-on, flavor or meal pick gone → the line is left out and named in the snackbar · note kept · the cart opens after it · nothing can be added → «أصناف هذا الطلب غير متاحة الآن», cart unchanged · add or replace dialog stays |
| C3 | **A waiting or rejected transfer in the list** has only «تتبع الطلب» | its own button, as on Home | ✓ (a): status «بانتظار الإيصال» or «نحتاج صورة أخرى» · button «رفع الإيصال», secondary, not red · the card opens the order page |
| **24 rating** | | | |
| D1 | **12 hours, push after 20 minutes**: an order at 1:00 ص asks at 2 ص and closes at noon | 24 hours · no rating push at night, it comes the next day | (c): stays as decided, 12 hours, push 20 minutes after delivery at any hour |
| D2 | **Stars in the card**: what a tap does is not defined | opens the sheet with that number chosen | (b): a tap sends the stars at once, then «أضف تعليقا» opens the sheet for tags and comment, once, inside the 12 hours · the stars cannot change · 1 or 2 stars → the WhatsApp sheet (`BadSent`) |
| **Home** | | | |
| E1 | **Which card first**: waiting transfer next to a running cash order (E7 T8) | the one that needs the customer, then the closest one · «طلب آخر» opens «طلباتي» | ✓ (a): upload or new picture first, two of them → the nearest end · then the nearest arrival · «طلب آخر» opens «طلباتي» |
| E2 | **Rejected card**: a second red button above the banner (menu review) | keep both red | ✓ (a): the card button stays red as the E7 hold card, the banner does not change · scheduled card «طلبك مجدول بين 1:00 و 1:30 ص», no break before «ص» |
| E3 | **«طلبك السابق» next to a running order**, and the dot on «طلباتي» | no previous order while one runs · dot only when the customer must act | ✓ (a): «طلبك السابق» hidden while an order runs · the dot on «طلباتي» only for an upload, a new picture or an open rating |
| **Notifications** | | | |
| F1 | **Which steps send a push**, and their words | list of pushes | ✓ 10 pushes (the 11th, «تم رد المبلغ», dropped), every one opens the order page: preparing started · payment accepted · receipt rejected with its reason · on the way · ready for pickup · time updated (A2) · fee set (A10) · cancelled by the restaurant · hold over · rating 20 minutes after delivery. None for: received, delivered or handed over, the customer's own cancel, «رجوع خطوة» (S3) · payment accepted and preparing stay two pushes |

## Older decisions to apply (no discussion)

- Copy: no tashkeel, no punctuation (exceptions as in E7: ج.م, numbers, times, the range dash, #1024) · no «العمارة», «الدور» or «البوابة» in samples, houses and landmarks only · the place description sample is «بجوار البنك الزراعي» (user, address/04), not «بجوار مسجد النور»
- No courier note row (E7 L3) · «خارج نطاق التوصيل» becomes the fee by phone (E6) · upload sentence «حتى لو أُغلقت الصفحة» out (E7 T5) · sender
  number on the new receipt (E7 T2) · «تغيير طريقة الدفع» where it is still allowed
- Points: rounded down, 260 points = 13 ج.م, not 267 = 13.35 · points and level on the delivered order are E9

## Decisions in short (user, 2026-12-20 to 2026-12-22)

Every point decided, my pick in all of them but D1 (c) and D2 (b). Not for the design, for the breakdown: the delay and refund buttons and
the questions of the bot (A2, A9, B1) · the job that sends the late alert and the rating push · reading 10 orders at a time (C1).

### Claude Design prompt · E8

```
Update the order pages: 20 tracking (M6-20-Track), 21 receipt rejected (M6-21-Reject), 22 my orders (M6-22-Orders), 23 order details (M6-23-Details), 24 rating (M6-24-Rate), all their variant pages, the order cards of Home (M3-08-Home) and two texts of the confirmation (M5-19-Confirm). Keep the app tokens and components (beige page, white cards, Readex Pro, Baloo Bhaijaan 2 titles, primary red, 48 px tap areas, RTL). Change only what is named here. A variant marked (new) gets its own page, named like the others.

RULES FOR EVERY PAGE
- Copy: no tashkeel and no punctuation in any Arabic text, including aria labels (no ، . ؟ ! : · ( ) « » ... and no shadda, tanween or harakat). Exceptions: ج.م, numbers, times, the range «9:30 – 9:50 م», the minus in «−50 ج.م», the order number #1024, and the square brackets of the placeholder names. Use separate texts instead of «·».
- Samples: houses and landmarks, never buildings, floors or gates. Address [منطقة ج] with «بجوار البنك الزراعي». No courier note row anywhere.
- The arrival is a range, never one minute: big «9:30 – 9:50 م» with the label «الوصول المتوقع», in sentences «بين 9:30 و 9:50 م». Pickup keeps one time: «جاهز حوالي 9:20 م».
- Points: «أضيفت 260 نقطة بقيمة 13 ج.م». No level chip.
- Sample bill: «المجموع» 445 ج.م, «خصم الكود» −50 ج.م, «رسوم التوصيل» 25 ج.م, «الرصيد» −17 ج.م, «الإجمالي» 403 ج.م.

A. ONE ORDER PAGE (M6-20-Track)
Pages 20 and 23 become one page for the whole life of an order. Delete M6-23-Details and all its variant pages, their content moves here.
1. Top bar: back, title «طلب #1024», and at the other end a phone icon button with the aria label «الاتصال بالمطعم» in place of «المساعدة». Remove the help sheet and the variants help and helppaid.
2. Order of parts while the order runs: alert (only when there is one) · status card (title, the time, its label) · stages · «التوصيل» (address and phone) · items folded in one row «3 أصناف» with a chevron · bill · payment · two buttons side by side «اتصال» and «واتساب» (outlined, phone and WhatsApp icons) · the text button «إلغاء الطلب» in the error colour under them, only while a cancel is allowed.
3. itemsopen (new): the same page with the items row opened in place: the lines as in the old page 23 (quantity, name, size and add-ons, «ملاحظة بدون بصل», price).
4. Stages, always 4: «تم استلام الطلب» «قيد التحضير» «في الطريق» «تم التوصيل» (pickup: «جاهز للاستلام» «تم الاستلام»).
   - received: «تم استلام طلبك», range, first stage done.
   - preparing, ontheway, ready: as now, with the range.
   - hold, review, reviewlong, rejected: a transfer that is not confirmed. The first stage is «تأكيد الدفع», the current one, the other three empty. When the payment is accepted it becomes a done stage with its time.
   - scheduled: «تم استلام الطلب» done, the rest empty. Title «تم حجز طلبك», «غدا بين 9:30 و 10:00 م».
5. late: alert «تأخر الطلب عن موعده» with «الاتصال بالمطعم». The status card keeps the old range, no «تم تحديث الوقت».
   delayed (new): the restaurant moved the time. No alert. Range «9:45 – 10:05 م» and the chip «تم تحديث الوقت».
   reviewlong: alert «تستغرق المراجعة وقتا أطول من المعتاد» with the call, no «تم تحديث الوقت».
6. Fee set by phone. Replace outrange with two variants, address «بيت العائلة» [قرية د] «خلف الجمعية الزراعية»:
   - byphone: alert «يتصل بك المطعم لتحديد رسوم التوصيل ووقت الوصول». Status card «تم استلام طلبك» with no time. Bill: «رسوم التوصيل» «تحدد بالهاتف», «الإجمالي» «378 ج.م بدون التوصيل».
   - byphonefee (new): after the call. No alert. Bill: «رسوم التوصيل» 40 ج.م, «الإجمالي» 418 ج.م. Status «جار تحضير طلبك», still no time.
7. Cancel by the customer
   - canceldialog: no reason chosen. The line names only what was used: «سيعاد الرصيد وكود الخصم إلى حسابك», or the balance alone, or the code alone. Draw a second dialog with nothing used and no such line (canceldialognone, new).
   - cancelstarted (new): the dialog closed, the page shows preparing, snackbar «بدأ تحضير الطلب ولإلغائه اتصل بالمطعم» with «اتصال».
   - cancelfail: snackbar «تعذر إلغاء الطلب» with «إعادة المحاولة».
8. Cancelled: one card in place of the alert and the status card, no stages, no cancel. It has the title, the day and time, the reason when there is one, and what comes back. «إعادة الطلب» as a red sticky button at the bottom, the call stays.
   - cancelled: «ألغى المطعم طلبك», «الخميس 22 أكتوبر 9:12 م», reason «صنف غير متوفر», «يمكنك استلام 403 ج.م نقدا من الفرع في أي وقت». Payment Vodafone Cash.
   - refunded (new): the same order later. «استلمت 403 ج.م من الفرع يوم 23 أكتوبر».
   - usercancelled: «ألغيت طلبك», «أعيد الرصيد وكود الخصم إلى حسابك», snackbar «تم إلغاء الطلب #1024».
   - holdover (new): «انتهى وقت التحويل», «ألغي الطلب لعدم وصول صورة الإيصال».
9. After delivery (delivered): the status card «تم توصيل طلبك» with «9:38 م». The stages fold into one done row «تم التوصيل 9:38 م». Rating card «كيف كان طلب #1024» with 5 empty stars and «يصل التقييم إلى المطعم فقط». Then delivery, items open, bill, payment, the points line. Sticky bottom: red «إعادة الطلب» and the text button «مشكلة في الطلب».
   - rated (new): the stars were tapped and sent at once. The card shows 4 filled stars, «شكرا على تقييمك» and the text button «أضف تعليقا».
   - ratedfull: the card shows the stars, the tags and the comment, no button. Use it for the full height drawing.
   - problem: the sheet stays as drawn (5 reasons that open WhatsApp, then the call). It exists for 24 hours after delivery, then «مشكلة في الطلب» is gone: draw latepast (new) with no such button.
   - transfer: payment Vodafone Cash with «تم تأكيد الدفع 9:16 م». Remove the receipt picture.
10. offline, loading, error: as now on the new page.
11. Delete the delivered stamp and the level chip from this page.

B. 21 RECEIPT REJECTED (M6-21-Reject)
- No deadline: remove every «آخر موعد» and hold time. Delete holdextended and its page.
- Rejected receipt row: when the picture is not on the phone any more, a fixed receipt icon in place of the photo, «رفع 9:12 م», «المحاولة 1 من 3». Draw it as nopicture (new). No full screen viewer.
- Vodafone Cash: under the new picture the required field «الرقم المحول منه» with «استخدام رقمي», as on page 18.
- Remove the sentence «يستمر الرفع حتى لو أغلقت الصفحة».
- locked: only the alert «الرفع متوقف بعد 3 محاولات» with its line, the last receipt with «المحاولة 3 من 3», and the red button «الاتصال بالمطعم». Remove the amount, the wallet number, both copy buttons and the speed line.

C. 22 MY ORDERS (M6-22-Orders)
- Remove the two tabs. One list: the title «الحالية» and the running orders, then the title «السابقة» and the past ones. No running order → the list starts with «السابقة».
- Delete nocurrent and its page. current becomes list (one running order above two past ones).
- A transfer that waits: status «بانتظار الإيصال», a second card «نحتاج صورة أخرى» for a rejected one, outlined button «رفع الإيصال» in place of «تتبع الطلب». Draw them in waiting (new).
- A past card: «إعادة الطلب» outlined, and «التقييم» only while the rating is open.
- Delete guest: a guest gets the full Auth screen (M2-07-Auth-Orders).

D. 24 RATING (M6-24-Rate)
- The stars are sent from the card. The sheet opens from «أضف تعليقا»: title «أضف تعليقا على طلب #1024», the chosen stars shown small and fixed, then the tags that follow the stars and the comment, button «إرسال».
- Delete empty. five, two, pickup, sending, failed stay with this top.
- badsent: opens right after 1 or 2 stars are tapped in the card.
- expired: stays.

E. HOME (M3-08-Home)
- Order cards: «الوصول المتوقع بين 9:30 و 9:50 م». scheduled: «طلبك مجدول بين 1:00 و 1:30 ص», the time never breaks before «ص».
- rejected: keep the red button.
- «طلبك السابق» is hidden while an order runs: remove it from every order variant.
- The dot on «طلباتي» shows only when the customer must act: a transfer waiting for a receipt, a rejected receipt, an open rating. Draw it in hold, rejected and delivered, remove it from preparing, review, scheduled and multi.
- partial: remove the snackbar from Home. After «إعادة الطلب» the cart opens. On M5-15-Cart add reordered (new): the cart with the items and the snackbar «بيتزا ميكس لحوم تغيرت اختياراتها لذلك لم تتم إضافتها».
- unavailable (new) on Home: snackbar «أصناف هذا الطلب غير متاحة الآن», the cart does not change.

F. CONFIRMATION (M5-19-Confirm)
- cash: «وصل طلبك إلى المطعم والوصول المتوقع بين 9:30 و 9:50 م». The arrival row shows «9:30 – 9:50 م».

G. BOARDS
- M6-00-States: update every row to the variants above, one order page in place of 20 and 23, no tabs in 22.
- HO-00-Decisions, module 6: one page per order · the arrival as a range · a transfer starts at «تأكيد الدفع» · no help sheet, call and WhatsApp on the page · no deadline after a rejected receipt · refund in cash from the branch, recorded by the staff · one list of orders · stars sent with one tap · the dot only when the customer must act.
- Do not touch any other page.
```

### Re-pull check · E8 (2026-12-22)

Artifact version `1797904111-a697`: 35 pages changed, 17 new, 16 gone (M6-23 all, Help, HelpPaid, OutRange, HoldExtended, Guest, NoCurrent,
Empty, Thanks, M3-08-ReorderPartial). Every M6 variant, the Home order cards, `M5-15-Reordered` and `M5-19-Confirm` cash were rendered and
looked at.

- ✓ one order page, phone icon on top, call and WhatsApp on the page, cancel only where allowed · range everywhere, pickup one time ·
  «تأكيد الدفع» first for a transfer · late keeps the old range, delayed has the chip · fee by phone before and after · cancel dialog with and
  without the line, no reason chosen · cancelled cards, refund, hold over · stars sent from the card, «أضف تعليقا» sheet · problem sheet and
  its 24 hours · rejected receipt with no deadline, no picture, locked page · one order list with the waiting cards · Home dot, previous order
  hidden, scheduled range · copy with no tashkeel or punctuation in app texts
- Left as is: the cash confirmation still has the sample «بجوار مسجد النور» (E7 page, sample only) · the decisions board no longer repeats
  the cancel rule (it stays in the overview)
- Not pulled, not from this prompt: new `Dir2-Receipt`, `Dir3-Tray`, `M1-Home*`, `Main`, `Nav-Options`, `Artboard-hbeu`, `canvas.json`, and
  `M2-02-Welcome*` removed upstream. Asked the user

## Change after the E9 re-pull (user, 2026-12-25)

- **A25 No time on the order page:** the top status card (title, the range «9:30 – 9:50 م الوصول المتوقع», «تم تحديث الوقت», the scheduled
  day, the pickup time) is removed from every `M6-20-Track` variant (artifact `1798159271-0586`). The page starts with «طلب #1024» and the
  stages. No time line anywhere on the page. Why (user): the customer follows the stages and gets a push at each step, and the courier
  calls before leaving. Kept as decided: the range on the Home order card and on page 19 (A3), the pushes with their times (A2, F1), the
  late and review flags for the staff (03). To change: plan orders/06 (the status card and its time), and every text of 06, 07, 08, 11
  that puts a time on page 20 → ✓ changed in 06, 07, 08, 11 (2026-12-25). The scheduled card of «طلباتي» shows its slot (09 M7, user)
