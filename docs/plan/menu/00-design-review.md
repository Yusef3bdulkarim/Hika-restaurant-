# E4 menu · Design review

_Started 2026-12-10. Step 1 of E4: agree design changes here → Claude Design prompt → re-pull → breakdown._

Order: **M4-11 Menu** (now) → M4-12 Item → M4-13 Meal → M4-14 Offers → M3-09 Search → M3-08 Home.

---

## M4-11 Menu · current design

Source: `docs/brief/design/project/M4-11-Menu.dc.html` (12 variants: pizza, top, itemout, crepe, fly, categoryout, closed, addfail, loading, offline, offlineempty, error).

- Header: title «القائمة» + search icon
- Banners: offline (cached menu) · closed («مغلق الآن» + open time + «يمكن الطلب لوقت لاحق»)
- Sticky horizontal text tabs, 10 categories (الوجبات … إضافات), scroll-spy
- **Meals** first: horizontal carousel, 280 px cards (photo + side chips, saving badge, price + old price, add button)
- Each category: title + item count, then list rows:
  - 96 px square thumb: photo, or beige placeholder (icon + item name) when no photo
  - add `+` button on the thumb (48 px tap target)
  - name · one-line description · «يبدأ من X ج.م» (sized items) or a fixed price
  - badges: «الأكثر طلبا» · «خصم 20%» (+ struck old price)
  - sold out: «نفد اليوم», no add button · whole category sold out: a line under the title
  - in cart: thumb button turns into a stepper (− 1 +)
- Add feedback: fly-to-cart + badge pulse on the cart tab + snackbar «تمت الإضافة إلى السلة» · add fail snackbar + retry
- States: skeleton loading · offline empty · error + retry
- Cart lives in the bottom nav (badge = pieces)

## What big restaurant apps do (research)

| Pattern | Who | Hika now |
|---|---|---|
| Sticky horizontal category tabs + scroll-spy | most delivery apps; practitioner guides recommend it over dropdowns | ✓ |
| Menu items visible right away (no category drill-in) | DoorDash case study (users hated extra clicks) · McDonald's US criticised for drill-in | ✓ one long list |
| «Most liked / popular» section at the top of the menu | DoorDash adds «Most Liked Items» automatically | badge only, no section |
| Photos on items (reported +16 % … +44 % orders, vendor sources) | Just Eat, DoorDash, Grubhub reports | photo or placeholder |
| Quick add `+` on the card, then stepper | common in delivery apps | ✓ |
| Item with required choices opens the item page | Baymard: required vs optional must be clear, price visible | unclear: `fly` variant adds a pizza from the list |
| Customization on the item page with radios / checkboxes, no sub-pages | Baymard 2026 quantitative study | item page (M4-12) |
| Floating «view cart» bar | Talabat, Uber Eats, DoorDash store pages | no (cart tab + badge) |
| Dietary / spicy tags, filters | Baymard: missing in all 8 benchmarked apps | none |
| Decide fast: 55 % order within 15 min of deciding | Baymard 2026 (1,113 users) | — |

## Proposals (to discuss)

| # | Change | My pick | Decision |
|---|---|---|---|
| P1 | **Copy** breaks the app text rule: «تعذّر» «تعذّرت» «صنفاً» «طلباً» · commas in descriptions · «·» in the closed banner | fix all (must) · descriptions: question below | |
| P2 | **`+` on a sized item** (pizza, feteer): today it looks like it adds straight from the list | `+` on items with required choices opens the item page · `+` adds directly only for simple items (then stepper) | |
| P3 | **«الأكثر طلبا» section** under the meals (horizontal row, same data as Home best sellers) | add | |
| P4 | **Floating cart bar** («عرض السلة · 3 قطع · 245 ج.م») | skip: the cart tab is one tap away, a bar covers content · revisit in E5 if min order needs it | |
| P5 | **Sold-out rows**: stay in place (faded) vs move to the end of their category | move to the end, faded | |
| P6 | **«جديد» badge** (Home has «جديدنا») | add · no spicy / dietary tags now (small menu) | |
| P7 | **Category tabs**: text tabs vs image tiles vs side rail | keep text tabs | |
| P8 | **Photos**: content decision, not design | real photos for meals, pizza, best sellers at least · placeholder stays for the rest | |

Open question: item descriptions are admin data with commas («موتزاريلا، صوص طماطم، ريحان»). Write them without punctuation in the seed (spaces / «و»), or treat admin data as outside the rule?

## Agreed changes

**M4-11** (user approved all picks, 2026-12-10):
- P1 fix copy · **descriptions are written without punctuation** (seed and admin data too, e.g. «موتزاريلا وصوص طماطم وريحان»)
- P2 `+` on an item with required choices (sizes) opens the item page · direct add + stepper only for simple items
- P3 «الأكثر طلبا» section after the meals
- P4 no floating cart bar (revisit in E5 if min order needs it)
- P5 sold-out rows move to the end of their category, faded
- P6 «جديد» badge · no spicy / dietary tags
- P7 keep text tabs
- P8 real photos for meals, pizza, best sellers at least (content, restaurant side)

Assumptions in the prompt (user to confirm): «الأكثر طلبا» also gets its own tab (scroll-spy needs one) · one status badge per row max, priority: discount → جديد → الأكثر طلبا · meal `+` unchanged until M4-13 review.

**M4-11 result** (re-pulled 2026-12-10, version `1796938046-5c60`): copy clean · sized `+` → «اختيار حجم …» · fly on crepe · «الأكثر طلبا» tab + row · sold-out last · «جديد» badge ✓. Deviation: meal `+` → «اختيار مكونات» (opens the meal page), not in the prompt → M4-13 review.

### Claude Design prompt · M4-11

See the chat of 2026-12-10 (same text):

```
Update screen 11 «القائمة» (M4-11-Menu) and all its variants. Keep the layout, tokens and components as they are; change only this:

1. Copy rule: no tashkeel and no punctuation in any Arabic text (no ، . ؟ ! : · ( ) « »). Exceptions: ج.م, numbers and times (130, 11:00).
   - «تعذر تحميل القائمة» · «تعذرت إضافة الصنف بسبب ضعف الاتصال»
   - «13 صنفا» · «الأكثر طلبا»
   - Offline banner: split the two sentences into a title line and a sub line, no period
   - Closed banner: no «·», put «مغلق الآن» and «نفتح 11:00 ص» on separate lines or as title + sub line
   - Item descriptions without commas, joined with «و»: «موتزاريلا وصوص طماطم وريحان»
2. Items that have sizes or other required choices (pizza, feteer): the + button opens the item page, it does not add to the cart. Direct add (fly to cart, then the − 1 + stepper) is only for simple fixed-price items. Change the «fly» variant to show the add on a crepe, not a pizza.
3. New section «الأكثر طلبا» right after «الوجبات»: a horizontal row of compact cards (photo, name, price or «يبدأ من», + button), same card style as the Home best sellers block. Add a «الأكثر طلبا» tab after «الوجبات» in the sticky tabs.
4. Sold-out items move to the end of their category, keeping the current faded look and «نفد اليوم». Update the «itemout» variant to show this.
5. New badge «جديد» in the same badge family as «الأكثر طلبا». Show it on one or two sample items. Max one status badge per row; priority: discount, then «جديد», then «الأكثر طلبا».

Everything else stays: header + search, offline and closed banners, sticky text tabs with scroll spy, meals carousel, list rows with 96 px thumbs and photo placeholder, stepper, snackbars, loading, offline empty and error states, RTL.
```

---

## M4-12 Item · current design

Source: `docs/brief/design/project/M4-12-Item.dc.html` (13 variants: pizza, collapsed, flavorsmissing, flavorsmax, sarokh, sizeoff, edit, soldout, removed, loading, error, offline, addfail · plus `GuestFav` = pizza + guest sheet, `Font130` = font large).

- Hero: 281 px photo on white, back + favorite on top · on scroll a collapsed header with the item name (`collapsed`)
- Name + one status badge · description · line «الصورة للتوضيح وقد يختلف الشكل قليلا»
- **Size** (required chip «مطلوب»): 3 radio cards with full prices (170 / 220 / 270) · medium is preselected · size off → «غير متاح» (`sizeoff`)
- Fixed price item (`sarokh`): price under the name, no size section
- **Suggested add-ons** (optional chip «اختياري»): checkboxes with «+30 ج.م», 4 shown + «إضافات أخرى (4)» expands in place
- **Flavors** (feteer four season, required): «اختيار 4», counter «2 من 4», a flavor can be picked twice (stepper per flavor), red hint «يتبقى اختيار نكهتين» · max → `+` disabled + snackbar «الحد الأقصى 4 نكهات»
- **Notes for the kitchen** (optional): text area, 140 chars, counter `114/140`
- **Bottom bar**: quantity stepper (52 px high) + «إضافة إلى السلة · 265 ج.م» (live total) · missing flavors → the button stays tappable, soft color, label «اختيار نكهتين إضافيتين»
- Edit from cart (`edit`): same page, button «حفظ التعديل»
- Sold out: badge «نفد اليوم», sizes shown, line «نفد اليوم ويعود غدا», 3 similar items, no bottom bar
- Removed item: message + «عرض القائمة كاملة» · loading skeleton · error + retry · offline banner (cached menu) · add fail snackbar + retry · guest taps favorite → guest sheet

## What big restaurant apps do (research · M4-12)

| Pattern | Source | Hika now |
|---|---|---|
| Customization on one page, no sub-pages | Baymard #2027 / 2026 benchmark | ✓ (add-ons expand in place) |
| Plain radio buttons for one-of, checkboxes for many | Baymard #2027 | ✓ size radios, add-on checkboxes |
| Say clearly what is required vs optional, prices always visible | Baymard #2013 | ✓ «مطلوب» / «اختياري», «+30 ج.م» |
| Live total on the add button | Uber Eats, Talabat, DoorDash | ✓ |
| Missing required choice: button still tappable, tells what is missing, jumps to the section | Uber Eats, Deliveroo | ✓ label + red hint (jump not shown) |
| Edit the line from the cart on the same page | Baymard (cart editing) | ✓ `edit` |
| Sides / drinks offered at the cart («add to your meal») rather than inside each item | Talabat, Uber Eats | sides + drink inside the pizza page, and also in the cart («إضافات لوجبتك») |
| Tap targets ≥ 48 px | Material / Hika DS | quantity stepper buttons are 44 px wide |

## Proposals · M4-12 (to discuss)

| # | Change | My pick | Decision |
|---|---|---|---|
| Q1 | **Copy** breaks the app text rule: «الأكثر طلباً» · «غداً» · «متاحاً» · «تُختار» · «تعذّر» «تعذّرت» · «جارٍ» · commas in descriptions and in «الصورة للتوضيح، …» · «النكهات · اختيار 4» · «إضافة إلى السلة · 265» · «إضافات أخرى (4)» · period in the offline banner | fix all (must) | |
| Q2 | **Add-ons content**: today باكيت بطاطس / بطاطس بالجبن / صوص رانش / مشروب غازي (drink price is a placeholder `+[السعر]`) — sides and drinks are already the cart's «إضافات لوجبتك» | item add-ons change the item only (e.g. جبنة زيادة · أطراف محشية · صوص رانش) · sides and drinks stay in the cart | |
| Q3 | **Quantity stepper** buttons 44 px wide | 48 px like every other tap target | |
| Q4 | **Size off** label «غير متاح» | «نفد اليوم» (same word as a sold-out item) · a size the item never has is not shown at all | |
| Q5 | **Default size**: medium is preselected | keep a preselected size (fast decision, total is on the button) | |
| Q6 | **Missing flavors**: tap on «اختيار نكهتين إضافيتين» | scroll to the flavors section and flash the red hint · no design change, behavior only | |
| Q7 | **After add** (not in the design) | close the page back to where the user came from + snackbar «تمت الإضافة إلى السلة» + badge pulse (same as M4-11) · no new variant | |

## Agreed changes · M4-12

**M4-12** (user approved all picks, 2026-12-10):
- Q1 fix all copy
- Q2 item add-ons change the item only (extra cheese, stuffed crust, sauce …) · sides and drinks stay in the cart «إضافات لوجبتك»
- Q3 quantity stepper buttons 48 px
- Q4 size off → «نفد اليوم» · a size the item never has is not shown
- Q5 keep a preselected size (design unchanged)
- Q6 missing flavors: tap scrolls to the flavors section and flashes the hint (behavior only, not in the prompt)
- Q7 after add: close the page + snackbar + badge pulse (behavior only, not in the prompt)

Assumptions in the prompt (user to confirm on re-pull): add-on names and prices are design samples (real ones = menu data) · the price on the add button moves to its own end of the button instead of «·» · «إضافات أخرى (4)» → «4 إضافات أخرى».

### Claude Design prompt · M4-12 v1 (superseded by the redesign below, not run)

```
Update screen 12 «تفاصيل الصنف» (M4-12-Item) and all its variants. Keep the layout, tokens and components as they are; change only this:

1. Copy rule: no tashkeel and no punctuation in any Arabic text (no ، . ؟ ! : · ( ) « »), including aria labels and the sample kitchen note. Exceptions: ج.م, numbers and times (265, 114/140).
   - «الأكثر طلبا» · «نفد اليوم ويعود غدا» · «هذا الصنف لم يعد متاحا في القائمة» · «تعذر تحميل الصنف» · «تعذرت إضافة الصنف بسبب ضعف الاتصال» · «جار تحميل الصنف»
   - «الصورة للتوضيح وقد يختلف الشكل قليلا»
   - Descriptions without commas, joined with «و»: «سجق ومفروم وبسطرمة وموتزاريلا وصوص طماطم» · «فراخ مشوية وفلفل ألوان وموتزاريلا وصوص رانش» · «جمبري وفلفل ألوان وزيتون وموتزاريلا» · «أربع نكهات في بيتزا واحدة ميكس لحوم وفراخ وتونة وميكس جبن» · «أربع نكهات في فطيرة واحدة تختار من القائمة»
   - Flavors header: «النكهات» as the title and «اختيار 4» as a small sub label, no «·»
   - Add button: no «·». Put «إضافة إلى السلة» at the start of the button and the total «265 ج.م» at the other end. Same for «حفظ التعديل» in the edit variant
   - «إضافات أخرى (4)» → «4 إضافات أخرى»
   - Offline banner: title line «لا يوجد اتصال بالإنترنت» and sub line «هذه آخر نسخة محفوظة من القائمة», no period
2. Add-ons: they change the item itself only. Replace باكيت بطاطس / بطاطس بالجبن / مشروب غازي (and the placeholder price +[السعر]) with item toppings, for example: «جبنة موتزاريلا زيادة +30 ج.م» · «أطراف محشية +40 ج.م» · «صوص رانش +15 ج.م» · «زيتون زيادة +10 ج.م», more behind «4 إضافات أخرى». Sides and drinks are not on this page; they stay in the cart «إضافات لوجبتك». Apply to the pizza, sarokh, sizeoff, edit, offline and addfail variants.
3. Quantity stepper in the bottom bar: each − and + button 48 px wide (now 44), same height as today.
4. Size that is out today: label «نفد اليوم» instead of «غير متاح» (sizeoff variant), same disabled look.

Everything else stays: hero photo with back and favorite, collapsed header, one status badge, required and optional chips, size radio cards with medium preselected, flavor counters with «2 من 4» and the red hint, max flavors snackbar, kitchen notes with 140 counter, missing flavors button «اختيار نكهتين إضافيتين», sold out with 3 similar items, removed, loading, error, add fail snackbar, guest favorite sheet, font 130, RTL.
```

## M4-12 Item · full redesign (user, 2026-12-10)

User feedback: the page looks basic, the design must follow the product photo, the white top area does not match the cream app background.

Decisions (user, 2026-12-10):
- **Product photos = cutout top-down** (photo from above, background removed, transparent PNG). Same style for the menu and Home thumbs. Content work on the restaurant side
- **Hero = warm cream stage**: a deeper tone of the app background with a soft shadow under the product, running up under the status bar · no white header anywhere on this page
- Q1-Q7 above still apply

Redesign concept (in the prompt): cream stage hero with a big cutout product · content on a sheet with rounded top corners overlapping the stage · collapsed bar in the stage color with a small product thumb · name in the display font + price block · visual size picker (pizza circles that grow with the size) · options grouped on warm surfaces, no large pure white areas · kitchen notes collapsed to one row that opens the text field · floating bottom bar (stepper + add with total) · sold out photo stays in full color (user, 2026-12-11: no desaturation · fix added as point 5 of the offline prompt).

## Offline policy (app-wide, user, 2026-12-10)

- No «لا يوجد اتصال» / «آخر نسخة محفوظة» banner on any screen that works from the cache (Home, Menu, Item, Offers, Search, …) · the global `OfflineBar` above the nav in `shell_page.dart` (E1) is removed too → a code task in E4 planning
- «لا يوجد اتصال» shows only when (1) the user does something that needs the server now (confirm order, check promo code, sign in, upload receipt, …), at that action, or (2) a screen opens with no cache at all (offline empty)
- Adding to the cart works offline (cart is local, Firestore queues writes) → no «add failed because of the connection» state
- Overrides `00-project-overview.md` «offline states on every data screen» and the `offlineCached` banner use in `00-architecture.md` (the state can stay internal, just no banner)
- Design pages with an offline banner to update: `HO-C-Feedback`, `HO-00-States`, `M1-Feedback`, `M3-00-States`, `M3-08-Home` (+ `-Offline`), `M3-09-Search` (+ `-Offline`), `M4-00-States`, `M4-11-Menu` (+ `-Offline`, `-AddFail`), `M4-12-Item` (+ `-Offline`, `-AddFail`), `M4-14-Offers` (+ `-Offline`), `M8-00-States`. Kept: offline empty pages, splash offline (first launch, no cache), login / signup offline (action needs the server)

### Claude Design prompt · M4-12 redesign

```
Redesign screen 12 «تفاصيل الصنف» (M4-12-Item) and all its variants. Keep the Hika tokens, fonts, components and RTL; the page layout and look are open. The current page looks basic and its white top area does not match the cream app background.

Product photo direction (applies to the whole app):
- Every product photo is a cutout shot from the top (pizza and feteer seen from above), background removed, transparent PNG.
- On this page the product sits on a warm cream stage: a deeper tone of the app background with a soft round contact shadow under the product. The stage runs up under the status bar. No white header or white top area anywhere on the page.

Layout:
1. Hero: the cream stage with a big cutout product (about 260 px), back and favorite as round buttons on the stage (48 px tap target). Small line «الصورة للتوضيح وقد يختلف الشكل قليلا» under the product.
2. Content on a sheet with rounded top corners that overlaps the stage, app background color. Name in the display font, one status badge, description, and the price (fixed price, or «يبدأ من 170 ج.م» for sized items).
3. When scrolled, a compact top bar in the stage color (not white) with back, a small product thumb, the name and favorite.
4. Size (required): a visual picker. Each size is a card with a pizza circle that grows with the size (صغير، متوسط، كبير), the name and the full price. Medium preselected. A size out today shows «نفد اليوم» and looks disabled. A size the item never has is not shown.
5. Add-ons (optional): rows with a checkbox, name and «+30 ج.م», grouped on a warm surface. They change the item itself only, for example «جبنة موتزاريلا زيادة +30 ج.م» · «أطراف محشية +40 ج.م» · «صوص رانش +15 ج.م» · «زيتون زيادة +10 ج.م», more behind «4 إضافات أخرى» that opens in place. No sides or drinks here; those stay in the cart «إضافات لوجبتك».
6. Flavors (feteer four season, required, pick 4, a flavor can be picked more than once): keep counters per flavor, «2 من 4» progress and the red hint «يتبقى اختيار نكهتين», «+» disabled at the max with a snackbar «الحد الأقصى 4 نكهات». Give it the same visual quality as the size picker.
7. Kitchen notes (optional): one row «ملاحظات للمطبخ» that opens the text field when tapped (140 characters with counter). Show it closed in the main variant and open with text in the «collapsed» variant.
8. Floating bottom bar on a warm surface with a soft top shadow: quantity stepper (each − and + 48 px wide) and the add button. Button: «إضافة إلى السلة» at the start and the total «265 ج.م» at the other end, no «·». Missing flavors: the button stays tappable in a soft color with «اختيار نكهتين إضافيتين». Edit from cart: «حفظ التعديل» with the total.
9. Sold out: the product photo desaturated on the stage, badge «نفد اليوم», line «نفد اليوم ويعود غدا», no bottom bar, and 3 similar items as cards with cutout photos.

Variants to keep (redesigned in the new look): pizza, collapsed, flavorsmissing, flavorsmax, sarokh (fixed price, no sizes), sizeoff, edit, soldout, removed («هذا الصنف لم يعد متاحا في القائمة» + «عرض القائمة كاملة»), loading (skeleton in the new layout), error («تعذر تحميل الصنف» + «إعادة المحاولة»), guest favorite sheet, font 130.
Remove the «offline» and «addfail» variants: the item opens from the saved menu with no banner, and adding to the cart works without internet.

Copy rule: no tashkeel and no punctuation in any Arabic text (no ، . ؟ ! : · ( ) « »), including aria labels and the sample kitchen note. Exceptions: ج.م, numbers (265, 114/140). Descriptions joined with «و»: «سجق ومفروم وبسطرمة وموتزاريلا وصوص طماطم» · «فراخ مشوية وفلفل ألوان وموتزاريلا وصوص رانش» · «جمبري وفلفل ألوان وزيتون وموتزاريلا» · «أربع نكهات في بيتزا واحدة ميكس لحوم وفراخ وتونة وميكس جبن» · «أربع نكهات في فطيرة واحدة تختار من القائمة». Flavors header: «النكهات» title + «اختيار 4» sub label. «الأكثر طلبا» · «جار تحميل الصنف».
```

### Claude Design prompt · offline policy (app-wide)

```
New offline rule for the whole app: the user should not be told about missing internet while the app still works from the saved data.

1. Remove every banner that says there is no internet or that this is the last saved copy, on every screen that works from the saved data: Home (M3-08), Search (M3-09), Menu (M4-11), Offers (M4-14), and the global offline bar above the bottom nav. Remove the «Offline» variants of these screens and the offline-cached rows in the states pages (HO-00-States, M3-00-States, M4-00-States, M8-00-States) and in the feedback components (HO-C-Feedback, M1-Feedback).
2. Remove the «AddFail» variant of the menu (M4-11): adding to the cart works without internet.
3. «لا يوجد اتصال» shows only (a) when the user does something that needs the server at that moment, at that action, for example confirm order, check a promo code, sign in, upload a receipt, or (b) when a screen opens for the first time with no saved data (keep the «OfflineEmpty» variants, splash offline, login and signup offline).
4. In the feedback components, keep one pattern for (a): a snackbar or inline message at the action with «لا يوجد اتصال بالإنترنت» and «إعادة المحاولة». No tashkeel or punctuation in any Arabic text.

5. M4-12 Item «soldout» variant: keep the product photo in full color, not desaturated. The badge «نفد اليوم» and the line «نفد اليوم ويعود غدا» are enough.

Everything else stays as it is.
```

### Result · M4-12 redesign + offline policy (re-pulled 2026-12-11, version `1796940348-412d`)

Pulled 14 pages with real changes (sha256 checked; other «changed» pages differ only in CRLF line endings): `HO-00-States`, `HO-C-Feedback`, `M1-Feedback`, `M3-00-States`, `M3-08-Home`, `M3-09-Search`, `M4-00-States`, `M4-11-Menu`, `M4-12-Item`, `-Collapsed`, `-GuestFav`, `-SizeOff`, `M4-14-Offers`, `M8-00-States`. Deleted upstream and locally: `M3-08-Offline`, `M3-09-Offline`, `M4-11-Offline`, `M4-11-AddFail`, `M4-12-Offline`, `M4-12-AddFail`, `M4-14-Offline`. New upstream pages for later epics (M5-M7, `M2-07A/B/C`, `M3-10`, `M1-Home*` …) not pulled.

M4-12 ✓: cream stage hero `#F3EDE5` up under the status bar, no white header · sheet `#FAF6F0` with 20 px top corners overlapping the stage · collapsed bar in the stage color with thumb · visual size picker · add-ons = toppings · notes row (open with text in `collapsed`) · floating bar, stepper 48 px, label and total split · «نفد اليوم» on the size · offline / addfail variants gone · copy clean (no tashkeel / punctuation).
Offline ✓: no cached-data banner on Home, Search, Menu, Item, Offers · offline empty, splash, login offline kept.

Open (fix prompt below):
- F1 sold out photo still `grayscale(1)` + opacity 0.55 (point 5 of the offline prompt not applied)
- F2 main `pizza` variant has no «الصورة للتوضيح وقد يختلف الشكل قليلا» line (other variants have it)
- F3 M4-11 drinks «مياه معدنية» / «كانز» show the placeholder «[السعر]» (old, also in the previous pull)

Noted for later reviews: Home, Search, Offers copy still has tashkeel / punctuation («جارٍ» «تعذّر» «الأكثر بحثاً» commas, «·») → fix in the M3-08 / M3-09 / M4-14 reviews.

### Claude Design prompt · M4-12 fixes · ✓ run, re-pulled 2026-12-11 (version `1796940753-e3b7`): F1 photo in full color · F2 line added to `pizza` · F3 drinks 10 / 20 ج.م · nothing else changed → **M4-12 design review done**

```
Three small fixes, everything else stays:
1. M4-12-Item «soldout» variant: show the product photo in full color, no grayscale and full opacity. The badge «نفد اليوم» and the line «نفد اليوم ويعود غدا» are enough.
2. M4-12-Item «pizza» variant: add the line «الصورة للتوضيح وقد يختلف الشكل قليلا» under the product, the same as the other variants.
3. M4-11-Menu: the drinks «مياه معدنية» and «كانز» show the placeholder «[السعر]». Put sample prices, for example 10 ج.م and 20 ج.م.
```

---

## M4-13 Meal · current design

Source: `docs/brief/design/project/M4-13-Meal.dc.html` (6 variants: default, sheet, defaultout, mealout, loading, error). Same version as the latest pull (`1796940753-e3b7`), not touched by the M4-12 / offline prompts.

- **Old look** (before the M4-12 redesign): white hero 211 px, main product photo + 2 beige placeholder circles «بطاطس» «صوص», white round back button, no favorite, no collapsed bar
- Name «وجبة الفرد» · composition «صاروخ + بطاطس + صوص» · price 160 + struck 180 + «توفير 20 ج.م» · photo line
- **«مكونات الوجبة»**: one row per slot (الصاروخ / البطاطس / الصوص) with the current pick + «تغيير» → bottom sheet «اختيار الصاروخ» with radios: «بدون فرق في السعر» · «+30 ج.م» · «نفد اليوم» · sub line «اختيار صنف أرخص لا يغيّر السعر»
- Fixed slot: «البيتزا · ثابتة في الوجبة», no «تغيير»
- Default out (`defaultout`): the default is swapped for a same-price one + notice «نفد صاروخ الفراخ، فاخترنا صاروخ ميكس فراخ»
- Meal out (`mealout`): badge + disabled bar «نفدت اليوم», nothing else to pick
- Notes for the kitchen (open text field) · quantity stepper 44 px · «إضافة إلى السلة · 160 ج.م»
- Loading · error · no offline variant (fits the new offline policy)
- Menu (M4-11): the meal `+` opens this page («اختيار مكونات وجبة الفرد»), deviation from the M4-11 prompt

## Proposals · M4-13 (to discuss)

| # | Change | My pick | Decision |
|---|---|---|---|
| R1 | **Look**: still the old white style, different from the new M4-12 | same language as M4-12: cream stage hero under the status bar, sheet with rounded top, collapsed bar in the stage color, favorite button, floating bottom bar, stepper 48 px, label and total split, notes as one row that opens | |
| R2 | **Hero**: main photo + placeholder circles | a composition of the component cutouts on the stage (main big, sides smaller around it) that updates when a component is swapped | |
| R3 | **Swap UI**: row + «تغيير» → bottom sheet with radios | keep (the rocket slot has 10 options, too long inline) · rows get small cutout thumbs · price difference always shown | |
| R4 | **Edit from cart**: no variant (M4-12 has one) | add `edit` variant with «حفظ التعديل» + total | |
| R5 | **Meal out**: dead end | photo in full color (same as M4-12) · add «وجبات أخرى» row with other meals (like the 3 similar items) | |
| R6 | **Menu meal `+`** opens this page (deviation) | accept: a meal has choices → opens the page (same rule as P2) | |
| R7 | **Copy**: «الصورة للتوضيح، … قليلاً» · «يغيّر» · «جارٍ» · «تعذّر» · «البيتزا · ثابتة في الوجبة» · «بيتزا ميكس لحوم · متوسط» · «نفد صاروخ الفراخ، فاخترنا …» · «إضافة إلى السلة · 160» | fix all (must) · «+» in «صاروخ + بطاطس + صوص» stays (not in the rule list) | |

**M4-13** (user approved all picks R1-R7, 2026-12-11). R6 needs no design change (menu already opens the meal page).

### Claude Design prompt · M4-13

```
Redesign screen 13 «تفاصيل الوجبة» (M4-13-Meal) and all its variants in the same look as the new screen 12 «تفاصيل الصنف» (M4-12-Item). Keep the Hika tokens, fonts, components and RTL.

1. Same page frame as M4-12: warm cream stage hero that runs up under the status bar, no white area · back and favorite as round buttons on the stage (48 px tap target) · content on a sheet with rounded top corners overlapping the stage · when scrolled, the compact top bar in the stage color with a small thumb, the name and favorite · the line «الصورة للتوضيح وقد يختلف الشكل قليلا» under the hero.
2. Hero: a composition of the meal's component cutouts (top-down, transparent PNG) on the stage. The main item big, the sides smaller around it, each with a soft contact shadow. No beige placeholder circles. When a component is swapped, its cutout in the hero changes (show it in the «defaultout» variant with the replacement rocket).
3. Title block: name in the display font, «صاروخ + بطاطس + صوص», the meal price, the struck old price and «توفير 20 ج.م».
4. «مكونات الوجبة»: one row per component with a small cutout thumb, the slot name, the current pick and «تغيير». Keep the bottom sheet for swapping (radios, «بدون فرق في السعر», «+30 ج.م», «نفد اليوم», sub line «اختيار صنف أرخص لا يغير السعر»), restyled in the new look with small cutout thumbs. A fixed component has no «تغيير» and the sub label «ثابتة في الوجبة».
5. Kitchen notes: one row «ملاحظات للمطبخ» that opens the text field when tapped (140 characters with counter), same as M4-12.
6. Floating bottom bar like M4-12: quantity stepper with 48 px − and + buttons, add button with «إضافة إلى السلة» at the start and the total «160 ج.م» at the other end.
7. New variant «edit» (opened from the cart): same page with the current picks and «حفظ التعديل» with the total.
8. «mealout»: the photos stay in full color (no grayscale, full opacity), badge «نفدت اليوم», line «نفدت اليوم وتعود غدا», no bottom bar, and a row «وجبات أخرى» with 2 or 3 other meal cards (cutout photo, name, price, + button) like the similar items in M4-12.
9. «defaultout»: keep the auto swap and the notice, copy «نفد صاروخ الفراخ فاخترنا صاروخ ميكس فراخ بدلا منه».
10. «loading» (skeleton in the new layout) and «error» («تعذر تحميل الوجبة» + «إعادة المحاولة») in the new look. No offline variant: the meal opens from the saved menu with no banner.

Copy rule: no tashkeel and no punctuation in any Arabic text (no ، . ؟ ! : · ( ) « »), including aria labels. Exceptions: ج.م, numbers, and «+» between meal components. Examples: «جار تحميل الوجبة» · «بيتزا ميكس لحوم متوسط» (no «·») · «البيتزا» with sub label «ثابتة في الوجبة».
```

- [Baymard · Food delivery UX benchmark 2026](https://baymard.com/research-articles/food-delivery-and-takeout-ux-benchmark-2026)
- [Baymard · Food delivery quantitative insights 2026](https://baymard.com/research-articles/food-delivery-and-takeout-quantitative-ux-insights-2026)
- [Baymard · optional add-ons and fees (#2013)](https://baymard.com/guidelines/2013-making-it-clear-when-meal-customization-add-ons-are-optional-and-incur-additional-fees)
- [DoorDash merchants · menu design tips](https://merchants.doordash.com/blog/restaurant-delivery-menu-design)
- [DoorDash redesign case study (uxdesign.cc)](https://uxdesign.cc/doordash-redesign-a-ux-case-study-559370cac697?partnerId=407592)
- [McDonald's UX US vs China (Medium)](https://medium.com/marketing-in-the-age-of-digital/mcdonalds-ux-design-between-us-and-china-765a55747a85)
- [Optimize mobile menu for restaurant orders (Per Diem)](https://tryperdiem.com/blog/optimize-mobile-menu-for-restaurant-orders)
- [Baymard · checkboxes and radio buttons for food customizations (#2027)](https://baymard.com/guidelines/2027-using-traditional-checkboxes-and-radio-buttons-for-selecting-food-customizations)
- [Baymard · grocery add-to-cart buttons](https://baymard.com/blog/grocery-add-to-cart-buttons)
- [Snappr · photos and orders](https://snappr.com/enterprise-blog/high-quality-food-photos-can-increase-orders-on-restaurant-delivery-apps-by-35)
- [Just Eat · dish photography](https://www.just-eat.ie/partner-blog/?p=1265)
- [Restaurant Dive · Domino's app redesign](https://www.restaurantdive.com/news/how-dominos-app-redesign-went-wrong-and-what-cx-leaders-can-learn/829769/)
