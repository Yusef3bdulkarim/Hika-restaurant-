# Build lane

_Folder `F:\work\hika\hika_app` · branch `feat/{name}` · rules in `docs/agent/pipeline.md`. Max 100 lines._

## Waiting for user

- **What:** cart/01 task 11, the last step: `seed:test-user` on `hika-dev`
- **Why:** it needs the uid of the dev test account (`users/{uid}` must exist: sign in once on the dev build)
- **User steps:** send the uid (Firebase console → `hika-dev-3fb2e` → Authentication → the test account → User UID)
- **After the answer:** `seed:test-user --uid <uid> --balance 100 --dev` → task 11 done → cart/02 on `feat/cart-preview`

## Now

- E5 cart/02 `cart_preview` on `feat/cart-preview`, after cart/01 task 11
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
