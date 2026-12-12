# Menu / 03 — Menu screen

_Status: **approved** · 2026-12-12 · M1-M4 = recommended · assumptions 1-10 confirmed (user)._

## Context

01 gave a live, preloaded `Menu` and 02 a global cart, but the Menu tab is still a placeholder. This
sub-feature builds the Menu tab per `M4-11` (reviewed P1-P8 + offline policy) so a user can browse the whole
menu, add simple items straight from the list, and reach the item / meal pages (placeholders until 04 / 05).
It also takes the fly-to-cart moved from 02 (C4), the closed banner (needs opening hours in `AppConfig`) and
the removal of the shell `OfflineBar` (offline policy).

- **Goal:** Menu tab per `M4-11`: sections with sticky tabs and scroll spy, quick add + stepper for simple items,
  push to item / meal for the rest, closed banner, loading / offline empty / error / empty states.
- **Branch:** `feat/menu-screen` (from `develop` at `0367ef9`, already made)
- **API:** none new. Reads `WatchMenu` / `StartMenuSync` (01), `CartBloc` (02), `AppConfigBloc` (`config/app`,
  2 new optional fields)
- **Out of scope:** search icon + `/search` (06, M3) · real item / meal pages (04 / 05) · image precache (M2) ·
  floating cart bar (P4) · Home «categories → Menu at that category» (08) · removing `ConnectivityBloc` or the
  `OfflineBar` widget (still used by `HikaStatusView`) · prod config values (wait for the restaurant)
- **Decision points for the user:** resolved (M1-M4)

## Decisions (user, 2026-12-12: all = recommended)

- **M1 Closed.** `config/app` gets `openingHours { opens: 'HH:mm', closes: 'HH:mm' }` (device local time, may
  cross midnight: 11:00 → 03:00) + `closedNow` bool (manual close). Fields missing → no banner, ever. Present
  but bad → the config fails loudly (as today). The banner is worked out again every minute; `closedNow` is
  seen on the next app start only (config is read once in the splash)
- **M2 Precache.** None now (photos are placeholders, A3). Revisit when real photos land
- **M3 Search icon.** Added in 06 with `/search`. 03 header = title only
- **M4 Row stepper.** Counts and changes only the plain line the `+` adds (no add-ons, no note). Other lines of
  the same item are changed from the cart (E5)

## Assumptions (user confirmed, 2026-12-12)

1. Tabs in order: «الوجبات» (if any meals) · «الأكثر طلبا» (if any best seller available) · each category
   with at least one item. Empty sections are not shown
2. «الأكثر طلبا» row = `isBestSeller` items that are not sold out, in category order. Meals: sold out last,
   faded, no `+`
3. Category header = name + count («صنف واحد» «صنفان» «5 أصناف» «13 صنفا», ICU plural on all items). All items
   sold out → line «نفدت أصناف هذا القسم اليوم» under the title
4. Tap a row / card → item or meal page (sold out too: 04 shows the sold-out view). `+` on a sized / flavored
   item (`opensDetails`) → item page · `+` on a meal → meal page · `+` on a simple item → `addToCart` (gate) →
   fly to cart → the `+` becomes the stepper
5. Quick line: `ItemLine(itemId, name, qty 1, unitPrice = priceAt(now).price, size = the single size if the
   item has exactly one, else null)`. Stepper `+` / `−` send `CartLineQtyChanged` (no snackbar, `+` disabled
   at 20, `−` at 1 → trash removes). The stepper shows only when that line is in the cart
6. Routes `/item/:id` and `/meal/:id`: top level (root navigator, no bottom nav, A2), `MaterialPage` (go_router
   18 known issue), placeholder pages until 04 / 05
7. Fly to cart: a small copy of the thumb flies from the row to the cart tab (~600 ms) after `addToCart`
   returns `true`, then the badge pulse (02) runs. Reduced motion → no fly. Target = a `GlobalKey` on the cart
   tab, passed to `HikaBottomNav` by `ShellPage`
8. Closed banner: «مغلق الآن» + «نفتح 11:00 ص» + «يمكن الطلب لوقت لاحق». Manual close (`closedNow`) shows no
   «نفتح» line (we do not know when the owner reopens). Adding stays open while closed (later order, E6).
   `opens == closes` in the config → fails loudly
9. States from the `MenuBloc` (`ViewStatus`): no value yet → skeleton (`M4-11-Loading`) · `NetworkFailure`
   with no menu → offline empty (`M4-11-OfflineEmpty`) · other failure with no menu → error + «إعادة المحاولة»
   (sends `StartMenuSync`) · success but empty → empty view (new key «لا توجد أصناف الآن») · a failure after a
   menu was shown keeps the menu (no banner, offline policy)
10. The live menu changes under the user (sold out, new item): tabs and sections rebuild, the `TabController`
    is made again only when the tab count changes, the scroll position is kept

## Tasks (domain → data → presentation → wiring)

### 01 — Menu sections (pure)
- **Layer:** domain
- **Goal:** turn a `Menu` into the ordered sections the screen draws (A1-A3)
- **Touch:** create `lib/features/menu/domain/utils/menu_sections.dart` (sealed `MenuSection`: `MealsSection`
  (meals, sold out last) · `BestSellersSection` · `CategorySection` (category, items via `soldOutLast`,
  `allSoldOut`)) · `menuSections(Menu menu)` · test `test/features/menu/domain/utils/menu_sections_test.dart`
- **Do NOT touch:** entities, `menu_item_display.dart` (reuse `soldOutLast`, `isSoldOut`)
- **Done when:** tests for order, empty meals / best sellers / category skipped, sold-out best seller left
  out, `allSoldOut` true / false · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 02 — Opening hours in `AppConfig`
- **Layer:** domain + data
- **Goal:** M1 data: parse `openingHours` + `closedNow`, and a pure open / closed check
- **Touch:** create `lib/features/app_config/domain/entities/opening_hours.dart` (`OpeningHours(opens, closes)`
  as minutes of the day · `statusAt(DateTime now)` → sealed `OpenNow` / `ClosedNow(opensAt)`, across midnight)
  · `app_config.dart` (`openingHours?`, `closedNow` default false; parse `HH:mm` loudly) · tests
  `opening_hours_test.dart`, `app_config_test.dart` (+ cases) · `functions/seed/seed-config.ts` (dev sample
  11:00 / 03:00, `closedNow: false`)
- **Do NOT touch:** data source, `AppConfigBloc`, splash
- **Done when:** tests: before open / open / after midnight still open / at close = closed / same-day hours /
  missing fields → null + false / bad `HH:mm`, `25:00`, equal times → `FormatException` · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 03 — `MenuBloc`
- **Layer:** presentation
- **Goal:** one state for the screen from the live menu (A9)
- **Touch:** create `lib/features/menu/presentation/bloc/menu_bloc.dart` + `_event` + `_state` (`final class
  MenuState` with `ViewStatus`, `List<MenuSection>`, `Failure?`) · events `MenuStarted` (`emit.forEach` on
  `WatchMenu`, `restartable`) · `MenuRetried` (`StartMenuSync`, `droppable`) · `lib/core/di/injection.dart`
  (`registerFactory`) · test `menu_bloc_test.dart`
- **Do NOT touch:** repository, use cases
- **Done when:** `bloc_test`: success → sections · empty · network failure first → offlineEmpty · server
  failure first → error · failure after success keeps the menu · retry calls `StartMenuSync` · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 04 — Menu list row
- **Layer:** presentation
- **Goal:** the `M4-11` row: 96 px thumb (`HikaNetworkImage` or beige placeholder with icon + name), name, one
  line description, one badge (`badgeAt`), price / «يبدأ من» + struck old price (`priceAt`), sold out faded +
  «نفد اليوم», a `trailing` slot on the thumb for the `+` / stepper
- **Touch:** create `lib/features/menu/presentation/widgets/menu_item_row.dart` · ARB keys (`app_ar.arb`) ·
  widget test
- **Do NOT touch:** core widgets (reuse `HikaBadge`, `HikaNetworkImage`, `formatters.dart`)
- **Done when:** widget tests: fixed price · starts from · discount + old price · each badge · no photo →
  placeholder · sold out → no trailing, «نفد اليوم» · semantics label · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 05 — Meal card + best seller card
- **Layer:** presentation
- **Goal:** the 280 px meal card (photo, saving «توفير 20 ج.م», price + old price, `+`) and the compact best
  seller card (photo, name, price / «يبدأ من», `+`), sold out faded
- **Touch:** create `widgets/meal_card.dart`, `widgets/best_seller_card.dart` · ARB keys · widget tests
- **Done when:** widget tests for price lines, saving, sold out, placeholder · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 06 — Menu page (content)
- **Layer:** presentation + wiring
- **Goal:** header «القائمة», meals carousel, best sellers row, category sections with title + count + sold-out
  line (A3), on the live `MenuBloc`
- **Touch:** create `lib/features/menu/presentation/pages/menu_page.dart` + `widgets/menu_section_header.dart`
  · `app_router.dart` (menu branch → `BlocProvider(create: sl<MenuBloc>()..add(MenuStarted()))`) · ARB plural
  key · widget test (mocked bloc)
- **Do NOT touch:** other branches, `ShellPage`
- **Done when:** widget tests: sections in order, counts (1 / 2 / 5 / 13), sold-out line · `app_test` still
  green · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 07 — Menu page states
- **Layer:** presentation
- **Goal:** skeleton (`M4-11-Loading`), offline empty, error + retry, empty (A9)
- **Touch:** `menu_page.dart` · create `widgets/menu_skeleton.dart` · ARB keys · widget tests
- **Do NOT touch:** `HikaStatusView` (use it only if it fits without changes)
- **Done when:** a widget test per status · retry sends `MenuRetried` · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 08 — Sticky tabs + scroll spy
- **Layer:** presentation
- **Goal:** `HikaTabs.menu` pinned under the header; tap → scroll to the section; scroll → active tab follows
  (A1, A10)
- **Touch:** `menu_page.dart` (stateful scroll part: `ScrollController`, a key per section, `TabController`
  made again only on a new tab count, disposed) · widget tests
- **Do NOT touch:** `hika_tabs.dart`
- **Done when:** tests: tap 3rd tab → its section at the top · drag → tab index changes · menu update with
  same tab count keeps controller + offset · analyze clean
- **Model:** Opus · **Owner:** Claude · **Status:** done

### 09 — Item / meal routes + push
- **Layer:** wiring + presentation
- **Goal:** A4 / A6: row and card taps, sized `+` and meal `+` push the right page
- **Touch:** `app_routes.dart` (`item` `/item/:id`, `meal` `/meal/:id`) · `app_router.dart` (top level,
  `MaterialPage`, existing `PlaceholderPage`) · `menu_page.dart` / row / cards (`onTap`, `onAdd`) · tests
- **Do NOT touch:** the home `detail` sample route
- **Done when:** widget tests: row tap → `/item/i1` · sized `+` → item page, no `CartLineAdded` · meal `+` →
  `/meal/m1` · pushed page has no bottom nav · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 10 — Quick add + row stepper
- **Layer:** domain + presentation
- **Goal:** A5 / M4: `+` on a simple item adds through the gate, then the stepper drives that line
- **Touch:** create `lib/features/cart/domain/utils/quick_line.dart` (`quickLine(MenuItem, DateTime now)`) ·
  `cart.dart` (`int qtyOf(String key)`) · create `widgets/quick_add_button.dart` (`BlocSelector<CartBloc>` on
  the plain line qty → `+` or `QtyStepper`) · tests (domain + widget)
- **Do NOT touch:** `CartBloc`, `addToCart`
- **Done when:** tests: quick line price with discount, single size, no size · `qtyOf` 0 / n · guest `+` →
  gate, closed → nothing · signed in → `CartLineAdded` · stepper `+` / `−` / trash → `CartLineQtyChanged` ·
  `+` disabled at 20 · line with a note does not show the stepper · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 11 — Fly to cart + cart tab key
- **Layer:** presentation
- **Goal:** A7: the thumb flies to the cart tab after a quick add
- **Touch:** create `lib/features/cart/presentation/fly_to_cart.dart` (the key + `flyToCart(context, from)`
  overlay animation) · `hika_bottom_nav.dart` (optional `cartTabKey` on the cart tab) · `shell_page.dart`
  (passes it) · `quick_add_button.dart` (calls it) · tests
- **Do NOT touch:** the badge pulse
- **Done when:** tests: overlay entry shown then removed after the animation · none with reduced motion ·
  none when the add returns `false` · nav test for the key · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 12 — Closed banner
- **Layer:** presentation
- **Goal:** A8 / M1 banner on the Menu, from `AppConfigBloc` + `statusAt(now)`, worked out again every minute
- **Touch:** create `widgets/closed_banner.dart` (stateful: `Timer.periodic` 1 min, cancelled in `dispose`,
  `BlocSelector<AppConfigBloc>`) · `menu_page.dart` · ARB keys · widget tests (fake clock injected)
- **Do NOT touch:** `AppConfigBloc`
- **Done when:** tests: open → none · closed → 3 lines with the time · manual close → no «نفتح» line · no hours
  → none · opens at the minute tick → banner goes · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 13 — Remove the shell `OfflineBar`
- **Layer:** presentation
- **Goal:** offline policy: no global offline bar above the nav
- **Touch:** `shell_page.dart` (drop the `ConnectivityBloc` builder + import, update the doc comment) ·
  `test/core/router/shell_page_test.dart` (offline-bar tests removed / turned into «no bar when offline»)
- **Do NOT touch:** `offline_bar.dart`, `ConnectivityBloc`, `HikaStatusView`
- **Done when:** shell tests green · analyze clean
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 14 — Ops: dev config + device check
- **Layer:** ops (no code)
- **Goal:** dev data for M1 and the manual run (breakdown: device run after 03)
- **Do:** User: `config/app` in `hika-dev-3fb2e` → `openingHours { opens: '11:00', closes: '03:00' }`,
  `closedNow: false` (console) · run on device: browse, tabs, quick add as guest → gate → add → fly + pulse +
  snackbar, stepper, sized `+` and meal `+` → placeholder with push slide, predictive back, closed banner (set
  `closedNow: true`, restart) · Claude updates `docs/progress.md`
- **Model:** — · **Owner:** User + Claude · **Status:** done (2026-12-13)

### 15 — Smooth tab scroll to a far section
_Added 2026-12-13 (user, from the 03-14 device run): a tab tap to a far section (e.g. «الوجبات» → the last
category) stutters, then snaps at the end._
- **Layer:** presentation
- **Goal:** a far tab tap moves as smoothly as a tap on the next tab
- **Cause:** `_scrollToSection` animates the whole distance in a fixed `HikaMotion.moment` (450 ms), so every
  frame builds many rows in between · the far section's start is an estimate (rows not built yet), so the
  landing needs a `jumpTo` correction (the snap)
- **Do:** distance from the current offset to the target more than one viewport → `jumpTo` the point one
  viewport before the target (after it, going up) · wait one frame (`endOfFrame`) and read the target again
  (rows around it are now built) · then `animateTo` the rest as today (`moment`, `easeInOutCubic`) · a touch
  during the wait or the animation still stops it (`_tabScroll` token) · short distances unchanged · reduced
  motion unchanged (one `jumpTo`) · the landing correction stays as a safety net
- **Touch:** `menu_page.dart` (`_scrollToSection` + doc) · `test/features/menu/presentation/pages/menu_page_test.dart`
- **Tests:** far tab down → a row in the middle of the gap is never built during the scroll · far tab down →
  section lands at the top · far tab up (from the end to «الوجبات») → lands at the top · far tab → not there
  in the first frame (still animates) · existing tab-scroll tests stay green
- **Done when:** analyze clean · tests green · user checks on device in `--profile`
- **Model:** Sonnet · **Owner:** Claude · **Status:** done (device check in 03-14 half 2)

### 16 — No snackbar on add
_Added 2026-12-13 (user, from the 03-14 device run): the fly + badge pulse already confirm an add, the
«تمت الإضافة إلى السلة» snackbar goes._
- **Layer:** presentation (cart bloc + shell)
- **Goal:** a successful add shows no snackbar · the capped snackbar and the save failed error stay
- **Do:** `CartBloc` add success → `notice: capped ? CartCappedNotice(++_seq) : null` · `CartAddedNotice`
  class removed · `shell_page.dart` `_showCartNotice` → `CartAddedNotice` case gone · ARB `cartAdded` +
  `cartView` removed (no other user) + gen-l10n · badge pulse untouched (it follows the count, not the notice)
- **Touch:** `cart_bloc.dart` · `cart_state.dart` · `shell_page.dart` · `app_ar.arb` (+ generated) ·
  `test/features/cart/presentation/bloc/cart_bloc_test.dart` · `test/core/router/shell_page_test.dart`
- **Tests:** add → state has no notice · add past the max → `CartCappedNotice` (stays) · shell: add → no
  snackbar · capped → capped snackbar (stays) · save failed → error snackbar (stays)
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 17 — «الأكثر طلبا» under the «الوجبات» tab
_Added 2026-12-13 (user, from the 03-14 device run): «الأكثر طلبا» has no tab of its own, it sits under
«الوجبات»._
- **Layer:** domain + presentation
- **Goal:** tabs = «الوجبات» then categories · under «الوجبات»: meals row, then the «الأكثر طلبا» header +
  row as today · scrolling over either row keeps «الوجبات» active
- **Do:** `MealsSection` gets `bestSellers` (may be empty) · `menuSections` → meals present: one
  `MealsSection(meals, bestSellers)`, no `BestSellersSection` · no meals but best sellers → `BestSellersSection`
  with its own tab as today (user) · nothing in both → neither · `_MealsSection` adds the best sellers header +
  row after the meals row when not empty (the row widget shared with `_BestSellersSection`)
- **Touch:** `menu_sections.dart` · `menu_page.dart` · `test/features/menu/domain/utils/menu_sections_test.dart` ·
  `test/features/menu/presentation/pages/menu_page_test.dart`
- **Tests:** domain: meals + best sellers → one `MealsSection` with both, no `BestSellersSection` · meals, no
  best sellers → `MealsSection` with empty list · no meals → `BestSellersSection` · sold out best sellers still
  left out · page: no «الأكثر طلبا» tab when meals exist · «الأكثر طلبا» header + card under «الوجبات» · tab
  «الوجبات» stays active over the best sellers row · no meals → «الأكثر طلبا» tab shows
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 18 — Retry while the listener lives
_Added 2026-12-13 (user, from the `@code-reviewer` branch review): offline with no cache → retry showed
the skeleton forever, since `startSync` did nothing while the listener lived and the empty cache failure
does not end it._
- **Layer:** data
- **Goal:** retry on the offline empty screen shows the offline empty screen again at once
- **Do:** `MenuRepositoryImpl.startSync` → listener alive and latest value is a failure → emit it again ·
  contract doc updated · bloc untouched (retry → loading → the same failure → offline empty)
- **Touch:** `menu_repository_impl.dart` · `menu_repository.dart` (doc) ·
  `test/features/menu/data/repositories/menu_repository_impl_test.dart`
- **Tests:** called while the listener lives after an empty cache → failure emitted again, one listen ·
  called while the listener lives with a menu → nothing more
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## Verification

- Per task: `dart analyze` clean · `flutter test` all green · `/flutter-code-review`
- End: `@code-reviewer` **sonnet** on `git diff develop...HEAD` · device run (task 14) · PR to `develop`

## Doc updates on approval

- `docs/plan/menu/03-menu_screen.md` = this plan
- `00-breakdown.md` row 03: tasks 7 → 14 · total ≈ 64 · note M2 (no precache) under D5
- `docs/progress.md`: plan 03 approved, next = 03-01
