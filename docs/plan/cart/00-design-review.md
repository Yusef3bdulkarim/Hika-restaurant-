# E5 cart · Design review

_Started 2026-12-18. Step 1 of E5: agree design changes here → Claude Design prompt → re-pull → breakdown._

Scope: `M5-15-Cart` (20 variants) + `M5-15-Parts` (code and balance board) + `M5-00-Flow` / `M5-00-States` (E5 rows).
Checkout (16-19) is reviewed in E7.

---

## M5-15 Cart · current design

Source: `docs/brief/design/project/M5-15-Cart.dc.html` (variants: cart, full, bottom, noarea, codewrong, minorder, guest,
location, outrange, outrangesum, feechanged, free, alerts, closed, areaclosed, empty, cleared, loading, offline,
priceerror) · `M5-15-Parts.dc.html`.

- Header: title «السلة» + «إفراغ السلة» (text button) · bottom nav stays, cart tab badge = pieces
- **Delivery row** on top: pin icon · «التوصيل إلى [منطقة ج]» · «رسوم التوصيل 25 ج.م» · «تغيير»
  - by location: «التوصيل إلى المنزل · 4.2 كم» · out of range: fee «يحددها المطعم عند التواصل» (no fee in the total)
  - no area yet: «اختيار منطقة التوصيل · لحساب رسوم التوصيل» and the main button becomes «اختيار منطقة التوصيل»
  - fee changed after address change: snackbar «تغيّرت رسوم التوصيل إلى 35 ج.م»
- **Lines**: photo (or placeholder with the name) · name · choices line «متوسط · بطاطس بالجبن» · line price · stepper
  (qty 1 shows a trash icon instead of −) · no edit affordance on the line
- **Cross-sell row** «إضافات لوجبتك»: باكيت بطاطس · صوص تكساس · صوص شيدر · كانز (price missing: «[السعر]»), each with +
- **Free delivery bar**: «تبقّى 75 ج.م للتوصيل المجاني» → «التوصيل مجاني لهذا الطلب» (only when admin turns it on)
- **Promo code**: collapsed «هل لديك كود خصم؟» → field + «تطبيق» (secondary) → checking → applied chip
  «HIKA20 · خصم 50 ج.م · إزالة» · errors: below min («يُطبق HIKA20 على الطلبات من 200 ج.م · تبقّى 35 ج.م») · wrong ·
  expired · already used · one code only, a new one replaces the old one with a snackbar «تم استبدال الكود»
- **Balance** switch «استخدام الرصيد (17 ج.م)» off by default · on → «سيُخصم 17 ج.م من الإجمالي» · below 15 → disabled
  with «يُستخدم الرصيد بدءاً من 15 ج.م» · more than the total → «سيُخصم 80 ج.م · ويتبقى 20 ج.م»
- **Summary**: المجموع 445 · خصم الكود −50 · رسوم التوصيل 25 (struck + «مجاناً» when free) · الرصيد −17 · الإجمالي 403
- **Points line**: «ستُضاف 267 نقطة (13.35 ج.م) إلى رصيدك بعد التوصيل»
- **Main button** (sticky above the nav): «إتمام الطلب · 403 ج.م» · min order → disabled «تبقّى 20 ج.م للحد الأدنى» +
  line «الحد الأدنى للتوصيل إلى [منطقة ج] 100 ج.م»
- **Alerts** at the top of the list: price changed («أصبح سعر بيتزا السجق المتوسطة 180 ج.م بدلاً من 170», old price
  struck on the line) · sold-out part of a meal (line faded, «نفد صاروخ الجمبري اليوم، ولن تُحسب الوجبة في الطلب»,
  «تغيير الصاروخ» + «إزالة»)
- **Operating**: closed banner («مغلق الآن · نفتح 11:00 ص» / «يمكن الطلب لوقت لاحق») · area closed banner («توقف التوصيل
  إلى [منطقة ج] الآن» + «تغيير المنطقة») · loading skeleton (whole page) · offline banner («السلة محفوظة، وإتمام الطلب
  يحتاج اتصالاً بالإنترنت») · price refresh error banner + «إعادة المحاولة»
- **Empty**: icon · «السلة فارغة» · «ستظهر هنا الأصناف المضافة» · «تصفح القائمة» · «الأكثر طلباً» row (pizza with a + that
  adds) · after «إفراغ السلة»: same + snackbar «تم إفراغ السلة» · «تراجع» (no confirm dialog)
- **Guest** variant: account nudge «مع الحساب، كان هذا الطلب سيمنحك 267 نقطة» + «إنشاء حساب», no balance

## What delivery apps do (patterns)

| Pattern | Seen in | Hika now |
|---|---|---|
| Promo field collapsed behind a link, so users do not leave to hunt for codes | Baymard checkout guideline | ✓ |
| Progress line to free delivery / min order | Talabat, Instacart, Uber Eats | ✓ both |
| Cross-sell row (drinks, sides, sauces) in the cart | Talabat, McDonald's, KFC apps | ✓ (source not defined) |
| Tap a line to edit its choices | Uber Eats, DoorDash | missing |
| Undo instead of a confirm dialog for destructive actions | Material guidance | ✓ clear cart |
| Delivery / pickup chosen before the fee is shown | Talabat (checkout), McDonald's (start) | pickup only in checkout |
| Changed price or sold-out flagged in the cart before checkout | most apps | ✓ |

## Conflicts with approved decisions

| # | Design | Approved rule | Fix |
|---|---|---|---|
| K1 | `guest` variant + account nudge · `M2-GS-Checkout` guest sheet | guests have no cart: the cart tab goes through `requireAccount` (auth 08, overview L29) | drop the guest variant from M5-15 · mark `M2-GS-*` obsolete (like `M2-C-GuestSheet`) |
| K2 | «267 نقطة (13.35 ج.م)» | points rounded down to the whole pound: 445 × 3% = 13.35 → 13 ج.م = 260 points (overview L42) | «260 نقطة بقيمة 13 ج.م» |
| K3 | offline banner «السلة محفوظة…» | offline policy 2026-12-10: no banner on screens that work from the cache; «لا يوجد اتصال» only at an action that needs the server | no banner · snackbar «لا يوجد اتصال» on «إتمام الطلب» / «تطبيق» · summary from the last prices |
| K4 | empty state: + on a sized pizza adds to the cart | menu P2: + on an item with required choices opens the item page | + on sized items opens the item page (aria «اختيار حجم …») |
| K5 | copy: «تبقّى» «سيُخصم» «ستُضاف» «يُطبق» «يُستخدم» «تُحدد» «تُحسب» «تغيّرت» «تعذّر» «مجاناً» «بدلاً» «بدءاً» «اتصالاً» «مثلاً» «الأكثر طلباً» «جارٍ» · «؟» «،» «.» «·» «( )» | app text rule | fix all (list in the prompt) |

## Proposals (to discuss)

| # | Change | My pick | Decision |
|---|---|---|---|
| C1 | **Edit from cart** (roadmap E5): no affordance on the line today | tap the line (photo + name + choices) → item / meal page in edit mode (M4-12 `edit` «حفظ التعديل») · small chevron at the line end · lines without choices (simple items) are not tappable | ✓ |
| C2 | **No area yet**: the main button becomes «اختيار منطقة التوصيل», so a pickup customer must pick an area first | main button stays «إتمام الطلب» · fee row «تحدد بعد اختيار المنطقة» · delivery / pickup and the first address are chosen in checkout (16 already has «استلام من الفرع» and «عنوان أول مرة») · same for `areaclosed` | ✓ |
| C3 | **Cross-sell row**: source not defined, «كانز» has no price, title «إضافات لوجبتك» even without a meal | items flagged by the admin as cross-sell (fixed-price only), max 4 · items already in the cart are hidden · + adds directly then stepper · title «أضف إلى طلبك» · no data → no row | ✓ |
| C4 | **Loading**: whole page skeleton, but the cart lives on the device | lines show right away from the device · only the summary and the button total wait for the server preview (small skeleton) | ✓ |
| C5 | **Max quantity 20** (cart core): not drawn | + disabled at 20 · snackbar «الحد الأقصى 20 قطعة» | ✓ |
| C6 | **Separators**: «·» in the button, the choices line, the code chip and the location row | button: label at the start, total at the other end (as M4-12) · choices joined with «و» · code chip «HIKA20» + «خصم 50 ج.م» as two texts · location: name, then «4.2 كم» as its own text | ✓ |
| C7 | **Floating cart bar** (menu P4 «revisit in E5») | keep no bar: min order and free delivery are shown in the cart | ✓ |

## Product questions

| # | Question | My pick | Decision |
|---|---|---|---|
| Q1 | **Min order** counts on the subtotal before or after the code? (design: subtotal 80 < 100) | before the code (subtotal of the items) | ✓ |
| Q2 | **Balance more than the total**: can it pay the delivery fee too (total 0 ج.م)? | no: balance covers the items after the code only, the delivery fee is always paid | ✓ |
| Q3 | **Code below its min after a qty change** (code applied, then the subtotal drops) | code stays attached and shows the «أقل من الحد» state inline · its discount is not counted until the subtotal is back · the server decides at checkout | ✓ |
| Q4 | **Points paused** (wallet «system paused») | hide the points line only, balance stays usable (wallet `M7-25-Paused` says so) · balance 0 → no switch | ✓ |

## Agreed changes

Discussed one by one with the user (2026-12-18).

- **K1** ✓ drop the `guest` variant from M5-15 · `M2-GS-*` obsolete in every epic (E5/E7, E8, E9, E10): guests go
  through `requireAccount` → full Auth screen
- **K2** ✓ points line «ستضاف 260 نقطة بقيمة 13 ج.م إلى رصيدك بعد التوصيل» (rounded down to the whole pound, no
  brackets) · the numbers come from the server price preview (tier rate from admin), never computed in the app
- **K3** ✓ no offline banner · offline the cart shows as usual (code, balance, summary from the last saved prices) ·
  «إتمام الطلب» or «تطبيق» offline → snackbar «لا يوجد اتصال» · qty, delete and clear work offline
- **K4** ✓ empty cart «الأكثر طلبا» row follows the menu rule: + on a sized item opens the item page (aria «اختيار حجم
  …») · simple items add directly then stepper · same card as the menu / Home best sellers
- **K5** ✓ copy, both tables as proposed:
  - tashkeel only: «تبقى» «سيخصم» «تحدد» «مجانا» «الأكثر طلبا» «مثلا HIKA20» «تغيرت رسوم التوصيل إلى 35 ج.م»
    «تعذر تحديث الأسعار» · aria «جار تحميل السلة» · «السلة 4 قطع»
  - «هل لديك كود خصم» · wrong code: «هذا الكود غير موجود» + sub line «لا فرق بين الحروف الكبيرة والصغيرة» ·
    below min: «يطبق HIKA20 على الطلبات من 200 ج.م» + sub line «تبقى 35 ج.م» · «نفد صاروخ الجمبري اليوم ولن تحسب
    الوجبة في الطلب» · «أصبح سعر بيتزا السجق المتوسطة 180 ج.م بدلا من 170 ج.م» · «يستخدم الرصيد بدءا من 15 ج.م» ·
    «سيخصم 80 ج.م ويتبقى 20 ج.م» (numbers per Q2) · balance: title «استخدام الرصيد» + sub «رصيدك 17 ج.م» · closed:
    title «مغلق الآن» + «نفتح 11:00 ص»
  - «−50 ج.م» stays (number format) · «·» separators → C6
- **C1** ✓ tap a line with choices (photo, name or choices) → item page M4-12 `edit` / meal page M4-13 `edit`
  («حفظ التعديل») · small chevron at the line end · simple lines (no choices) are not tappable · an edited line that
  matches another line merges into it (qty summed, max 20, same merge rule as cart core add) + snackbar «تم دمج
  الصنف مع صنف مماثل»
- **C2** ✓ main button stays «إتمام الطلب» in `noarea` and `areaclosed` · area row on top stays as an optional
  shortcut · fee «تحدد بعد اختيار المنطقة», total without delivery, no min order line until an area is known ·
  delivery / pickup and the first address are chosen in checkout (16) · open for E7: min order on pickup ·
  open for the breakdown: what the area row does in E5 before E6 (7A) exists
- **C3** ✓ cross-sell row source = items the admin flags «show in cart» (fixed-price only, max 4; one more field in
  the seed) · title «أضف إلى طلبك» · items already in the cart are hidden · + adds directly then stepper · no
  flagged item left (none, all in the cart, all sold out) → no row · «كانز» gets a sample price (real prices = menu
  data)
- **C4** ✓ lines show right away from the device · only the summary shows a small skeleton until the server price
  preview arrives · the button shows «إتمام الطلب» without a total until then · preview failed → `priceerror`
  banner + last saved prices · offline → K3
- **C5** ✓ line qty max 20 (cart core): + looks disabled at 20 · tapping it shows snackbar «الحد الأقصى 20 قطعة»
  (same pattern as M4-12 `flavorsmax`) · no «call us» line for bigger orders
- **C6** ✓ no «·» separators:
  - main button: «إتمام الطلب» at the start, «403 ج.م» at the other end (as M4-12) · min order: «تبقى 20 ج.م للحد
    الأدنى» unchanged
  - choices line joined with «و»: «متوسط وبطاطس بالجبن» · meal «صاروخ جمبري وباكيت بطاطس وصوص شيدر» (built in
    presentation from the line data)
  - applied code: «HIKA20» chip + text «خصم 50 ج.م» + text button «إزالة»
  - location row: title «التوصيل إلى المنزل» + «4.2 كم» as its own small text · «رسوم التوصيل 25 ج.م» below
- **C7** ✓ no floating cart bar (menu P4 closed): min order and free delivery are shown inside the cart
- **Q1** ✓ min order counts on the items subtotal **before** the code (balance never counts) · codes protect the
  restaurant with their own min
- **Q2** ✓ balance covers the items after the code only · the delivery fee is always paid (no 0 ج.م order) · design
  sample: balance 100, items 60 → «سيخصم 60 ج.م ويتبقى 40 ج.م», total 20 ج.م (delivery only)
- **Q3** ✓ applied code whose min is no longer met stays attached and goes back to the «أقل من الحد» state (discount
  removed from the summary, «يطبق HIKA20 على الطلبات من 200 ج.م» + «تبقى 30 ج.م») · back above the min → discount
  returns without re-typing · the server decides at checkout
- **Q4** ✓ points paused → hide the points line only · the balance switch works as usual (wallet `M7-25-Paused`:
  «يمكن استخدام الرصيد الحالي كالمعتاد») · balance 0 → no balance switch at all (not drawn today)

### Claude Design prompt · M5-15

```
Update screen 15 «السلة» (M5-15-Cart), all its variants, and the board M5-15-Parts. Keep the layout, tokens and components as they are; change only this:

1. Copy rule: no tashkeel and no punctuation in any Arabic text, including aria labels (no ، . ؟ ! : · ( ) « » and no shadda, tanween or harakat). Exceptions: ج.م, numbers and times (403, 4.2, 11:00), and the minus in «−50 ج.م».
   - «تبقى» «سيخصم» «تحدد» «مجانا» «الأكثر طلبا» «مثلا HIKA20» «تغيرت رسوم التوصيل إلى 35 ج.م» «تعذر تحديث الأسعار»
   - aria: «جار تحميل السلة» · cart tab «السلة 4 قطع»
   - «هل لديك كود خصم» without the question mark
   - Wrong code: title «هذا الكود غير موجود» + small sub line «لا فرق بين الحروف الكبيرة والصغيرة»
   - Code below its min: «يطبق HIKA20 على الطلبات من 200 ج.م» + sub line «تبقى 35 ج.م»
   - Sold-out meal part: «نفد صاروخ الجمبري اليوم ولن تحسب الوجبة في الطلب»
   - Price changed: «أصبح سعر بيتزا السجق المتوسطة 180 ج.م بدلا من 170 ج.م»
   - Balance switch: title «استخدام الرصيد» + sub line «رصيدك 17 ج.م» · on: «سيخصم 17 ج.م من الإجمالي» · below min: «يستخدم الرصيد بدءا من 15 ج.م»
   - Closed banner: title «مغلق الآن» + sub line «نفتح 11:00 ص», then «يمكن الطلب لوقت لاحق»
2. No «·» separators anywhere:
   - Main button: «إتمام الطلب» at the start of the button and the total «403 ج.م» at the other end (same as the add button on M4-12). Min order keeps «تبقى 20 ج.م للحد الأدنى».
   - Choices line under a line name joined with «و»: «متوسط وبطاطس بالجبن» · meal «صاروخ جمبري وباكيت بطاطس وصوص شيدر»
   - Applied code: «HIKA20» as a small chip, then the text «خصم 50 ج.م», then the text button «إزالة»
   - Location row: title «التوصيل إلى المنزل» and «4.2 كم» as its own small text next to it · «رسوم التوصيل 25 ج.م» below
3. Points line: «ستضاف 260 نقطة بقيمة 13 ج.م إلى رصيدك بعد التوصيل» (points are rounded down to the whole pound: 445 × 3% = 13.35 → 13 ج.م = 260 points). Same numbers everywhere.
4. Remove the «guest» variant: guests never reach the cart (the cart tab asks for an account first).
5. Remove the offline banner in the «offline» variant. The cart shows as usual with the code, balance and summary from the last saved prices. Add a snackbar «لا يوجد اتصال» to show what happens when «إتمام الطلب» is tapped offline.
6. Edit from cart: a line with choices (pizza, meal) is tappable: add a small chevron at the end of the line. Simple lines without choices (sauce, can) have no chevron. Show it on the «cart» variant.
7. «noarea» and «areaclosed»: the main button stays «إتمام الطلب» (delivery or pickup and the address are chosen in checkout). The area row on top stays as it is. Fee row «تحدد بعد اختيار المنطقة», total without delivery, no min order line.
8. Cross-sell row: title «أضف إلى طلبك» (not «إضافات لوجبتك») · give «كانز» a price (20 ج.م) · max 4 cards · an item already in the cart is not shown in the row.
9. Loading: the lines show right away (the cart is saved on the device). Only the summary block shows a small skeleton, and the main button shows «إتمام الطلب» without a total.
10. Max quantity: show one line at quantity 20 in the «bottom» or «cart» variant with the + looking disabled, and the snackbar «الحد الأقصى 20 قطعة».
11. Empty cart «الأكثر طلبا» row: the + on an item with sizes (pizza, feteer) opens the item page (aria «اختيار حجم بيتزا ميكس لحوم»), same rule as the Menu. Only simple items (صاروخ فراخ) add directly.
12. Balance more than the total (M5-15-Parts): the balance covers the items after the code only, never the delivery fee. Sample: balance 100 ج.م, items 60 ج.م → «سيخصم 60 ج.م ويتبقى 40 ج.م».
13. Code below its min after a change (M5-15-Parts): add one more state where an applied code is back in the «أقل من الحد» look after the subtotal dropped: «يطبق HIKA20 على الطلبات من 200 ج.م» + «تبقى 30 ج.م», the code stays in the field, no discount line in the summary.

Everything else stays: header with «إفراغ السلة», delivery row, lines with photo or placeholder and stepper (trash at quantity 1), free delivery bar, collapsed promo code, balance switch, summary, sticky main button above the bottom nav, price and sold-out alerts, closed, area closed and price error banners, empty and cleared states with «تراجع», RTL.
```
