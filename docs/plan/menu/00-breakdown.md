# E4 — Menu · Breakdown

_Status: **approved** · 2026-12-11 · D1-D4 = (a) · A1-A8 confirmed.
Built on the design review `00-design-review.md` (M4-11 ✓ · M4-12 ✓ · M4-14 ✓ · M3-09 ✓ · M4-13 pulled, visual review pending · M3-08 ✓ 2026-12-17) and the photo identity `00-photo-identity.md`._

Goal: anyone browses the whole menu, opens an item or a meal, builds it with a live price and adds it to the cart.
Search and Offers run on the same saved menu. Home v1 comes last, after its design review.

## Flow

```
Menu tab (M4-11) ── tap row / sized + / meal + ──▶ Item (M4-12) or Meal (M4-13) ── add ──▶ pop + snackbar + badge pulse
     │  simple +  ──▶ gate ──▶ add + stepper + fly to cart
     ├─ search icon ──▶ Search (M3-09) ──▶ Item / Meal
Home (M3-08, last) ── search pill ──▶ Search · offers «عرض الكل» ──▶ Offers (M4-14) ──▶ Item / cart code
Guest: add · stepper · favorite · «استخدام» code ──▶ requireAccount (E3 08) ──▶ continue after sign-in
```

## Design sources (`docs/brief/design/project/`)

| Area | Pages | Review |
|---|---|---|
| Menu | `M4-11-*` (13) | ✓ P1-P8 |
| Item | `M4-12-*` (17) | ✓ Q1-Q7 + redesign |
| Meal | `M4-13-*` (6) | R1-R7 prompt run · **visual review + photo step 5 pending** |
| Offers | `M4-14-*` (ticket wallet) | ✓ S1-S10 (S8-S10 behavior) |
| Search | `M3-09-*` (8) | ✓ V1-V10 (V9 V10 behavior) |
| Home | `M3-08-*` (24, `Order*` `Reorder*` = E8 v2) | ✓ full redesign 2026-12-17 |
| States | `M3-00-States` · `M4-00-States` | offline policy applied |

## Sub-features (in order)

| # | Sub-feature | Branch | Contents | Depends on | ~Tasks |
|---|---|---|---|---|---|
| 01 | `menu_data` | `feat/menu-data` | Domain entities (pure Dart): `Menu`, `MenuCategory`, `MenuItem` (+ `ItemSize`, `Addon`, `FlavorGroup`, `ItemDiscount`, flags `isBestSeller` `isNew` `soldOut`), `Meal` (+ `MealSlot`, slot options = item refs + price diff, fixed slot) · models `fromFirestore` (fail loudly) · `MenuRemoteDataSource` (D1) · `MenuRepository.watchMenu()` → `Stream<ApiResult<Menu>>`, one shared stream with the latest value for every screen · use case `WatchMenu` · **preload (D5):** use case `StartMenuSync` called once in the bootstrap after Firebase init (not awaited, splash not delayed), the repository keeps the latest `Menu` in memory and a new subscriber gets it at once · pure domain helpers used by 03-07: badge priority (discount → جديد → الأكثر طلبا), «يبدأ من» price, sold-out last ordering · Firestore rules: public read, no client write + rules tests · seed script (dev only, data from the brief module 4 + design samples, descriptions without punctuation) · sold-out reset (D3) | E2 | 7 |
| 02 | `cart_core` (D2) | `feat/cart-core` | **Plan `02-cart_core.md` (C1-C4).** `CartLine` entity (item or meal, size, add-ons, flavors, slot picks, note, qty 1-20, name + unit price snapshot) + identity key merge · one cart per account (`cart_{uid}`, `shared_preferences` JSON) · repository + use cases (load, add, change qty, set promo code) · global `CartBloc` (`registerLazySingleton`, above the router, follows `AuthBloc`) · cart tab badge = pieces + pulse · snackbar «تمت الإضافة إلى السلة» + «عرض السلة» · `addToCart` helper: `requireAccount` before any cart write · **moved:** fly to cart + cart tab key → 03 (C4) · remove line use case → E5 · **not here (E5):** cart screen, edit from cart, promo validation, price summary | 01, E3 08 | 9 |
| 03 | `menu_screen` | `feat/menu-screen` | **Plan `03-menu_screen.md` (M1-M4).** Menu tab per `M4-11` · `MenuBloc` (factory, `emit.forEach` on `WatchMenu`) · header + search icon · sticky text tabs + scroll spy («الوجبات» «الأكثر طلبا» then categories) · meals carousel · «الأكثر طلبا» row · list row (96 px thumb or placeholder, one badge, price / «يبدأ من» + struck old price) · sold out last + faded · category sold-out line · `+` rule: sized item / meal → push page, simple item → gate → add → stepper (P2, R6) · fly to cart from the row + cart tab key (moved from 02, C4) · closed banner (needs `AppConfig` opening hours, task here) · states: loading skeleton, offline empty, error + retry, no cached-data banner · **remove the shell `OfflineBar`** (offline policy) · routes for item / meal pushed on the root navigator with `MaterialPage` (go_router 18 known issue) + recheck push slide and predictive back on device | 01, 02 | 18 |
| 04 | `item_details` | `feat/menu-item` | **Plan `04-item_details.md` (I1-I4).** Item page per `M4-12` · domain `ItemSelection` + `PriceCalculator` (pure: size, add-ons, flavor counts, qty → total; required choices check) · `ItemDetailsBloc` · cream stage hero + collapsed bar · visual size picker (preselected size Q5, size out «نفد اليوم», missing sizes hidden) · add-ons with «N إضافات أخرى» in place · flavors with counters, max + snackbar, red hint, tap on the missing button scrolls to flavors and flashes the hint (Q6) · notes row 140 · stepper 48 px · add → gate → cart → pop + feedback (Q7) · sold out + 3 similar items · removed item · loading / error · favorite heart: gate + `users/{uid}/favorites/{itemId}` direct write + rules + rules tests · font 130 | 01, 02 | 16 |
| 05 | `meal_details` | `feat/menu-meal` | **M4-13 review done 2026-12-14; planned before photo step 5 (user).** Meal page per `M4-13` · domain `MealSelection` (slot picks, price diff, default-out auto swap to a same-price option, meal out when a fixed component or every option of a slot is out) · `MealDetailsBloc` · slot rows + swap sheet · notes · add → gate → cart · meal out + «وجبات أخرى» · loading / error · no favorite heart (D4) · **plan `05-meal_details.md` (M1-M4)** | 01, 02, 04 | 11 |
| 06 | `search` | `feat/menu-search` | **Plan `06-search.md` (S1-S4).** Search page per `M3-09` · route `/search` pushed (Menu search icon now, Home pill in 08) · pure `SearchMenu` (V10: from 2 chars, ignore tashkeel and end spaces, أ إ آ → ا, ة → ه, ى → ي, name + meal components) · results order V6 · highlight only the matched part in brand red, same weight (V7, check Arabic joining on device) · `SearchBloc` (`restartable`) · recent searches local (V9: save on result open or keyboard search, newest first, no duplicates, max 8) · «الأكثر طلبا» chips = best sellers → item page · no results · loading / offline empty / error from the menu stream | 01, 03 | 12 |
| 07 | `offers` | `feat/menu-offers` | **Plan `07-offers.md` (O1-O3).** Offers page per `M4-14` ticket wallet · route `/offers` pushed · public codes (A5) + discounted items from the menu · `OffersBloc` · tickets (red stub, code body / item body, sold out last) · chips الكل / أكواد / أصناف (filter) · «ينتهي قريبا» group (≤ 3 days, relative words) then «كل العروض» by end date · «استخدام» → gate → `CartBloc` sets the code → «سيطبق في السلة» · another code → replaced + snackbar · free delivery strip (`AppConfig` free delivery fields, task here) · cap line only for percent codes · notifications row + empty «تفعيل إشعارات العروض» **hidden until E11** (S8) · filter empty · empty / loading / error | 01, 02 | 16 |
| 08 | `home` (v1) | `feat/menu-home` | **Last. Plan `08-home.md` (K1 K2), approved 2026-12-17.** Red header (greeting, free delivery line, search pill → `/search`) · one operational alert (closed → last call → kitchen busy, `AppConfig`) · banners (max 5, by hand, Firestore `banners`) · category tiles 4 × 2 → Menu tab at that category · best sellers · meals · offers tickets → `/offers` · loading / offline empty / error. Not in v1: active order, previous order (E8), points line (E9), bell (E11) | 03, 06, 07 | 18 |
| 10 | `fewer_start_reads` | `feat/fewer-start-reads` | **Plan `10-fewer_start_reads.md` (P1 P2), approved 2026-12-26.** The menu, banners, public codes and areas in one ready made doc `public/catalog`: 72 reads a start → 1 · six triggers keep it up to date · `previewCart` and `placeOrder` price from it · the source collections become server only | checkout_payment/11 | 8 |

**Total ≈ 107 tasks** (02 = 9, 03 = 18, 04 = 16, 05 = 11, 06 = 12, 07 = 16, 08 = 18 after their plans; 03-15 … 03-17 added from the device run, 03-18 from the branch review). Main line 01 → 02 → 03 → 04. 06 and 07 can run after 03 in any order. 05 waits for the design; 08 is last.

## Firestore schema (draft, final in plan 01)

```
public/catalog         ← public read, written by triggers only (10): { categories, items, meals, banners, codes, areas }, each { [id]: the doc }
menu_categories/{id}   ← server only since 10 (public read before)
  name string · order int · active bool
menu_items/{id}        ← server only since 10
  categoryId · name · description · imageUrl? · thumbUrl? · order · active
  price? (fixed)  |  sizes [{ key: small|medium|large, price, soldOut }]   // one of the two
  addons [{ id, name, price }] · flavors? { max, options [{ id, name }] }
  discount? { percent, endsAt } · isBestSeller · isNew · soldOut
combos/{id}            ← server only since 10 (UI name «الوجبات»)
  name · imageUrl? · thumbUrl? · price · oldPrice · order · active · soldOut
  slots [{ name, fixed, defaultItemId, options [{ itemId, sizeKey?, priceDiff }] }]
promo_codes/{code}     ← server only since 10, the public ones are in `public/catalog`; validation stays a callable (E5)
users/{uid}/favorites/{itemId}   ← owner read / create / delete (04)
config/app             + openingHours · kitchenBusy · freeDelivery { enabled, minOrder }   (03 / 07 / 08)
```

## Decisions (user, 2026-12-11: all = (a))

- **D1 Menu reads.** (a) Live `snapshots()` on the 3 menu collections, one shared stream in the repository:
  sold out shows right away, Firestore cache serves it offline · (b) one `get()` per app open: fewer reads,
  sold out shows only after a restart or pull to refresh. Small menu, one branch → read cost is low.
  _Changed 2026-12-26 (user, 10 P1): still live, from one doc `public/catalog` in place of the 3 collections_
- **D2 Cart core.** (a) A small `cart_core` in E4 (lines, local save, `CartBloc`, badge, add feedback), E5 keeps
  the cart screen, edit, promo validation, summary — E4 can be tried end to end · (b) E4 add buttons do nothing
  until E5 — keeps E5 whole, but Menu / Item / Offers stay untestable on device
- **D3 Sold out reset.** (a) `soldOut` bool + a scheduled function that clears it at closing (03:00 Cairo, after
  the last order): «يعود غدا» is true without the owner touching it · (b) owner clears it by hand in the console
- **D4 Meal favorite.** The overview says favorites = items only, the reviewed M4-13 (R1) shows a heart.
  (a) hide the heart on the meal page in code · (b) allow meal favorites (favorites screen in E10 shows both)

- **D5 Preload** (user, 2026-12-11). The menu stream starts at app start, not when the Menu tab opens: later
  launches get the menu from the Firestore cache in milliseconds · first launch loads while the user is on Welcome /
  Home · Menu, Item, Search, Offers and Home read the same in-memory value, no second load · skeleton only on a
  first launch with a slow network · image precache for the first category's thumbs → plan 03 M2: none now
  (photos are placeholders), revisit when real photos land

## Assumptions (user confirmed, 2026-12-11)

- A1 Guest: Menu, Item, Meal, Search, Offers open freely; add, stepper, favorite and «استخدام» go through `requireAccount` (E3 A1)
- A2 Item, Meal, Search and Offers are pushed on the root navigator (no bottom nav), back returns to the caller
- A3 Photos: `imageUrl` (big) and `thumbUrl` (small, 468, `app_shell/05`, 2026-12-26; missing = the big one) nullable, placeholder until the real photos (photo identity steps 4-5); not blocking any task
- A4 Seed data: from the Design Brief artifact module 4 (read during plan 01) + design samples, dev project only; prod waits for the restaurant data
- A5 Offers codes come from `promo_codes` docs with `public == true` (since 10: from their copy in `public/catalog`, made by a trigger); server-only fields stay in another collection or the callable (E5)
- A6 «الأكثر طلبا» everywhere (Menu, Search chips, Home) = admin flag `isBestSeller`; no search analytics (V5)
- A7 «جديد» = admin flag `isNew`; discount ends by itself at `endsAt`
- A8 No new packages: scroll spy with `ScrollController` + keys, local storage = `shared_preferences`, images = `cached_network_image` (all in use)

## Doc updates on approval (✓ done 2026-12-11)

- `00-project-overview.md`: Offers = codes + discounted items (meals leave Offers) · offline: no cached-data banners (offline policy)
- `00-architecture.md` §3: `offlineCached` stays internal, no banner · `CartBloc` global from E4 (if D2 a)
- `00-roadmap.md`: E4 row (cart core, search / offers / home inside E4) · E5 row (cart core moved out if D2 a)

## Not in E4

Cart screen, edit from cart, promo validation, price summary (E5) · favorites screen (E10) · offer notification
switch (E11) · Home active order / loyalty / previous order (E8 / E9) · admin menu editing (the admin app, E12).

## Review

`@code-reviewer` per sub-feature on `git diff develop...HEAD`: **opus** for 01 (rules + scheduled function),
02 (cart = money path), 07 (rules) and 08 (rules + auth change), **sonnet** for the rest. Manual run on device after 03, 04, 07, 08.
