# Address / 03 — Cart delivery

_Status: **approved** · 2026-12-19 · P1, P2 = (a), P3 texts · assumptions K1-K22 confirmed (user)._

- **Goal:** the customer picks the delivery area from the cart and sees its fee, its minimum order and what happens when
  the area closes or its fee changes.
- **Branch:** `feat/cart-delivery` (from `develop`)
- **API:** none new. `previewCart` with `areaId` · live `delivery_areas` (both in the app since 02)
- **Design:** `M2-07A-Area*` (7) · `M5-15-Cart`: `noarea`, `location`, `areaclosed`, `minorder`, `free`, `outrange`,
  `outrangesum`, `feechanged`
- **Out of scope:** address form (04) · «التوصيل إلى» sheet and my addresses (05): until then the row always opens the areas ·
  real checkout, real pickup, minimum order on pickup, cash only (E7) · areas in About (E10) · any `functions/` or Rules
  change · new packages (none needed)
- **Decision points for the user:** resolved (P1-P3)
- **Starts after:** E5 and `address/02` are merged

## Decisions (user, 2026-12-19: P1, P2 = (a), P3 texts as listed)

- **P1 The current area in the list.** The customer taps «تغيير» with [منطقة ج] already chosen. The design marks no row.
  (a) its name in the app's red with the check icon next to it, nothing else changes · (b) no mark, as drawn.
  **My pick: (a)**: the customer sees what is chosen now, and screen readers need it anyway
- **P2 The fee row of the bill with no connection.** An area is chosen, then the cart changes offline: only the items total is
  known (cart/02 D4). Today the row says «تحدد بعد اختيار المنطقة», which is wrong once an area is chosen.
  (a) «تحدد عند عودة الاتصال» · (b) the saved fee of the area, added to the total: it can be wrong, free delivery is not
  known offline. **My pick: (a)**
- **P3 Texts the design does not have.** **My pick:**

  | Case | Text |
  |---|---|
  | the place is chosen but cannot be saved on the phone (02 H18), snackbar | «تم اختيار المنطقة لكن تعذر حفظها على الهاتف» |
  | «منطقتك غير موجودة» with no restaurant phone in the config | «يمكن الاستلام من الفرع وستبقى السلة كما هي» |

## Assumptions (user confirmed, 2026-12-19)

**Areas sheet (7A)**
- K1 Alphabetical order inside each part, as the name is written (أ إ آ count as ا). A part with no areas has no title
- K2 Search shows from 8 areas up, closed ones counted. Same matching as the Menu search: any part of the name, every
  word, any order, أ = ا, ة = ه
- K3 The core sheet and search field as built: close button, gray pill field. The design draws neither. The sheet keeps one
  height while the list gets shorter, and the keyboard never covers the list
- K4 «الحد الأدنى» is not shown for an area whose minimum is 0. A by phone area shows no time, as drawn
- K5 A closed area cannot be tapped. It is faded, and it keeps its place in the list
- K6 A tap on an area closes the sheet at once. A tap on the current one only closes it
- K7 The list follows live changes while it is open. No areas at all on the server = «تعذر تحميل المناطق»
- K8 «منطقتي غير موجودة» opens a second sheet. «الرجوع إلى المناطق» opens the list again, with an empty search
- K9 «الاتصال بالمطعم» closes the sheet, then opens the dialer, so a failure can say «تعذر فتح الاتصال» on the cart. No phone in
  the config → no button (F5 of the review)
- K10 «استلام من الفرع» closes the sheet and opens the temporary `/checkout`, marked as pickup for E7 (breakdown D3). It does
  not wait for the bill, and the chosen place stays as it was

**Cart row**
- K11 A tap anywhere on the row does the same as its button. One action for screen readers
- K12 Title: the address name («التوصيل إلى البيت») with the area under it, or the area name for an area only. The address list
  has not arrived yet → the area name
- K13 The fee in the row is the live fee of the area, also when delivery is free (as drawn). The bill has the final word
- K14 The area's data has not arrived, or failed → the title and the fee are gray bars, and the button still opens the
  sheet, which has the retry. An area removed by the admin looks like no choice (02 H17)
- K15 The row and the closed alert follow the live area. They come after the price alerts and before «أصنافك»

**Bill and footer**
- K16 Choosing an area, or a change of its fee, minimum or state by the admin, prices the cart again at once, with the
  skeleton: never an old fee next to a new area. A cart that was not opened or changed yet is not priced
- K17 The cart is not priced before the stored place is read from the phone, a matter of milliseconds
- K18 Below the minimum the button is disabled, with the strip as the only reason. While a change is priced the button keeps
  its last state. Minimum first, then free delivery (R2)
- K19 A tap on «إتمام الطلب» that waits for the bill does nothing when the answer is below the minimum: the strip says why
- K20 «مجانا» with the old fee struck when an area is chosen. Before an area, «مجانا» alone, as today. Never for a by phone area

**Fee snackbar**
- K21 It compares the new bill with the last full one (A6). Not shown when the new delivery is free, by phone or closed, nor
  when there was no fee before
- K22 A fee that changed while the customer was on another page is said when the cart opens. Changed and changed back → nothing

## Texts (ARB, `app_ar.arb` + `app_en.arb` + `flutter gen-l10n` in the task that uses them)

**Areas:** `areasTitle` إلى أين التوصيل · `areasSubtitle` لحساب رسوم التوصيل (also the second line of the empty row) ·
`areasSearch` البحث باسم المنطقة · `areasLabel` المناطق · `areasLoading` جار تحميل المناطق · `areasCity` داخل المدينة · `areasVillages`
القرى · `areaMinOrder` «الحد الأدنى 100 ج.م» · `areaMinutes` «45 دقيقة» (plural: «دقيقة واحدة», «دقيقتان», 3-10 «دقائق») ·
`areaFeeByPhone` يحددها المطعم · `areaClosed` التوصيل غير متاح الآن · `areasNotListed` منطقتي غير موجودة · `areasNoResults` لا توجد منطقة
بهذا الاسم · `areasNoResultsMessage` قد يكون الاسم مكتوبا بطريقة أخرى أو المنطقة غير مضافة بعد · `areasOfflineMessage` ستظهر المناطق عند
عودة الاتصال · `areasLoadFailed` تعذر تحميل المناطق · `areasLoadFailedMessage` يمكن المحاولة مرة أخرى بعد لحظات · `areaNotFoundTitle` منطقتك
غير موجودة في القائمة · `areaNotFoundMessage` يمكن الاتصال بالمطعم أو الاستلام من الفرع وستبقى السلة كما هي · `areaNotFoundMessageNoPhone`
(P3) · `areaPickup` استلام من الفرع · `areasBack` الرجوع إلى المناطق
**Cart:** `cartPlaceChoose` اختيار منطقة التوصيل · `cartPlacePick` اختيار · `cartPlaceChange` تغيير · `cartPlaceTo` «التوصيل إلى البيت» ·
`addressHome` البيت · `addressWork` العمل · `cartPlaceFee` «رسوم التوصيل 25 ج.م» · `cartPlaceFeeByPhone` رسوم التوصيل يحددها المطعم عند
التواصل · `cartDeliveryFeeByPhone` يحددها المطعم عند التواصل · `cartDeliveryFeeOffline` (P2) · `cartMinOrderLeft` «تبقى 20 ج.م للحد الأدنى
للتوصيل» · `cartAreaClosed` «توقف التوصيل إلى [منطقة ج] الآن» · `cartAreaClosedMessage` يمكن اختيار منطقة أخرى أو الاستلام من الفرع ·
`cartAreaChange` تغيير المنطقة · `cartFeeChanged` «تغيرت رسوم التوصيل إلى 35 ج.م» · `placeSaveFailed` (P3)
Reused: `offlineTitle`, `retry`, `cartDeliveryFeeLater`, `cartDeliveryFree`, `maintenanceCall`, `callOpenFailed`.

## Shape

```
AreaSection             group · areas                                        (address domain)
AreasState              status: ViewStatus · sections · query · showSearch
sealed AreaPickResult   AreaPicked(areaId) · AreaCallChosen · AreaPickupChosen   (null = closed)
FooterStrip             + MinOrderLeft(left, progress)                        (cart domain)
CartPageEvent           + CartPageAreaChanged(uid, areaId) [pricing] · CartFeeChangeSeen
CartPageState           + belowMinOrder · feeChange: ({int from, int to})?
CartAnswer              + delivery: CartDelivery?
```

The cart's domain, data and blocs never import `address` (02): they get an `areaId`. Only the cart **page, its widgets
and one listener** read `DeliveryPlaceBloc`. `address` never imports `cart`.

---

## 01 — Areas in order, and search

- **Layer:** domain (address, core)
- **Goal:** the two parts of the list, sorted and filtered (K1, K2).
- **Touch:** move `lib/features/menu/domain/utils/search_text.dart` → `lib/core/utils/search_text.dart` and its test
  (second user; only the imports change in the 7 menu files and 5 tests that use it) · create
  `lib/features/address/domain/utils/area_sections.dart`: `List<AreaSection> areaSections(List<DeliveryArea> areas,
  {String query = ''})` · `bool showsAreaSearch(List<DeliveryArea> areas)` (`minAreasForSearch = 8`) · create its test
- **Do NOT touch:** the search rules, `search_menu.dart` beyond its import
- **Done when:** tests: city before villages · sorted inside each part, أ with ا, same name → by id · the input list is not
  changed · empty part → no section · query in both parts, part of a word, two words in any order, «ه» finds «ة» · blank query
  → all · no match → empty · 7 and 8 areas, closed ones counted · all menu tests pass with imports changed only · analyze
  clean · tests pass · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — Minimum order in the bill

- **Layer:** domain (cart)
- **Goal:** the strip and the rule that stops the checkout (K18).
- **Touch:** `lib/features/cart/domain/entities/cart_preview.dart` (`MinOrderLeft`; `footerStrip`: a minimum not reached
  first, from a priced or a by phone area, then free delivery as today) · `cart_footer.dart` (draws the new strip: `info`
  icon, `primary` bar, so the `switch` compiles) · ARB (`cartMinOrderLeft`) · their tests
- **Do NOT touch:** the parser, the button, other fields
- **Done when:** tests: 80 of 100 → left 20, progress 0.8 · reached → the free delivery strip · both not reached → the minimum ·
  minimum not reached but free delivery reached → the minimum · by phone below its minimum → left; reached → no strip ·
  closed, missing, no area → as today · minimum 0 → never · footer: text and bar, 130 % font at 360 wide · analyze clean ·
  tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — `CartPageBloc`: price with the area

- **Layer:** presentation (bloc)
- **Goal:** every pricing carries the area of the account (K16, K17).
- **Touch:** `lib/features/cart/presentation/bloc/cart_page_{bloc,event}.dart`: `CartPageAreaChanged({uid, areaId})`, one more
  `CartPricingEvent` in the same restartable handler · the request gets `areaId` (the `null` line of 02 goes) · the bloc
  remembers the last area **with its uid** and uses it only for that account · `cart_page_bloc_test.dart`
- **Do NOT touch:** the checkout tap, the balance, `cart_bloc.dart`
- **Done when:** tests: area before the cart opens → kept, no call; then open → one call with it · cart opened or changed before
  the area is known → skeleton, no call; the area comes → one call · area `null` is an answer too, it ends the wait ·
  another area → skeleton at once, one call, no debounce · the same area again (its data changed) → skeleton and one call,
  also when `ready` · while a change waits its 400 ms → one call, with both · idle → nothing priced · empty cart → no call ·
  area of another uid → not used; that account comes after it → used · account change → the old area is forgotten ·
  offline → the last bill of this area, else the items total · a pending checkout tap is dropped · the E5 tests pass with
  an area event added to their setup only · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — `CartPageBloc`: minimum order and fee change

- **Layer:** presentation (bloc)
- **Goal:** no checkout below the minimum, and a notice when the fee changes (K18, K19, K21, K22).
- **Touch:** `lib/features/cart/presentation/bloc/cart_page_{bloc,event,state}.dart`: `belowMinOrder` (the strip is
  `MinOrderLeft`) · `CartAnswer.delivery` · `feeChange`, in `props`, set when a new full bill has a priced, not free fee that
  differs from the one of the last answer, kept until `CartFeeChangeSeen` · `cart_page_bloc_test.dart`
- **Do NOT touch:** the pricing handlers' behavior (the tests of 03 pass unchanged)
- **Done when:** tests: tap below the minimum → nothing · tap while pricing, answer below → no outcome, not pending · answer above
  → `open` · below in a saved bill offline → nothing · fee 25 → 35, other area or the same one → `(25, 35)` · same fee →
  null · first area → null · from by phone, closed, missing → null · to by phone, closed, free → null · free 25 → paid 35 →
  set · 25 → 35 → 25 before it is seen → null · 25 → 35 → 40 → `(25, 40)` · seen → null, the same bill again → still null · saved
  bill 25 on open, server says 35 → set · another account → null · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — Core sheet with a field

- **Layer:** presentation (core)
- **Goal:** a sheet that holds a search field over a scrolling list (K3). Closes the known issue of `showHikaBottomSheet`
  (keyboard, 90 % cap read once).
- **Touch:** `lib/core/widgets/hika_bottom_sheet.dart`: optional `header` (fixed between the title and the scroll) ·
  `fillHeight`, default `false` (always at the cap) · bottom padding from `viewInsets`, and the cap read in the sheet's own
  build · `test/core/widgets/hika_bottom_sheet_test.dart`
- **Do NOT touch:** the look; the callers (splash, session lost, meal swap, cart details) and their tests stay as they are
- **Done when:** tests: header stays while the body scrolls · `fillHeight` → same height with 1 and with 30 rows · keyboard open →
  the last row can be reached, title and header on the screen · keyboard closed → back · rotation → the new cap · no new
  argument → as today, the existing tests unchanged · 360 × 640 with the keyboard and 130 % font, no overflow · analyze
  clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 06 — `AreasBloc`

- **Layer:** presentation (bloc)
- **Goal:** the state of the areas sheet (K7).
- **Touch:** create `lib/features/address/presentation/bloc/areas_{bloc,event,state}.dart`: `AreasStarted` (watches) ·
  `AreasQueryChanged(query)` · `AreasRetried` (loading, then `StartAreasSync`) · create its test
- **Do NOT touch:** `DeliveryPlaceBloc`, the repository
- **Done when:** tests: loading → the sections · query → filtered, cleared → all · no match → `success` with no sections · live
  change keeps the query · `NetworkFailure` with nothing → `offlineEmpty` · other failure → `error` · empty list → `error` · a failure
  after good data keeps it · retry → loading, then the answer; the same failure again is a new state · `showSearch` from all
  areas, not from the filtered ones · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 07 — Areas sheet

- **Layer:** presentation
- **Goal:** 7A: `base`, `closed`, `loading`, `noresults`, `offline`, `error` (P1, K1-K7).
- **Touch:** create under `lib/features/address/presentation/widgets/`: `area_row.dart` · `areas_list.dart` (sections, the
  state blocks, «منطقتي غير موجودة») · `areas_skeleton.dart` · ARB (areas) · tests mirrored
- **Do NOT touch:** core widgets
- **Done when:** tests: each variant · row: name, minimum, fee, time · minimum 0 → no line · by phone → «يحددها المطعم», no time ·
  closed → faded, «التوصيل غير متاح الآن», no fee, a tap does nothing · current row as P1 · a tap gives the area id once ·
  minutes 1, 2, 5, 45 · fewer than 8 areas → no search field · «منطقتي غير موجودة» in the list and under no results, not in
  loading, offline or error · each row is one node for screen readers, with selected and disabled, the titles are headers ·
  long name and 130 % font at 360 wide, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 08 — Area picker

- **Layer:** presentation
- **Goal:** one call that opens 7A, handles `notfound`, and returns what was chosen (K6, K8-K10). 04 uses it too.
- **Touch:** create `lib/features/address/presentation/area_picker.dart`: `Future<AreaPickResult?> showAreaPicker(BuildContext
  context, {required AreasBloc bloc, String? currentAreaId, String? restaurantPhone, bool offersPickup = true})` (clears
  the query on open) · create `widgets/area_not_found_sheet.dart` · create `lib/core/launcher/dial_phone.dart`:
  `Future<void> dialPhone(BuildContext context, UrlLauncherService launcher, String phone)` (moved out of
  `maintenance_page.dart`, which uses it) · ARB · tests mirrored
- **Do NOT touch:** `UrlLauncherService`; the maintenance page tests pass unchanged
- **Done when:** tests: pick → `AreaPicked`, one pop · closed by the button, swipe, tap outside, back → `null` · «منطقتي غير موجودة» →
  the second sheet · «الرجوع إلى المناطق» → the list, all areas, empty field · call and pickup → their result · no phone → no
  call button, the P3 text · `offersPickup: false` → no pickup button · opened again → an empty search · `dialPhone` failure →
  «تعذر فتح الاتصال» · 130 % font at 360 wide, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 09 — Cart row and closed alert

- **Layer:** presentation
- **Goal:** where the order goes, in every state (K11-K15).
- **Touch:** create under `lib/features/cart/presentation/widgets/`: `cart_place_row.dart` (takes `DeliveryPlaceState` and
  `onTap`) · `cart_area_closed_alert.dart` (`InlineAlert` warning) · ARB (cart) · tests mirrored
- **Do NOT touch:** `InlineAlert`, `DeliveryPlaceBloc`
- **Done when:** tests: no place → «اختيار منطقة التوصيل», «لحساب رسوم التوصيل», «اختيار» · area → name, fee, «تغيير» · by phone · home, work and
  a typed name → the address name, the area and the fee as two texts · address not here yet → the area name · pending →
  bars, the button works · missing and closed → as no place · alert only when the live area is closed, with its name · a tap
  on the card or on the button → `onTap` once · one action for screen readers, with the whole text · long names and 130 %
  font at 360 wide, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 10 — Fee row and button

- **Layer:** presentation
- **Goal:** the bill says the fee of the area, the button respects the minimum (P2, K18, K20).
- **Touch:** `lib/features/cart/presentation/widgets/cart_bill_card.dart` (the fee row from `preview.delivery`; `hasArea` for a
  `LocalBill`) · `cart_footer.dart` (`belowMinOrder`: disabled, no text under it) · ARB · their tests
- **Do NOT touch:** `HikaButton`, the other rows, `cart_bill_skeleton.dart`
- **Done when:** tests: 25 → «25 ج.م», total 403 · free → 25 struck + «مجانا», spoken with «بدلا من» · free before an area → «مجانا»
  alone · free delivery reached but a by phone area → «يحددها المطعم عند التواصل», total with no fee · closed, missing → «تحدد بعد
  اختيار المنطقة» · below the minimum and free reached → still «مجانا» in the row · `LocalBill` with an area → P2, without →
  as today · button: below → disabled with its total, no reason text; nothing to order → its reason as today · 130 % font
  at 360 wide, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 11 — Area listener

- **Layer:** wiring
- **Goal:** the pricing follows the place from app start, on every page (K16, K17, P3).
- **Touch:** create `lib/features/cart/presentation/cart_area_listener.dart` (next to `CartAccountListener`; sends
  `CartPageAreaChanged` when the place is first ready, its area id changes, or the fee, minimum or open state of its live
  area changes, or the area goes missing or comes back) · `lib/app.dart` · `lib/core/router/shell_page.dart` (snackbar of
  `DeliveryPlaceSaveFailedNotice`, as the cart notices) · ARB · create `cart_area_listener_test.dart`, `shell_page_test.dart`
- **Do NOT touch:** `PlaceAccountListener`, `CartAccountListener`, the other notices
- **Done when:** tests: not ready → nothing · ready with no place → one event with `null` · stored area, then its live data →
  one event, not two · fee, minimum, closed, open again, removed → one event each · name or time changed → nothing · address
  chosen with the same area → nothing · address whose area changed → one · another account → its own, with its uid · notice
  → snackbar, twice → twice · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 12 — In the cart page

- **Layer:** presentation + wiring
- **Goal:** all of it on the real cart.
- **Touch:** `lib/features/cart/presentation/pages/cart_page.dart` (alert and row over «أصنافك» · opens the picker: area →
  `DeliveryPlaceChosen(AreaPlace)`, call → `dialPhone`, pickup → `/checkout` · `belowMinOrder`, `hasArea` · fee snackbar while
  visible, then `CartFeeChangeSeen`) · `lib/core/router/app_router.dart` (cart route: `AreasBloc`, the launcher · `/checkout`
  documents `?method=pickup`) · `app_routes.dart` · `lib/core/di/injection.dart` (`AreasBloc`, `registerFactory`) ·
  `cart_page_test.dart`, `app_router_test.dart`, `injection_test.dart`
- **Do NOT touch:** `CartPageBloc`, `DeliveryPlaceBloc`, the widgets of 07-10 (a bug found → its own commit, say so in `Result:`)
- **Done when:** tests: each cart variant of the design · order: price error, price alert, area closed, row, «أصنافك» · not in the
  empty cart · row and alert open the picker with the current area · pick → row at once, skeleton, then the new bill · pick
  the current one → no pricing · pickup → `/checkout?method=pickup`, place kept · fee change visible → one snackbar; hidden →
  when the cart opens, once · page left with the sheet open → no error · with the real router: pick an area, go to Menu and back
  → still there, one preview per visit · guest flow as today · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 13 — Phone run

- **Layer:** check
- **Goal:** the delivery part on a real phone against `hika-dev`.
- **Before it:** the restaurant phone (from the user) is written in `config/app` on `hika-dev`
- **Steps (check list for the user):** cart with no area → «اختيار» → the two parts, search «قرية», a name that is not there → «منطقتي غير
  موجودة» → call opens the dialer, pickup opens the temporary page, back to the areas → منطقة ج → row, fee and total change · «تغيير» → the
  current one is marked · قرية د → «يحددها المطعم عند التواصل», no fee in the total · a small cart → the minimum strip and a disabled button, +
  until it opens · a big cart → fee struck, «مجانا» · منطقة أ after منطقة ج → the snackbar with the new fee · Claude changes the fee on
  `hika-dev`, with the cart open and from another page → snackbar · Claude closes the area → alert, «تغيير المنطقة»; opens it → the fee
  comes back; then Claude puts all of it back · close the app and open it → the same area · airplane mode: change the area, change a
  quantity, «إتمام الطلب» · biggest font
- **Do NOT touch:** prod
- **Done when:** the user says «تمام»
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 02 → … → 12 → `@code-reviewer` opus → PR → 13 (phone run) → «تمام» → merge. No `hika-dev` deploy (no backend
change). 13 tasks (breakdown said 12).

**Needed from the user before 13:** the restaurant phone. The real areas list is not needed here, the 8 test areas are enough.

**For 04:** `showAreaPicker(offersPickup: false)` for the area field · `addressHome`, `addressWork` · the core sheet and fields
over the keyboard.
**For 05:** the row and the alert open «التوصيل إلى» when there are saved addresses.
**For E7:** `?method=pickup` · a pickup customer below the minimum is stopped by the disabled button, only «منطقتي غير موجودة» gets
past it (cart review C2) · checkout checks the area and the minimum again.
