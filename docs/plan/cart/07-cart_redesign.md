# Cart / 07 — Cart redesign

_Status: **approved** · 2026-12-19 · P1 = (a) · assumptions J1-J14 confirmed (user)._

- **Goal:** the cart follows design round 3: details sheet on a line, promo code box always open, balance and points in
  one green panel, a shorter bill, clear line prices, and an empty cart full of things to order.
- **Branch:** `feat/cart-redesign` (from `develop`, after `cart/05` is merged, before `cart/06`)
- **API:** none. Everything comes from `CartPreview`, the live menu and the live codes
- **Design:** artifact `1797697192-6606` · `M5-15-Cart` (`full`, `noarea`, `alerts`, `loading`, `empty`, `emptyfull`,
  `emptynooffers`, `emptymin`, `cleared`) · `M5-15-Parts` · `M5-15-Details` (`extra`, `size`, `meal`, `long`) · decisions V3, V4,
  W1-W7 and the new V1 in `00-design-review.md`
- **Out of scope:** header, stepper, alerts, footer, checkout (they stay as built) · delivery row (E6) · cross-sell (06) ·
  any `functions/` change · a new package
- **Decision points for the user:** resolved (P1)

## Decisions (user, 2026-12-19: P1 = (a))

- **P1 A product that can take extras, but has none chosen** (صاروخ فراخ with no extra). The design draws no «عرض التفاصيل»
  on it. Then the customer has no way to add an extra from the cart, which cart/05 allows today. (a) it has «عرض التفاصيل»,
  and the sheet says «بدون إضافات» over «تعديل» · (b) as drawn: no link, the customer removes it and adds it again.
  **My pick: (a)**

## Assumptions

**Line and sheet**
- J1 «عرض التفاصيل» shows where cart/05 shows «تعديل» (`canEditLine`). It replaces «تعديل» on the line, and a tap on the photo,
  the name or the choices opens the sheet too. The alert actions «تغيير الصاروخ» and «تغيير الحجم» still open the page at once
- J2 The sheet is about one piece: the unit price on top, then the rows. The size row holds the size price after the
  offer, so the rows add up to the unit price. Flavors («رانش 2») and meal parts have no price
- J3 The menu is not loaded, or no longer has a choice: the rows that are known show, without a price. An item with one
  size has no size row
- J4 «تعديل» closes the sheet, then opens the edit page of cart/05. «إغلاق», a swipe or a tap outside closes it
- J5 Prices: an offer → price in `positiveDeep` and the old one struck. A changed price → the new one in `textPrimary` with
  «كان 170 ج.م» under it, nothing struck, also when the item is on offer. A meal is never struck

**Code and balance**
- J6 The code rules stay as built in cart/04 (applying, offline, keyboard, footer, a dead code). Only the look and the
  closed state change
- J7 A code under its minimum stays on the cart, so its button is «إزالة», also right after «تطبيق». Parts draws «تطبيق» for
  that moment: not built, the code is already on the cart
- J8 With no answer from the server (offline, or a code that just came from Offers) the box is neutral: code and
  «إزالة», no amount
- J9 The points line needs a full bill: a small bar while pricing, nothing offline. «رصيدك» is always grey, which closes
  the known issue of cart/04
- J10 The squared switch is the balance switch everywhere (`HikaSwitch.positive` has no other user). The normal switch
  stays round

**Empty cart**
- J11 The ticket is the running code that ends first. No code, but items on offer → the ticket of the item that ends first
  and is not sold out. Neither → no section
- J12 After «استخدام» the ticket says «سيطبق في السلة», as in Offers
- J13 No menu yet → the white card only, with «اختر من القائمة وابدأ طلبك»
- J14 The tiles and what a tap on them does are the ones of Home

## Texts (ARB, `app_ar.arb` + `app_en.arb` + `flutter gen-l10n` in the task that uses them)

New: `cartLineDetails` عرض التفاصيل · `cartLineDetailsLabel` «عرض تفاصيل بيتزا ميكس لحوم» (screen reader) · `cartDetailsSize` «الحجم
متوسط» · `cartDetailsNoExtras` بدون إضافات (P1) · `cartDetailsNote` ملاحظة · `cartDetailsClose` إغلاق · `cartPriceWas` «كان 170 ج.م» ·
`cartCodeHint` أدخل كود الخصم · `cartEmptySuggest` ابدأ طلبك من القائمة أو من الأصناف التالية · `cartEmptyOffersTitle` عروض وأكواد ·
`cartEmptyOffersAll` كل العروض.
Changed: `cartYourOrder` → «أصنافك» · `cartPoints` → «ستكسب 260 نقطة بقيمة 13 ج.م بعد التوصيل» (plural: «نقطة واحدة», «نقطتين», 3-10 «نقاط»).
Deleted: `cartSavings`, `cartHaveCode`, `cartCodeExample`, `cartEmptyOffers`.

---

## 01 — Menu tiles move to the menu feature

- **Layer:** domain + presentation (no behavior change)
- **Goal:** Home and the cart share the category tiles.
- **Touch:** move `HomeTile` and its three types out of `lib/features/home/domain/entities/home_content.dart` to
  `lib/features/menu/domain/entities/menu_tile.dart` (`MenuTile`) · `build_tiles.dart` → `lib/features/menu/domain/utils/` ·
  `category_tiles.dart` → `lib/features/menu/presentation/widgets/` · create
  `lib/features/menu/presentation/open_menu_tile.dart` (`_openTile`, `_openMenuAt`, `_menuTop` of `home_page.dart`) · imports in
  `build_home.dart`, `home_page.dart` · tests move with their files
- **Do NOT touch:** the look of the tiles, their order, the Home page otherwise
- **Done when:** the moved tests pass with imports and names changed only · `openMenuTile`: meals → menu top, category →
  its section, all → menu tab · analyze clean · tests pass · no `package:flutter` import under `domain/`
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `openMenuAt` is public too, the Home banners use it. One import added in `app_router_test.dart`.

## 02 — What the empty cart shows

- **Layer:** domain (offers) + presentation (bloc)
- **Goal:** one offer and the tiles in `CartMenuState` (J11, J13).
- **Touch:** create `lib/features/offers/domain/utils/featured_offer.dart` (`Offer? featuredOffer(Offers offers)`) ·
  `lib/features/cart/presentation/bloc/cart_menu_{bloc,state}.dart` (`tiles`, `offer`; `hasOffers` goes) · tests mirrored
- **Do NOT touch:** `build_offers.dart`, `bestSellersOf`
- **Done when:** tests: two codes → the one that ends first · an item that ends before a code → still the code · items only
  → the first one not sold out · all sold out, or none → null · bloc: menu → tiles and best sellers · codes before the
  menu → offer, no tiles · a failure on one side keeps the other · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `cart_page.dart` got one line so it compiles (03 rewrites the view). Offers that are all sold out no longer count as offers.

## 03 — Empty cart

- **Layer:** presentation
- **Goal:** `empty`, `emptynooffers`, `emptymin`, `cleared` (J11-J14).
- **Touch:** rewrite `lib/features/cart/presentation/widgets/cart_empty_view.dart` · create
  `lib/features/cart/presentation/widgets/cart_section_title.dart` (`_SectionTitle` of the page, with an optional link) ·
  `lib/features/cart/presentation/pages/cart_page.dart` (`_EmptyCart`, the moved title) · delete
  `assets/illustrations/ill_empty_pizza_box.svg` and its value in `lib/core/widgets/hika_illustration.dart` · ARB · tests mirrored
- **Do NOT touch:** `BestSellersRow`, `CodeTicket`, `ItemTicket`, `CategoryTiles`
- **Done when:** tests: the four sections in order · each section missing on its own → the rest stay · no menu → the card
  only, with its own line · no drawing and no icon over the title · each tap goes where it should · code ticket «استخدام» →
  code on the cart, page still empty, «سيطبق في السلة» · + on a simple item → the cart with its line · cleared → «تراجع»
  brings it back · 130 % font at 360 wide, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** «الأقسام» uses the text Home has for the same tiles. `aspectRatio` of `HikaIllustrations` went with the pizza box. The three whole-flow tests are in `app_router_test.dart`.

## 04 — Squared balance switch

- **Layer:** presentation (core)
- **Goal:** the switch of `M5-15-Parts` (J10).
- **Touch:** `lib/core/widgets/hika_switch.dart` (`HikaSwitch.positive` drawn squared: 48 × 28, radius 7, thumb 20 with radius 4;
  green on, grey off, dimmed when disabled) · `test/core/widgets/hika_switch_test.dart`
- **Do NOT touch:** the normal `HikaSwitch`, its tests pass unchanged
- **Done when:** tests: on, off, disabled colors · 48 px tap area · a tap calls `onChanged` once, disabled does not · read as
  a switch with its state · reduced motion → no animation · LTR and RTL thumb side · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** Off = `borderInput` (the design's color), disabled = 35 %. Only a tap moves it, no dragging, and the keyboard focus has no visible ring. `cart_balance_row_test.dart` finds `HikaSwitch` in place of the Material one.

## 05 — Balance and points panel

- **Layer:** presentation
- **Goal:** one green panel for what the customer has and what the order earns (W5, J9).
- **Touch:** create `lib/features/cart/presentation/widgets/cart_balance_panel.dart` (takes the place of `cart_balance_row.dart`,
  deleted) · `cart_discounts_card.dart` (16 padding, 12 between the two parts, no thin line) · `cart_page.dart` (`_Discounts`:
  passes the points) · ARB (`cartPoints`) · tests mirrored
- **Do NOT touch:** `CartBalanceToggled` and its rules, `BalanceState`
- **Done when:** tests: off, on, under the minimum (dimmed, reason in the warning color), more than the items · no balance →
  points only · points paused → no points line · neither → no panel · pricing → bar in place of the points · offline → no
  points · «رصيدك» grey in every state · the 04 toggle tests pass · points plurals · 130 % font at 360 wide · analyze clean ·
  tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** The panel draws its own row, not `HikaSwitchRow`. Offline shows no points also with a full bill (J9; the design's offline variant draws them). Points paused and no balance: the bar shows until the first answer, then the panel goes → asked at the phone run.

## 06 — Promo code box

- **Layer:** presentation
- **Goal:** one box, always visible, in every state (W4, J6-J8).
- **Touch:** create `lib/features/cart/presentation/widgets/cart_code_box.dart` (the joined field and dark button) ·
  `cart_code_section.dart` (no closed state, always the box) · delete `cart_code_chip.dart` · ARB · tests mirrored
- **Do NOT touch:** `CodeInputFormatter`, `_Discounts` in `cart_page.dart`, the blocs
- **Done when:** tests: empty → hint and «تطبيق» · typed → code left to right · checking → spinner, field locked · applied →
  green, amount, «إزالة» · not found (two lines), expired, used → red border and reason · edited after a refusal → red
  gone · under the minimum → two texts, «إزالة» · J8 → neutral, no amount · an empty «تطبيق» only focuses · a long code
  with a long amount at 360 wide and 130 % font, no overflow · the field has no border of its own · every behavior test
  of cart/04 still passes, except the ones of the closed row · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** The box remembers the code it sent, so only that one shows the spinner; a code from Offers is neutral (J8). No offers icon before the code and no focus color, as drawn. `hintText` and `errorDetail` of `HikaTextField` are left for the gallery only. Phone run (user): no «لا فرق بين الحروف الكبيرة والصغيرة» under a wrong code, the design still draws it.

## 07 — Bill

- **Layer:** presentation
- **Goal:** the bill ends with «الإجمالي» (V4, W5).
- **Touch:** `lib/features/cart/presentation/widgets/cart_bill_card.dart` (no points line, no savings box) ·
  `cart_bill_skeleton.dart` (ends with the total) · ARB · tests mirrored
- **Do NOT touch:** `CartPreview.savings` and its parser (the server still sends it)
- **Done when:** tests: total last, in a full and in a local bill · savings over 0 → nothing drawn · code, balance and
  «مجانا» rows still there · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** No layout change was needed. `HikaIcons.points` and `discountTag` have no user now (left, out of the Touch list).

## 08 — Line prices and title

- **Layer:** presentation
- **Goal:** struck = offer, «كان» = changed, «أصنافك» (V3, W7, J5).
- **Touch:** `lib/features/cart/presentation/widgets/cart_line_row.dart` · ARB · `cart_line_row_test.dart`, `cart_page_test.dart`
- **Do NOT touch:** `line_offer.dart`, `cart_price_alert.dart`
- **Done when:** tests: offer → green and struck, spoken «بدلا من» · changed → «كان» under it, nothing struck, spoken «كان» ·
  changed and on offer → J5 · both × quantity · meal never struck · sold out → `textDisabled`, one price · 130 % font at 360
  wide · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** The server's `LinePriceChanged` decides «كان», `priceBeforeOffer` decides the struck price. «كان» uses the `micro` style (12), the only one of that size. The line title comment of `cart_page.dart` goes with task 10.

## 09 — What the sheet says

- **Layer:** domain (cart)
- **Goal:** the rows of one line, with their prices (J2, J3).
- **Touch:** create `lib/features/cart/domain/utils/line_breakdown.dart` (`LineBreakdown lineBreakdown(CartLine line, Menu? menu,
  DateTime now)`: size with its price · flavors with their count · add-ons with their price · meal parts with their size ·
  note) · test mirrored
- **Do NOT touch:** `line_details.dart`, `line_offer.dart`, the menu entities
- **Done when:** tests: the rows add up to the live unit price, with and without an offer · one-size item → no size row ·
  add-on gone from the menu → left out · `null` menu → size with no price, note · meal parts in slot order, no price ·
  nothing chosen → empty rows · analyze clean · tests pass · no `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `LineBreakdown` also has `unitPrice`, the sum of its rows; null for a meal or when a choice is gone, then no row has a price. A one-size item with add-ons has its own price on no row (J3, nothing drawn) → asked at the phone run.

## 10 — Details sheet

- **Layer:** presentation + wiring
- **Goal:** `M5-15-Details`, opened from the line (W1, P1, J1-J4).
- **Touch:** create `lib/features/cart/presentation/widgets/cart_line_sheet.dart` (through `showHikaBottomSheet`) ·
  `cart_line_row.dart` (`onEdit` → `onDetails`, «عرض التفاصيل» with a chevron) · `cart_page.dart` (opens the sheet, then the push of
  cart/05) · ARB · tests mirrored, `test/core/router/app_router_test.dart` where it taps «تعديل» on a line
- **Do NOT touch:** `line_edit.dart`, the edit pages, `cart_line_alert.dart`
- **Done when:** tests: each design variant · photo, name, choices and the link open one sheet · plain line → no link, no tap ·
  P1 · «تعديل» → sheet closed, then the edit page filled, then save → the line changed · «إغلاق», swipe, tap outside → cart
  unchanged · a long list scrolls with the two buttons in place · one action on the line for screen readers, with the
  name · 130 % font at 360 wide · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `hasNoExtras` (P1) is in `line_breakdown.dart`: «بدون إضافات» shows only when there is no size row either, as the `size` variant is drawn. A line that left the cart while the sheet was open: «تعديل» only closes it. The thin line over the buttons is always there (`showHikaBottomSheet`).

## 11 — Phone run

- **Layer:** check
- **Goal:** the new cart on a real phone against `hika-dev`.
- **Steps (check list for the user):** empty cart: the four parts, each button, «استخدام» on the code, then + on an item → the cart
  opens with the code on it · «عرض التفاصيل» on a pizza with extras and a note, on a meal, on a sauce (none) → «تعديل» → save ·
  code box: a right code, a wrong one, one under its minimum, «إزالة» · balance on and off, and the points line · the bill
  ends with the total · an item on offer → green and struck · Claude changes a price on `hika-dev` → «كان», then puts it back ·
  «إفراغ السلة» → «تراجع» · airplane mode · biggest font
- **Do NOT touch:** prod
- **Done when:** the user says «تمام»
- **Model:** Opus
- **Owner:** Shared
- **Status:** done
- **Result:** the user okayed the phone run after one fix (one line only under a wrong code). «كان» was not seen on the phone (no price was changed on `hika-dev`), tests cover it. The five open points stay as built.

---

**Order:** 01 → 02 → … → 10 → `@code-reviewer` opus → PR → 11 (phone run) → «تمام» → merge. No `hika-dev` deploy (no backend
change). 11 tasks.
