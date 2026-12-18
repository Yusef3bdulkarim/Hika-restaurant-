# E4 menu · Design review

_Started 2026-12-10. Step 1 of E4: agree design changes here → Claude Design prompt → re-pull → breakdown._

Order: M4-11 Menu ✓ → M4-12 Item ✓ → M4-13 Meal ✓ (visual review + fixes 2026-12-14) → M4-14 Offers ✓ → M3-09 Search ✓ → M3-08 Home ✓ (full redesign 2026-12-17).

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

**Checked (2026-12-18):** re-pulled version `1797545463-d6cd` (8 files, sha256 checked, uncommitted). All 5 prompt points are in the pages, copy clean. Tasks → `08-home.md` 19-25.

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

### Visual review · M4-13 (2026-12-14, pulled version `1796941556-b71b`)

Checked: 7 variants (default · sheet · defaultout · edit · mealout · loading · error) · copy clean (only «+» between components) · all 10 prompt points present. Against later decisions and the built item page:

| # | Finding | My pick | Decision |
|---|---|---|---|
| W1 | Hero = 3 component cutouts placed around each other (R2), the rocket cutout swaps in `defaultout` | one photo of the whole meal at 45° (photo identity lesson: cutouts looked bad on meals) · the hero does not change on a swap · R2 dropped | ✓ my pick |
| W2 | Photo note «الصورة للتوضيح …» + oval floor shadows under the photos | remove both (removed from M4-12 in the 04 review, user) | already decided |
| W3 | Favorite heart on the stage and in the collapsed bar | remove (breakdown D4: no heart on the meal page) | already decided |
| W4 | `defaultout` notice in blue `infoBg` / `infoFg` | tokens say blue = waiting only → neutral `surfaceMuted` box, info icon `textSecondary`, text `textPrimary` (same look as the item sold out line) | ✓ my pick |
| W5 | «وجبات أخرى» card has a `+` («اختيار مكونات …») | no `+`, the whole card taps → meal page (same as the item similar cards, 04-14) | ✓ my pick |
| W6 | Swap sheet has no confirm button | tap an option → picked and the sheet closes · sold out options do not tap | ✓ my pick |
| W7 | No offline / removed variants | code only, same views as the item page («ستظهر الوجبة عند عودة الاتصال» · «هذه الوجبة لم تعد متاحة في القائمة» + «عرض القائمة كاملة»), no design | ✓ my pick |
| W8 | Add button: label at the start, total at the end | code only: core `HikaButton.primary` with the price after the label (same as the item page, confirmed in 04-16) | ✓ my pick |
| W9 | `edit` variant («حفظ التعديل») | keep in the design · built in E5 (edit from cart), not in 05 | ✓ my pick |

**M4-13 visual review** (user approved W1 W4 W5 W6 = my picks, 2026-12-14; W7-W9 code notes). W6-W9 need no design change.

### Claude Design prompt · M4-13 fixes

```
Update screen 13 «تفاصيل الوجبة» (M4-13-Meal) and all its variants. Keep everything else as it is.

1. Hero: replace the three separate component cutouts with one photo of the whole meal together, shot at 45 degrees, centered on the cream stage. The hero no longer changes when a component is swapped (also in «defaultout»: same meal photo as «default»).
2. Remove the line «الصورة للتوضيح وقد يختلف الشكل قليلا» under the hero and the oval floor shadows under the photos (same as screen 12 «تفاصيل الصنف» now).
3. Remove the favorite button from the stage and from the compact top bar in every variant. The meal page has no favorite.
4. «defaultout» notice «نفد صاروخ الفراخ فاخترنا صاروخ ميكس فراخ بدلا منه»: no blue. Use the neutral muted surface (#F3EDE5) with radius 12, the info icon in the secondary text color (#6B5F58) and the text in the primary text color (#2B2523), same look as the line «نفد اليوم ويعود غدا» on screen 12. Blue stays for waiting states only.
5. «mealout», row «وجبات أخرى»: remove the + button from the meal card. The whole card (photo, name, price) is one button that opens that meal page, same as the «أصناف مشابهة» cards on screen 12. The card photo is the whole meal photo too.

Copy rule: no tashkeel and no punctuation in any Arabic text, including aria labels. Exceptions: ج.م, numbers, and «+» between meal components.
```

### Result · M4-13 fixes (re-pulled 2026-12-14, version `1797202295-3134`, sha256 checked, uncommitted)

Pulled `M4-13-Meal` · `M4-13-Edit` (new state pointer) · `M4-00-States` (M4-13 notes now say: one meal photo, no favorite, neutral notice) · `M4-12-Item` (photo note + floor shadow removed, matches the code since the 04 review). W1 one 320 px meal photo, the same in `default` and `defaultout` ✓ · W2 no photo note, no floor shadows ✓ · W3 no favorite anywhere ✓ · W4 notice `#F3EDE5` radius 12, icon `#6B5F58`, text `#2B2523`, min 52 ✓ · W5 «وجبات أخرى» card = one button labeled name + price, no `+` ✓ · copy clean → **M4-13 done**.

**Not pulled (user, 2026-12-14: not intended):** upstream `M4-11-Menu` and `M3-08-Home` changed the meal card (full width 3:2 photo, text button «اطلبها» in place of `+`) during the first prompt run. Local copies keep the built design (03 merged); the drift stays upstream.

---

## M4-14 Offers · current design

Source: `docs/brief/design/project/M4-14-Offers.dc.html` (6 variants: list, used, expiring, empty, loading, error). Reviewed for layout / flow / copy only (user, 2026-12-11); card photos follow the photo identity later (step 5).

- Pushed page: back + title «العروض» · only entry = Home offers block «عرض الكل»
- **«أكواد الخصم»**: one ticket card · ticket icon · «خصم 20%» · «حتى 50 ج.م · للطلبات من 200 ج.م» · «حتى 31 أكتوبر» · code `HIKA20` (LTR) · button «استخدام الكود»
- `used`: the button turns into a status «سيُطبق في السلة» with a check (code is validated in the cart, overview: works offline)
- `expiring`: orange clock + «حتى 25 أكتوبر»
- **«الوجبات»**: 2 meal cards in the **old look** (photo + beige placeholder circles «بطاطس» «صوص»), «توفير 20 ج.م», price + struck old price, components joined with «+», whole card is a link, no `+` button
- **«أصناف بخصم»**: one list row (بيتزا تونة, «خصم 20%», «يبدأ من 120» + struck 150), description with commas, `+` labelled «إضافة بيتزا تونة»
- `empty`: «لا توجد عروض اليوم» · «تظهر العروض الجديدة هنا، ويصلك إشعار بها» · «تصفح القائمة» · «تفعيل إشعارات العروض»
- `loading` skeleton · `error` «تعذّر تحميل العروض» + «نعمل على حل المشكلة» + «إعادة المحاولة» · no offline variant (fits the offline policy)
- Not in the design: guest taps «استخدام الكود» · two codes (one active at a time) · sold-out offer item

## Proposals · M4-14 (to discuss)

| # | Change | My pick | Decision |
|---|---|---|---|
| S1 | **Copy** breaks the app text rule: «سيُطبق» · «تعذّر» · «جارٍ» · «·» in the conditions line · commas in the tuna description and in the empty sub line | fix all (must) | |
| S2 | **Cards are out of date** vs the reviewed Menu (M4-11): meal cards still have placeholder circles and «+» lists, the item row is the old one | reuse the Menu components as they are now: meal card = Menu meals card (components joined with «و», `+` opens the meal page), item row = Menu list row. Photos follow the photo identity later | |
| S3 | **`+` on a discounted sized item** («إضافة بيتزا تونة») adds from the list, against P2 | same rule as Menu: sized item → opens the item page («اختيار حجم بيتزا تونة») · direct add only for simple items | |
| S4 | **Code conditions line** «حتى 50 ج.م · للطلبات من 200 ج.م» | two short lines: «خصم حتى 50 ج.م» and «للطلبات من 200 ج.م» | |
| S5 | **One code per cart** (overview: new replaces old) not shown | show 2 codes in the sample · only one can be «سيطبق في السلة» · tapping another code moves the status to it + snackbar «تم استبدال الكود السابق» | |
| S6 | **Guest taps «استخدام الكود»** (not in the design; the code lives in the cart = account action) | open the same guest sheet as favorite (M4-12 `GuestFav`) · new variant `guestcode` | |
| S7 | **Expiring** shows a date in orange («حتى 25 أكتوبر») | relative words when 3 days or less: «ينتهي اليوم» · «ينتهي غدا» · «ينتهي خلال 3 أيام», orange + clock · otherwise the date stays | |
| S8 | **Empty**: «تفعيل إشعارات العروض» | show it only when offer notifications are off (switch in settings, E11) · otherwise only «تصفح القائمة» · no design change | |
| S9 | **Partial content** (no codes today, or no discounted items) | hide the empty section with its title · no new variant | |
| S10 | **Sold-out offer** (meal or item) | same as Menu: stays faded at the end of its section with «نفد اليوم» / «نفدت اليوم» · no new variant | |

**M4-14** (user approved all picks S1-S10, 2026-12-11). S8 S9 S10 are behavior only (no design change, not in the prompt).

### Claude Design prompt · M4-14

```
Update screen 14 «العروض» (M4-14-Offers) and all its variants. Keep the page frame (back + title «العروض»), the section order (أكواد الخصم, الوجبات, أصناف بخصم), the Hika tokens, fonts and RTL. Keep the current product photos for now. Change only this:

1. Cards: use the components of the current screen 11 «القائمة» (M4-11-Menu) as they are now, no local copies.
   - «الوجبات»: the Menu meals card, components joined with «و» («صاروخ فراخ وباكيت بطاطس وصوص رانش»), no beige placeholder circles, with the + button that opens the meal page (aria label «اختيار مكونات وجبة الفرد»)
   - «أصناف بخصم»: the Menu list row with the «خصم 20%» badge, «يبدأ من 120 ج.م» and the struck 150 ج.م, description «تونة وزيتون وبصل وفلفل ألوان وموتزاريلا»
2. A discounted item with sizes (بيتزا تونة): the + button opens the item page, it does not add to the cart (aria label «اختيار حجم بيتزا تونة»), same rule as the Menu.
3. Code card conditions: two short lines instead of one line with «·»: «خصم حتى 50 ج.م» and «للطلبات من 200 ج.م».
4. Show 2 code cards in the sample (HIKA20 and a second one, for example FETEER15 «خصم 15 ج.م» «للطلبات من 150 ج.م»). Only one code can be active for the cart:
   - «list»: both show «استخدام الكود»
   - «used»: HIKA20 shows the check status «سيطبق في السلة», the other code keeps «استخدام الكود»
   - new variant «replaced»: the user tapped the second code after HIKA20, the status moved to the second code, HIKA20 is back to «استخدام الكود», and a snackbar «تم استبدال الكود السابق»
5. New variant «guestcode»: a guest taps «استخدام الكود» and the same guest sheet as M4-12 «GuestFav» opens over the page.
6. «expiring»: when 3 days or less are left, show relative words in orange with the clock icon: «ينتهي اليوم» · «ينتهي غدا» · «ينتهي خلال 3 أيام». Show «ينتهي غدا» on HIKA20 in this variant. Codes with more time keep the date «حتى 31 أكتوبر».
7. «empty», «loading» and «error» keep their layout with the copy fixes below. No offline variant: the page opens from saved data with no banner.

Copy rule: no tashkeel and no punctuation in any Arabic text (no ، . ؟ ! : · ( ) « »), including aria labels. Exceptions: ج.م, numbers, percentages, dates, and code names in Latin letters. Fixes: «سيطبق في السلة» · «تعذر تحميل العروض» · «جار تحميل العروض» · empty sub line «تظهر العروض الجديدة هنا ويصلك إشعار بها».
```

### Result · M4-14 (checked 2026-12-11, version `1796944221-77ae`, not copied to the repo yet)

- ✓ copy clean · 2 codes (HIKA20, FETEER15) · `replaced` + snackbar · `expiring` «ينتهي غدا» · tuna `+` → «اختيار حجم» · conditions on 2 lines · `guestcode` opens `M2-07-Auth` (OK: no code specific auth variant)
- ✗ **meal photos** (user): the card photo area is a white 132 px band with a small 112 px contained image (وجبة الفرد) or a circle crop (كومبو السهرة). Our identity is one whole-meal photo at 45° on a tray on the stone background (wide rectangle) → looks pasted / gets cut
- ✗ `+` on «كومبو السهرة» labelled «إضافة كومبو السهرة»

**Meal card fix** (user approved T1-T5, 2026-12-11):
- T1 photo full bleed at the top of the card, fixed **3:2**, cover, no white band, no border line · stone is part of the photo · «توفير» + `+` on the photo
- T2 Offers meals = vertical list of full-width cards (photo 343 × 229) instead of the carousel
- T3 same card in the Menu meals carousel (280 × 187) and the Home offers block → one 3:2 export (add `card` 3:2 to `tool/hika_photo` later, see photo identity)
- T4 until the real photos: stone gradient `F4EEE6` → `DDD1C2` in the photo area, current photo on it, no circle crop
- T5 aria «اختيار مكونات كومبو السهرة»

### Claude Design prompt · M4-14 meal card fix (superseded by the full redesign below, not run)

```
Fix the meal card photo. Change the meal card component once and use it in screen 14 «العروض» (M4-14-Offers), the «الوجبات» carousel in screen 11 «القائمة» (M4-11-Menu) and the offers block in screen 8 «الرئيسية» (M3-08-Home). Keep everything else on these screens as it is.

Why: every meal photo will be one photo of the whole meal on a tray, shot at 45 degrees, already on the Hika warm stone background. It is a wide rectangle, not a cutout, so it must not sit small on white or be cropped into a circle.

1. Photo: fills the whole top of the card edge to edge, fixed 3:2 ratio, object fit cover, rounded only by the card's top corners. No white band around it and no border line under it. The «توفير 20 ج.م» badge and the + button sit on top of the photo in their current corners (keep the white ring on the + so it reads on the photo).
2. Until the real photos exist: fill the photo area with the stone background, a soft gradient from F4EEE6 at the top left to DDD1C2 at the bottom right, and place the current sample photo on it covering the area. No circle crop, no small centered image.
3. Offers screen: show «الوجبات» as a vertical list of full-width cards (343 px wide, photo 343 × 229) instead of the horizontal carousel. Same card content below the photo: name, components joined with «و», price and struck old price.
4. Menu screen and Home offers block: keep the horizontal carousel with 280 px cards, photo 280 × 187 (same 3:2).
5. The + on «كومبو السهرة» opens the meal page like «وجبة الفرد»: aria label «اختيار مكونات كومبو السهرة».

Apply to all variants of the three screens that show meal cards (including M4-14 used, replaced, expiring). Copy rule stays: no tashkeel and no punctuation in Arabic text, exceptions ج.م and numbers.
```

## M4-14 Offers · full redesign (user, 2026-12-11)

User asked for a full redesign of the Offers page and the meal card «like the big apps». Research found only the deal mechanics (McDonald's: one deal at a time, «Add Deal to Mobile Order» → customize → bag, used / expired deals disappear · Domino's: deals under «My Deals», 2026 redesign criticised for hard coupon use), no visual teardown → the picks below follow common big app patterns, not a study.

Approved (user, 2026-12-11, all picks):
- U1 **«عرض اليوم»** hero at the top: full-width card, photo 343 × 229 on stone, name in the display font, price + struck old price + «توفير 30 ج.م», countdown «ينتهي خلال 02:14:30» when it ends within 24 h, button «اطلبها» · **picked by the admin** (no pick → section hidden)
- U2 sticky chips «الكل» «الوجبات» «أصناف بخصم» «أكواد الخصم» → scroll to the section (like the Menu tabs)
- U3 codes = horizontal row of compact tickets (code, discount, condition, «استخدام») · used / replaced / expiring states kept
- U4 **new meal card**: 3:2 full-bleed photo with «توفير» on it · name · components in one line · big price + struck old price · text button «اطلبها» (opens the meal page) instead of the small `+` · Offers = full-width vertical list · Menu meals carousel + Home offers block = the same card at 280 px
- U5 discounted items = 2-column grid: square top-down photo + «خصم 20%» badge, name, «يبدأ من» + struck price, `+`
- U6 order: عرض اليوم → أكواد الخصم → الوجبات → أصناف بخصم
- U7 empty / loading / error / `guestcode` kept, in the new look

### Claude Design prompt · M4-14 full redesign (superseded by the ticket wallet below, not run)

```
Redesign screen 14 «العروض» (M4-14-Offers) and all its variants, and redesign the meal card used on this screen, in the «الوجبات» carousel of screen 11 «القائمة» (M4-11-Menu) and in the offers block of screen 8 «الرئيسية» (M3-08-Home). Make it feel like the offers pages of big food apps: big appetizing photos, clear savings, one clear action per offer. Keep the Hika tokens, fonts and RTL. Keep the page as a pushed page with back + title «العروض».

Photo identity (all product photos): every meal photo is one photo of the whole meal on a tray, shot at 45 degrees, already on the Hika warm stone background. Pizza, feteer and crepe are top-down on the same stone. Until the real photos exist, fill every photo area with the stone gradient (F4EEE6 at the top left to DDD1C2 at the bottom right) and place the current sample photo on it covering the area. No white bands, no small centered images, no circle crops.

1. Sticky chips under the header: «الكل» «الوجبات» «أصناف بخصم» «أكواد الخصم». Tapping a chip scrolls to its section, the active chip follows the scroll (same behavior as the Menu tabs).
2. Section order: «عرض اليوم», «أكواد الخصم», «الوجبات», «أصناف بخصم».
3. «عرض اليوم» (one offer picked by the restaurant): a large full-width card. Photo 343 × 229 (3:2) filling the top of the card, «توفير 30 ج.م» badge on the photo. Below: the name in the display font, the components in one line joined with «و», the price large with the struck old price, and a full text button «اطلبها» that opens the meal page. When it ends within 24 hours show «ينتهي خلال 02:14:30» with a clock icon (same countdown as the Home offers block). Use «كومبو السهرة» as the sample.
4. «أكواد الخصم»: a horizontal row of compact ticket cards (HIKA20 and FETEER15). Each ticket: the discount («خصم 20%» or «خصم 15 ج.م»), the condition line («خصم حتى 50 ج.م» «للطلبات من 200 ج.م»), the code in Latin letters and a small button «استخدام». Keep the states: «used» (check + «سيطبق في السلة» on HIKA20), «replaced» (status moved to FETEER15 + snackbar «تم استبدال الكود السابق»), «expiring» («ينتهي غدا» in orange with the clock icon on HIKA20).
5. New meal card (one component): photo at 3:2 filling the whole top of the card edge to edge, «توفير 20 ج.م» badge on the photo corner. Below: name, components in one line joined with «و» (ellipsis if long), the price large with the struck old price, and a text button «اطلبها» at the end of the price row that opens the meal page (aria label «اطلب وجبة الفرد»). No small + button on meal cards.
   - Offers screen: «الوجبات» is a vertical list of full-width cards (343 px wide, photo 343 × 229)
   - Menu «الوجبات» carousel and Home offers block: the same card at 280 px wide (photo 280 × 187)
6. «أصناف بخصم»: a 2-column grid of compact cards. Square photo (top-down on stone) with the «خصم 20%» badge, name, «يبدأ من 120 ج.م» with the struck 150 ج.م, and the + button on the photo corner. A sized item's + opens the item page (aria label «اختيار حجم بيتزا تونة»). Show 2 to 4 sample items.
7. Keep these variants in the new look: «empty» («لا توجد عروض اليوم», sub line «تظهر العروض الجديدة هنا ويصلك إشعار بها», «تصفح القائمة», «تفعيل إشعارات العروض»), «loading» (skeleton of the new layout: chips, hero card, ticket row, meal cards), «error» («تعذر تحميل العروض», «نعمل على حل المشكلة», «إعادة المحاولة»), «guestcode» (unchanged). No offline variant.

Copy rule: no tashkeel and no punctuation in any Arabic text (no ، . ؟ ! : · ( ) « »), including aria labels. Exceptions: ج.م, numbers, percentages, times, dates and code names in Latin letters.
```

## M4-14 Offers · ticket wallet (user, 2026-12-11, replaces U1-U7)

User: a completely different Offers design, **no meals on the Offers page** (meals live in the Menu «الوجبات» section). Picked (AskUserQuestion, 2026-12-11):
- Direction **ticket wallet**: every offer is a full-width ticket · stub on the end side with the discount value big in brand red · perforation line · body = code or item photo + condition + end date + one button · codes and discounted items in one family · soonest ending first
- Extras (all 4): free delivery strip (only when the admin turns free delivery on, value from `AppConfig`) · «ينتهي قريبا» group first (3 days or less, orange) · row «فعل إشعارات العروض» at the end (only when offer notifications are off) · filter chips «الكل» «أكواد» «أصناف»

Follow-ups (not in this prompt):
- Overview says Offers = codes + combos + discounted items → update `00-project-overview.md` (combos leave Offers) when the breakdown is written
- Home offers block (combos + tuna) → decide in the M3-08 review
- Menu meal card photo (white band) → photo identity step 5 prompt

### Claude Design prompt · M4-14 ticket wallet

```
Redesign screen 14 «العروض» (M4-14-Offers) from scratch as a ticket wallet. Remove the meals from this screen completely (meals stay only in the Menu). Do not change any other screen. Keep the Hika tokens, fonts and RTL, and keep it as a pushed page with back + title «العروض».

1. Ticket: every offer is one full-width ticket card. On the end side (left in RTL) a stub with the discount value big in the display font, white on the brand red: «20%» with «خصم» under it, or «15» with «ج.م» under it. Between the stub and the body a dashed perforation line with two half circle notches cut into the top and bottom edges. Codes and discounted items use the same ticket so they read as one family.
   - Code ticket body: «على كل الطلب», the conditions on two short lines («خصم حتى 50 ج.م» «للطلبات من 200 ج.م»), the code in Latin letters in a dashed box, the end date «حتى 31 أكتوبر», and the button «استخدام»
   - Item ticket body: a square photo thumb (top-down product on the warm stone background, gradient F4EEE6 to DDD1C2 until real photos), the name, «يبدأ من 120 ج.م» with the struck 150 ج.م, the end date, and the button «اطلبه». An item with sizes opens the item page (aria label «اختيار حجم بيتزا تونة»). A simple fixed price item uses «إضافة» which adds it directly and then turns into the − 1 + stepper, same as the Menu
   - Sold-out item ticket: faded, «نفد اليوم», no button, placed at the end of the list
2. Filter chips under the header: «الكل» «أكواد» «أصناف». They filter the list (not scroll).
3. Free delivery strip at the top of the list, only when the restaurant turns free delivery on: a slim full-width strip with a delivery icon «توصيل مجاني للطلبات من 300 ج.م». It is information only, not a ticket, no button.
4. Order: a group «ينتهي قريبا» first (offers ending in 3 days or less, end text in orange with a clock icon: «ينتهي اليوم» «ينتهي غدا» «ينتهي خلال 3 أيام»), then a group «كل العروض» sorted by the nearest end date. Hide a group when it is empty.
5. At the end of the list, only when offer notifications are off: a row with a bell icon «فعل إشعارات العروض» and sub line «يوصلك كل عرض جديد», with a small button «تفعيل».
6. Sample content: HIKA20 code (ends tomorrow, so it is in «ينتهي قريبا»), بيتزا تونة 20% item, FETEER15 code «خصم 15 ج.م» «للطلبات من 150 ج.م», a feteer item with a discount, and one sold-out item.
7. Variants:
   - «list»: everything above with the free delivery strip
   - «used»: HIKA20 shows a check and «سيطبق في السلة» instead of its button
   - «replaced»: the user tapped FETEER15 after HIKA20, the status moved to FETEER15, HIKA20 is back to «استخدام», snackbar «تم استبدال الكود السابق»
   - «codes»: the «أكواد» chip active, only code tickets, no free delivery strip
   - «filterempty»: the «أصناف» chip active with no discounted items today: a small message «لا توجد أصناف بخصم الآن» and the button «عرض كل العروض»
   - «empty»: no offers at all: «لا توجد عروض اليوم», «تظهر العروض الجديدة هنا ويصلك إشعار بها», «تصفح القائمة», «تفعيل إشعارات العروض»
   - «loading»: skeleton of chips and 3 tickets · «error»: «تعذر تحميل العروض», «نعمل على حل المشكلة», «إعادة المحاولة» · «guestcode»: unchanged
   - Remove the old «expiring» variant (the «ينتهي قريبا» group replaces it). No offline variant.

Copy rule: no tashkeel and no punctuation in any Arabic text (no ، . ؟ ! : · ( ) « »), including aria labels. Exceptions: ج.م, numbers, percentages, dates and code names in Latin letters.
```

### Result · M4-14 ticket wallet (re-pulled 2026-12-11, version `1796946419-d4bd`, sha256 checked, uncommitted)

- Files: `M4-14-Offers` (variants list, used, replaced, codes, filterempty, empty, loading, error) + state pages `Codes` `FilterEmpty` `GuestCode` `Replaced` `Used` `Empty` `Error` `Loading` · `M4-14-Expiring` deleted (variant removed upstream)
- ✓ no meals · tickets with red stub («20%» «خصم» / «15» «ج.م»), dashed perforation · chips الكل / أكواد / أصناف (`aria-checked` on the right chip per variant) · free delivery strip (hidden in `codes`) · «ينتهي قريبا» (HIKA20 «ينتهي غدا») then «كل العروض» by end date · sold-out بيتزا جمبري last, faded 0.55, «نفد اليوم», no button · sized items «اطلبه» with aria «اختيار حجم …» · notifications row at the end · used / replaced (+ snackbar) / filterempty / empty / loading / error ✓ · discount math OK (200 → 170, 180 → 153 at 15%)
- ✓ copy clean (no tashkeel, no punctuation, aria labels too)
- Nit (no prompt needed): FETEER15 body repeats «خصم 15 ج.م» that the stub already shows → in code, show the cap line only for percentage codes
- Visual check (notches, stub look) by the user in Claude Design

## M3-09 Search · current design

Source: `docs/brief/design/project/M3-09-Search.dc.html` (6 variants: recent, first, typing, category, noresults, loading · no offline variant, fits the offline policy). Reviewed for layout / flow / copy only (user, 2026-12-11); photos follow the photo identity later (step 5). Overview: search runs on the locally cached menu, recent + popular searches, live from 2 chars.

- Pushed page from the Home search pill: back + pill field «البحث في القائمة» + clear button «مسح النص» · keyboard open on entry
- `recent`: «عمليات البحث الأخيرة» + «مسح الكل» · 5 chips, each with its own × · then «الأكثر بحثاً» (6 chips with a trend icon) · then «الأقسام» (5 circles, crepe = placeholder)
- `first`: same without the recent section
- `typing` «فرا»: list rows (88 px boxed thumb, name with the match in bold, price, `+`) · صاروخ فراخ, باستا فراخ, حواوشي فراخ sold out last (faded, «نفد اليوم»)
- `category` «بيتز»: a red tinted row «جميع أصناف البيتزا (13)» → then 3 pizzas («يبدأ من», tuna discounted) · a small label «كومبو» + كومبو السهرة row (circle photo crop, components with commas, match in the components) · بيتزا بسطرمة sold out last
- `noresults` «برجر»: illustration · «لا توجد نتائج لـ «برجر»» · «هذه أكثر الأصناف طلباً» · 3 best seller cards (156 px) · button «عرض القائمة كاملة»
- `loading`: 3 row skeletons
- Not in the design: menu not loaded at all (error / no cache) · 1 char typed · guest `+`

## Proposals · M3-09 (to discuss)

| # | Change | My pick | Decision |
|---|---|---|---|
| V1 | **Copy** breaks the app text rule: «الأكثر بحثاً» · «طلباً» · «جارٍ البحث» · «لا توجد نتائج لـ «برجر»» · «(13)» · commas in the combo components and in the sold-out aria labels | fix all (must) · no results title «لم نجد برجر في القائمة» · sub «جرب كلمة أخرى أو اختر من الأكثر طلبا» · category row «كل أصناف البيتزا» + sub «13 صنفا» | |
| V2 | **Result rows are the old look** (88 px boxed thumb, no badges) vs the reviewed Menu list row | reuse the Menu list row as it is now (96 px thumb, «خصم» / «جديد» badge, price, `+` or stepper), only the match highlight is added | |
| V3 | **`+` on sized items** (3 pizzas, and the no results cards) says «إضافة … إلى السلة», against P2 | same rule as Menu: sized → opens the item page («اختيار حجم بيتزا تونة») · direct add + stepper only for simple items (صاروخ فراخ) | |
| V4 | **Meals in results**: label «كومبو», circle photo crop, `+` «إضافة كومبو السهرة» | label «الوجبات» (Menu naming) · meal row = list row with a square cover thumb (45° tray photo on stone, no circle) · components joined with «و» · `+` opens the meal page («اختيار مكونات كومبو السهرة», R6) | |
| V5 | **«الأكثر بحثاً»** needs search analytics we do not have (no backend, no tracking of queries) | rename to «الأكثر طلبا» and use the same best seller data as Home and Menu (admin flag) · chip tap opens the item page directly · keeps the trend icon | |
| V6 | **Results order** is not defined (category row, items, meals, sold out) | category row first (only when the query matches a category name) → items → «الوجبات» group → sold-out items last, faded · no section title for items | |
| V7 | **Match highlight** = bold on part of an Arabic word («<b>فرا</b>خ») · a weight change in the middle of a word can break Arabic letter joining in Flutter (unverified, to check on device) | highlight with the brand color, same weight · if joining still breaks on device, drop the highlight (code decision, no new design) | |
| V8 | **Menu not available** (first launch offline or menu load error): no variant | 2 new variants that reuse the Menu components: `offlineempty` and `error` («تعذر تحميل القائمة» + «إعادة المحاولة») · `loading` stays only for the first load (search itself is local, no skeleton per key) | |
| V9 | **Recent searches** behavior not defined | behavior only: save when the user opens a result or taps the keyboard search key · newest first · no duplicates · max 8 · chip tap runs the search · stored locally (`shared_preferences`) | |
| V10 | **Typing rules** not shown | behavior only: results from 2 chars (1 char keeps the recent / popular view) · ignore tashkeel and spaces at the ends · treat أ إ آ as ا, ة as ه, ى as ي · match name and meal components | |

V9 V10 are behavior only (no design change, not in the prompt).

**M3-09** (user approved all picks V1-V10, 2026-12-11).

### Claude Design prompt · M3-09

```
Update screen 9 «البحث» (M3-09-Search) and all its variants. Keep the page frame (back + pill search field + clear button «مسح النص»), the recent searches chips, the «الأقسام» row, the Hika tokens, fonts and RTL, and the current product photos for now. Do not change any other screen. Change only this:

1. Result rows: use the list row of the current screen 11 «القائمة» (M4-11-Menu) as it is now, no local copy (96 px thumb, «خصم 20%» or «جديد» badge, price or «يبدأ من» with the struck old price, + button or stepper). The only addition is the match highlight in point 6.
2. + button rule, same as the Menu: an item with sizes opens the item page and does not add to the cart (aria label «اختيار حجم بيتزا تونة»). Direct add, then the − 1 + stepper, only for simple fixed price items (aria label «إضافة صاروخ فراخ»). Apply this to the result rows and to the best seller cards in «noresults».
3. Meals in results: group title «الوجبات» instead of «كومبو». A meal row is the same list row with a square thumb that covers the whole thumb area (the meal photo on the warm stone background, gradient F4EEE6 at the top left to DDD1C2 at the bottom right until real photos), no circle crop. Components joined with «و»: «بيتزا ميكس لحوم متوسط وبطاطس بالجبن وصوص رانش». The + opens the meal page (aria label «اختيار مكونات كومبو السهرة»).
4. Results order: the category row first (only when the query matches a category name), then the items with no section title, then the «الوجبات» group, then sold-out items last, faded with «نفد اليوم». In «category» the row reads «كل أصناف البيتزا» with a sub line «13 صنفا», no parentheses.
5. Rename «الأكثر بحثا» to «الأكثر طلبا» and keep the trend icon. Its chips are the best selling items and tapping a chip opens the item page.
6. Match highlight: the matched part of the name or of the meal components in the brand red, with the same font weight as the rest of the word (not bold).
7. «noresults»: title «لم نجد برجر في القائمة», sub line «جرب كلمة أخرى أو اختر من الأكثر طلبا». Keep the illustration, the best seller cards and the button «عرض القائمة كاملة».
8. Two new variants for when the menu itself is not available, reusing the Menu states as they are, with the search field still visible above them:
   - «offlineempty»: the menu was never loaded and there is no connection: «لا يوجد اتصال بالإنترنت» and «ستظهر القائمة عند عودة الاتصال», same as the Menu offline empty state
   - «error»: «تعذر تحميل القائمة», «نعمل على حل المشكلة», «إعادة المحاولة», same as the Menu error state
   «loading» stays only for the first menu load (3 row skeletons, aria label «جار تحميل القائمة»). No offline variant.

Copy rule: no tashkeel and no punctuation in any Arabic text (no ، . ؟ ! : · ( ) « »), including aria labels (for example «حواوشي فراخ نفد اليوم»). Exceptions: ج.م and numbers.
```

### Result · M3-09 (re-pulled 2026-12-11, version `1796947312-d107`, sha256 checked, uncommitted)

- Files: `M3-09-Search` (variants recent, first, typing, category, noresults, loading, offlineempty, error) · `-Loading` `-Typing` changed · new `-Error` `-OfflineEmpty` · `M3-00-States` updated (designer notes for the new rules) · `Category` `First` `NoResults` unchanged
- ✓ rows = Menu list row (96 px thumb, «خصم 20%» «جديد» «الأكثر طلبا» badges, descriptions with «و», stepper on باستا فراخ in the cart)
- ✓ sized `+` → «اختيار حجم …» (results and noresults cards) · simple → «إضافة صاروخ فراخ»
- ✓ «الوجبات» group, square cover thumb on the stone gradient, no circle · components with «و» · `+` → «اختيار مكونات …»
- ✓ order: category row → items → «الوجبات» → sold out last (حواوشي فراخ, بيتزا بيبروني, faded) in both `typing` and `category`
- ✓ «الأكثر طلبا» chips with the trend icon · highlight = color `#8E1B25`, same weight · noresults copy · category row «كل أصناف البيتزا» + «13 صنفا»
- ✓ `offlineempty` and `error` = Menu copy + 120 px illustration + «إعادة المحاولة», search field kept, no keyboard · `loading` aria «جار تحميل القائمة»
- ✓ copy clean (no tashkeel, no punctuation, aria labels too; only the page title «9 · البحث» and the keyboard placeholder, both not app text)
- Nit (no prompt needed): the category row highlights «البيتز» for the query «بيتز» → in code highlight only the matched part
- → **M3-09 done** (user visual check pending)

## M3-08 Home · current design

Source: `docs/brief/design/project/M3-08-Home.dc.html` + `M3-08-Blocks` + 22 state pages (pulled 2026-12-10, reviewed 2026-12-17 from the page source, not rendered). Upstream differs in the offers block meal card only (see the M4-13 «Not pulled» note), and H3 removes that card. Scope = Home **v1**: the active order, previous order and reorder variants are E8, the loyalty card is E9, the permission sheet is E11.

- Header: logo · greeting with the name · open / closed chip with the hour · bell with a dot → search pill (sticks to the top on scroll) → one alert (closed, last call, kitchen busy)
- Blocks in order: banners (343 × 193, dots) · «الأقسام» (9 circles) · loyalty card · «طلبك السابق» · «الأكثر طلباً» (156 cards) · «العروض» (meal card + tuna card, one countdown) · «جديدنا» (156 cards) · button «عرض القائمة كاملة»
- States: skeleton · pull to refresh · offline empty · error · banner block failed (hidden) · item added (snackbar) · font 130

## Proposals · M3-08 (to discuss)

| # | Change | My pick | Decision |
|---|---|---|---|
| H1 | **Copy** breaks the app text rule: «أهلاً بك» · «مساء الخير، أحمد» · «مفتوح الآن · حتى 3:00 ص» · «طلباً» · «تعذّر» · «جارٍ» · commas in the busy alert, the components and the aria labels · «+» in the banner title | fix all (must), the E8 / E9 variants too | |
| H2 | **v1 content**: the main page shows loyalty and previous order, which have no data before E8 / E9. The guest card promises points that do not exist yet | v1 = banners → الأقسام → الأكثر طلبا → الوجبات (H4) → العروض → جديدنا → «عرض القائمة كاملة». Loyalty (guest card too) and orders stay in the design, hidden in code until their epics | |
| H3 | **Offers block** is out of date: meals left Offers, codes are missing, and one countdown in seconds covers the whole block while every offer has its own end date | side-scrolling row of the M4-14 tickets (codes + discounted items, about 300 wide) · soonest end first · max 5 · no sold out · each ticket has its own end label, no countdown · «عرض الكل» → `/offers` | |
| H4 | **Meals** have no place on Home once they leave the offers block | add a «الوجبات» row after «الأكثر طلبا», same meal card as the Menu | |
| H5 | **Item cards** (156, heart, «الأكثر طلبا» badge on every card of that same block, `+` adds a sized pizza directly, some cards have no `+`) do not match the Menu | the Menu best seller card as it is (132, no heart, no badge) in both «الأكثر طلبا» and «جديدنا» · P2 `+` rule on every card · sold-out items left out of both rows | |
| H6 | **«عرض الكل»** on «الأقسام» and «الأكثر طلبا» opens the Menu tab, which the bottom nav and the last button already do, and both rows already show everything | keep it on «العروض» only | |
| H7 | **Banner look**: round cutouts overflowing a white card, the look dropped in the photo identity · a title for a bundle that is not on the menu · 2 different button labels | one photo on the warm stone background filling the end side, title on the start side · every banner opens something real (item, meal, category or offers) · one label «التفاصيل» | |
| H8 | **Banner source** does not exist yet | Firestore `banners`: title, target, order, active, optional photo (else the photo of the linked item or meal) · max 5 · a banner whose target is missing or sold out is hidden · none left → no block · auto 5 s, stops on touch, off with reduced motion or a screen reader | |
| H9 | **Bell** has no screen before E11 | hidden in code until E11 (as S8), stays in the design | |
| H10 | **Greeting** rules not defined · the name is saved in `users/{uid}` but the app does not read it yet (`AppUser` has `uid` and `hasProfile` only, a small auth task in plan 08) | «صباح الخير أحمد» from 5:00 to 11:59, else «مساء الخير أحمد» · first name only · no name → the greeting alone · guest → «أهلا بك» | |
| H11 | **Last call** has no data: `openingHours` has `opens` and `closes` only, and nothing says what happens between the last order (2:30) and closing (3:00) | new optional `openingHours.lastOrder` · alert in the last hour before it · after it the app counts as closed, on Home and Menu («مغلق الآن», «يمكن الطلب لوقت لاحق») · field not set → no last call alert | |
| H12 | **Kitchen busy** is a manual switch, but `AppConfig` is read once, on the splash, so the customer would see an old value | new `kitchenBusy` field · config read again on pull to refresh and when the app returns to the foreground · a failed re-read keeps the old value | |
| H13 | **Add feedback** shows the snackbar «تمت الإضافة إلى السلة», removed from the app in 03-16 | fly to cart + badge pulse only, as the Menu | |

Design prompt: H1-H7, H13. Behavior / code only: H8-H12 (the H1 copy covers their texts).

Kept as is: header layout, sticky search pill, category circles (a category fully sold out is faded with «نفد اليوم», tap → Menu tab at that category), one alert at a time, pull to refresh, skeleton (without the loyalty card in v1), offline empty, error.

## M3-08 Home · full redesign (user, 2026-12-17)

The user wants the whole Home redesigned, close to the big restaurant apps and matching the rest of the app. This replaces the layout rows of the table above (H2-H7). H1 and H8-H13 still apply, H8 changes with N2.

### Research · what the big apps put on Home

Method: App Store screenshots of 24 apps (Egypt, Saudi Arabia, US, UK), downloaded 2026-12-17, plus 5 articles. Store screenshots are marketing material, mostly show the top of the page only, and can be older than the app. 12 of the 24 show a Home used for ordering from one restaurant: KFC Egypt, Pizza Hut Egypt, Buffalo Burger, Bazooka, Burger King Egypt, Domino's MENA, Maestro, AlBaik, Kudu, Herfy, Pizza Hut US, Papa Johns.

| Pattern | Seen in | Note |
|---|---|---|
| Big promo visual near the top | all 12 | the photo fills the card |
| More than one banner, next card peeking or dots | KFC, Buffalo, Bazooka, Herfy, Kudu, Maestro, Burger King, Papa Johns | Domino's MENA stacks them with no swipe, Pizza Hut US has one hero |
| Price big on the banner | KFC, Domino's MENA, Maestro, Herfy, Pizza Hut US, Papa Johns | a real product with a price, not a general slogan |
| Categories close to the banner | photos: KFC (tiles), Pizza Hut Egypt and Burger King (circles), Herfy and Kudu (tiles) · text: Pizza Hut US, Maestro, AlBaik | |
| Header in the brand color | Pizza Hut US, Papa Johns, Domino's MENA, Burger King, Bazooka (black) | greeting with the name: Buffalo, Kudu, Papa Johns, Pizza Hut US |
| Delivery / pickup or the address on top | KFC, Pizza Hut Egypt and US, Buffalo, Domino's MENA, Kudu, AlBaik, Herfy, Papa Johns | many branches or zones set the menu and prices. Hika has one branch, the choice stays in checkout |
| Points as a short card at the top | Papa Johns, Pizza Hut US, Kudu | place for E9 |
| Previous orders or favorites high on the page | Kudu, Papa Johns, AlBaik | place for E8 |

Articles:
- Domino's US 2026 redesign: complaints about a large looping video, «oversized layout elements» that need a lot of scrolling, and a longer reorder path (anecdotal, Restaurant Dive)
- Papa Johns designer (self-reported): deal slider up to 6 slots +3 % add to cart · less text on the offer cards +8.6 % clicks
- Qdoba (vendor claim): recent items on open and fewer taps to start an order, +4 % conversion
- Baymard (general ecommerce): no auto-rotation on mobile, text as real text and not inside the image, nothing important only inside a slide

### Directions

| | A · rich Home | B · quick order | C · one hero |
|---|---|---|---|
| Idea | hero offers, category tiles, then a few curated rows | small banner, category tabs, then the item list itself | one offer fills the top half, little under it |
| Like | KFC, Kudu, Papa Johns | Herfy, Burger King, Maestro | Pizza Hut US |
| For | strong look, room for points and reorder later | fewest taps | strongest look |
| Against | needs good photos | repeats our Menu tab | one photo carries the page, needs a new campaign often |

Pick: **A**.

### Layout · direction A (v1)

1. Header in brand red up to the status bar, rounded bottom: logo, greeting, open / closed chip, search pill inside it. On scroll only the search pill stays
2. One alert strip when needed (closed, last call, kitchen busy)
3. Hero banners: photo fills the card, short title, big price, one button, the next card peeks
4. Categories: 4 × 2 photo tiles = الوجبات + the first 6 categories + «كل القائمة»
5. «الأكثر طلبا»: photo cards, `+` with the P2 rule
6. «الوجبات»: wide cards with the saving and the price
7. «العروض»: M4-14 tickets side by side, «عرض الكل»

Later: active order above the hero and previous order under it (E8) · points as one slim line at the bottom of the header (E9) · bell (E11).

### Decisions

| # | Topic | My pick | Decision |
|---|---|---|---|
| N1 | Direction A, B or C | A | ✓ approved |
| N2 | Banner movement. The overview says auto every 5 s | swipe by hand only, next card peeks, max 5 | ✓ approved |
| N3 | Header color | brand red on Home only, the other tabs keep their light header | ✓ approved |
| N4 | Categories | 4 × 2 photo tiles instead of the circles row | ✓ approved |
| N5 | «جديدنا» block (in the overview) | dropped: the «جديد» badge stays, and a new item can get a banner | ✓ approved |
| N6 | Photos. No real photo has arrived yet (photo identity step 4 is waiting) | design now with sample photos, do not release Home before the real ones: 3 banners, 8 tiles, best sellers, meals | ✓ approved |

Sources: [Restaurant Dive · Domino's](https://www.restaurantdive.com/news/how-dominos-app-redesign-went-wrong-and-what-cx-leaders-can-learn/829769/) · [Reagan Ray · Papa Johns](https://work.reaganray.com/papa-johns) · [Qdoba press release](https://www.financialcontent.com/article/gnwcq-2026-12-8-bounteous-and-qdoba-earn-w3-silver-award-for-new-app-home-screen-experience) · [NRN · Pizza Hut](https://www.nrn.com/restaurant-technology/pizza-hut-launches-redesigned-mobile-app-for-new-generation) · [Baymard · carousels](https://baymard.com/blog/homepage-carousel) · App Store listings of the apps above

**N1-N6 approved by the user (2026-12-17), all = my picks.** H8-H12 were approved later the same day. The prompt uses H1 and H13 (existing project rules), the H10 greeting texts, and keeps the bell of H9 in the design. H8, H11 and H12 are behavior only and do not change it.

Choices made in the prompt, to check on the new design: one banner button label «اطلب الآن» · item cards 156 wide with a full photo (the Menu card is 132) · item cards show a «خصم» or «جديد» badge, never «الأكثر طلبا» · one frame for the later epics (`M3-08-Later`).

### Claude Design prompt · M3-08 full redesign

```
Redesign screen 8 «الرئيسية» (M3-08-Home) from scratch, with all its variants, its blocks page (M3-08-Blocks) and the Home rows of M3-00-States. Do not change any other screen. It should feel like the home page of a big restaurant app (KFC, Papa Johns, Kudu): big appetizing photos, clear prices, short page. It must still look like the rest of this app: keep the Hika tokens, fonts, radii, RTL, the bottom navigation and 48 px tap targets, and reuse the existing components named below.

Photos: every product photo fills its area edge to edge (cover), with the product on the warm stone background (gradient F4EEE6 at the top left to DDD1C2 at the bottom right until the real photos arrive). No round cutouts and no white boxes around a product. An item with no photo uses the existing placeholder (oven icon and item name).

The main frame shows version 1 of the page. Blocks from top to bottom:

1. Header: brand red 8E1B25 from the top of the screen, behind the status bar (light status bar icons), with rounded bottom corners. Only Home has a red header.
   - Row 1: the logo, then the greeting «مساء الخير أحمد» in white with the status chip under it («مفتوح الآن حتى 3:00 ص» or «مغلق الآن نفتح 11:00 ص»), then the bell as a white icon with its dot
   - Row 2: the search pill «البحث في القائمة» on a white surface, it opens screen 9
   - On scroll the header shrinks to a red bar with only the search pill
2. Alert strip under the header, one at a time and only when needed: closed «يمكن الطلب لوقت لاحق», last call «آخر طلب اليوم الساعة 2:30 ص», kitchen busy «الطلبات كثيرة الآن وقد يستغرق التوصيل وقتا أطول». Keep the current colors and icons.
3. Hero banners: cards about 200 px high with a 20 px radius. The photo fills the whole card, with a soft gradient on the text side only so the text stays easy to read. The text is real text, not part of the image: a short title in the display font (2 lines at most), the price as the biggest element, the old price struck next to it, and one red filled button «اطلب الآن». The edge of the next card is visible. Swipe by hand only, no automatic movement, small dots under the cards, 5 banners at most. Samples:
   - «كومبو السهرة» 265 ج.م, old price 295 ج.م
   - «بيتزا تونة» with a «خصم 20%» badge, «يبدأ من 120 ج.م», old price 150 ج.م
   - «فطير حلو فور سيزون» with a «جديد» badge, 180 ج.م
   With one banner: full width, no dots. With no banners the block disappears and the categories move up.
   The red banner button is the only red filled button on the page.
4. Categories: title «الأقسام» and a grid of 4 columns and 2 rows of photo tiles, with no side scrolling. Each tile is a photo with the category name under it. Order: الوجبات, بيتزا, فطير, فطير حلو, صاروخ, كريب, باستا, then a last tile «كل القائمة» with a menu icon on a muted surface instead of a photo. A category that is sold out today is faded with «نفد اليوم». No «عرض الكل» link.
5. «الأكثر طلبا»: one row that scrolls sideways, cards 156 px wide with a square photo, the name, and the price or «يبدأ من» (old price struck when discounted). The + sits on the photo corner, same as the Menu. An item with sizes opens its page (aria label «اختيار حجم بيتزا ميكس لحوم»). A fixed price item is added directly, then the + becomes the − 1 + stepper (aria label «إضافة صاروخ فراخ»). Badge only for «خصم 15%» or «جديد», never «الأكثر طلبا». No heart. No «عرض الكل». Samples: بيتزا ميكس لحوم «يبدأ من 170 ج.م», فطير ميكس جبن «خصم 15%» «يبدأ من 170 ج.م» old 200, صاروخ فراخ 120 ج.م, كريب بانيه 90 ج.م.
6. «الوجبات»: one row that scrolls sideways with the meal card of screen 11 «القائمة» (280 px wide), its photo area filled by one photo of the whole meal. Badge «توفير 20 ج.م», name, components joined with «و», price and old price. The + opens the meal page (aria label «اختيار مكونات وجبة الفرد»). Samples: وجبة الفرد 160 ج.م old 180, كومبو السهرة 265 ج.م old 295.
7. «العروض» with a «عرض الكل» link that opens screen 14: one row that scrolls sideways with the tickets of screen 14 «العروض» (M4-14-Offers), about 300 px wide, 5 at most, nearest end date first, no sold-out items. Each ticket keeps its own end label. Samples: HIKA20 «ينتهي غدا», كريب فراخ «خصم 10%» «ينتهي خلال يومين», FETEER15. No countdown timer and no meal card in this block.

Remove from the page: «جديدنا», the big loyalty card, the round category circles, the «عرض القائمة كاملة» button (the «كل القائمة» tile replaces it), and the snackbar «تمت الإضافة إلى السلة» (the item flies to the cart tab and the badge pulses, nothing else).

Later version: one separate full page frame «M3-08-Later» for features that come after version 1. Same page plus:
   - The active order card (current design and current states) between the alert strip and the banners
   - A slim points line at the bottom of the red header: «340 نقطة تساوي 17 ج.م» with the level chip «برونزي» and an arrow, one line, opens the wallet. New account: «تبدأ نقاطك مع أول طلب». Guest: no line
   - «طلبك السابق» directly under the banners, compact: small photos, item names joined with «و», date and total on one line, and an outlined button «إعادة الطلب»
   Use this version for all the Order and Reorder variants and for M3-08-New.

Variants, version 1: main, full page, guest (greeting «أهلا بك», no dot on the bell), closed, lastcall, busy, scrolled, categoryout (كريب sold out), one banner, blockfail (no banners), added (stepper on صاروخ فراخ and the cart badge pulse), refresh, skeleton (same shape as the new page, red header already visible), offlineempty and error (red header kept, same content as the Menu states: «لا يوجد اتصال بالإنترنت» «ستظهر القائمة عند عودة الاتصال», and «تعذر تحميل القائمة» «نعمل على حل المشكلة», with «إعادة المحاولة»), font 130% (tile names and banner text must not be cut). No offline banner variant.

M3-08-Blocks: update it to the new blocks: banners (3, one, item with no photo), category tiles (normal, sold out, «كل القائمة»), points line (bronze, silver, gold, new account), active order states.

Copy rule: no tashkeel and no punctuation in any Arabic text (no ، . ؟ ! : · ( ) « » + =), including aria labels and the order, reorder and permission texts that stay. For example «جار تحضير طلبك», «الدفع قيد المراجعة», «حواوشي نفد اليوم». Exceptions: ج.م, numbers, percentages, times, dates and code names in Latin letters. The + and − icons on buttons are fine.
```

### Result · M3-08 full redesign (pulled 2026-12-17, version `1797467700-0cbe`, sha256 checked, uncommitted)

H8-H12 approved by the user (2026-12-17). Checked by rendering the 26 variants of `M3-08-Home` from its source (Edge, fonts and photos loaded), plus `M3-08-Blocks`.

- Files: 24 `M3-08-*` pages changed · new `M3-08-CategoryOut` `M3-08-Later` `M3-08-OneBanner` · `M3-00-States` updated. **Not pulled:** `M4-11-Menu` (its meal card is still the 3:2 photo + «اطلبها» drift, refused on 2026-12-14)
- ✓ red header, shrinks to the search pill · alert strip · 3 banners with a peek, by hand only, one banner, no banners · 4 × 2 tiles, sold out tile · item cards with the P2 `+` · tickets by end date · one page for the later epics · skeleton, offline empty, error, refresh · font 130 fits in the header, banners, tiles and cards
- ✓ copy clean (no tashkeel, no punctuation, aria labels too)

| # | Finding | Fix |
|---|---|---|
| X1 | User: remove «مفتوح الآن حتى 3:00 ص» from the header, or put something else | my pick: when open, a plain line «توصيل مجاني للطلبات من 300 ج.م» (value from `AppConfig`, already in the app), no line when the offer is off · the chip shows only when closed. Rendered: one line at 100 %, two at 130 % |
| X2 | Banner 1: the old price runs over the pizza, and the fade washes out the fries | old price on its own line, the photo stays inside the end half, the fade ends before the food |
| X3 | Meal card is not the Menu card: photo 187 high that crops the meal, `+` next to the price. The built Menu card has a 132 photo and the `+` on it | my pick: the built Menu card on both screens |
| X4 | «اطلب الآن» and «استخدام» are drawn in a system font | app font (design file only, the code uses the theme) |
| X5 | Tickets do not grow at font 130 | scale them, and check a 300 wide ticket in the code |

For E8, no change now: the «receipt rejected» card puts a second red filled button above the banner button · «طلبك مجدول في 1:00 ص» breaks before «ص».

### Claude Design prompt · M3-08 fixes

```
Small fixes on screen 8 «الرئيسية» (M3-08-Home), its variants and M3-08-Blocks. Keep everything else exactly as it is.

1. Header: remove «مفتوح الآن حتى 3:00 ص». When the restaurant is open, the line under the greeting is «توصيل مجاني للطلبات من 300 ج.م» as plain white text, 13 px, no chip and no dot. Add one variant «nooffer» where this line is absent and the greeting is centered vertically with the logo. The chip «مغلق الآن نفتح 11:00 ص» shows only in the closed variant, as it is now.
2. Banners: the old price goes on its own line under the price, in all banners. Keep the photo inside the left half of the card and end the gradient before the food starts, so no text sits on the food and no part of the food looks faded.
3. Meal card in «الوجبات»: photo area 280 × 132 px with the whole meal visible and not cropped, the «توفير» badge in the top left corner of the photo, the + circle in the bottom left corner of the photo (not next to the price), then the name, the components and the price with the old price. Use this same card in the «الوجبات» row of screen 11 «القائمة» (M4-11-Menu) in place of the card with «اطلبها». Change nothing else in screen 11.
4. The button texts «اطلب الآن» and «استخدام» must use the app font (Readex Pro), they fall back to a system font now.
5. Font 130% variant: the text inside the offer tickets must grow too, with nothing cut.

Copy rule: no tashkeel and no punctuation in any Arabic text, including aria labels. Exceptions: ج.م, numbers, percentages, times, dates and code names in Latin letters.
```

### Result · M3-08 fixes (pulled 2026-12-17, version `1797468666-aa68`, sha256 checked, uncommitted)

X1 and X3 approved by the user. Pulled: `M3-08-Home` `-Blocks` `-Font130` `-Full` `-Later` · new `M3-08-NoOffer` · `M4-11-Menu` (its only change is the meal card, the old «اطلبها» drift is gone). Rendered again, the side rows on their next cards too, at 100 % and 130 %.

- ✓ X1 free delivery line, `nooffer` = greeting alone, closed chip only when closed · ✓ X2 old price on its own line, food clear of the text and the fade · ✓ X3 one meal card on Home and Menu · ✓ X4 app font · ✓ X5 tickets grow at 130 %, nothing cut · copy clean
- → **M3-08 design review done**

Notes for plan 08:
- **Meal card:** reuse the built `MealCard` (user). The design draws slightly bigger text (name 17, price 20, badge 13) than the built one, the built sizes stay
- **Item card:** Home 156 with a full photo, a badge and the old price. The built `BestSellerCard` is 132 with an inset photo and neither of them
- **Tickets:** the built ones take the full width, Home needs about 300 → check 130 % on a device. On Home «إضافة» on a ticket can fly to the cart tab (it is visible here, unlike on the Offers page)
- **Data:** `banners` collection + rules + seed (H8) · `openingHours.lastOrder` (H11, also changes the Menu `ClosedBanner`) · `kitchenBusy` + config re-read (H12) · the customer name from `users/{uid}` (H10) · free delivery line from `freeDeliveryMinOrder`
- **Hidden in code:** bell (E11) · active order, previous order (E8) · points line (E9)
- **Removed:** the temporary dev «العروض» button on the Home placeholder
- **Release:** Home does not go to customers before the real photos (N6)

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

## M3-08 Home v1.1 (user, 2026-12-18)

Seen on the device run of 08-18: the page is short and has too few products, the points have no place, and the
«كل القائمة» icon (the pizza slice of the bottom nav) does not say «menu».

| # | Topic | Decision |
|---|---|---|
| V1 | Points | a card under the banners: the short Home version of the loyalty card already in `M1-Loyalty` (guest, first time, bronze, silver, gold, balance under the minimum). It replaces the slim points line of `M3-08-Later`. Until E9 there are no points: every signed-in customer sees «first time», a guest sees the guest card |
| V2 | More products | a «جديدنا» row (items with `isNew`), after «الوجبات». No row per category, no favorites row, no rows picked by the restaurant |
| V3 | Offers | stay the last block |
| V4 | Banners | campaigns only: a new item, a discount for a limited time, the meal of the week, a code, an occasion. Not the best sellers (they have their row). The «الوجبات» row stays. No design change: a rule for whoever adds the banners |
| V5 | «جديد» badge | blue (`infoBg` / `infoFg`) as `M3-08` and `M4-11` draw it, everywhere it shows. `M1-Feedback` still says neutral → updated in the prompt |
| V6 | Menu icon | a new icon in the set in place of the pizza slice, in the bottom nav and on the «كل القائمة» tile. an open menu (folded card with a few text lines) · confirmed by the user |
| V7 | Orientation | portrait only (code, no design) |

Order of the blocks: header → alert → banners → points card → «الأقسام» → «الأكثر طلبا» → «الوجبات» → «جديدنا» → «العروض».

### Claude Design prompt · M3-08 v1.1

```
Update screen 8 «الرئيسية» (M3-08-Home), all its variants, M3-08-Blocks, M3-08-Later and M3-08-New. Also update M1-Icons, M1-Navigation and M1-Feedback as written below. Do not change any other screen. Keep everything else on these pages as it is now.

1. Points card. Put the short Home version of the loyalty card from M1-Loyalty («النسخة المختصرة الرئيسية») on Home, directly under the banners and above «الأقسام», with 16 px side margins. Keep its look and its variants: guest («مع الحساب يمنحك كل طلب نقاطا تتحول إلى رصيد» with the secondary button «إنشاء حساب»), first time («0 نقطة» «تبدأ نقاطك مع أول طلب»), bronze, silver, gold, and balance under the minimum. The whole card opens the wallet; the guest button opens the sign in screen. With no banners the card moves up under the alert strip.
   - The main frame shows the bronze card («340 نقطة تساوي 17 ج.م», «باقي 5,000 ج.م للمستوى الفضي»). The guest variant shows the guest card. M3-08-New shows the first time card.
   - Remove the slim points line from the bottom of the red header in M3-08-Later and in M3-08-Blocks: the card replaces it. Show the card variants in M3-08-Blocks instead.
   - The skeleton gets a card shaped block in the same place.

2. «جديدنا» row: a new block after «الوجبات» and before «العروض», title «جديدنا», no «عرض الكل». Same row and same 156 px item cards as «الأكثر طلبا» (photo, + on the photo corner, price or «يبدأ من»). In this row the cards do not show the «جديد» badge, since the title says it already; a discount badge still shows. No sold out items. With no new items the block disappears. Samples: فطير حلو فور سيزون 180 ج.م, بيتزا ميكس فراخ «يبدأ من 150 ج.م», بيتزا فور سيزون «يبدأ من 210 ج.م», كريب استريبس 120 ج.م.

3. Order of the blocks on the main frame: header, alert strip, banners, points card, «الأقسام», «الأكثر طلبا», «الوجبات», «جديدنا», «العروض». «العروض» stays the last block.

4. «جديد» badge: light blue background #E8F0FE with blue text #1A5FD0 everywhere it shows, as M3-08 and M4-11 already draw it. Update M1-Feedback to match (it shows «جديد» in the neutral color now), with a note that the blue «جديد» is the one exception to «blue means waiting».

5. Menu icon: add a new icon «قائمة» to M1-Icons in the same style as the set (24 px grid, 1.75 stroke, round caps, outline and fill versions): an open menu card, a folded card with a few short text lines, that reads as «the restaurant menu». It replaces the pizza slice in the bottom navigation tab «القائمة» (M1-Navigation, both states) and on the «كل القائمة» tile on Home. Show both places.

Copy rule: no tashkeel and no punctuation in any Arabic text (no ، . ؟ ! : · ( ) « » + =), including aria labels. Exceptions: ج.م, numbers, percentages, times, dates and code names in Latin letters. Fix the M1-Loyalty texts you reuse to follow it («تبقى» without shadda, «نقاطا» without tanween, no commas).
```


## M3-08 Home v1.2 (user, 2026-12-18)

Seen on the device run of 08-18 (after v1.1).

| # | Topic | Decision |
|---|---|---|
| W1 | Opening a category from Home | the Menu opens straight on the category, the customer never sees the top of the Menu or the scroll. Behavior only, no design (task 26) |
| W2 | Banner height | the banners take too much of the page (about 225 high on the phone). The old price moves next to the new one on the same line, the price is one step smaller, the «اطلب الآن» pill stays → about 165 high (task 28, after the design) |
| W3 | Row title | «جديدنا» → «جديد» (task 27; also in the prompt so the design stays the same as the app) |
| W4 | Banners built before the design (user, 2026-12-18) | the design was not made yet, the user asked to build 28 from W2. Seen on the phone: a card with a badge, «يبدأ من», price and pill was still about 195 high → the badge moves to the top corner of the photo (user's pick). The old price stays on the price's line: the price shrinks down to 80 % to make room, under that (a large font) the old price goes under it (user's pick). «يبدأ من» stays on its own line above the price. Result on the phone: about 165 high. The prompt below was updated to match the app |

### Claude Design prompt · M3-08 v1.2

```
Update the banners on screen 8 «الرئيسية» (M3-08-Home), all its variants, M3-08-Blocks and M3-08-Font130. Do not change any other screen or any other block. Keep everything else on these pages as it is now.

1. Shorter banners. The banner cards take too much of the page. Make every banner card about 165 px high (today about 225), all cards in the row still the same height:
   - Put the struck old price on the same line as the new price, after it (to its left in RTL), baseline aligned, in the same small grey struck style as now.
   - Make the new price one step smaller than now (it stays the biggest text on the card, green). When the line is a little short, the price shrinks (down to 80 %) so the old price keeps its place; only with a large font the old price goes under it.
   - «يبدأ من» stays on its own small line above the price.
   - Move the badge («خصم 20%», «جديد») from above the title to the top corner of the photo (top left in RTL, 12 px in).
   - Keep the title (at most 2 lines), the «اطلب الآن» pill, the photo in the end half and the fade as they are. Tighten the space between them so the card fits the new height.
   - When the text cannot fit (a 2 line title, or the 130 % font page), the card grows taller instead of cutting the text. Show this on M3-08-Font130.
   Show the cards with: كومبو السهرة 265 ج.م with old 295 ج.م · بيتزا تونة «يبدأ من 120 ج.م» with old 150 ج.م · فطير حلو فور سيزون 180 ج.م with no old price.

2. Rename the row title «جديدنا» to «جديد». Nothing else in that row changes.

Copy rule: no tashkeel and no punctuation in any Arabic text (no ، . ؟ ! : · ( ) « » + =), including aria labels. Exceptions: ج.م, numbers, percentages, times, dates and code names in Latin letters.
```
