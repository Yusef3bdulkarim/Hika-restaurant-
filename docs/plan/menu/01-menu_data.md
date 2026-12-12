# Menu / 01 — Menu data

_Status: **approved** · 2026-12-11 · E1-E3 = (a) · assumptions 1-12 confirmed (user)._

- **Goal:** one live, shared, preloaded `Menu` (categories, items, meals) from Firestore, with the pure
  display rules every E4 screen needs, the rules that open it for public read, dev seed data and the
  nightly sold-out reset.
- **Branch:** `feat/menu-data` (from `develop`)
- **API:** Firestore `snapshots()` on `menu_categories`, `menu_items`, `combos` (each `where active == true`) ·
  scheduled function `resetSoldOut` (03:00 `Africa/Cairo`)
- **Out of scope:** any screen or Bloc (03+) · `promo_codes` rules (07) · favorites rules (04) · `config/app`
  opening hours / free delivery (03 / 07) · item / meal selection and price calculators (04 / 05) · meal
  sold-out derivation (05) · search normalizing (06) · image precache (03, D5)
- **Decision points for the user:** resolved below (E1-E3)

## Decisions (user, 2026-12-11: all = (a))

- **E1 Discount rounding.** Price after a percent discount is rounded **down** to a whole pound:
  `price * (100 - percent) ~/ 100` (15 % of 130 → 110). The customer never pays more than the shown
  percent. The order callable (E6) must use the same rule
- **E2 Bad document.** A doc that fails parsing is **left out**, the rest of the menu shows. A meal option that
  points at a missing item, or a size the item does not have, is dropped; a meal whose default option or
  whole slot is dropped is left out
- **E3 Seed target.** `seed-menu` writes to the Emulator by default, and to `hika-dev-3fb2e` with `--dev`
  (gcloud ADC). The project id is hard-coded to dev: the script can never write prod

## Assumptions (user confirmed, 2026-12-11)

1. Feature folder `lib/features/menu/` (data · domain). Entities are pure Dart + `equatable`
2. Prices are whole pounds (`int`). Firestore numbers are read as `num`: a whole double (`130.0`) is
   accepted as `int`, a fraction (`130.5`) fails the doc
3. An item has **exactly one of** `price` (fixed) or `sizes` (1-3, keys `small` `medium` `large`, unique)
4. Flavors (فطير حلو فور سيزون): `flavors { count, options [{ id, name }] }` = pick **exactly** `count`, the same
   flavor may repeat (design «يمكن اختيار النكهة نفسها أكثر من مرة»)
5. A discount applies to the item price or every size, not to add-ons and not inside meals. It is active
   while `now < endsAt`. The helpers take `now`, so a discount ends on screen without a new snapshot
6. Meal price is fixed: `price` = the default picks · `oldPrice?` (> `price`) gives «توفير N ج.م» ·
   slot option `priceDiff ≥ 0`, the default option's `priceDiff == 0` · a fixed slot has exactly 1 option
7. Meal subtitles are derived (slot names «صاروخ + بطاطس + صوص», default item names on the menu card) →
   no description field on `combos`
8. `menu_categories` gets `imageUrl?` now (Home category circles, 08), so the schema is final here
9. Required fields fail loudly: `name` `order` `soldOut` `isBestSeller` `isNew` (items) · `name` `order`
   (categories) · `name` `price` `order` `soldOut` `slots` (meals). Optional and absent = none:
   `imageUrl` `description` `discount` `flavors` `addons` `oldPrice` `sizeKey`
10. An item whose category is missing or inactive is left out · a category with no items is left out ·
    lists sort by `order`, then `id` (stable)
11. Offline first launch: an empty menu that came from the cache → `NetworkFailure` (screens show
    offline empty). An empty menu from the server → `ApiSuccess(Menu)` with no categories
12. `stream_transform` (in use) `combineLatestAll` joins the 3 snapshots. No new package

## Firestore schema (final)

```
menu_categories/{id}   name · order int · active bool · imageUrl?
menu_items/{id}        categoryId · name · description? · imageUrl? · order · active
                       price?  |  sizes [{ key: small|medium|large, price, soldOut }]   // exactly one
                       addons? [{ id, name, price }] · flavors? { count, options [{ id, name }] }
                       discount? { percent 1-99, endsAt timestamp } · isBestSeller · isNew · soldOut
combos/{id}            name · imageUrl? · price · oldPrice? · order · active · soldOut
                       slots [{ name, fixed, defaultItemId, options [{ itemId, sizeKey?, priceDiff }] }]
```

---

## 01 — Menu entities

- **Layer:** domain
- **Goal:** pure entities for the whole menu.
- **Touch:** create under `lib/features/menu/domain/entities/`:
  - `menu_item.dart`: `MenuItem` (`id` `categoryId` `name` `description?` `imageUrl?` `price?` `sizes`
    `addons` `flavors?` `discount?` `isBestSeller` `isNew` `soldOut`) · `enum SizeKey { small, medium, large }` ·
    `ItemSize` (`key` `price` `soldOut`) · `Addon` (`id` `name` `price`) · `FlavorGroup` (`count` `options`) ·
    `FlavorOption` (`id` `name`) · `ItemDiscount` (`percent` `endsAt`)
  - `meal.dart`: `Meal` (`id` `name` `imageUrl?` `price` `oldPrice?` `soldOut` `slots`) · `MealSlot`
    (`name` `fixed` `options` `defaultOption`) · `MealOption` (`item` = resolved `MenuItem`, `size?` = `ItemSize`, `priceDiff`)
  - `menu.dart`: `MenuCategory` (`id` `name` `imageUrl?` `items`) · `Menu` (`categories` `meals`,
    `MenuItem? itemById(String id)`, `bool get isEmpty`)
  - `test/features/menu/domain/entities/menu_test.dart`
- **Do NOT touch:** anything outside the new files.
- **Tests:** `itemById` → `should return the item when the id is in any category` · `should return null when the
  id is unknown` · `isEmpty` → `should be true when there are no categories and no meals`
- **Done when:** analyze clean, tests pass, no `package:flutter` import.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 02 — Display rules

- **Layer:** domain
- **Goal:** the pure rules shared by Menu, Item, Search, Offers and Home.
- **Touch:**
  - create `lib/features/menu/domain/utils/menu_item_display.dart`: `extension MenuItemDisplay on MenuItem`:
    - `ItemDiscount? discountAt(DateTime now)` (active while `now < endsAt`)
    - `static int discounted(int price, int percent)` → E1 floor (or a top-level `discountedPrice`)
    - `PriceTag priceAt(DateTime now)` → `({int price, int? oldPrice, bool startsFrom})`: fixed price, or the
      lowest **available** size (`startsFrom` when more than one size), discount applied, `oldPrice` = before discount
    - `ItemBadge? badgeAt(DateTime now)`: `sealed class ItemBadge` → `DiscountBadge(percent)` → `NewBadge` →
      `BestSellerBadge` (one badge, this priority)
    - `bool get isSoldOut`: `soldOut` or every size sold out
    - `bool get opensDetails`: more than one size or `flavors != null` (Menu `+` rule, P2; add-ons alone do not)
  - top-level `List<MenuItem> soldOutLast(List<MenuItem> items)`: stable, available first
  - `test/features/menu/domain/utils/menu_item_display_test.dart`
- **Do NOT touch:** entities (01).
- **Tests:** floor (`130, 15 → 110`) · discount active / ended exactly at `endsAt` · price fixed · starts-from
  skips a sold-out size · one size → no `startsFrom` · discount sets `oldPrice` · badge priority (3 cases + none) ·
  `isSoldOut` (flag · all sizes out · one size left) · `opensDetails` (sizes · flavors · add-ons only · fixed) ·
  `soldOutLast` keeps order inside each group
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 03 — Repository contract + use cases

- **Layer:** domain
- **Goal:** the menu stream contract and its two use cases.
- **Touch:**
  - create `lib/features/menu/domain/repositories/menu_repository.dart`: `void startSync()` (starts the live
    listener once; after the listener ended with an error, starts it again) · `Stream<ApiResult<Menu>> watchMenu()`
    (latest value at once if any, then every change; does not start the listener)
  - create `lib/features/menu/domain/usecases/start_menu_sync.dart` (`void call()`) and `watch_menu.dart`
    (`Stream<ApiResult<Menu>> call()`) — not `UseCase` (sync / stream, like `WatchSession`)
  - tests for both under `test/features/menu/domain/usecases/`
- **Do NOT touch:** data layer, DI.
- **Tests:** `should call startSync on the repository when called` · `should forward the repository stream when called`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 04 — Category + item parsing

- **Layer:** data
- **Goal:** turn one Firestore doc map into a `MenuCategory` header or a `MenuItem`, failing loudly.
- **Touch:**
  - create `lib/features/menu/data/models/menu_item_model.dart`:
    `({MenuItem item, int order}) menuItemFromJson(String id, Map<String, dynamic> json)` (`order` kept for sorting) ·
    `({String id, String name, int order, String? imageUrl}) categoryFromJson(String id, Map<String, dynamic> json)`
  - shared readers in `lib/features/menu/data/models/json_readers.dart`: `readInt` (whole `num` only, A2) ·
    `readNonEmptyString` · `readOptionalList`
  - `test/features/menu/data/models/menu_item_model_test.dart`
- **Do NOT touch:** entities, display rules.
- **Tests:** full item · fixed price · sizes · `130.0` accepted · `130.5` throws · both `price` and `sizes` throw ·
  neither throws · unknown or duplicate size key throws · percent 0 / 100 throws · flavors `count` 0 or empty
  options throws · duplicate add-on id throws · missing `soldOut` throws · empty name throws · absent optionals → null / empty
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 05 — Meal parsing

- **Layer:** data
- **Goal:** turn a `combos` doc map into an unresolved meal row (item ids, not items yet).
- **Touch:**
  - create `lib/features/menu/data/models/meal_model.dart`: `MealRow mealFromJson(String id, Map<String, dynamic> json)`
    (record with slots of `({String itemId, SizeKey? sizeKey, int priceDiff})`)
  - `test/features/menu/data/models/meal_model_test.dart`
- **Do NOT touch:** `menu_item_model.dart` except reusing `json_readers.dart`.
- **Tests:** full meal · `oldPrice` ≤ `price` throws · empty `slots` throws · empty slot options throws ·
  `defaultItemId` not in options throws · default `priceDiff` ≠ 0 throws · fixed slot with 2 options throws ·
  negative `priceDiff` throws · duplicate `itemId` in a slot throws
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 06 — Menu assembly

- **Layer:** data
- **Goal:** build one `Menu` from the 3 raw doc lists, applying E2 and assumptions 10-11.
- **Touch:**
  - create `lib/features/menu/data/mappers/menu_mapper.dart`: `Menu toMenu({categories, items, meals})` where each is
    a `List<({String id, Map<String, dynamic> data})>`. Parse each doc in `try` → left out on `FormatException`,
    `TypeError` or `ArgumentError`. Then: items grouped under their category, sort (`order`, `id`), empty categories
    out, meal options resolved against the items (E2), meals sorted
  - `test/features/menu/data/mappers/menu_mapper_test.dart`
- **Do NOT touch:** models (04 / 05).
- **Tests:** happy path order · bad item left out, others kept · item with unknown category left out · empty
  category left out · order tie → by id · meal option with missing item dropped · option size not on the item
  dropped · sized item option without `sizeKey` dropped · default option dropped → meal out · slot emptied → meal out ·
  bad meal doc left out
- **Done when:** analyze clean, tests pass.
- **Model:** Opus · **Owner:** Claude · **Status:** done

## 07 — Remote data source

- **Layer:** data
- **Goal:** one stream of the 3 live collections.
- **Touch:**
  - create `lib/features/menu/data/data_sources/menu_remote_data_source.dart`: `Stream<MenuRaw> watchMenu()` where
    `MenuRaw = ({List<…> categories, List<…> items, List<…> meals, bool fromCache})` · 3 `where('active', isEqualTo: true).snapshots()`
    joined with `combineLatestAll` · `fromCache` = any snapshot `metadata.isFromCache` · `discount.endsAt`
    `Timestamp` → `DateTime` (domain stays free of `cloud_firestore`, like `AppConfigRemoteDataSource`)
  - `test/features/menu/data/data_sources/menu_remote_data_source_test.dart` (mocktail mocks, same style as app_config)
- **Do NOT touch:** repository, DI.
- **Tests:** `should emit after all 3 collections emitted` · `should emit again when one collection changes` ·
  `should set fromCache when any snapshot is from cache` · `should convert endsAt Timestamp to DateTime` ·
  `should pass doc ids with the data` · `should forward a snapshot error`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 08 — Repository: shared live stream

- **Layer:** data
- **Goal:** `MenuRepositoryImpl` keeps one listener and the latest value for every subscriber (D1, D5).
- **Touch:**
  - create `lib/features/menu/data/repositories/menu_repository_impl.dart`: broadcast controller + `_latest` ·
    `startSync()` no-op while listening · each raw value → `toMenu` → empty and `fromCache` → `ApiFailure(NetworkFailure())`,
    else `ApiSuccess(menu)` · stream error → `mapFirebaseException` (other → `ServerFailure`), listener cleared so the
    next `startSync()` restarts · `watchMenu()` gives `_latest` first then live values, with no value missed between the two
  - `test/features/menu/data/repositories/menu_repository_impl_test.dart`
- **Do NOT touch:** data source, mapper.
- **Tests:** second `startSync` does not listen twice · success value · empty from cache → `NetworkFailure` ·
  empty from server → success · error → mapped failure · after error `startSync` listens again · late subscriber gets
  latest at once · two subscribers get the same value · nothing emitted before `startSync`
- **Done when:** analyze clean, tests pass.
- **Model:** Opus · **Owner:** Claude · **Status:** done

## 09 — Wiring + preload

- **Layer:** wiring
- **Goal:** DI for the menu stack, and the stream starts at app start (D5).
- **Touch:**
  - `lib/core/di/injection.dart`: `MenuRemoteDataSource`, `MenuRepository` (lazy singletons: one listener for the
    app life), `StartMenuSync`, `WatchMenu`
  - `lib/bootstrap.dart`: `sl<StartMenuSync>()()` after `await sl.allReady()`, before `runApp` (sync call, the
    splash is not delayed)
  - `test/core/di/injection_test.dart`: resolve checks
- **Do NOT touch:** router, Blocs, pages.
- **Tests:** `should resolve WatchMenu and StartMenuSync` · `should return the same MenuRepository each time`
- **Done when:** analyze clean, all tests pass, app starts on device (dev) with no error.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done (device start check by the user pending)

## 10 — Firestore rules

- **Layer:** backend
- **Goal:** public read, no client write on the 3 menu collections.
- **Touch:**
  - `firestore.rules`: `match /menu_categories/{id}`, `/menu_items/{id}`, `/combos/{id}` → `allow read: if true;
    allow write: if false;`
  - `functions/test/rules/firestore.rules.test.ts`: new `describe('firestore.rules (menu)')`
- **Do NOT touch:** `users`, `config` rules, other collections.
- **Tests (per collection):** get + list allowed for guest and signed-in · create / update / delete denied for both
- **Done when:** `npm run test:rules` passes, lint clean.
- **Model:** Opus · **Owner:** Claude · **Status:** done

## 11 — Seed script

- **Layer:** backend (dev tool)
- **Goal:** fill the menu from the design samples (A4), to the Emulator or dev (E3).
- **Touch:**
  - create `functions/seed/menu-data.ts`: 9 categories (بيتزا فطير فطير حلو صاروخ كريب باستا حواوشي مشروبات إضافات) ·
    items and prices from `M4-11` `M4-12` `M4-13` (pizzas with sizes 170 / 220 / 270 style, فطير حلو فور سيزون with
    flavors count 4, صاروخ list with جمبري +30 in the meal, تونة sold out, حواوشي both sold out, بيتزا تونة 20 % off,
    `isNew` / `isBestSeller` as in the pages) · 2 meals (وجبة الفرد 160 / 180, كومبو السهرة 265 / 295 with a fixed pizza
    slot). Missing prices = a value in the design range, marked in a comment. Descriptions with no punctuation.
    Fixed readable doc ids, so a re-run overwrites
  - create `functions/seed/seed-menu.ts`: Emulator by default · `--dev` → ADC on `hika-dev-3fb2e` (no emulator host) ·
    batched `set` · prints counts
  - `functions/package.json`: `"seed:menu": "node seed/seed-menu.ts"`
- **Do NOT touch:** `seed-config.ts`, any prod setting.
- **Tests:** none (dev tool, like `seed-config`); check = run on the Emulator and every doc parses in the app (no doc
  left out, task 06 rules)
- **Done when:** lint clean, `npm run seed:menu` fills the Emulator, the app with `USE_EMULATOR=true` gets a full `Menu`.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done (app run with `USE_EMULATOR=true` by the user pending)

## 12 — Nightly sold-out reset

- **Layer:** backend
- **Goal:** «يعود غدا» comes true without the owner (D3).
- **Touch:**
  - create `functions/src/menu/reset-sold-out.ts`: `resetSoldOut(db)` reads all `menu_items` and `combos`, and in one
    batch sets `soldOut: false` and every `sizes[].soldOut: false` only on docs that have one `true` (no write otherwise)
  - `functions/src/index.ts`: `export const resetSoldOut = onSchedule({ schedule: '0 3 * * *', timeZone: 'Africa/Cairo' }, …)`
    (global options give region + max instances)
  - `functions/test/functions/reset-sold-out.test.ts` (Firestore Emulator) · `functions/test/unit/index.test.ts`: schedule + time zone
- **Do NOT touch:** auth functions, rules.
- **Tests:** item flag cleared · one size cleared, others kept as is · meal flag cleared · docs with nothing sold out
  not written (`updateTime` unchanged) · other fields kept · endpoint schedule `0 3 * * *` `Africa/Cairo`
- **Done when:** build, lint, `test:unit`, `test:functions` pass.
- **Deviation:** an unchanged write keeps `updateTime`, so the «not written» check uses the returned count of
  cleared docs instead; the scheduled function logs it (`logger.info`).
- **Model:** Opus · **Owner:** Claude · **Status:** done

## 13 — Ops: deploy dev + seed dev

- **Layer:** ops (no code)
- **Goal:** dev has the rules, the function and the data for the device run in 03.
- **Steps:** `firebase deploy --only firestore:rules,functions -P dev` (first scheduled function enables Cloud Scheduler) ·
  `functions:list` shows `resetSoldOut` · `gcloud auth application-default login` if needed → `npm run seed:menu -- --dev` ·
  app (dev, no emulator) gets the menu. **Prod:** rules + function deploy with the E4 release, prod data waits for the
  restaurant (A4)
- **Done when:** the steps above checked, noted in `docs/progress.md`.
- **Model:** Sonnet · **Owner:** Shared (user approves each deploy) · **Status:** done (dev app run by the user pending)

---

## Review fix (`@code-reviewer` opus, 2026-12-11: PASS WITH NITS)

User decision (2026-12-11): fix #1 + #2 in task 14 · #3-#6 accepted, not fixed:
- #3 no rules test that sub-collections stay closed (`menu_items/doc1/private/x`)
- #4 `resetSoldOut` 500-write batch limit is only a comment
- #5 `allow read: if true` also exposes `active == false` docs (matches the plan)
- #6 `functions/seed/` not in `firebase.json` functions `ignore`

**Note for the 03 plan:** after an empty-cache `NetworkFailure` the listener is still alive and `startSync()` is a
no-op → retry should keep watching, not reset to loading.

## 14 — Review fix: repeated failures + restart test

- **Layer:** data
- **Goal:** a retry that fails the same way still reaches the UI (#1), and the restart test proves values flow
  after the restart (#2).
- **Touch:**
  - `menu_repository_impl.dart`: `_emit` skips only an `ApiSuccess` equal to `_latest`; failures are always emitted
  - `menu_repository_impl_test.dart`: new test `should emit the failure again when the restarted listener fails the
    same way` (written first, fails before the fix) · restart test also pushes `_fullRaw` on `sources[1]` and expects
    `[ServerFailure, _fullMenu]` on a subscriber attached before the error
- **Do NOT touch:** data source, mapper, use cases, DI.
- **Done when:** analyze clean, all tests pass.
- **Model:** Opus · **Owner:** Claude · **Status:** done

---

**Order:** 01 → 02 → 03 → 04 → 05 → 06 → 07 → 08 → 09 · 10 / 11 / 12 any time after 04 · 13 last · 14 after the review.
**14 tasks** (breakdown said ~7: parsing, assembly and backend split to keep each task small; 14 = review fix).
**Review:** `@code-reviewer` **opus** on `git diff develop...HEAD` before the PR (breakdown).
