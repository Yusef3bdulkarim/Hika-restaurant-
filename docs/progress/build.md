# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines._

## Waiting for user

- **What:** cart/01 task 09 (`previewCart`), a read rule the plan does not cover (B11)
- **Why:** a meal option item's category is known only after that item is read in round 2, so «at most 2 rounds,
  only the docs the cart names» cannot both hold. Code and tests are done (not committed yet): unit 467, functions 39
- **Pick one:** (a) round 2 also reads the whole `menu_categories` collection (6 docs today), 2 rounds kept ·
  (b) a 3rd `getAll` only for the categories of meal option items not read yet, exact docs, one more round trip
- **After the answer:** (a) task 09 is committed as is · (b) a ~10 line change, then commit. Its `Result:` notes the
  choice, then task 10

## Now

- E5 cart/01 `cart_pricing` on `feat/cart-pricing` (plan `docs/plan/cart/01-cart_pricing.md`)
- `hika-dev` already has the E4 rules and seeds (deployed in 08-18 from `feat/menu-home`, before the pipeline)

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
