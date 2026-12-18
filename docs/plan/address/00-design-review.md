# E6 address · Design review

_Started 2026-12-18. Step 1 of E6: agree design changes here → Claude Design prompt → re-pull → breakdown._

Scope: `M2-07A-Area` (6 variants) · `M2-07B-LocPerm` · `M2-07C-Address` (11) · `M7-27-Addresses` (8) · cart area variants
`M5-15-Location` `-OutRange` `-OutRangeSum` `-FeeChanged` `-AreaClosed` `-MinOrder` (moved from E5, D1).
The address block of checkout (`M5-16-Checkout`, `-FirstTime`) is reviewed in E7 but must reuse what is agreed here.

---

## Current design

- **7A area sheet** (over the cart): «إلى أين التوصيل؟» · search · list of areas with fee and time · closed area row
  disabled · no results · «منطقتي غير موجودة» → «التوصيل غير متاح لهذه المنطقة بعد» + «استلام من الفرع» · offline banner
- **7B before the location permission**: full page, drawing, «متابعة» + «كتابة الوصف فقط»
- **7C new address**: «إرسال موقعي الحالي» (no map) → distance, fee, time · area field · place description (required) ·
  more details: street, house number, floor · name: البيت / العمل / آخر · sticky «حفظ العنوان». States: locating,
  out of range, denied, failed, far from the area, short description, saving, offline
- **27 my addresses**: cards with icon, name, «الحالي» badge, area and description, fee and time, «الموقع محدد», ••• menu
  (edit, delete) · closed area card faded · max 5 · deleted with undo · empty, loading, offline, error
- **Cart row**: «التوصيل إلى [منطقة ج]» / «التوصيل إلى المنزل» + «4.2 كم» · fee · «تغيير»

Approved rules that stay (overview, HO-00-Decisions): fee by distance when the address has a location, else by area ·
past the last tier = out of range, cash only, fee agreed by phone · far from the area (> 3 km) warns, never blocks ·
max 5 (admin value) · location is saved with the address only, never tracked.

## Research (2026-12-18)

### Checked sources

| Finding | Source | Type |
|---|---|---|
| A custom screen before the system permission alert has **one button only** that opens the alert («Continue» / «Next»); no way to leave without seeing the alert | [Apple HIG, Privacy](https://developer.apple.com/design/human-interface-guidelines/privacy) | platform rule |
| Ask when the user uses the feature, not before | same + [Android](https://developer.android.com/develop/sensors-and-location/location/permissions/runtime) | platform rule |
| An app must not force people to consent to data access; «if a user declines to share Location, offer the ability to manually enter an address» | [App Store Review Guidelines 5.1.1 (iv)](https://developer.apple.com/app-store/review/guidelines/) | store rule |
| Android 12+: the user can grant **approximate** location only; the app must handle it as its own result | Android, same page | platform rule |
| About 8 % of buyers had a pin that did not match the written address, mostly people who refused location and kept a default pin → no default place, confirm intent first | [Allofresh case](https://maulanatazqi.vercel.app/blog/allofresh-map-picker-how-defaulting-hurts-business) | one company's data |
| Middle East: addresses are described by a landmark or area; phone number kept so the driver can call; not all users grant location; check the delivery area right after the place is entered | [thoughtbot](https://thoughtbot.com/blog/product-considerations-for-middle-eastern-users-no-fixed-location-part-2-of-2) | project experience |

### Seen in search results only (page not opened)

- Domino's: changing the address late in the flow was hard, 2 of 5 test users gave up
  ([Baymard](https://baymard.com/checkout-usability/benchmark/step-type/shipping-address/11309-dominos-pizza))
- DoorDash: a saved address becomes the default at once; fixing an address = delete and add again
  ([help](https://help.doordash.com/en-us/consumers/article/how-do-i-change-my-delivery-address))
- Swiggy / Zomato: voice directions with the address (Mint article)

No public study found for the Talabat, KFC or McDonald's address flow.

### What the apps do (from knowledge of the apps, not re-checked today)

| Part | Talabat | Uber Eats / DoorDash | Domino's / KFC / McDonald's |
|---|---|---|---|
| Change the delivery place | tap the address → sheet: saved addresses + add new | same | address book or pick on a map |
| Add an address | map pin → details form | search → pin → details | form or map |
| Details | building, floor, apartment, landmark | apartment, driver instructions | building, floor, apartment |
| Labels | home, work, custom | home, work, custom | free name |

### Hika vs the apps

- **Ahead:** description first (fits places without street names) · fee and time shown while adding · works without
  location · out of range does not block · undo after delete
- **Behind:** no sheet to pick a saved address from the cart · no action that makes an address «الحالي» · «آخر» has no
  name field · no apartment · no edit page drawn · no way to check or move the captured location

## Points (discussed one by one)

### Flow

| # | Point | My pick | Decision |
|---|---|---|---|
| F1 | **«تغيير» in the cart opens the area list only**: a customer with saved addresses cannot pick one | new sheet «التوصيل إلى»: saved addresses + «إضافة عنوان جديد» + «اختيار المنطقة فقط» · no saved address → 7A as today | ✓ |
| F2 | **How an address becomes «الحالي»**: badge exists, action does not | tap the card selects it (27 and the F1 sheet) · a newly saved address becomes current | ✓ |
| F3 | **No map** (out of scope in v1, discovery notes): the captured location cannot be checked, and is wrong when the customer is not at that place | the button says it is for the place the customer is in now · «إزالة» next to «تحديث» | ✓ |
| F4 | **7B page**: «كتابة الوصف فقط» breaks Apple's one button rule, and the page is an extra step | drop 7B: the button in 7C opens the system alert, the reason line sits under it | ✓ |
| F5 | **«منطقتي غير موجودة» ends at pickup**, but out of range orders are allowed with a location | add «إرسال موقعي الحالي» there, pickup stays second | (b): call the restaurant, no location path |

### 7C form

| # | Point | My pick | Decision |
|---|---|---|---|
| A1 | Missing location states: approximate only · location service off on the phone · denied once vs for good | 3 states, the approximate one is not used for the fee | ✓ |
| A2 | «آخر» has no name, yet 27 shows «بيت العائلة» | «آخر» opens a short name field | ✓ |
| A3 | Details: no apartment · the driver note was moved here from the cart (R7) | add «الشقة» · the description is the driver note, no second field | ✓ changed: no apartment, no extra details at all, description only |
| A4 | Save disabled until complete + «المنطقة والوصف مطلوبان» · minimum description length not defined | button always active, errors under the fields · minimum 10 characters | ✓ |
| A5 | Location found but no area chosen | fill the nearest area, the customer can change it | ✓ |
| A6 | Edit page not drawn · leaving with unsaved changes | «تعديل العنوان» variant · discard dialog only when something changed | ✓ |
| D1 | **3 km is too far** for the «far from the area» warning and for picking the nearest area: the delivery price changes every kilometer (user) | a limit per area (admin), 1 km when the area has none | ✓ |
| D2 | **How the fee is set**: the approved rule is by distance when there is a location, else by area · the restaurant works by place | city neighborhoods with fixed prices, like the villages | ✓ |
| D3 | **City address without a location**: no distance, so no fee | closed by D2: the fee never needs a location | ✓ |
| D4 | **Out of range** was «past the last distance tier»; there are no tiers now, and an unlisted area calls the restaurant (F5) | drop it everywhere, with the kilometers shown in the app | (b): kept, as an area whose fee is set by phone |

### 7A sheet and 27

| # | Point | My pick | Decision |
|---|---|---|---|
| L1 | Area row hides the minimum order, found out later in the cart | second line «الحد الأدنى 100 ج.م» | ✓ |
| L2 | Search with 4 areas | show it from 8 areas up | ✓ |
| L3 | 27 card is dense (4-5 lines) | name · area and description (2 lines) · fee and time on one line | ✓ |
| L4 | Deleting the current address: what becomes current | no current address until the customer picks one · undo restores it as current | ✓ |

### Conflicts with approved rules

| # | Design | Rule | Fix | Decision |
|---|---|---|---|---|
| K1 | offline banners in 7A and 27 | offline policy 2026-12-10: no banner on cached screens | no banner · snackbar «لا يوجد اتصال بالإنترنت» + «إعادة المحاولة» on save and delete | ✓ |
| K2 | «البيت» in 7C and checkout, «المنزل» in 27 and the cart | one name | «البيت» everywhere | ✓ |
| K3 | tashkeel, «؟» «،» «.» «·» «( )» in every page | app text rule | full copy list in the prompt | ✓ |

## Agreed changes

Discussed one by one with the user (2026-12-18).

- **F1** ✓ «تغيير» in the cart opens a new sheet «التوصيل إلى»: the saved addresses, each with its own fee, then
  «إضافة عنوان جديد» and «اختيار المنطقة فقط» (→ 7A) · no saved address → 7A opens directly, as today · not the
  my addresses page (27), which stays for managing
- **F2** ✓ tap on an address card makes it «الحالي», same in both places · in the «التوصيل إلى» sheet: the sheet closes
  and the cart updates · in my addresses (27): the badge moves, the customer stays on the page · a newly saved address
  becomes current at once · a card whose area is closed cannot be selected, only edited or deleted
- **F3** ✓ no map (already out of scope in v1) · location button «أنا في هذا العنوان الآن» · line under it «نستخدم موقعك
  الحالي لحساب رسوم التوصيل بدقة» · after the location is found: «تحديث» and a new «إزالة» (back to the fee by area) ·
  the > 3 km warning stays as it is
- **F4** ✓ `M2-07B-LocPerm` is dropped (Apple: one button only before the system alert) · the 7C location button opens
  the system alert directly · under it, the F3 reason line and a privacy line «يحفظ الموقع مع العنوان فقط» · a
  customer who does not want to share it just goes on with the description
- **F5** ✓ (b), not my pick: «منطقتي غير موجودة» offers «الاتصال بالمطعم» (main) and «استلام من الفرع», then «الرجوع إلى
  المناطق» · no delivery by location for an area that is not in the list, so every address needs an area from the list ·
  copy: title «منطقتك غير موجودة في القائمة», line «يمكن الاتصال بالمطعم أو الاستلام من الفرع وستبقى السلة كما هي» ·
  no phone in the config → only «استلام من الفرع»
- **A1** ✓ one message per case, each with its own fix · approximate only: «الموقع تقريبي ولا يكفي لحساب الرسوم» +
  «تفعيل الموقع الدقيق», not saved, fee stays by area · location service off: «خدمة الموقع مغلقة على الهاتف» + «تشغيل
  الموقع» · denied but can be asked again: the main button stays and asks again · denied for good: «تفعيل الموقع من
  الإعدادات» (as drawn) · in every case the customer can go on with the area and the description
- **A2** ✓ «آخر» opens a required field «اسم العنوان» (example «بيت العائلة», max 20 characters) · «البيت» and «العمل»
  once each: a saved one is not offered again, except while editing that same address · a typed name cannot repeat:
  «هذا الاسم مستخدم لعنوان آخر»
- **A3** ✓ the whole «تفاصيل إضافية» part is removed (street, house number, floor) and no apartment is added: the
  customers live in villages and towns without apartment buildings (user) · «وصف المكان» is the only text about the
  place and also the driver note · line under it «اكتب علامة مميزة قريبة وأي ملاحظة للمندوب» · the form = location,
  area, description, name · design samples: houses and landmarks, no «العمارة»
- **A4** ✓ «حفظ العنوان» is always active · tapped with something missing: the page scrolls to the first missing field,
  each message under its field: «اختر المنطقة» · «اكتب وصف المكان» · «اختر اسم العنوان» · description 10 to 200
  characters, too short keeps «الوصف يحتاج إلى تفاصيل أكثر ليصل المندوب» · the line «المنطقة والوصف مطلوبان» goes
- **A5** ✓ location found and no area chosen yet → the nearest area is filled in, line under it «اخترنا أقرب منطقة لموقعك
  ويمكن تغييرها» · an area chosen before is never changed · nearest area too far (limit in D1) or closed → the field
  stays empty
- **User rule for every decision here (2026-12-19):** one town and villages, a single kilometer changes the delivery
  price. 3 km is far too much: limits, tiers and location accuracy are judged on that scale (→ D1, D2)
- **D1** ✓ replaces the approved 3 km: each area has its own limit, set by the admin with its fee and time · no limit set
  → 1 km · used for the «الموقع بعيد عن» warning and for filling the nearest area (A5) · the warning still never blocks
- **D2** ✓ one list of areas, each with one fixed fee, time and minimum order from the admin: every village is an area,
  and the city is split into neighborhoods · no start / inside parts, no price by distance · replaces the approved
  «distance first, else area» rule · a village or neighborhood that is too big can be split into two areas
- **D3** ✓ closed by D2: no location needed for the fee, so nobody is forced to give the permission (App Store 5.1.1)
- **D4** ✓ (b), not my pick: the admin can mark an area «fee by phone» (far villages whose price is not fixed) · it shows
  «يحددها المطعم عند التواصل» instead of a price, no fee in the total, cash only · this replaces «out of range» on its
  8 pages (7C, cart ×2, checkout ×2, confirmation, tracking, order details): the area causes it, never the distance ·
  7C note: «رسوم التوصيل إلى [منطقة د] يحددها المطعم عند التواصل والدفع نقدا فقط»
- **Follows from D2:** no kilometers anywhere in the app (7C, 27, cart, checkout) · the F3 line becomes «يساعد المندوب
  على الوصول إليك» · the A1 approximate message becomes «الموقع تقريبي ولا يكفي ليصل المندوب»
- **A6** ✓ edit page = the same form, title «تعديل العنوان», button «حفظ التعديل» · new area far from the saved location:
  the usual warning with «تحديث» and «إزالة» · back asks «الخروج بدون حفظ» («متابعة الكتابة» / «خروج») only when
  something changed, in the new address form too
- **L1 + L2** ✓ 7A is one scrolling list with two titles, «داخل المدينة» then «القرى», each in alphabetical order · row:
  name with «الحد الأدنى 100 ج.م» under it, fee with the time under it at the other end · an area with its fee by phone
  shows «يحددها المطعم» instead of the price · search works in both parts, hidden under 8 areas
- **L3** ✓ shorter card in 27: name + «الحالي» badge + ••• · area · description on one line, cut when long · fee and time
  as two texts · «الموقع محدد» goes; an address without a location shows «إضافة الموقع» instead (opens the edit page) ·
  the «التوصيل إلى» sheet (F1) uses the same card without ••• and «إضافة الموقع»
- **L4** ✓ deleting the current address leaves no current address: the cart goes back to its `noarea` state («اختيار منطقة
  التوصيل», fee «تحدد بعد اختيار المنطقة») until the customer picks one · «تراجع» brings it back as the current one
- **K1** ✓ no offline banner in 7A and 27: areas and addresses show from the last saved copy · save or delete offline →
  snackbar «لا يوجد اتصال بالإنترنت» + «إعادة المحاولة», the form keeps what was typed
- **K2** ✓ «البيت» everywhere, never «المنزل»
- **K3** ✓ no tashkeel and no punctuation in any app text (list in the prompt)

Added by Claude in the prompt to complete the states, same patterns as the rest of the app (check them in the result):
nothing saved yet and offline, and a server error, in 7A · server error on save «تعذر حفظ العنوان» · text of the leave
dialog · far warning text «تأكد من المنطقة أو الموقع» · max addresses in the new sheet.

### For other epics

- **E7 / E8:** the 5 pages `M5-16-OutRange` `-OutRangePay` `M5-19-OutRange` `M6-20-OutRange` `M6-23-OutRange` keep their
  look, the cause becomes an area with its fee by phone (D4) · no kilometers in checkout · `M5-16-FirstTime` uses the
  new 7C form (A2-A4)
- **E10:** `M7-32-About` areas sheet: two parts, «داخل المدينة» and «القرى», the distance part goes (D2)
- **Docs to update with the breakdown:** overview (address, delivery fee, admin config), roadmap E6 row, `HO-00-Decisions`
- **Data needed from the restaurant:** list of neighborhoods and villages, each with fee, time, minimum order, a point
  on the map and a distance limit (D1), and which ones have their fee by phone

### Claude Design prompt · E6

```
Redesign the delivery address flow: 7A area sheet (M2-07A-Area), 7C address form (M2-07C-Address), 27 my addresses (M7-27-Addresses), the delivery place parts of the cart (M5-15-Cart), and one new sheet. Keep the app tokens and components (beige page, white cards, Readex Pro, primary red, 48 px tap areas, RTL).

Context: one restaurant that delivers inside a small city and to the villages around it. Streets often have no name, houses have no number, there are no apartment buildings. Customers describe the place by a landmark.

NEW RULES (they replace the old ones, also update the HO-00-Decisions board)
- The delivery fee depends on the area only. Every city neighborhood and every village is one area with one fixed fee, one time and one minimum order. No price by distance, no distance tiers.
- No kilometers anywhere in these screens.
- An area can have its fee set by phone (a far village): no price, the restaurant agrees on it by phone, cash only. This replaces the old «out of range». The area causes it, never the distance.
- The location is optional. It helps the courier and fills the nearest area. It never changes the fee.
- The name is «البيت» everywhere, never «المنزل».
- No map.

SAMPLE AREAS (use the same numbers in every screen)
- City: [منطقة أ] 15 ج.م 30 دقيقة, [منطقة ب] 20 ج.م 40 دقيقة, [منطقة ج] 25 ج.م 45 دقيقة, [منطقة د] 30 ج.م 60 دقيقة. Minimum order 100 ج.م.
- Villages: البنائين 40 ج.م 50 دقيقة minimum 150 ج.م, [قرية ب] 45 ج.م 55 دقيقة minimum 150 ج.م, [قرية ج] 50 ج.م 60 دقيقة minimum 150 ج.م, [قرية د] fee by phone.

A. Delete M2-07B-LocPerm. The location button in the form opens the system permission alert directly.

B. 7A area sheet (M2-07A-Area)
- Title «إلى أين التوصيل», sub line «لحساب رسوم التوصيل», search field «البحث باسم المنطقة».
- One scrolling list with two section titles: «داخل المدينة», then «القرى».
- Row: area name, under it «الحد الأدنى 100 ج.م». At the other end the fee «15 ج.م», under it «30 دقيقة» as its own text. An area with its fee by phone shows «يحددها المطعم» instead of the price and the time.
- Text button «منطقتي غير موجودة» at the end.
- Variants: base · loading · closed (row looks disabled, «التوصيل غير متاح الآن») · noresults («لا توجد منطقة بهذا الاسم» + «قد يكون الاسم مكتوبا بطريقة أخرى أو المنطقة غير مضافة بعد») · notfound: title «منطقتك غير موجودة في القائمة», line «يمكن الاتصال بالمطعم أو الاستلام من الفرع وستبقى السلة كما هي», main button «الاتصال بالمطعم», secondary «استلام من الفرع», text button «الرجوع إلى المناطق» · offline: remove the banner, the list shows as usual from the last saved copy, so this variant is now «nothing saved yet»: «لا يوجد اتصال بالإنترنت» + «ستظهر المناطق عند عودة الاتصال» + «إعادة المحاولة» · error (new): «تعذر تحميل المناطق» + «إعادة المحاولة».

C. 7C address form (M2-07C-Address), four parts in this order, sticky save button
1. Location. Button «أنا في هذا العنوان الآن» with the location icon. Under it «يساعد المندوب على الوصول إليك», and a small privacy line with the shield icon «يحفظ الموقع مع العنوان فقط».
   Found: card «تم تحديد الموقع» with two text buttons «تحديث» and «إزالة». No distance and no fee in this card.
2. «المنطقة»: field that opens the 7A sheet, placeholder «اختيار المنطقة». When an area is chosen, show under the field «رسوم التوصيل 25 ج.م» and «حوالي 45 دقيقة» as two separate texts.
3. «وصف المكان»: multi-line field, placeholder «بجوار مسجد النور والبوابة الخضراء», line under it «اكتب علامة مميزة قريبة وأي ملاحظة للمندوب».
4. «اسم العنوان»: three choices «البيت» «العمل» «آخر». «آخر» opens a text field with the placeholder «بيت العائلة».
- Remove the whole «تفاصيل إضافية» part (street, house number, floor). Do not add an apartment field.
- «حفظ العنوان» is always active. Remove the line «المنطقة والوصف مطلوبان».
- Variants:
  - empty · locating (button «جار تحديد الموقع»)
  - filled: location found, area [منطقة ج] filled automatically with the line «اخترنا أقرب منطقة لموقعك ويمكن تغييرها», description «خلف مدرسة الشهيد بيت من دورين لونه أصفر وأمامه شجرة كبيرة», name «البيت»
  - othername (new): «آخر» chosen, name «بيت العائلة»
  - nametaken (new): error under the name field «هذا الاسم مستخدم لعنوان آخر»
  - missing (new): save was tapped on an empty form. Under each field: «اختر المنطقة» · «اكتب وصف المكان» · «اختر اسم العنوان»
  - short: «عند البنك» with «الوصف يحتاج إلى تفاصيل أكثر ليصل المندوب»
  - outrange: area [قرية د], info note «رسوم التوصيل إلى [قرية د] يحددها المطعم عند التواصل والدفع نقدا فقط», no price under the area field
  - far: warning under the area «الموقع بعيد عن [منطقة أ]» + «تأكد من المنطقة أو الموقع». It never blocks saving
  - denied (denied for good): «إذن الموقع غير مفعل» + «الوصف وحده كاف» + «تفعيل الموقع من الإعدادات»
  - approx (new): «الموقع تقريبي ولا يكفي ليصل المندوب» + «تفعيل الموقع الدقيق»
  - gpsoff (new): «خدمة الموقع مغلقة على الهاتف» + «تشغيل الموقع»
  - failed: «تعذر تحديد الموقع» + «الوصف كاف وسيتصل المندوب عند الحاجة» + «إعادة المحاولة»
  - saving · offline: snackbar «لا يوجد اتصال بالإنترنت» + «إعادة المحاولة», the form keeps its data · saveerror (new): snackbar «تعذر حفظ العنوان» + «إعادة المحاولة»
  - edit (new): title «تعديل العنوان», button «حفظ التعديل», all data filled
  - leave (new): dialog over the form, title «الخروج بدون حفظ», line «لن تحفظ البيانات المكتوبة», buttons «متابعة الكتابة» and «خروج»
  - font130: text at 130 percent

D. New sheet «التوصيل إلى» (new page M5-15-Place), opened by «تغيير» on the delivery row of the cart
- Title «التوصيل إلى». The saved addresses as selectable cards: icon, name, «الحالي» badge on the current one, area, description on one line cut when long, fee and time as two separate texts. No menu on these cards. Tapping a card selects it, the sheet closes and the cart updates.
- Under the cards: «إضافة عنوان جديد» (opens 7C) and the text button «اختيار المنطقة فقط» (opens 7A).
- Variants: base (3 addresses) · closed (one address in a closed area: faded, not selectable, «التوصيل إلى هذه المنطقة غير متاح الآن») · limit (5 addresses, «إضافة عنوان جديد» looks disabled with «الحد الأقصى 5 عناوين») · byphone (one address in [قرية د] with «يحددها المطعم عند التواصل» instead of the fee).
- A customer without saved addresses never sees this sheet, 7A opens directly.

E. 27 my addresses (M7-27-Addresses)
- Shorter card: icon, name, «الحالي» badge, menu button. Then the area. Then the description on one line, cut when long. Then the fee and the time as two separate texts. Same card as in D, plus the menu.
- Remove the «الموقع محدد» chip. An address without a location shows a small text button «إضافة الموقع».
- Tapping a card makes it the current one (the badge and the red border move), the customer stays on the page. A card in a closed area is faded and cannot be selected, but can be edited or deleted: «التوصيل إلى هذه المنطقة غير متاح الآن».
- Samples: «البيت» [منطقة ج] «بجوار مسجد النور والبوابة الخضراء» 25 ج.م (current) · «العمل» [منطقة أ] «مبنى الإدارة الزراعية في الدور الأول» 15 ج.م, without a location · «بيت العائلة» البنائين «خلف الجمعية الزراعية البيت الأبيض» 40 ج.م, closed area · «بيت أختي» [منطقة د] 30 ج.م · «بيت جدي» [منطقة ب] 20 ج.م. No apartment buildings in the samples.
- Variants: list (the first 3) · menu («تعديل» and «حذف») · limit: show all 5 cards (today only 4 are drawn), «الحد الأقصى 5 عناوين ويمكن حذف عنوان قديم لإضافة جديد» · deleted: snackbar «تم حذف العنوان» + «تراجع» · deletedcurrent (new): the current address was deleted, no card has the badge, same snackbar · empty: «لا توجد عناوين محفوظة» + «العناوين المحفوظة تجعل الطلب أسرع» + «إضافة عنوان» · loading · offline: no banner, the list as usual with the snackbar «لا يوجد اتصال بالإنترنت» + «إعادة المحاولة» after trying to delete · error: «تعذر تحميل العناوين» + «يمكن المحاولة مرة أخرى بعد لحظات» + «إعادة المحاولة».

F. Cart (M5-15-Cart), only the delivery parts, everything else stays
- location: title «التوصيل إلى البيت», under it the area [منطقة ج] and «رسوم التوصيل 25 ج.م» as separate texts. No kilometers.
- outrange and outrangesum: the delivery row shows [قرية د], fee «يحددها المطعم عند التواصل», no fee in the total.
- areaclosed: «تغيير المنطقة» opens the sheet from D.
- minorder, noarea, feechanged: no change.

Copy rule for every Arabic text, including aria labels: no tashkeel and no punctuation (no ، . ؟ ! : · ( ) « » and no shadda, tanween or harakat). Exceptions: ج.م, numbers, and the square brackets of the placeholder area names. Use separate texts instead of «·». Aria: «جار تحميل المناطق» «جار تحميل العناوين» «خيارات البيت». RTL everywhere.
```

### Re-pull check · E6 (2026-12-19)

Artifact version `1797634835-dca2`: 33 files pulled (19 changed, 14 new), `M2-07B-LocPerm` deleted upstream and here ·
sha256 checked · text of every variant read, 20 variants also looked at as images.

- ✓ 7A: two parts, minimum order, fee by phone, not found with the call button, offline and error states
- ✓ 7C: 19 variants, four parts, no extra details, all location states, errors under the fields, edit, leave dialog
- ✓ new sheet `M5-15-Place` (base, closed, limit, byphone)
- ✓ 27: new card, «إضافة الموقع», limit with 5 cards, deleted current address
- ✓ cart: only location, outrange, outrangesum and feechanged changed · no kilometers, no «المنزل»
- ✓ copy: no tashkeel or punctuation found in the app text of 7A, 7C, the new sheet and 27
- ✓ `HO-00-Decisions` follows the new rules
- ✗ 27 card: fee and time fall on two lines (L3: one line), because the menu button narrows the text
- ✓ fixed (artifact version `1797635600-e24d`, M7-27-Addresses and -Limit only): one line on every card, no text changed
- Not redrawn, for their own epics: the 5 «OutRange» pages of E7 / E8 and `M7-32-About` areas · the states board
  `M2-00-States` still lists 7B, this file wins

**E6 design review done (2026-12-19).** Next: E6 breakdown.
