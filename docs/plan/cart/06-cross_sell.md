# Cart / 06 — Cross-sell

_Status: **approved** · 2026-12-18 · P1-P3 = (a) · assumptions X1-X12 confirmed (user)._

- **Goal:** the «أضف إلى طلبك» row in the cart: up to 4 small extras the admin flagged, added with one tap.
- **Branch:** `feat/cart-cross-sell` (from `develop`, after `cart/05` is merged)
- **API:** none new. `WatchMenu` (through `CartMenuBloc`, 03) · `MenuItem.showInCart` (02) · `CartLineAdded`,
  `CartLineQtyChanged`
- **Design:** `M5-15-Cart`, every variant but `empty` and `cleared` (the row is the same in all of them)
- **Out of scope:** choosing the flagged items (admin panel, later phase) · suggestions by what is in the cart · a row in
  checkout or in the empty cart · any `functions/` or seed change
- **Decision points for the user:** resolved (P1-P3)

## Decisions (user, 2026-12-18: all = (a))

- **P1 The card after +.** The review says two things: an item in the cart is hidden, and + turns into a stepper.
  (a) the row is chosen when the cart opens and stays until it is left: the added card keeps its place with the
  stepper, and on the next visit it is hidden and another flagged item can take its place · (b) the card goes as soon as
  it is added, its line in «طلبك» is the only place to change it. **My pick: (a)**: both rules hold, and nothing moves
  under the finger between two taps
- **P2 The page when + adds a line.** The new line enters «طلبك», above the row, so the row would move down by a line
  (about 90 px) on every +. (a) the page scrolls by the same height at that moment: the row stays where it is on the
  screen, the line comes in above it · (b) the row moves down. **My pick: (a)**: fries, then a can, then a sauce are three
  quick taps in one place. A few lines of layout code, in one task
- **P3 A tap on the photo or the name.** The design draws only the +. (a) opens the item page, as on every item card in
  the app · (b) nothing. **My pick: (a)**

## Assumptions (user confirmed, 2026-12-18)

**Which items**
- X1 Flagged (`showInCart`), not sold out, a fixed price and no flavors to pick. A flagged item with sizes or flavors is
  left out, since + must add directly. Add-ons do not matter: + adds the plain item, as in the Menu
- X2 In the cart = any line of that item, also one with add-ons or a note. An item that is only a part of a meal in the
  cart is still offered
- X3 The first 4 that pass X1 and X2, in menu order (category, then item). Today: كانز, باكيت بطاطس, صوص باربكيو, صوص جبنة
- X4 None left → no title and no row. The menu is not loaded yet → no row, it comes with the menu

**During a visit**
- X5 «The cart opens» as in 03 S2: the tab is shown, or a page over it is closed. The row is also chosen again when an
  empty cart gets lines (a best seller added, «تراجع»)
- X6 The menu changes during the visit: name and price follow it. A card that is sold out, not flagged any more or gone
  from the menu leaves the row, with no replacement before the next visit. Its line in «طلبك» shows its own alert (03)
- X7 The last piece removed in the stepper → the card goes back to +. A flagged item removed from «طلبك» comes into the
  row on the next visit

**Look and behavior**
- X8 Card 120 wide with the 120 × 88 photo, as drawn. The + is the app's own (40, primary tint), as on the Menu cards, not
  the white 32 one drawn. A running discount shows the new price only, as on the best sellers
- X9 + and the stepper are the Menu ones (`QuickAddButton`): 20 → + off · works offline (K3). No flight to the cart tab
  here: the customer is already in the cart
- X10 A + changes the cart, so the bill is priced again like any other change (03 P1)
- X11 The row shows in every state of a cart with lines: closed, offline, price error, pricing, a sold-out line
- X12 No new package, no DI change, no `hika-dev` deploy (the flags are in the seed since 01)

## Texts (ARB, `app_ar.arb` + `app_en.arb` + `flutter gen-l10n` in the task that uses them)

`cartCrossSell` أضف إلى طلبك. Reused: `menuAddItem`, `menuQtyInCart`.

---

## 01 — Which items

- **Layer:** domain (cart)
- **Goal:** the X1-X3 rules outside the widgets.
- **Touch:** create `lib/features/cart/domain/utils/cross_sell.dart`: `const maxCrossSell = 4` · `bool
  isCrossSell(MenuItem item)` (X1) · `List<String> pickCrossSell(Menu menu, Cart cart)` (ids, X2, X3) · create
  `test/features/cart/domain/utils/cross_sell_test.dart`
- **Do NOT touch:** the menu entities, `quick_line.dart`, `menu_sections.dart`
- **Done when:** tests: not flagged, sold out, with sizes (also one size), with flavors → out · add-ons only → in · in the
  cart plain, with a note, with add-ons → out · only a meal part in the cart → in · 6 pass → the first 4 in menu order ·
  one of the first 4 in the cart → the fifth comes in · none, empty menu → empty list · analyze clean · tests pass · no
  `package:flutter` import
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned. 15 tests · 4586 / 4586

## 02 — `CartMenuBloc`: the row

- **Layer:** presentation
- **Goal:** a row that stays the same for one visit and follows the live menu (P1, X4-X6).
- **Touch:** `lib/features/cart/presentation/bloc/cart_menu_{bloc,event,state}.dart`: `CartCrossSellRequested(Cart cart)`
  (picks the ids; no menu yet → picks when the first one arrives) · state `List<MenuItem> crossSell` (the picked ids read
  from the live menu, those that pass `isCrossSell`) · `test/features/cart/presentation/bloc/cart_menu_bloc_test.dart`
- **Do NOT touch:** best sellers and offers; the existing tests pass unchanged
- **Done when:** tests: request → the picked items · request before the menu → nothing, then the items with the first
  menu · before any request → empty · menu update: new price → the same card with it · sold out, unflagged, gone → out,
  no replacement · sold out, then back → back in its place · a new flagged item → not before the next request · second
  request with one of them in the cart → out, the next one in · menu failure → empty · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned. Two requests before the first menu: the last cart wins. 17 tests · 4603 / 4603 (`test_all.dart 2`, low memory)

## 03 — Card and row

- **Layer:** presentation
- **Goal:** the row as drawn (X8, X9).
- **Touch:** create `lib/features/cart/presentation/widgets/cross_sell_card.dart` (photo 120 × 88 or placeholder, the
  button on its bottom end corner, name, price; one label for screen readers and the button as its own node, as
  `BestSellerCard`) · create `cross_sell_row.dart` (title + `CardRow`; no items → nothing) ·
  `lib/features/menu/presentation/widgets/quick_add_button.dart` (`flies`, default `true`) · ARB · tests mirrored
- **Do NOT touch:** `BestSellerCard`, `SimilarItemCard`, `QtyStepper`; the existing `QuickAddButton` tests pass unchanged
- **Done when:** tests: title, names, prices · discount running → the new price · + → one `CartLineAdded` with the plain
  line, then the stepper · + and − → `CartLineQtyChanged` · trash at 1 → back to + · 20 → + off · `flies: false` →
  nothing flies; default → as today · tap on the photo or the name → `onOpen` once, the button does not call it · no items
  → no title · the stepper fits the card, two-line name, 130 % font at 360 wide, no overflow · analyze clean · tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `app_en.arb` stays empty as in the architecture · the button area keeps its own taps (the count, + at 20), so they do not open the item page. 31 tests · 4634 / 4634

## 04 — In the cart page

- **Layer:** presentation
- **Goal:** the row between «طلبك» and «الخصومات», steady under the finger (P2, P3, X5, X11).
- **Touch:** `lib/features/cart/presentation/pages/cart_page.dart` (the row · sends `CartCrossSellRequested` when the page
  is shown with lines, and when an empty cart gets lines while shown · card tap → item page) · create
  `lib/features/cart/presentation/widgets/keep_below_in_place.dart` (around the «طلبك» card: when the line count grows, its
  render object adds the height difference with `ScrollPosition.correctBy` in the same layout, so no frame shows the
  row moved; works in a `SingleChildScrollView`, checked in the SDK) · `cart_page_test.dart`, `keep_below_in_place_test.dart`, `test/core/router/app_router_test.dart`
- **Do NOT touch:** `CartPageBloc`, the router, DI, the shell
- **Done when:** tests: place in the page, and in each state of X11; not in the empty cart · shown → one request;
  hidden → none; shown again → one more · + → the line in «طلبك», the card still there with its stepper, its top at
  the same screen position on the very next frame · a line removed, a quantity changed, an alert shown → no scroll
  correction · short page that cannot scroll enough → no error, no overscroll · «إفراغ السلة» then «تراجع» → chosen again ·
  with the real router: card tap → item page → back; another tab and back with the item in the cart → its card is hidden ·
  one + → one preview · analyze clean · all tests pass
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** as planned. No scroll correction while the page is hidden, while a scroll runs, or when the end of the lines card is under the screen. 62 tests · 4696 / 4696

## 05 — Phone run

- **Layer:** check
- **Goal:** the row on a real phone against `hika-dev`; the last check of E5.
- **Steps (check list for the user):** a pizza in the cart → «أضف إلى طلبك» with كانز, باكيت بطاطس and two sauces → + on
  three of them quickly → the row does not move, three new lines in «طلبك», the right bill · + − and trash in the row change
  the same line · another tab and back → the added ones are gone from the row · all four in the cart → no title, no row ·
  remove one from «طلبك», leave and come back → it is in the row again · tap a photo → its page, back → the cart ·
  Claude marks the can sold out on `hika-dev` → its card goes; then Claude puts it back · airplane mode: + works ·
  biggest font
- **Do NOT touch:** prod
- **Done when:** the user says «تمام»
- **Model:** Opus
- **Owner:** Shared
- **Status:** done
- **Result:** okayed on the phone (user, 2026-12-19). Decision of the user from the review: the price error stays while a failed cart is priced again, also after its retry, so the row does not jump (`cart_page.dart`, 6 tests, not seen on the phone) · 4704 / 4704

---

**Order:** 01 → 02 → 03 → 04 → `@code-reviewer` opus → PR → 05 (phone run) → «تمام» → merge. No `hika-dev` deploy (no
backend change). E5 ends here; E6 address is next.
5 tasks (breakdown said 4: the phone run is its own task).
