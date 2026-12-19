# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines. Older log lines: `docs/progress/archive.md`._

## Waiting for user

- **What:** cart/04 task 09, the phone run of `cart_discounts` (PR #56). The dev APK is built from this branch
  (`build/app/outputs/flutter-apk/app-dev-debug.apk`); the phone was not connected, so it is not installed yet
- **Why:** PR #56 is merged only after «تمام» on the phone run
- **Steps:** connect the phone over USB, Claude installs, then the check list (full list in the plan, task 09):
  1. items over 200, `hika20` → capitals, spinner, chip, discount row · under 200 → «تبقى», no discount · back over → returns
  2. «إزالة» · a wrong code, OLD10, FETEER15 → each reason · leave the cart and come back → collapsed
  3. «استخدام» on HIKA20 in Offers → already in the cart
  4. keyboard open: field and «تطبيق» visible · Android back → the checkout button returns · switch tab → the keyboard closes
  5. balance on: sub line, bill row, total · items under 100 → «ويتبقى» · close and open the app → off
  6. airplane mode: «تطبيق» and the switch → snackbar, «إزالة» works · biggest font
  7. with Claude: balance 12 → disabled, 0 → no switch · a price changed and an item sold out → alerts, then put back
- **Ready on `hika-dev`:** offers seeded again (HIKA20 ends 2026-12-20) · both test accounts: balance 100, FETEER15 used
- **After the answer:** «تمام» → task 09 done, merge PR #56, no deploy, next cart/05 `edit_from_cart` · a problem → fix, new build

## Now

- E5 cart/04 `cart_discounts` (plan `docs/plan/cart/04-cart_discounts.md`) on `feat/cart-discounts`: tasks 01-08 done, PR #56
  open, task 09 (phone run) waits for the user
- **Coming from Prep: a cart redesign round** (user, 2026-12-19; Claude Design + brief, then its own plan). Build does not
  touch these before that plan is merged:
  - empty cart: the pizza box drawing is refused, the whole view is redesigned
  - header of the cart: several changes, to be agreed in Prep
  - icons of «وفرت» and of the points line, in the look of the big apps
  - the price before an offer, struck on the line: built without a design, to be drawn
- No closed banner in the cart (user): the `closed` variant of `M5-15-Cart` is out
- `hika-dev` has the cart/01 rules, `previewCart` and seeds (from `develop`, 2026-12-18). cart/03 needs no deploy

## To check at the cart/04 phone run

- Live alerts, not run in cart/03: Claude changes a price and marks an item sold out on `hika-dev` → alerts; leave the tab
  and come back → the price alert is gone; then Claude puts both back
- Small points the user has not answered (built as they are): `HikaButton` side padding 14, 4 digits wrap at 360 wide ·
  «تغيرت أسعار صنفين في السلة», «11 صنفا» · «ستضاف نقطة واحدة», «نقطتان» · a struck price wraps under a long one · the bill skeleton has one
  row more than the bill until 04 · all lines sold out still shows the delivery strip · a failed retry of the cart load
  also shows «تعذر تحديث السلة» · `InlineAlert` icon gap 12 (design 10) · the empty view shows for a moment at app start

## Log

- 2026-12-18 · pipeline started · history before this date is in `docs/progress/archive.md`
- 2026-12-18 · cart/03 first commit: `unknown` from `previewCart` on iOS counts as offline (3 tests)
- 2026-12-19 · cart/03 task 01: `lineDetails`: photo, size, flavors, add-ons and meal picks of a line (15 tests)
- 2026-12-19 · cart/03 task 02: `HikaButton` label at the start and price at the end, `priceLoading`; `QtyStepper.compact` `onMaxTap` (11 tests)
- 2026-12-19 · cart/03 task 03: `CartPageBloc` prices the open cart: skeleton, saved bill, offline, failed, retry (37 tests)
- 2026-12-19 · cart/03 task 04: `CartCheckoutTapped`: opens, waits for the bill, or says offline (25 tests)
- 2026-12-19 · cart/03 task 05: `CartMenuBloc`: live menu, best sellers and `hasOffers` for the cart (17 tests)
- 2026-12-19 · cart/03 task 06: `BestSellersRow`, `ClosedBanner.tone`, `sizeName`, and the cart tab plurals (15 tests)
- 2026-12-19 · cart/03 task 07: `CartLineRow` and `lineChoicesText`: photo, choices, price x qty, stepper (27 tests)
- 2026-12-19 · cart/03 task 08: `CartLineAlert`, `CartPriceAlert`, `CartPriceError` with the P4 texts (31 tests)
- 2026-12-19 · cart/03 task 09: `CartBillCard`, `CartBillSkeleton` and `moneyOff` (30 tests)
- 2026-12-19 · cart/03 task 10: `CartFooter`: free delivery strip and the checkout button (21 tests)
- 2026-12-19 · cart/03 task 11: `CartEmptyView` with the pizza box drawing, best sellers and offers line (13 tests)
- 2026-12-19 · cart/03 task 12: `CartReloaded` reads a cart that failed to load again (6 tests)
- 2026-12-19 · cart/03 task 13: `CartPage`: lines, alerts, bill, footer, empty and load error views (36 tests)
- 2026-12-19 · cart/03 task 14: page life: priced when shown, quiet when hidden, prices accepted on leave, checkout outcome (30 tests)
- 2026-12-19 · cart/03 task 15: wiring: cart tab → `CartPage`, `/checkout` placeholder, both blocs in `get_it` (9 tests)
- 2026-12-19 · cart/03: `@code-reviewer` pass (nits → known-issues) · full suite 3814 / 3814 · PR #54 open · dev build on the phone
- 2026-12-19 · cart/03 phone fixes: icon only in a photo placeholder under 80 · «حاول مرة أخرى» on the load error (3815 tests)
- 2026-12-19 · cart/03 phone fixes: background pricing (27 tests) · strip stays while pricing + price before an offer (45 tests) · 3884 / 3884 · new build on the phone
- 2026-12-19 · cart/03: closed banner out of the cart (user) · review of the fix round: pass · 3882 / 3882
- 2026-12-19 · cart/03: the user okayed the phone run · PR #54 merged · no `hika-dev` deploy needed
- 2026-12-19 · cart/04 task 01: `CartPageBloc`: balance switch, last answer, `codeOf`, no wait on a code change (37 tests)
- 2026-12-19 · cart/04 task 02: `CartPromoCodeSet.announceReplaced`: a code typed over a refused one says nothing (3 tests)
- 2026-12-19 · cart/04 task 03: `HikaTextField`: hint, error detail, focus node, submit, read-only, formatters (19 tests)
- 2026-12-19 · cart/04 task 04: `HikaSwitchRow.detail`: a second line, only the last one is green (10 tests)
- 2026-12-19 · cart/04 task 05: `CartCodeChip`: the code on the cart, its discount, below min, «إزالة» (21 tests)
- 2026-12-19 · cart/04 task 06: `CartCodeSection` and `CodeInputFormatter`: collapsed, field, checking, refused, chip (95 tests)
- 2026-12-19 · cart/04 task 07: `CartBalanceRow` and «الرصيد» in the bill (31 tests)
- 2026-12-19 · cart/04 task 08: «الخصومات» card on `CartPage`: apply, remove, switch, offline, refused code dropped on leave (66 tests)
- 2026-12-19 · cart/04 review fixes: leaving the tab closes the keyboard of the code field · each failed retry after «تطبيق» says it again (10 tests) · 4174 / 4174
- 2026-12-19 · cart/04: `@code-reviewer` pass after the fix round (nits → known-issues) · 4174 / 4174 · PR #56 open · dev APK built
