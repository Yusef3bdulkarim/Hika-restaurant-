# Cart / 07 — Cart redesign round

_Status: **draft, on hold** · 2026-12-19 · the user wants to redesign the whole cart first (review § Round 3)._

- **Goal:** the cart page follows the design round after the cart/03 phone run: a quiet header, «إفراغ السلة» in the order
  card, a struck price that means an offer only, no «وفرت» box, the points coin.
- **Branch:** `feat/cart-redesign` (from `develop`, after `cart/04` is merged and before `cart/05`)
- **API:** none. The price before an offer already comes from the live menu (`priceBeforeOffer`), so `previewCart` stays
- **Design:** `M5-15-Cart` (`cart`, `alerts`, `free`) · `M1-Icons` («نقاط»), artifact `1797641937-8386` · decisions V2-V5 in
  `00-design-review.md` § Round 2
- **Out of scope:** the empty cart (V1, postponed by the user: `CartEmptyView` stays as built until a new design) · the
  points icon in the other epics (E7-E10) · any `functions/` change
- **Decision points for the user:** none (V2-V5 are decided)

## Assumptions

- J1 A changed price wins over an offer: the line shows the new price in `textPrimary` and «كان 170 ج.م», nothing struck
- J2 «كان 170 ج.م» is for `LinePriceChanged` only, × quantity like the price above it
- J3 An offer line: price in `positiveDeep`, the struck price stays as built. Sold out lines stay in `textDisabled`
- J4 `savings` stays in the server answer and in `CartPreview` (parsed strictly), no longer drawn
- J5 The design still draws a closed banner in the `closed` variant: the user took it out of the cart, so it is not built

## Texts

`cartPriceWas` «كان {price}» (new) · `cartSavings` is deleted · `cartClear`, `cartAddMore` stay.

---

## 01 — Points coin

- **Layer:** presentation (core)
- **Goal:** the gold pizza coin as an untinted drawing.
- **Touch:** create `assets/illustrations/ill_points_coin.svg` (the 22 × 22 SVG of the points line in `M5-15-Cart`) ·
  modify `lib/core/widgets/hika_illustration.dart` (`pointsCoin`, size `icon(22)`) · `lib/core/widgets/hika_icon.dart`
  (remove `points`) · delete `assets/icons/ic_points.svg`, `ic_points_fill.svg` ·
  `lib/features/cart/presentation/widgets/cart_bill_card.dart` (the points line draws the coin, no grey circle) · tests:
  `test/core/widgets/hika_illustration_test.dart`, `test/features/cart/presentation/widgets/cart_bill_card_test.dart`
- **Do NOT touch:** the other icons and drawings
- **Done when:** tests: the points line shows the coin at 22 and no `HikaIcon` · no points → no coin · every enum value has
  its file · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 02 — Bill without the savings box

- **Layer:** presentation
- **Goal:** the points line is the last thing in the bill (V4).
- **Touch:** `lib/features/cart/presentation/widgets/cart_bill_card.dart` (remove `_SavingsBox`) ·
  `lib/core/l10n/app_ar.arb`, `app_en.arb` + `flutter gen-l10n` (delete `cartSavings`) ·
  `test/features/cart/presentation/widgets/cart_bill_card_test.dart`
- **Do NOT touch:** `CartPreview.savings`, its parser, `functions/`
- **Done when:** tests: savings over 0 → nothing drawn for it · «خصم الكود» and «مجانا» rows still there · analyze clean ·
  tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 03 — Line prices

- **Layer:** presentation
- **Goal:** struck = offer, «كان» = changed (V3, J1-J3).
- **Touch:** `lib/features/cart/presentation/widgets/cart_line_row.dart` · `lib/core/l10n/app_ar.arb`, `app_en.arb` +
  `flutter gen-l10n` (`cartPriceWas`) · `test/features/cart/presentation/widgets/cart_line_row_test.dart`
- **Do NOT touch:** `line_offer.dart`, `cart_price_alert.dart`
- **Done when:** tests: offer → `positiveDeep` + struck price, spoken «بدلا من» · changed → new price in `textPrimary`, «كان
  170 ج.م» under it, nothing struck, spoken «كان» · both × quantity · changed on an item with an offer → J1 · meal → never
  struck · sold out → `textDisabled`, no second price · 130 % font at 360 wide → no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 04 — Header and last row

- **Layer:** presentation
- **Goal:** «إفراغ السلة» leaves the header for the last row of «طلبك» (V2).
- **Touch:** `lib/features/cart/presentation/pages/cart_page.dart` (the header keeps the title only · last row: «إضافة أصناف
  أخرى» at the start, «إفراغ السلة» in `textSecondary` at the end, 48 high each, wraps when they do not fit) ·
  `test/features/cart/presentation/pages/cart_page_test.dart` · `test/core/router/app_router_test.dart` only where it taps
  «إفراغ السلة»
- **Do NOT touch:** `CartCleared` and its undo, `CartEmptyView`
- **Done when:** tests: no button in the header in any view · a tap clears the cart, no dialog, «تراجع» still offered ·
  «إضافة أصناف أخرى» → Menu tab · 130 % font at 360 wide → two lines, no overflow · empty and load error views → no clear
  button · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** todo

## 05 — Phone run

- **Layer:** check
- **Goal:** the new look on the phone, against `hika-dev`.
- **Steps (check list for the user):** header: the title only · an item on offer: green price, old one struck · the bill ends
  with the points line and its coin · «إفراغ السلة» at the end of «طلبك» → «تراجع» brings the cart back · Claude changes a
  price on `hika-dev` → «كان … ج.م» under the new price, then puts it back · biggest font
- **Do NOT touch:** prod
- **Done when:** the user says «تمام»
- **Model:** Opus
- **Owner:** Shared
- **Status:** todo

---

**Order:** 01 → 02 → 03 → 04 → `@code-reviewer` opus → PR → 05 (phone run) → «تمام» → merge. No `hika-dev` deploy.
