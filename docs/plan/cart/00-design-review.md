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

## Research · cart screens of restaurant and delivery apps (2026-12-18, round 2)

Asked by the user after the first round: full research first, redesign allowed.

### What the sources say (checked)

| Finding | Source | Type |
|---|---|---|
| Users could not edit a customized item in the cart (DoorDash: «remove and then recustomize»), many assumed they had to start over, some said they «might just abandon it» · Chipotle's per-line «Edit» link is the good example | [Baymard 2022, 1100+ h of testing](https://baymard.com/blog/food-delivery-takeout-launch) | tested |
| 55 % order within 15 min of deciding · 1 in 2 picked add-ons, 22 % impulsive · 1 in 3 customized | [Baymard 2026 quantitative](https://baymard.com/research-articles/food-delivery-and-takeout-quantitative-ux-insights-2026) | survey (1,113) |
| Fees that would stop an order: unexpected fees 54 % · service 48 % · delivery 37 % · small order 32 % → show fees as early as possible · editing easy in the cart · no new cross-sells in checkout · one-tap reorder from home and cart | same | survey + Baymard advice |
| Domino's: «Back» cleared a pizza built over many minutes | Baymard 2022 | tested |
| Promo field visible = users leave to hunt for codes → hide it behind a link; users with a code all find the link | [Baymard promo fields](https://baymard.com/guidelines/615-how-to-display-promotional-fields), [grocery benchmark](https://baymard.com/research-articles/grocery-ecommerce-benchmark) | tested |
| Deliveroo basket: dividers between sections «wreak havoc on the flow» · delivery place missing (show the address with edit) · lines not editable | [Netguru review](https://www.netguru.com/blog/deliveroo-ux-redesign-case-study) | expert opinion |
| Zomato cart: «Complete your meal» upsell · a savings block with coupons · critics: too many competing promo sections | [competitive analysis](https://the-product-os.medium.com/ui-ux-excellence-in-food-delivery-a-competitive-analysis-1cad00225599), [Swiggy vs Zomato](https://medium.com/@kunaljambwani/comparison-ui-ux-swiggy-and-zomato-12137917e73) | opinion |
| Swiggy: bill hidden behind a tap (criticised) · top total and button total differed (fix: same number) | same + [Swiggy checkout case](https://medium.com/@work.anupraj/swiggy-revamping-the-user-journey-for-seamless-experience-increased-revenue-bd5111c1a73f) | opinion |
| Uber Eats / DoorDash: app cart = lines + cross-sells («Cart + Cross-Sells» in Baymard), fees and promo mostly on the checkout page | Baymard case study page titles ([Uber Eats](https://baymard.com/ux-benchmark/case-studies/uber-eats), [DoorDash](https://baymard.com/ux-benchmark/case-studies/doordash)) | screenshots paywalled |

Not readable: Baymard cart screenshots and annotations (premium) · Talabat fees page (403).

### What the apps do (from knowledge of the apps, not re-checked today)

| Part | Talabat | Uber Eats / DoorDash | Domino's / McDonald's / KFC | Zomato / Swiggy |
|---|---|---|---|---|
| Cart vs checkout | cart = lines + upsell + voucher + bill, then checkout | cart = lines + upsell, checkout = fees, promo, address, pay | cart («bag») = lines + deals + total | one page: lines + coupons + bill + address + pay |
| Line edit | tap the line | remove and re-add (DoorDash, Baymard) | «Edit» / «Customize» link per line | tap «Edit» on customizable lines |
| «Add more items» link | ✓ | ✓ «Add items» | ✓ | ✓ |
| Upsell row in the cart | «Popular with your order» | «Popular with your order» / complementary | sides, drinks, desserts | «Complete your meal» |
| Min order / free delivery | line near the button | small-order fee note | — | strip above the button |
| Savings shown | discount line | promo line | deal applied | «You saved X» block |
| Note / cutlery | order note + cutlery toggle | — | — | cooking request + cutlery |
| Sticky button | total + «Checkout» | «Go to checkout» | total + «Checkout» | total + pay |

### Hika vs the apps

- **Ahead:** fees, code, balance and points all in the cart before checkout (Baymard: show fees early) · persisted cart
  (no Domino's loss) · collapsed promo link · undo on clear · sold-out and price alerts · delivery place on top with
  «تغيير»
- **Behind:** 7 separate cards stacked (delivery, lines, cross-sell, free delivery, code, balance, summary) → long
  page (1490 px with the full sample) and the flow breaks like Deliveroo's dividers · min order / free delivery only
  inside the scroll, not near the button · no «إضافة أصناف أخرى» link · edit affordance (C1 chose a chevron; Baymard's
  evidence favours a visible «Edit» text) · no savings total · empty cart has no reorder

### Redesign proposals (to discuss one by one)

| # | Change | My pick | Decision |
|---|---|---|---|
| R1 | **Fewer, grouped blocks**: today 7 cards | 4 blocks: «طلبك» (lines + «إضافة أصناف أخرى») · «أضف إلى طلبك» row · «الخصومات» (code + balance in one card) · «الفاتورة» (summary + points line) · delivery row stays on top | ✓ |
| R2 | **Progress strip in the sticky footer**: min order / free delivery move from the scroll to a thin strip above the button, always visible | yes | ✓ |
| R3 | **«إضافة أصناف أخرى»** link under the lines → Menu tab | yes | ✓ |
| R4 | **Edit affordance** (revisits C1): chevron vs visible text | small text button «تعديل» under the choices line (Chipotle, Baymard) instead of the chevron · tap on the line still works | ✓ |
| R5 | **Savings line**: «وفرت 67 ج.م» (code + balance + free delivery) | one green line at the end of the bill, only when savings > 0 | ✓ |
| R6 | **Reorder in the empty cart** (Baymard: one-tap reorder from the cart) | last order card «اطلبه تاني» above «الأكثر طلبا», designed now, built in E8 when orders exist | ✓ |
| R6b | **Empty state redesign** (user asked) | compact top + content that sells | ✓ |
| R7 | **Order note and cutlery** (Talabat, Swiggy) | skip in the cart: kitchen notes are per item (M4-12), driver notes belong to the address (E6) | ✓ |
| R8 | **Bill open, same total everywhere** (Swiggy pitfalls) | keep the bill open · button total = bill total (already so) | ✓ |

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
  («حفظ التعديل») · ~~small chevron at the line end~~ → R4 «تعديل» text button · simple lines (no choices) are not tappable · an edited line that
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
  - main button: «إتمام الطلب» at the start, «403 ج.م» at the other end (as M4-12) · min order: see R2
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
- **R1** ✓ page in 4 blocks with small titles on the beige page: delivery row on top (as is) · «طلبك» (lines +
  «إضافة أصناف أخرى») · «أضف إلى طلبك» horizontal row without a card around it · «الخصومات» one card with the code
  and the balance split by a thin line · «الفاتورة» (summary + points line + savings line) · free delivery / min
  order → footer (R2)
- **R2** ✓ thin strip in the sticky footer above the button, text + thin progress bar · free delivery: «تبقى 75 ج.م
  للتوصيل المجاني» → done: green «التوصيل مجاني لهذا الطلب» · min order: «تبقى 20 ج.م للحد الأدنى للتوصيل», button
  disabled with «إتمام الطلب» (replaces the C6 note «تبقى 20 ج.م للحد الأدنى» on the button) · both → min order first,
  then free delivery · none (free delivery off and min met) → no strip · the min order line inside the page goes
- **R3** ✓ text link with a + icon «إضافة أصناف أخرى» at the end of the «طلبك» block → switches to the Menu tab (no
  push); the cart stays as it is
- **R4** ✓ replaces the C1 chevron: small primary text button «تعديل» under the choices line (48 px tap area) · tap on
  the line still opens edit · simple lines have no «تعديل»
- **R5** ✓ one green line at the end of «الفاتورة»: «وفرت 50 ج.م في هذا الطلب», only when savings > 0 · savings =
  code discount + free delivery fee + item offer discounts (if the server preview returns the old prices: breakdown
  decides) · the balance is a payment, never counted
- **R6** ✓ empty cart: card «طلبك السابق» above «الأكثر طلبا» (date, item names in one line, total, button «اطلبه
  تاني» that adds the lines to the cart) · designed now, built in E8 with reorder · no past order → no card ·
  `cleared` keeps the snackbar «تم إفراغ السلة» + «تراجع» · the user also wants the empty state itself redesigned →
  R6b
- **R6b** ✓ empty state redesign, compact top: small Hika-style drawing (an empty pizza box, about 120 px) instead of
  the generic cart icon · title «السلة فارغة» · sub line «اختر من القائمة وابدأ طلبك» · button «تصفح القائمة» · then
  «طلبك السابق» (R6) → «الأكثر طلبا» → one small line to the Offers tab «تصفح العروض وأكواد الخصم», only when offers
  are live · reorder card and best sellers visible without scrolling · copy in simple fusha like the rest of the app
- **R7** ✓ no order note and no cutlery option in the cart: kitchen notes stay per item (M4-12), driver notes go with
  the address (E6)
- **R8** ✓ the bill is always open (no collapse) · the button total = the bill total in every state (out of range
  without fee, free delivery, min order disabled button keeps its total)

### Claude Design prompt · M5-15

Replaces the first draft (before the research round). Covers K1-K5, C1-C7 (C1 edit as R4), Q2-Q3, R1-R8.

```
Redesign screen 15 «السلة» (M5-15-Cart), all its variants, and the board M5-15-Parts. Keep the app tokens and components (beige page, white cards, Readex Pro, primary red, stepper, bottom nav). The structure of the page changes as described below.

A. Page structure (top to bottom)
1. Header: title «السلة» and the text button «إفراغ السلة» (as today).
2. Delivery row on top (as today): pin icon, «التوصيل إلى [منطقة ج]», «رسوم التوصيل 25 ج.م», «تغيير». With location: title «التوصيل إلى المنزل» and «4.2 كم» as its own small text next to it, no «·».
3. Block «طلبك» (small section title, one white card): the lines, then at the end of the card a text link with a + icon «إضافة أصناف أخرى» (it switches to the Menu tab).
   - Line: photo or placeholder, name, choices line joined with «و» («متوسط وبطاطس بالجبن», meal «صاروخ جمبري وباكيت بطاطس وصوص شيدر»), price, stepper (trash at quantity 1).
   - A line with choices (pizza, meal) gets a small primary text button «تعديل» under the choices line (48 px tap area); tapping the line also edits. Simple lines (sauce, can) have no «تعديل». No chevron.
4. Block «أضف إلى طلبك» (section title, the horizontal row of compact cards without a card around it): max 4 fixed-price items, + adds directly then stepper. Give «كانز» a price (20 ج.م). An item already in the cart is not shown in the row.
5. Block «الخصومات» (one white card): the promo code part on top and the balance part below, split by a thin line.
   - Code collapsed: «هل لديك كود خصم» (no question mark). Open: field (placeholder «مثلا HIKA20») + secondary «تطبيق». Applied: «HIKA20» as a small chip, the text «خصم 50 ج.م», and the text button «إزالة».
   - Balance: title «استخدام الرصيد» + sub line «رصيدك 17 ج.م» + switch. On: «سيخصم 17 ج.م من الإجمالي».
6. Block «الفاتورة» (one white card, always fully open): المجموع 445 ج.م · خصم الكود −50 ج.م · رسوم التوصيل 25 ج.م · الرصيد −17 ج.م · الإجمالي 403 ج.م. Then the points line «ستضاف 260 نقطة بقيمة 13 ج.م إلى رصيدك بعد التوصيل». Then, only when there are savings, one green line «وفرت 50 ج.م في هذا الطلب» (code discount and free delivery count, the balance does not).
7. Sticky footer above the bottom nav:
   - A thin strip with text and a thin progress bar, only when needed. Free delivery: «تبقى 75 ج.م للتوصيل المجاني», when reached a green «التوصيل مجاني لهذا الطلب». Min order: «تبقى 20 ج.م للحد الأدنى للتوصيل». When both apply, show the min order first.
   - The main button: «إتمام الطلب» at the start and the total «403 ج.م» at the other end, no «·». The button total always equals the bill total. Below the min order the button is disabled and still reads «إتمام الطلب» with its total.
   - Remove the old free delivery card and the min order line from the middle of the page.

B. Variants
- cart / full / bottom: the new structure with the sample above.
- noarea and areaclosed: the main button stays «إتمام الطلب» (delivery or pickup and the address are chosen in checkout). Area row «اختيار منطقة التوصيل» + «لحساب رسوم التوصيل». Bill: «رسوم التوصيل» shows «تحدد بعد اختيار المنطقة», total without delivery. No min order strip. areaclosed banner: «توقف التوصيل إلى [منطقة ج] الآن» + «يمكن اختيار منطقة أخرى أو الاستلام من الفرع» + «تغيير المنطقة».
- minorder: footer strip «تبقى 20 ج.م للحد الأدنى للتوصيل» with its progress bar, disabled «إتمام الطلب 105 ج.م».
- free: footer strip green «التوصيل مجاني لهذا الطلب», bill fee struck with «مجانا», savings line «وفرت 75 ج.م في هذا الطلب».
- outrange / outrangesum: fee row «رسوم التوصيل يحددها المطعم عند التواصل», no fee in the total, button total = bill total.
- feechanged: snackbar «تغيرت رسوم التوصيل إلى 35 ج.م».
- alerts: price changed «أصبح سعر بيتزا السجق المتوسطة 180 ج.م بدلا من 170 ج.م» (old price struck on the line) · sold-out meal part «نفد صاروخ الجمبري اليوم ولن تحسب الوجبة في الطلب» with «تغيير الصاروخ» and «إزالة».
- closed: banner title «مغلق الآن» + sub line «نفتح 11:00 ص», then «يمكن الطلب لوقت لاحق».
- loading: the lines show right away (the cart is saved on the device). Only the «الفاتورة» block shows a small skeleton, and the button shows «إتمام الطلب» without a total.
- offline: no banner. The cart shows as usual from the last saved prices. Show the snackbar «لا يوجد اتصال» as what happens when «إتمام الطلب» is tapped.
- priceerror: banner «تعذر تحديث الأسعار» + «الأسعار المعروضة من آخر تحديث وقد تتغير عند إتمام الطلب» + «إعادة المحاولة».
- Max quantity: show one line at 20 with the + looking disabled and the snackbar «الحد الأقصى 20 قطعة».
- Remove the «guest» variant (guests never reach the cart).
- empty and cleared, redesigned with a compact top: a small Hika-style drawing (an empty pizza box, about 120 px) instead of the generic cart icon · «السلة فارغة» · «اختر من القائمة وابدأ طلبك» · button «تصفح القائمة». Then a card «طلبك السابق» (date, item names in one line joined with «و», total, button «اطلبه تاني»), then «الأكثر طلبا» (the + on a sized item opens the item page, aria «اختيار حجم بيتزا ميكس لحوم»; simple items add directly), then a small line «تصفح العروض وأكواد الخصم». The previous order card and the best sellers must be visible without scrolling. cleared keeps the snackbar «تم إفراغ السلة» + «تراجع».

C. M5-15-Parts board
- Code states with the new copy: wrong «هذا الكود غير موجود» + sub line «لا فرق بين الحروف الكبيرة والصغيرة» · below its min «يطبق HIKA20 على الطلبات من 200 ج.م» + sub line «تبقى 35 ج.م» · expired «انتهت صلاحية هذا الكود يوم 15 أكتوبر» · used «سبق استخدام هذا الكود على حسابك».
- New state: an applied code back below its min after the subtotal dropped: the code stays, «يطبق HIKA20 على الطلبات من 200 ج.م» + «تبقى 30 ج.م», no discount line in the bill.
- Balance states: below min «يستخدم الرصيد بدءا من 15 ج.م» · more than the items: the balance covers the items after the code only, never the delivery fee. Sample balance 100 ج.م, items 60 ج.م → «سيخصم 60 ج.م ويتبقى 40 ج.م», total 20 ج.م.
- Remove the guest part. Replace the free delivery parts with the new footer strip states.

Copy rule for every Arabic text, including aria labels: no tashkeel and no punctuation (no ، . ؟ ! : · ( ) « » and no shadda, tanween or harakat). Exceptions: ج.م, numbers and times (403, 4.2, 11:00) and the minus in «−50 ج.م». Cart tab aria «السلة 4 قطع», loading aria «جار تحميل السلة». RTL everywhere.
```

### Re-pull check · M5-15 (2026-12-18)

Artifact version `1797565804-acb5`: 7 files pulled (M5-15-Cart, -Full, -Loading, -MinOrder, -NoArea, -Parts, new -Max),
`M5-15-Guest` deleted upstream and here · sha256 checked.

- ✓ structure: delivery row · «طلبك» + «تعديل» on lines with choices + «إضافة أصناف أخرى» · «أضف إلى طلبك» (كانز 20) ·
  «الخصومات» · «الفاتورة» with points and «وفرت» · footer strip + button «إتمام الطلب» | total
- ✓ variants: noarea / areaclosed keep «إتمام الطلب» · minorder strip + disabled button with its total · free (565,
  498, «وفرت 75») · outrange · feechanged · alerts · closed · loading (bill skeleton, no total) · priceerror · max
  (+ disabled at 20, snackbar) · empty / cleared redesigned (120 px drawing, «طلبك السابق», «اطلبه تاني», best
  sellers with «اختيار حجم», offers line) · guest removed
- ✓ Parts: all code states with new copy · new «applied then below min» state · balance states incl. 100 vs 60 ·
  footer strip states
- ✓ copy: no tashkeel or punctuation found in app text
- Accepted deviation: offline snackbar «لا يوجد اتصال بالإنترنت» + «إعادة المحاولة» (matches the app's existing
  `offlineTitle`), not «لا يوجد اتصال»
- ✗ points samples wrong (rule: 3 % of the items subtotal, rounded down to the pound, × 20):
  codewrong 445 → «290 نقطة بقيمة 14» should be 260 / 13 · minorder 80 → «60 / 3» should be 40 / 2 ·
  alerts 240 → «130 / 6» should be 140 / 7 · max 985 → «590 / 29» should be 580 / 29
- ✓ fixed (artifact version `1797565994-01e7`, M5-15-Cart only, 4 lines): codewrong 260 / 13 · minorder 40 / 2 ·
  alerts 140 / 7 · max 580 / 29 · every variant's points line now follows the rule

**E5 design review done (2026-12-18).** Next: E5 breakdown.

---

## Round 2 · after the cart/03 phone run (2026-12-19)

Source: phone run round 1 (`docs/progress/build.md` on `feat/cart-screen`, PR #54). Topics from the user: empty cart,
header, savings and points icons, old price struck on a line with an offer. Discussed one by one.

### Research (2026-12-19)

| Finding | Source | Type |
|---|---|---|
| An empty cart is a way back into ordering, not a dead end: one clear next step, then content worth tapping | [BelVG](https://belvg.com/blog/best-practices-for-ecommerce-shopping-carts.html), [UX Planet](https://uxplanet.org/how-to-design-better-empty-states-f8787e2e320b) | opinion |
| Old price struck next to a bolder new price leaves less doubt about what is paid (product page, not cart) | [Baymard](https://baymard.com/blog/product-page-price-discounts) | tested |
| Line discount → old price struck on the line · order discount → a row between subtotal and total | [Shopify docs](https://shopify.dev/storefronts/themes/pricing-payments/discounts) | platform guide |

Not found: real empty cart screens, cart headers or points icons of Talabat, Uber Eats, DoorDash, Domino's, McDonald's
or KFC Egypt. Anything said about them in this round is from general knowledge, not checked.

### What we have today (design rendered + code read)

- **Empty:** the design fills the page with «طلبك السابق», but that card is built in E8. Until then, and for every new
  customer after it, the page is a small drawing, one row of cards, then a blank lower part
- **Header:** «إفراغ السلة» is a red text button of the same look as «تعديل» and «تغيير», always visible
- **Struck price:** today it means «the price changed» (170 struck, 180 now). On an offer line it would mean a saving:
  one look, two meanings. `previewCart` returns no price before the offer (`oldUnitPrice` is for `priceChanged` only)
- **Savings:** one total for the code and the item offers, with no hint of the source
- **Points icon:** the design draws a coin stack, the app draws a star in a circle (`HikaIcons.points`). The coin stack
  is also in checkout, order confirm, track, order details, wallet and delete account: one choice for all of them

### Points

| # | Topic | Decision |
|---|---|---|
| V1 | Empty cart | postponed (user, 2026-12-19) |
| V2 | Header | ✓ «إفراغ السلة» leaves the header (user, 2026-12-19) |
| V3 | Old price struck on an offer line | ✓ struck price means an offer only (user, 2026-12-19) |
| V4 | Savings: look and icon | ✓ the savings box goes (user, 2026-12-19) |
| V5 | Points icon | ✓ gold coin with a pizza slice (user, 2026-12-19) |

### Agreed changes

- **V1** ✓ quiet empty page, replaces R6 and R6b: one large drawing, «السلة فارغة», one line, button «تصفح القائمة»,
  centered in the page · out: «الأكثر طلبا», the offers line and the «طلبك السابق» card (reorder stays in «طلباتي», E8) ·
  `cleared` = the same page + snackbar «تم إفراغ السلة» + «تراجع»
- **V2** ✓ header = the title «السلة» only, same as «طلباتي» and «حسابي» · «إفراغ السلة» moves to the last row of the
  «طلبك» card, at the other end from «إضافة أصناف أخرى» · no dialog, undo stays
- **V3** ✓ (first «no struck price at all», then changed by the user to this) struck price = an item offer, nothing else:
  the price to pay in `positiveDeep` and the price before the offer struck next to it, as on the item page, both × qty ·
  a changed price shows the new one only, with a small line under it «كان 170 ج.م» · the alert on top stays · a meal is
  never struck in the cart (its old price compares with buying the items alone) · Build: `previewCart` has to return
  the line price before the offer
- **V4** ✓ replaces R5: no «وفرت» box in the bill, in any variant · the rows «خصم الكود» and «رسوم التوصيل» «مجانا» stay ·
  `savings` stays in the `previewCart` answer, unused by the cart page
- **V5** ✓ points icon = a filled gold coin with a pizza slice, in full colour, no grey circle behind it · one icon for
  points in the whole app: cart and the icon board now, then checkout, confirm, track, order details, wallet and delete
  account in their epic reviews (E7-E10)

### Claude Design prompt · M5-15 round 2

```
Update screen 15 «السلة» (M5-15-Cart), all its variants, and the icon board M1-Icons. Keep everything not named here exactly as it is: tokens, components, delivery row, cross-sell row, discounts card, sticky footer, bottom nav.

1. Header
- Only the title «السلة», in every variant, same as «طلباتي» and «حسابي». Remove the button «إفراغ السلة» from the header.

2. Card «طلبك», last row
- One row with two text buttons: «إضافة أصناف أخرى» with its + icon at the start (primary, as today) and «إفراغ السلة» at the other end in the quiet secondary text colour (#6B5F58), no icon. 48 px tap areas. If they do not fit on a narrow screen or with a large font, «إفراغ السلة» goes under the first one.
- No confirm dialog. It leads to the «cleared» variant with «تراجع».

3. Line prices
- A struck price now means one thing only: the item is on offer. Show the price to pay in the green used for offers (#1F4D36) and the price before the offer struck next to it, smaller and in the secondary colour, the same look as the item page. Sample: the line «صاروخ فراخ» shows 120 ج.م with 150 ج.م struck, wherever this line appears. The bill does not change.
- A price that changed while ordering is never struck. In the «alerts» variant the line «بيتزا سجق» shows 180 ج.م in the normal text colour, and a small secondary line under the price says «كان 170 ج.م». The alert on top stays «أصبح سعر بيتزا السجق المتوسطة 180 ج.م بدلا من 170 ج.م».
- A meal line never shows a struck price.

4. Card «الفاتورة»
- Remove the green box «وفرت ... في هذا الطلب» from every variant, including «free». Everything else in the bill stays, including «خصم الكود» and the struck delivery fee with «مجانا». Close the gap: the points line is the last thing in the card.

5. Points icon
- New icon: a filled gold coin with a small pizza slice on it, in full colour. Gold from the app's rating gold (#F2A900) with a lighter inner face, the slice in the primary red (#8E1B25) with two or three dots. Simple enough to read at 22 px. No grey circle behind it.
- Use it at 22 px in the points line «ستضاف 260 نقطة بقيمة 13 ج.م إلى رصيدك بعد التوصيل».
- In M1-Icons replace the «نقاط» icon with it, shown large and at 22 px. It keeps its own colours and is not tinted.

6. Variants «empty» and «cleared»: a quiet page
- Centred in the space between the header and the bottom nav: one large drawing, the title «السلة فارغة», the line «اختر من القائمة وابدأ طلبك», and the primary button «تصفح القائمة». Nothing else.
- Remove the card «طلبك السابق», the row «الأكثر طلبا» and the line «تصفح العروض وأكواد الخصم».
- The drawing: redraw the open empty pizza box bigger (about 200 px wide) and richer, with clear contrast on the beige page, using the Hika red and warm cardboard tones. Friendly and appetizing, flat style, no text inside it. It must work as one SVG.
- «cleared» is the same page plus the snackbar «تم إفراغ السلة» with «تراجع».

7. Small line photos
- A 64 px line photo placeholder shows the icon only, without the item name under it.

Adjust the height of the long variants after removing the box. Copy rule for every Arabic text, including aria labels: no tashkeel and no punctuation, except ج.م, numbers, times and the minus in «−50 ج.م». RTL everywhere.
```

### Changes for Build

→ `07-cart_redesign.md` (cart/03 was merged before this round ended, so it has its own plan). No server change: the app
takes the price before an offer from the live menu.

### After the first re-pull look (2026-12-19, artifact `1797641937-8386`, not copied to `project/` yet)

- **V1 reopened by the user:** the pizza box drawing is refused, and so is any drawing that looks sketched or AI-made.
  The page must look natural. The quiet layout stays. What replaces the drawing: a real photo (user)
- Photo candidates, all Pexels, cut out on the page colour, until a Hika photo arrives. The user picks one:
  1 [9394680](https://www.pexels.com/photo/top-view-of-a-pizza-and-bell-peppers-9394680/) (my pick) ·
  2 [27582711](https://www.pexels.com/photo/a-pizza-with-cheese-pepperoni-and-other-toppings-27582711/) ·
  3 [19260786](https://www.pexels.com/photo/top-view-of-pizza-19260786/) ·
  4 [5419283](https://www.pexels.com/photo/pizza-with-cheese-toppings-on-a-white-surface-5419283/)
- To check on the photo page before use: the license line, and that it is not marked as AI-made (the pages refuse
  automated reads)
- Open: does the drawn pizza coin (V5) stay
- **User, 2026-12-19:** pizza alone is wrong, Hika is a whole restaurant → several natural photos in one composition:
  pizza (Pexels 9394680) · feteer ([Wikimedia](https://commons.wikimedia.org/wiki/File:Egyptian-feteer.jpg), CC BY-SA
  4.0) · sandwich for «صاروخ» ([Pexels 10095837](https://www.pexels.com/photo/close-up-photo-of-baguette-sandwich-10095837/))
  · fries ([Pexels 4109273](https://www.pexels.com/photo/french-fries-in-brown-paper-bag-4109273/))
- Two layouts shown: (a) the dishes grouped over the text · (b) the dishes cut by the screen edges, text in the middle
- The feteer photo is for trying the look only: its license asks for credit and the same license on edited versions, so
  it never ships. A Hika feteer photo replaces it before release
- **V1** ✓ layout (b) (user, 2026-12-19), with photos of Hika products that the user sends, not stock photos
- The user sent 9 Hika photos (2026-12-19). Used: pizza cut in 8 · savoury feteer in squares · baked pasta tray · chicken
  meal with fries. Mock 1 = these 4 · mock 2 = a stock sandwich (Pexels 10095837) in place of the pasta, no «صاروخ» photo
  came · checked at 375 × 812 and 360 × 640. Waits for the pick between 1 and 2
- The user picked mock 2 (with the sandwich) and wants more matching products. Two fuller mocks: five dishes (pizza,
  feteer, sandwich, pasta, meal; my pick, five is the limit) · the same five with loose tomatoes and a pepper. Waits for
  the pick
- **User, 2026-12-19: the food photo layout is refused.** New direction: show what the big apps show on an empty cart,
  same layout pattern, in Hika colours, nothing added. Their logos and drawings are not copied
- Evidence so far: none. Search gave no real screenshots · Talabat, Uber Eats, DoorDash and McDonald's refuse automated
  reads · Papa Johns opened on an error page · Burger King and Popeyes gave no capture, Chipotle only a privacy popup. Waits for screenshots
  of the empty cart from the user's phone
- Real empty carts found (2026-12-19), all seen as screenshots: [Swiggy](https://www.swiggy.com/checkout) (food, live
  site) · on Mobbin: [Etsy](https://mobbin.com/explore/screens/4aca0b94-1802-448c-adf0-1ce8fa4c426a) (2018),
  [Walmart](https://mobbin.com/explore/screens/24b27475-d09c-40e2-a83d-f80b297ed105) (2025),
  [Groupon](https://mobbin.com/explore/screens/9e721825-95bc-4d55-b295-8c29e52719a2) (2022),
  [Fancy](https://mobbin.com/explore/screens/b126ba96-c66b-4844-a956-5f147b83cde6). All: one picture, «cart is empty»,
  one button, most with one line between them. Swiggy and Etsy stop there, Walmart, Groupon and Fancy add a product row.
  Not found: Talabat, Uber Eats, DoorDash, McDonald's, KFC
- Two Hika versions shown next to them, with the app's own cart icon, no drawing: (a) like Swiggy and Etsy (my pick) ·
  (b) like Walmart, with the «الأكثر طلبا» row that cart/03 already has. Waits for the pick
- The user approved going on («هنعتمد»), read as version (a), with a professionally designed bag in place of the line icon.
  Source: the [3dicons](https://3dicons.co/icons/f71a3e-bag) bag (made by a designer, CC0), recoloured in Hika red. Shown:
  1 open bag, gold handles · 2 open bag, light handles · 3 closed bag, gold handles, Hika logo in white (my pick). Waits
  for the pick
- **V1 postponed (user, 2026-12-19):** all the mocks above are refused, the three bags too. When the user sends one
  screenshot of an empty cart from a restaurant app, it is made the same way in Hika colours, nothing added and no new
  options invented. Until then the built view stays, and it must change before the release

### Re-pull check · M5-15 round 2 (2026-12-19, artifact `1797641937-8386`)

4 files copied (M5-15-Cart, -Full, -NoArea, M1-Icons), sha256 checked.
- ✓ title only in the header · «إفراغ السلة» in the last row of «طلبك» in every variant with lines · offer lines green with
  the old price struck · «كان 170 ج.م» in `alerts` · no «وفرت» anywhere · the points coin at 22 · no name in the small
  placeholder
- Not valid: the `empty` and `cleared` drawing (refused, V1) · the `closed` banner (the user took it out of the cart)

## Round 3 · redesign of the whole cart (asked by the user, 2026-12-19)

The user wants to redesign the whole cart from the apps of mid-size restaurants, and brings the screenshots. No options are
invented before they come. Apps given to the user (both stores checked, store screenshots seen except Heart Attack):
Dushka Burger (closest: red and beige, its cart shows lines, points, code and payment details) · Pizza King Egypt · Buffalo
Burger · Heart Attack · Shawarmer Egypt · Maestro Pizza (KSA) · Burgerizzr (KSA).
Screens asked for: empty cart · cart with 2-3 items, top and bottom · a promo code applied. `07-cart_redesign.md` waits: this
round may change it.

### Reference 1 · Kasa, a packaging store (`docs/brief/references/cart/01-kasa.jpg`)

**The user likes:** the product card · the promo code part · the points part («shows everything clearly»).
Sizes are read from the screenshot, taken as 360 wide, so about.

| Part | What it does | For Hika |
|---|---|---|
| Product card (liked) | One card per product. Top: photo 50, name, × to remove, variant in grey. Thin line. Bottom: «180 × 50» small in grey over a big coloured line total, stepper 109 × 40 in a bordered box at the other end | Take: the two-part card, × apart from the stepper, unit price × quantity over the total. Today: all lines in one card, trash only at quantity 1, no unit price |
| Promo code (liked) | Own title. Field and dark «تطبيق» joined in one 45 high box, always open | Take: the joined box. To decide: always open, against R1 / Baymard (hidden behind «هل لديك كود خصم») and the cart/04 plan |
| Points (liked) | Own green card: title, switch, why it is off («تحتاج 100 نقطة على الأقل») in orange, what the order earns («ستكسب 900 نقطة») | Take: balance and points in one card. Today the balance is in «الخصومات» and the points line is in the bill |
| Footer | Total in big type at the start, button at the other end (half the width) | To decide: today the total is inside the full width button |
| Section titles | Big title, count at the other end («1 منتج») | Possible: pieces count next to «طلبك» |
| Header | Dark bar with a back button | No: the cart is a tab, like «طلباتي» and «حسابي» |

Not to copy: the English labels over each title · the promo field is broken in it (a small box inside the big one) · one
product fills about half the screen over the footer, so a 4-line order needs a tighter card.

### Reference 2 · a pizza restaurant app, Egypt (`docs/brief/references/cart/02-my-box.jpg`)

**The user likes:** «عرض التفاصيل» on the line. It opens a bottom sheet with the product and the extras added to it, and two
buttons. «تعديل» opens the product page to change the extras. (The sheet is described by the user, not in the screenshot.)

| Part | What it does | For Hika |
|---|---|---|
| Product card | Photo, name, price at the other end, «عرض التفاصيل», square trash / number / + | Details link: take. Trash at quantity 1 is what we have |
| Footer | Red bar: photo, count, total, white button at the other end | Same idea as reference 1: total apart from the button |
| «أكمل وجبتك» | Row of cards, each with a price and «+ إضافة» | Already planned (cart/06) |
| Header | «(الصنف : 1)» next to the title | Count: as in reference 1 |
| Delivery notes, no cutlery, no ketchup | Two cards between the items and the row | No: R7 (kitchen notes per item, driver notes with the address) |
| «استكشف القائمة» | Card to the menu | Already there: «إضافة أصناف أخرى» |

### Decided in round 3 (user, 2026-12-19)

- **W1** ✓ «عرض التفاصيل» on a line with choices → bottom sheet: product, its choices and extras, two buttons, «تعديل» → the
  product page. Replaces the direct «تعديل» on the line (R4). cart/05 still builds the edit page; only its entry moves
- **W2** ✓ promo code and balance stay together in one card, as today. Their look changes to reference 1: the field and
  «تطبيق» joined in one box, and another shape for the balance switch
- **W3** ✓ one card per line. Top: photo, name, size, «عرض التفاصيل», × to remove at the far end. Thin line. Bottom: «127 × 2»
  small over the line total in big type, stepper at the other end. A line with no choices has no «عرض التفاصيل». Sheet: photo,
  name, each extra on its own row with its price, the note if there is one, buttons «تعديل» and «إغلاق» (the second one may
  follow the reference if the user sends the open sheet)
- **W4** ✓ promo code always visible, no «هل لديك كود خصم» link (replaces that part of R1 and cart/04). One box in every state:
  empty «أدخل كود الخصم» + dark «تطبيق» joined to the field (red stays for «إتمام الطلب») · checking: spinner in place of
  «تطبيق» · applied: green box, code + «خصم 50 ج.م», the button turns into «إزالة» · wrong, expired, used: red border, the
  reason under it · below the minimum: «تبقى 35 ج.م» under it. Why open: the public codes are in the app's own Offers page
- **W5** ✓ balance part, under the code in the same card: light green panel, squared switch as in reference 1. Off «استخدام
  الرصيد» + «رصيدك 17 ج.م» · on «سيخصم 17 ج.م من الإجمالي» · below the minimum: dimmed switch, reason in orange «يستخدم الرصيد
  بدءا من 15 ج.م» · more than the items «سيخصم 60 ج.م ويتبقى 40 ج.م» · no balance: no switch, the points line only. The points
  line moves here from the bill: «ستكسب 260 نقطة بقيمة 13 ج.م بعد التوصيل» (points paused → no line). No points icon: V5 and
  its coin are cancelled
- **W6** ✓ the footer stays as it is: free delivery strip, then the full width red button with the total inside
- **W7** ✓ header and lines stay as they are in the app today: «السلة» + «إفراغ السلة» in the header (V2 cancelled), one card
  with all the lines, trash at quantity 1, last row «إضافة أصناف أخرى». So W3's card per line, × and «127 × 2» are cancelled.
  New on the line: «عرض التفاصيل» only, in the place of «تعديل». The W3 sheet stays · «طلبك» → «أصنافك»

Still valid from round 2: V3 (struck = offer, «كان 170 ج.م») and V4 (no «وفرت» box). Cancelled: V2, V5. Empty cart (V1):
postponed, waits for a screenshot from the user.

### Claude Design prompt · M5-15 round 3

```
Update screen 15 «السلة» (M5-15-Cart) and the board M5-15-Parts, and add one new board, M5-15-Details. Change only what is named here. Everything else stays exactly as it is: tokens, components, delivery row, cross-sell row, bill rows, footer strip, main button, bottom nav.

1. Header
- Bring back the text button «إفراغ السلة» at the other end of the title «السلة», in every variant that has lines, as it was before the last round.

2. The lines
- All lines stay in one white card with a thin line between them, as now. The section title «طلبك» becomes «أصنافك» in every variant.
- The last row of the card has only «إضافة أصناف أخرى» with its + icon. Remove «إفراغ السلة» from it.
- On a line with choices, the text button «تعديل» becomes «عرض التفاصيل» with a small down chevron after it, same place, same primary text style, 48 px tap area. Simple lines (sauce, can) have none.
- Photo, name, choices line, price, struck offer price, «كان 170 ج.م» and stepper do not change.

3. New board M5-15-Details: the bottom sheet that «عرض التفاصيل» opens
- The app's usual bottom sheet with a drag handle, over the dimmed cart.
- Top: the product photo, the name and the unit price.
- Then one row for each choice, its name at the start and its price at the other end, thin lines between the rows. Pizza sample: «بيتزا ميكس لحوم» 265 ج.م · rows «الحجم متوسط» 240 ج.م and «بطاطس بالجبن» 25 ج.م.
- Then the customer's note if there is one: a small title «ملاحظة» and the text «بدون بصل».
- Bottom: two buttons side by side, «تعديل» primary and «إغلاق» secondary.
- Variants: pizza with an extra and a note · pizza with a size only · meal «وجبة الفرد» 190 ج.م with its parts «صاروخ جمبري», «باكيت بطاطس», «صوص شيدر» and no price next to a part · a long list of extras that scrolls with the two buttons fixed at the bottom.

4. Card «الخصومات»: code and balance stay together in this one card, with a new look
Promo code, on top. It is always visible. Remove the closed state «هل لديك كود خصم» everywhere.
- One rounded box about 48 high. The field fills it, and the button is joined to it at the end, with no gap and the same outer corners. The button is dark (#2B2523) with white text. Red stays for the main button only.
- Empty: placeholder «أدخل كود الخصم» and the button «تطبيق».
- Checking: a small spinner in place of the word «تطبيق».
- Applied: light green box with a green border, the code «HIKA20» and «خصم 50 ج.م», and the button reads «إزالة».
- Wrong, expired, used: red border, and the reason under the box with the same texts as now.
- Below its minimum: the same box, and under it «يطبق HIKA20 على الطلبات من 200 ج.م» and «تبقى 35 ج.م».
- Applied, then back below its minimum: the code stays in the box with «إزالة», no green, the same two texts under it with «تبقى 30 ج.م».
- The field must fill the box cleanly, with no second box or border inside it.

Balance and points, under the code in the same card: one light green rounded panel with a soft green border.
- Title «استخدام الرصيد» at the start, the switch at the other end. The switch is a squared one: a rectangle with lightly rounded corners and a squared thumb, green when on, grey when off. Not the round phone-settings switch.
- Off: «رصيدك 17 ج.م». On: «سيخصم 17 ج.م من الإجمالي».
- Below the minimum: the switch is dimmed, and the reason is in the app's warning orange «يستخدم الرصيد بدءا من 15 ج.م», readable on the green.
- More than the items: «سيخصم 60 ج.م ويتبقى 40 ج.م».
- The last line of the panel, small: «ستكسب 260 نقطة بقيمة 13 ج.م بعد التوصيل». No icon next to it. Keep the points numbers each variant has now.
- No balance: no title and no switch, only the points line. Points paused: no points line. Neither: no panel.

5. Card «الفاتورة»
- Remove the points line and its coin icon. «الإجمالي» is the last row.

6. Other
- M1-Icons: remove the pizza coin and bring back the previous «نقاط» icon.
- Remove the variant «closed»: the cart has no closed banner.
- Do not touch «empty» and «cleared». They are designed later.
- M5-15-Parts shows every code state, every balance state and the points line with the new look.
- In «loading», the points line is a small grey bar inside the green panel.

Adjust the heights of the long variants. Copy rule for every Arabic text, including aria labels: no tashkeel and no punctuation, except ج.م, numbers, times and the minus in «−50 ج.م». RTL everywhere.
```

### Re-pull check · M5-15 round 3 (2026-12-19, artifact `1797696201-0857`)

11 files copied (4 new `M5-15-Details*`), `M5-15-Closed` deleted upstream and here, sha256 checked. Seen rendered: `full`,
`loading`, `minorder`, the 4 sheets, Parts. Texts checked in every variant.
- ✓ header with «إفراغ السلة» · «أصنافك» · «عرض التفاصيل» on lines with choices only · details sheet · code box in all its
  states · green balance panel with the squared switch and the points line · bill ends with «الإجمالي» · no «وفرت», no coin ·
  no tashkeel or punctuation
- Open: the empty cart (V1)

### Empty cart (V1), new direction (user, 2026-12-19)

The user: no drawing at all, the page is full and organised, shows products, offers and buttons, and «السلة فارغة» is not bare
text. ✓ Approved as a mock (user, 2026-12-19), made only of components the app already has:
1. White card: «السلة فارغة», «ابدأ طلبك من القائمة أو من الأصناف التالية», full width button «تصفح القائمة»
2. «الأكثر طلبا»: the built row (+ adds, or opens the item when it has sizes)
3. «عروض وأكواد» + link «كل العروض»: one code ticket from the Offers page (the one that ends first), with «استخدام»
4. «الأقسام»: the category tiles of Home
A section with nothing to show is left out. `cleared` = the same page + the snackbar with «تراجع».
The menu did not load → the card only, with «اختر من القائمة وابدأ طلبك».

### Claude Design prompt · M5-15 empty cart

```
Redesign only the variants «empty» and «cleared» of screen 15 «السلة» (M5-15-Cart). Do not touch any other variant or board. No drawing, no illustration and no cart icon anywhere on this page. Build it only from components this project already has, copied as they are, so it looks like the rest of the app.

Page, top to bottom, on the beige background with the bottom nav (cart tab active, no badge):

1. Header: only the title «السلة». No «إفراغ السلة» here.

2. White card, same border and corners as the other cards of the cart, text aligned to the start:
- «السلة فارغة» in bold
- «ابدأ طلبك من القائمة أو من الأصناف التالية» in the secondary text colour
- the primary button «تصفح القائمة», as wide as the card content

3. Section «الأكثر طلبا»: the horizontal row of best seller cards from the cart and the menu (photo on the stone background, name, price, round + button). The + on an item with sizes opens its page, aria «اختيار حجم بيتزا ميكس لحوم». The last card is cut by the screen edge, so it is clear the row scrolls.

4. Section «عروض وأكواد», with the text link «كل العروض» at the other end of the title: one code ticket, the same component as in M4-14-Offers (HIKA20, 20%, «ينتهي غدا», button «استخدام»).

5. Section «الأقسام»: the category tiles from M3-08-Home, same grid, same names, the last one «كل القائمة».

Use the same section title style and the same space between sections as the rest of the cart. On a 375 × 812 screen the card, the best sellers and the whole ticket are visible without scrolling.

Variants:
- empty: the first screen at 812 high.
- emptyfull (new): the whole page at its full height.
- emptynooffers (new): no offer is running, so section 4 is gone and «الأقسام» comes right after «الأكثر طلبا».
- emptymin (new): the menu did not load. Only the white card, with the line «اختر من القائمة وابدأ طلبك».
- cleared: same as empty, plus the snackbar «تم إفراغ السلة» with «تراجع», above the bottom nav.

Remove the pizza box drawing and everything else the old empty variants had.

Copy rule for every Arabic text, including aria labels: no tashkeel and no punctuation, except ج.م, numbers, times and %. RTL everywhere.
```

### Re-pull check · M5-15 empty cart (2026-12-19, artifact `1797697192-6606`)

4 files copied (`M5-15-Cart`, new `-EmptyFull`, `-EmptyMin`, `-EmptyNoOffers`), sha256 checked, all five variants seen
rendered. ✓ four parts in order, no drawing, no tashkeel or punctuation, the other variants did not change. V1 is closed.
**Round 3 done.** Next: `07-cart_redesign.md`.
