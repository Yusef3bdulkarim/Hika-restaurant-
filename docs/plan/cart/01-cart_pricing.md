# Cart / 01 — Cart pricing (backend)

_Status: **approved** · 2026-12-18 · P1-P3 = (a) · assumptions B1-B14 confirmed (user)._

- **Goal:** the server prices a cart: callable `previewCart` re-prices every line from the live menu, gives each line
  a status, checks one code, applies the balance and returns the full bill with points and savings. The pricing is a
  pure module that E7 `placeOrder` reuses, so cart and checkout never disagree (breakdown A1).
- **Branch:** `feat/cart-pricing` (from `develop`)
- **API (new, `onCall`, region and instance cap from the global options):**
  `previewCart({ lines, promoCode, useBalance })` → the bill below · needs a signed-in user with a profile
- **Out of scope:** any Flutter code (02) · delivery area, fee, min order (E6, D1) · writing `promo_redemptions`,
  `placeOrder`, opening hours check (E7) · tiers, earning points, balance expiry, wallet reads (E9) · App Check (E11) ·
  anything on prod: `config/loyalty` on prod is an E11 release item (or E7, when orders go live there)
- **Decision points for the user:** resolved (P1-P3)

## Decisions (user, 2026-12-18: all = (a))

- **P1 A choice that is no longer on the menu.** The admin removes a size, an add-on, a flavor or a meal option that a
  cart line holds (or changes a flavor count). (a) the line is `removed`: faded, only «إزالة», the customer adds it
  again · (b) a new status `choiceGone`: faded + «تعديل» opens the edit page, which already drops what is gone (04 A1).
  **My pick: (a)**: rare (admin edits only), no design for (b), one status less in 02 / 03 / 05
- **P2 Code «used».** Nothing in the code schema says how many times a code works. (a) every code works **once per
  account**: `promo_redemptions/{uid}_{CODE}` exists → `used` · (b) a new code field `oncePerUser` (true = (a), false =
  no limit). **My pick: (a)**: matches the design state, no schema change; (b) can come with the admin panel
- **P3 End of the sub-feature (no app change, so no phone run).** (a) after `@code-reviewer` and the PR, Build stops
  with the PR, the test counts and 3 sample responses from the Emulator (cart with a code, below min, balance on); the
  user's «تمام» = merge, then deploy to `hika-dev` (task 11) · (b) no stop: merge after the review, the first phone
  run is after 03. **My pick: (a)**: money rules, the user sees the numbers once before the app uses them

## Assumptions (user confirmed, 2026-12-18)

- B1 Prices are whole pounds (`int`). Unit price of an item = size or fixed price, discount applied when `now <
  endsAt` (rounded down, menu E1), + add-on prices at full price (item I1). Flavors are free. Meal = `meal.price` +
  Σ pick `priceDiff`, no item discount inside a meal (menu 05 A5). The server never trusts the app's `unitPrice`: it
  is only compared, to report `priceChanged`
- B2 Line status, first match wins: `removed` (item / meal / category missing, inactive or a bad doc; a choice gone,
  P1) → `soldOut` (item or its size out · meal out by the app rule `Meal.isOut`: flag, or a slot with no free option
  left, menu M1) → `mealPartOut(outItemId)` (meal not out, but a pick is out: the first one in slot order) →
  `priceChanged(old, new)` (live unit price ≠ the app's) → `ok`
- B3 Only `ok` and `priceChanged` lines are billed (A4). `subtotal` = Σ live unit price × qty of those lines
- B4 Code: trimmed, upper-cased (case-insensitive, breakdown 01). Not `^[A-Z0-9]{3,20}$` → `notFound` with no read. Checks in
  order: missing / `active == false` / bad doc → `notFound` · `now >= endsAt` → `expired(endsAt)` · redeemed (P2) →
  `used` · `subtotal < minOrder` → `belowMin(minOrder, left)`, no discount (Q3) · else `applied(discount)`.
  Discount: percent = ⌊subtotal × value / 100⌋ capped at `maxDiscount` · amount = min(value, subtotal).
  Private codes work too (the server reads with Admin; the rules only hide them from lists)
- B5 Free delivery (`config/app.freeDelivery`, same shape rules as the app, menu 07 A6): off or missing → `null` ·
  on → `{ minOrder, left }`, `left = max(0, minOrder − (subtotal − discount))` (threshold after the code)
- B6 Balance (D3, Q2): `users/{uid}.balance` int ≥ 0; the field missing = 0 (users made before E5; the server is the
  only writer). 0 → `balance: null` (no switch, Q4) · else `{ available, minUse, applied, left }`:
  `applied = useBalance && available >= minUse ? min(available, subtotal − discount) : 0`, `left = available − applied`.
  The delivery fee is never paid by the balance
- B7 Points (D3, K2): `config/loyalty.pointsPaused` → `null` (Q4) · else bronze rate for everyone (tiers in E9):
  `value = ⌊subtotal × rate / 100⌋`, `points = value × pointsPerPound` (445 × 3 % → 13 ج.م → 260). `value == 0` →
  `null` (no «ستضاف 0 نقطة» line). Computed on the subtotal after item offers and before the code (overview)
- B8 Savings (R5) = code discount + item offer savings (Σ (base − discounted base) × qty over billed item lines). A
  meal's `oldPrice` is not counted (a bundle comparison, already shown on the meal page) · the balance never counts ·
  the free delivery fee joins in E6
- B9 `total = subtotal − discount − balance.applied` (`deliveryFee: null` until E6, D1). Never below 0
- B10 Errors (same contract as auth/02): no auth → `unauthenticated` · no `users/{uid}` (no phone yet) →
  `failed-precondition` · bad payload → `invalid-argument` (no details: the app never sends one, so it is a bug or a
  script) · `config/app` or `config/loyalty` missing or bad → `internal` + log · anything else → `internal`. Logs hold
  the uid and an error code only
- B11 Reads per call: only the docs the cart names (`getAll`), at most 2 rounds (lines, user, configs, code,
  redemption · then the meal option items and the categories). Never a scan of `menu_items`
- B12 The server rules mirror the app: item / meal readers in `lib/features/menu/data/models/` (bad doc left out,
  option with a missing item or size dropped, meal with a dropped default or empty slot left out, menu E2), category
  rule (menu A10), `MealDisplay.isOut`. A difference found while building → stop and write it in `build.md`
- B13 Handlers are plain async functions with `now` injected; `index.ts` only wraps them (auth/02 B9)
- B14 Seed cross-sell flags (C3): the design names «صوص تكساس» «صوص شيدر» are samples; the seed flags 4 existing
  fixed-price items: باكيت بطاطس · كانز · صوص باربكيو · صوص جبنة. Every item gets `showInCart` (false by default),
  because 02 reads it as required: dev data must be re-seeded before 02 ships (task 11)

## Request and response (final)

```
previewCart({
  lines: [                                   // 1-50, keys unique
    { key, type: 'item', itemId, size: 'small'|'medium'|'large'|null, addonIds: [..], flavors: { id: count }, qty, unitPrice }
    { key, type: 'meal', mealId, picks: [{ itemId, size: …|null }], qty, unitPrice } ],
  promoCode: string | null,                  // 1-30 characters
  useBalance: bool })
→ {
  lines: [{ key, status: 'ok'|'priceChanged'|'soldOut'|'mealPartOut'|'removed',
            unitPrice: int|null,              // live price; null only when removed
            oldUnitPrice: int|null,           // the app's price, priceChanged only
            outItemId: string|null }],        // mealPartOut only
  subtotal,
  code: null | { code, state: 'applied', discount } | { code, state: 'belowMin', minOrder, left }
             | { code, state: 'notFound' } | { code, state: 'expired', endsAt (ISO 8601) } | { code, state: 'used' },
  freeDelivery: null | { minOrder, left },
  balance: null | { available, minUse, applied, left },
  points: null | { points, value },
  deliveryFee: null,
  savings, total }
```

Every field is always there (`null`, never absent), so 02 parses it strictly. Lines come back in the request order.

Payload limits: `key` 1-1000 characters · ids match `^[A-Za-z0-9_-]{1,100}$` (a doc id, never a path) · `qty` 1-20 ·
`unitPrice` 0-100000 · `addonIds` ≤ 20, unique · `flavors` ≤ 10 entries, counts 1-20 · `picks` 1-10 · unknown keys
rejected.

## Firestore

```
config/loyalty                server only   pointsPaused bool · pointsPerPound int ≥ 1 · minBalanceUse int ≥ 0
                                            tiers [{ key: 'bronze'|'silver'|'gold', rate int 1-100 }]  (E5 reads bronze)
users/{uid}.balance           server only   int ≥ 0 (seed only until E9)
promo_redemptions/{uid}_{CODE} server only  { uid, code, orderId, createdAt } · E5 reads existence · E7 writes
menu_items.showInCart         bool          (seed, C3)
```

Module (`functions/src/cart/`, pure files have no Firestore import): `request.ts` · `menu-docs.ts` · `price-item.ts` ·
`price-meal.ts` · `promo.ts` · `config-docs.ts` · `bill.ts` · `preview-cart.ts` (the only file that reads Firestore).

---

## 01 — Request parser

- **Layer:** backend (pure TS)
- **Goal:** turn the unknown payload into a typed cart request, or refuse it.
- **Touch:** create `functions/src/cart/request.ts`: types `CartRequest`, `ItemLineInput`, `MealLineInput`,
  `SizeKey` · `parseCartRequest(data: unknown)` → `{ ok: true, value } | { ok: false }` (limits above; codes and
  strings kept as sent, normalizing is the code check's job) · create `functions/test/unit/cart/request.test.ts`
- **Do NOT touch:** `src/index.ts`, `src/auth/`, Rules
- **Done when:** tests: valid item line · valid meal line · each limit at the edge and one past it · duplicate key ·
  repeated add-on id · id with `/` · unknown line type · unknown key on a line and on the payload · missing
  `useBalance` · `promoCode` null, absent (= null), empty string (refused) · non-object payload · `npm run build`,
  `lint`, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 67 tests. Every key of the request shape is required (`size` null allowed, `addonIds` / `flavors` may be
  empty); only `promoCode` may be absent. Flavor ids use the id pattern, fractions refused. Repeated pick item ids in a
  meal are allowed (no rule in the plan)

## 02 — Menu doc readers

- **Layer:** backend (pure TS)
- **Goal:** read raw menu docs into typed shapes on the server, with the app's rules (B12).
- **Touch:** create `functions/src/cart/menu-docs.ts`: `readCategory(id, data)` · `readItem(id, data)` ·
  `readMeal(id, data)` → typed value or `null` for a bad doc (wrong type, fraction, missing required field, both or
  neither of `price` / `sizes`, `oldPrice <= price`) · `Timestamp`-like `endsAt` read through a small `toDate` that
  accepts `{ toDate(): Date }` · create `functions/test/unit/cart/menu-docs.test.ts`
- **Do NOT touch:** other `src` files
- **Done when:** tests mirror the app model tests in `test/features/menu/data/models/` (same cases, same answers):
  each required field missing · whole double accepted, fraction refused · sizes 1-3 unique keys · discount percent
  1-99 · meal option `sizeKey` optional · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 111 tests. `active` is a required bool (the app reads only `active == true` docs). Fields pricing does
  not use (name, order, image, meal `oldPrice` …) are still checked, not returned. Like the app: negative prices and
  repeated flavor ids are not refused

## 03 — Item line price and status

- **Layer:** backend (pure TS)
- **Goal:** one item line → status + live unit price + offer saving (B1, B2, P1).
- **Touch:** create `functions/src/cart/price-item.ts`: `priceItemLine(line, item | null, category | null, now)` →
  `{ status, unitPrice, oldUnitPrice, offerSaving }` (`offerSaving` per piece, 0 without an active discount) ·
  create `functions/test/unit/cart/price-item.test.ts`
- **Do NOT touch:** `menu-docs.ts` (a reader bug found here → fix it in its own commit and say so in `Result:`)
- **Done when:** tests: fixed price · size price · add-ons summed · discount on the base only, rounded down
  (130, 15 % → 110) · discount ended exactly at `endsAt` · missing / inactive item · inactive or missing category ·
  size gone · size sent for a fixed-price item · no size for a sized item · add-on gone · flavor gone · flavor
  total ≠ `count` · flavors sent for an item without flavors · item sold out · chosen size sold out (another size
  free) · price changed (up and down, discount ended) · sold out beats price changed · mutation check on the price
  math · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 32 tests. `soldOut` keeps the live `unitPrice` and `offerSaving`. Discount math = the app's
  `price * (100 - percent) ~/ 100` (`Math.trunc`), flavor total must equal `count` (app `canAdd`). No reader bug found

## 04 — Meal line price and status

- **Layer:** backend (pure TS)
- **Goal:** one meal line → status + live unit price (B1, B2, B12, menu M1).
- **Touch:** create `functions/src/cart/price-meal.ts`: `resolveMeal(meal, items, categories)` (options with a
  missing / inactive item, a bad doc, an inactive category or a missing size dropped; dropped default or empty slot
  → `null`) · `priceMealLine(line, resolvedMeal | null)` → `{ status, unitPrice, oldUnitPrice, outItemId }` ·
  create `functions/test/unit/cart/price-meal.test.ts`
- **Do NOT touch:** `price-item.ts`, `menu-docs.ts`
- **Done when:** tests: default picks = `meal.price` · paid pick adds its diff · diff changed → price changed ·
  missing / inactive meal · picks count ≠ slots · pick not an option of its slot (item or size) · option item
  removed → dropped → pick gone · default dropped → removed · `soldOut` flag · fixed slot out → sold out · every free
  option of a slot out, paid one left → sold out (M1) · one non-default pick out, meal not out → `mealPartOut` with
  that item id · two picks out → the first in slot order · no item discount inside a meal · mutation check · build,
  lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 40 tests. `resolveMeal` takes `Map<id, doc | null>` (null = bad doc, no key = missing). An option is out
  when its item or its size is sold out; meal out = flag or a slot with no free option that is not out (app
  `meal_display.dart`). `soldOut` / `mealPartOut` keep the live `unitPrice`. No app difference found

## 05 — Code check

- **Layer:** backend (pure TS)
- **Goal:** one code against the subtotal → its state and discount (B4, P2, Q3).
- **Touch:** create `functions/src/cart/promo.ts`: `normalizeCode(raw)` → `string | null` (null = not a valid
  shape) · `readPromoCode(data)` → typed or `null` (schema of menu 07 A1) · `checkCode({ code, doc, redeemed,
  subtotal, now })` → sealed result (`applied | belowMin | notFound | expired | used`) · create
  `functions/test/unit/cart/promo.test.ts`
- **Do NOT touch:** other `src` files
- **Done when:** tests: ` hika20 ` → `HIKA20` · bad shapes (`HI`, 21 characters, Arabic letters, `/`) → null ·
  missing doc · `active: false` · bad doc · expired at exactly `endsAt` · used · below min with `left` · exactly at
  min → applied · percent with and without cap · amount larger than the subtotal → the subtotal · order of checks
  (expired + used → expired; used + below min → used) · subtotal 0 with no min → applied 0 · mutation check · build,
  lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 71 tests. `checkCode` takes the raw doc (`undefined` = missing). Shape checked on the trimmed text before
  upper-casing (`ı` cannot become `I`). `public` / `active` required bools. `endsAt` stays a `Date` (ISO in the bill).
  `toDate` is a local copy (menu-docs does not export it): left for `@code-reviewer`

## 06 — Config and user readers

- **Layer:** backend (pure TS)
- **Goal:** read `config/loyalty`, `config/app.freeDelivery` and `users/{uid}.balance` strictly (B5, B6, B10).
- **Touch:** create `functions/src/cart/config-docs.ts`: `readLoyalty(data)` → `{ pointsPaused, pointsPerPound,
  minBalanceUse, bronzeRate }` or throws `ConfigError('loyalty')` (missing doc, bad field, no bronze tier) ·
  `readFreeDelivery(appData)` → `{ minOrder } | null` or throws `ConfigError('app')` (same rule as the app:
  missing map or `enabled: false` → null, `minOrder` not read) · `readBalance(userData)` → int (missing = 0; negative,
  fraction or wrong type → throws `ConfigError('user')`) · create `functions/test/unit/cart/config-docs.test.ts`
- **Do NOT touch:** other `src` files
- **Done when:** tests per reader: valid · each field missing / wrong type · rate 0 and 101 · free delivery off with
  a bad `minOrder` still null · `enabled` missing → throws · balance missing → 0 · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 68 tests. Every tier entry is checked (key once, rate 1-100), empty `tiers` = no bronze. Free delivery
  mirrors the app `AppConfig` (on → `minOrder` int ≥ 1). `readBalance` also throws `ConfigError('user')` for a
  missing user doc: the handler checks the user doc first (`failed-precondition`)

## 07 — Bill

- **Layer:** backend (pure TS)
- **Goal:** priced lines + code result + configs + balance → the full response (B3, B5-B9).
- **Touch:** create `functions/src/cart/bill.ts`: `buildBill({ lines, code, freeDelivery, loyalty, balance,
  useBalance })` → the response shape above (lines in request order) · create `functions/test/unit/cart/bill.test.ts`
- **Do NOT touch:** the other `cart/` files
- **Done when:** tests use the design numbers: 445 → 260 points / 13 ج.م · 80 → 40 / 2 · 240 → 140 / 7 ·
  985 → 580 / 29 · paused → `points: null` · value 0 → null · only `ok` and `priceChanged` billed · free delivery
  after the code (left, reached → 0, off → null) · balance: 0 → null, off → applied 0, below min → applied 0, more
  than the items after the code → capped, `left` (Q2: 100 vs 60 → 60 / 40) · belowMin code → no discount, savings
  without it · savings = code + item offers, balance not counted · total never below 0 · every field present ·
  mutation check · build, lint, `test:unit` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 35 tests. Input lines are `{ key, qty, type, price }` (item / meal priced result); `billedSubtotal` exported
  so 09 can check the code first. `code: CodeCheck | null` (null = no code); a bad-shape code is passed by 09 as
  `notFound`. `subtotal − discount` floored at 0 before the balance (input guard)

## 08 — Rules: `config/loyalty` and `promo_redemptions` closed

- **Layer:** backend (Rules)
- **Goal:** clients read `config/app` only; loyalty settings, redemptions and the balance stay server only (D3).
- **Touch:** `firestore.rules`: `match /config/{docId}` → `allow read: if docId == 'app'` (the app reads only
  `config/app`, checked 2026-12-18) · comment that `promo_redemptions` stays under deny-all ·
  `functions/test/rules/firestore.rules.test.ts`
- **Do NOT touch:** other rules blocks and their tests, `storage.rules`
- **Done when:** tests: `config/app` read guest ✓ signed in ✓ (existing) · `config/loyalty` get guest ✗ signed in ✗ ·
  list `config` ✗ · `promo_redemptions` own doc get / list / create ✗ · owner updates own `users/{uid}.balance` ✗ ·
  existing rules tests still pass · `npm run test:rules` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `config/{docId}` read only when `docId == 'app'`; `promo_redemptions` closed by the existing deny-all. The
  old test «allow list on config» flipped to deny (planned). Users block already denies owner writes (`balance` test
  added). Rules tests 111 / 111

## 09 — `previewCart` callable

- **Layer:** backend
- **Goal:** the handler that reads the docs and joins the pure parts (B10, B11, B13).
- **Touch:**
  - move `functions/src/auth/errors.ts` → `functions/src/core/errors.ts` (2nd user) and its test to
    `functions/test/unit/core/errors.test.ts`; `complete-profile.ts` imports it from there (no behavior change)
  - create `functions/src/cart/preview-cart.ts`: `handlePreviewCart(data, auth, now = new Date())` — no auth →
    `unauthenticated` · `parseCartRequest` → `invalid-argument` · round 1 `getAll`: `users/{uid}`, `config/app`,
    `config/loyalty`, line items and meals, `promo_codes/{CODE}` and `promo_redemptions/{uid}_{CODE}` when the code
    has a valid shape · no user doc → `failed-precondition` · round 2: meal option items and every category the
    items name · price the lines → check the code → `buildBill` · `ConfigError` → log `{ uid, code: 'config-…' }` →
    `internal` · other errors → `toHttpsError`
  - `functions/src/index.ts`: export `previewCart = onCall((request) => handlePreviewCart(request.data, request.auth))`
  - create `functions/test/functions/preview-cart.test.ts` (Firestore emulator, docs written in each test)
- **Do NOT touch:** the pure `cart/` files (a bug found → its own commit, say so in `Result:`), Rules
- **Done when:** tests: no auth · bad payload · no user doc · cart with a sized pizza + add-ons, a meal and a code →
  the full response checked field by field · code `VIP30` (private) applied · redeemed code → used · no code →
  `code: null` · missing `config/loyalty` → `internal` and nothing personal in the log · sold-out line left out of the
  bill · a read count check (spy on `getAll`, at most 2 calls) · existing 21+ function tests still pass ·
  `firebase emulators:start --only functions` lists `previewCart` · build, lint, `test:unit`, `test:functions` clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** 12 function tests (unit 467, functions 39). Collections: `combos`, `menu_items`, `menu_categories`,
  `promo_codes`, `promo_redemptions`. Round 2 also reads all `menu_categories` (user, 2026-12-18: (a)), so option
  item categories fit in 2 rounds. A bad-shape code → `notFound` with the trimmed text, no read. The `errors.ts` move landed in
  `4b7666d` (staged before the wait commit)

## 10 — Seed

- **Layer:** backend (seed)
- **Goal:** dev data to try every bill state on the Emulator and on `hika-dev`.
- **Touch:**
  - `functions/seed/menu-data.ts`: `showInCart` on every item (false by default, true on the 4 items of B14)
  - `functions/seed/seed-config.ts`: also writes `config/loyalty` (`pointsPaused: false`, `pointsPerPound: 20`,
    `minBalanceUse: 15`, `tiers: [{ key: 'bronze', rate: 3 }]`) · `--dev` with the same fixed dev project guard as
    `seed-menu.ts` (today it writes the Emulator only)
  - `functions/seed/offers-data.ts`: private `OLD10` (10 %, ended yesterday) for the expired state
  - create `functions/seed/seed-test-user.ts` + script `seed:test-user`: `--uid <uid> [--balance 100] [--dev]` →
    the user doc must exist (else exit 1 with a message) → `balance` set (merge) + `promo_redemptions/{uid}_FETEER15`
    (`orderId: 'seed'`) for the used state
- **Do NOT touch:** `src/`, Rules
- **Done when:** each script runs on the Emulator and prints what it wrote · `seed:test-user` with an unknown uid
  exits 1 and writes nothing · no prod project id anywhere in `seed/` · build, lint clean
- **Model:** Opus
- **Owner:** Claude
- **Status:** done
- **Result:** `showInCart` on all 45 items, true on `extra-fries`, `drink-can`, `extra-bbq-sauce`,
  `extra-cheese-sauce`. `seed:test-user` writes in one transaction, uid 1-128 letters / digits, args by `node:util`
  `parseArgs`. Emulator runs ok; unknown uid → exit 1, nothing written. No prod id in `seed/`

## 11 — Deploy to `hika-dev`

- **Layer:** ops
- **Goal:** `hika-dev` runs `previewCart`, the new rules and the new seed data, so 02 can be built against it.
- **Steps:** after the user's «تمام» (P3) and the merge, from `develop`: `firebase deploy --only
  firestore:rules,functions -P dev` · `seed:config --dev` · `seed:menu --dev` · `seed:offers --dev` · the user names
  the dev test account → `seed:test-user --uid <uid> --dev` · `functions:list` shows `previewCart` in `europe-west1`
- **Do NOT touch:** code · prod
- **Done when:** the steps ran · `build.md` has the log line
- **Model:** Opus
- **Owner:** Shared
- **Status:** done
- **Result:** deployed from `develop` (`7b0167e`): rules + functions (`previewCart` in `europe-west1`) · seed config,
  menu, offers · `seed:test-user --balance 100` on both dev Google accounts (the user let Build pick)

---

**Order:** 01 → 02 → 03 → 04 → 05 → 06 → 07 → 08 → 09 → 10 → `@code-reviewer` opus → PR → stop (P3) → merge → 11.
11 tasks (breakdown said 8: the pure parts are split to keep each task under ~150 lines, deploy got its own task).
