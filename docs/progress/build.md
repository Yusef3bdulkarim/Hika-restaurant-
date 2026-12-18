# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines._

## Waiting for user

**cart/03 phone run (task 16)** · PR #54 open · the dev build is on the phone (RMX2001, against `hika-dev`).
Why: a sub-feature merges only after «تمام» on the phone. Steps:
1. Add a pizza with a size and add-ons, a meal and a sauce → cart tab: lines, choices, bill
2. + and − fast → one skeleton, then the right total · trash at 1 · 20 pieces → + looks off, snackbar
3. «إفراغ السلة» → «تراجع» brings it back · a code from Offers → discount row
4. Airplane mode, change a quantity → «المجموع» only, no banner, «إتمام الطلب» → snackbar · back online → full bill
5. Empty cart: drawing, best sellers, offers line · biggest font · «إتمام الطلب» → placeholder page with back
6. The user says «جاهز للأسعار» → Claude changes a price and marks an item sold out on `hika-dev` → alerts; leave the tab
   and come back → the price alert is gone; then Claude puts both back
7. Answers to the list below

After «تمام»: merge PR #54, close task 16, no deploy, next = cart/04. A problem → a fix task first.

## Now

- E5 cart/03 `cart_screen` on `feat/cart-screen` (plan `docs/plan/cart/03-cart_screen.md`): tasks 01-15 done, next = 16
  (phone run)
- `hika-dev` has the cart/01 rules, `previewCart` and seeds (from `develop`, 2026-12-18)

## To ask at the cart/03 phone run

- No photo at 64 (cart line): the second line of the name is cut in half (`HikaNetworkImage`, 12 px text; the design
  draws 10 px, not a token). Choices: oven icon only under about 80 · or one line of the name
- Closed banner line: design `textSecondary`, `InlineAlert` draws `textPrimary` (task 06)
- `HikaButton` with a price: side padding 14 on the three pages, 4 digits wrap at 360 wide (task 02)
- Wording not in P4: «تغيرت أسعار صنفين في السلة» (2) · «تغيرت أسعار 11 صنفا في السلة» (11+) (task 08)
- 130 % font: the struck old price wraps under the new one, close to the line's border (task 07)
- Points line icon: the design draws a stack of coins (Checkout, Confirm and Wallet too), not in the icon set; built
  with the star icon `HikaIcons.points`. New asset or keep? (task 09)
- Points wording not in the plan: 1 «ستضاف نقطة واحدة بقيمة» · 2 «ستضاف نقطتان بقيمة» (task 09)
- The bill skeleton has the 4 drawn rows, a bill has 2-3 until 04 adds the balance: the card shrinks a little (task 09)
- The free delivery strip hides while a change is priced, so the footer gets shorter then taller on each + − (task 10)
- All lines sold out: «تبقى 500 ج.م للتوصيل المجاني» still shows over the disabled button «0 ج.م» (task 10)
- Cart load error: the second line is the app's default «المشكلة من جهتنا وغالبا تحل بإعادة المحاولة بعد دقيقة», but the
  cart is read from the phone. Another text? (task 13) · a failed retry also shows «تعذر تحديث السلة» (task 12)
- `InlineAlert`: icon gap 12 (design 10), retry link without the design's -6 bottom margin (core, task 13)
- Before the saved cart is read (a moment at app start), the cart tab shows the empty view: `CartState` cannot tell
  «not read yet» from «no account» (task 13)

## Log

- 2026-12-18 · pipeline started · history before this date is in `docs/progress/archive.md`
- 2026-12-18 · E4 menu / 08 home: task 18 done (phone run okayed by the user) · PR #36 merged (`54bdb7c`)
- 2026-12-18 · menu/09 task 01: `addToCart` builds the line after the gate, one add at a time per `CartBloc`
- 2026-12-18 · menu/09 task 02: item and meal pages build the line from the live state after the gate
- 2026-12-18 · menu/09 task 03: `FirestoreProvider` uses the emulator only outside release
- 2026-12-18 · menu/09 pre_e5_fixes: phone run okayed by the user · PR #41 merged · no `hika-dev` deploy needed
- 2026-12-18 · cart/01 task 01: `parseCartRequest` checks the `previewCart` payload (67 tests)
- 2026-12-18 · cart/01 task 02: server readers for category, item and meal docs, same rules as the app (111 tests)
- 2026-12-18 · cart/01 task 03: `priceItemLine` gives an item line its status and live price (32 tests)
- 2026-12-18 · cart/01 task 04: `resolveMeal` + `priceMealLine` give a meal line its status and live price (40 tests)
- 2026-12-18 · cart/01 task 05: `normalizeCode`, `readPromoCode`, `checkCode` (71 tests)
- 2026-12-18 · cart/01 task 06: `readLoyalty`, `readFreeDelivery`, `readBalance` + `ConfigError` (68 tests)
- 2026-12-18 · cart/01 task 08: rules close `config/loyalty`, config lists and `promo_redemptions` (rules 111 / 111)
- 2026-12-18 · cart/01 task 07: `buildBill` builds the full `previewCart` response (35 tests)
- 2026-12-18 · cart/01 task 09: `previewCart` callable; `errors.ts` moved to `core/` (functions 39 / 39)
- 2026-12-18 · cart/01 task 10: seed `showInCart`, `config/loyalty`, `OLD10` and `seed:test-user`
- 2026-12-18 · cart/01: `@code-reviewer` pass (6 nits → known-issues) · PR #45 open · 3 Emulator samples in the PR
- 2026-12-18 · cart/01: the user okayed the Emulator numbers (P3) · PR #45 merged
- 2026-12-18 · cart/01 task 11: rules + functions deployed to `hika-dev` from `develop` (`previewCart` in `europe-west1`) · `seed:config`, `seed:menu`, `seed:offers --dev` ✓ · `seed:test-user` waits for the uid
- 2026-12-18 · cart/01 task 11 done: `seed:test-user` (balance 100 + `FETEER15` used) on both `hika-dev` test accounts
- 2026-12-18 · cart/02 task 01: `CartPreview` and its typed states: line, code, balance, points, free delivery, footer strip (31 tests)
- 2026-12-18 · cart/02 task 02: `Cart.replace` (merge into a match) and `Cart.withPrices` (20 tests)
- 2026-12-18 · cart/02 task 03: pricing contract, `PreviewCart` and `LoadLastBill` (full or local bill) (12 tests)
- 2026-12-18 · cart/02 task 04: `ReplaceLine`, `ClearCart`, `RestoreCart`, `AcceptLinePrices` (12 tests)
- 2026-12-18 · cart/02 task 05: `previewCart` request map, strict answer parser, stored form, fixture (79 tests)
- 2026-12-18 · cart/02 task 06: pricing data sources and repository: call, strict check, last preview on the device (44 tests) · iOS offline gap → known-issues
- 2026-12-18 · cart/02 task 07: `MenuItem.showInCart`, required in the doc (4 tests)
- 2026-12-18 · cart/02 task 08: `CartBloc` takes an edited line and the new prices, merge snackbar in the shell (15 tests)
- 2026-12-18 · cart/02 task 09: `CartBloc` clears the cart and undoes it, snackbar with «تراجع» in the shell (25 tests)
- 2026-12-18 · cart/02 task 10: pricing data sources, repository, `PreviewCart` and `LoadLastBill` in `get_it` (2 tests)
- 2026-12-18 · cart/02 task 11: contract check on the Emulator: 200, the answer equals the fixture (total 485), the 4 code states parse
- 2026-12-18 · cart/02: `@code-reviewer` pass (nits → known-issues) · full suite 3490 / 3490 · PR #51 open
- 2026-12-18 · cart/02: the user okayed it (P3) · iOS `unknown` = offline (a) · PR #51 merged · no `hika-dev` deploy needed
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
