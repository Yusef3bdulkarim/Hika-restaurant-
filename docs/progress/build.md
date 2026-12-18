# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines._

## Waiting for user

- **What:** PR #51 (cart/02 `cart_preview`) is ready to merge. No phone run (P3): nothing new on the screen
- **Your steps:** 1) say «تمام» to merge · 2) answer the iOS question: an offline iPhone gets `unknown` from a callable, so it
  would see the `priceerror` banner, not the offline state. (a) count `unknown` as offline for `previewCart` on iOS, a small
  fix at the start of cart/03 · (b) leave it, check it on a real iPhone in E11
- **Then:** Build merges the PR, no `hika-dev` deploy, and starts cart/03 `cart_screen`

## Now

- E5 cart/02 `cart_preview` on `feat/cart-preview` (plan `docs/plan/cart/02-cart_preview.md`), PR #51 open, waits for «تمام»
- `hika-dev` has the cart/01 rules, `previewCart` and seeds (from `develop`, 2026-12-18)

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
