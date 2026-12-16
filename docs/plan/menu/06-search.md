# Menu / 06 — Search

_Status: **approved** · 2026-12-14 · S1-S4 = recommended (user) · assumptions 1-13 approved with the plan (user, 2026-12-14)._

## Context

PR #32 merged → sub-feature 05 done. The customer needs to find an item or meal fast from the menu already in
memory (no server call), with recent searches, best sellers and categories before typing. This sub-feature builds
the Search page per `M3-09` (review V1-V10, `00-design-review.md`). Entry now = a search icon in the Menu header;
the Home pill comes in 08.

- **Goal:** Search page per `M3-09` on the live in-memory menu: opens item / meal pages, quick add for simple items, recent searches, best sellers, categories
- **Branch:** `feat/menu-search` (from `develop` `2b02d8b`)
- **API:** none new — `WatchMenu` / `StartMenuSync` (01) + `shared_preferences` through `LocalStorage` for recent searches
- **Out of scope:** Home search pill (08) · search analytics (V5) · description match · fuzzy / typo match · closed banner on Search · fly to cart (the cart tab is not on screen, `flyToCart` skips: it did not while the shell stays mounted under Search, fixed in 09)
- **Decision points for the user:** resolved (S1-S4)

## Decisions (user, 2026-12-14: all = recommended)

- **S1** Category tap («الأقسام» circle or «كل أصناف …» row) → Menu tab scrolled to that category (`/menu?category=<id>`, `go`). Built here, Home 08 reuses it
- **S2** Multi-word query: every word must appear in the name (any order), each match highlighted
- **S3** Items order: names where a word **starts** with a query word first, then the rest; menu order inside each group
- **S4** Recent searches stored on the device, for guest and signed-in, kept after sign out

## Assumptions (approved 2026-12-14)

1. Normalize (V10): trim, collapse inner spaces, drop tashkeel + tatweel, أ إ آ ٱ → ا, ة → ه, ى → ي, lower-case Latin. Highlight ranges map back to the original text
2. Search starts at 2 normalized chars; 1 char keeps the idle view (recent / best sellers / categories)
3. Match on: item name · meal name · each meal component name (default option per slot, same as the Menu card `componentNames`, sizes left out) · category name (category row only, items do not match by their category name)
4. Results order (V6): category rows (matching categories, menu order) → available items (S3) → «الوجبات» group (available meals, same S3 rule) → sold-out items and meals last, faded, «نفد اليوم», no `+`
5. No debounce: local search on every change (`restartable`)
6. Recent (V9): save the trimmed query (as typed) on a result open (item / meal / category row) or the keyboard search key with ≥ 2 chars · dedupe by normalized form (newest wins) · newest first · max 8 · chip tap fills the field and searches · × removes one · «مسح الكل» clears all, no confirm
7. Recent storage failure: read fails → no recent section · write fails → the list on screen still updates (not saved). No error UI (nice-to-have data). Both covered by tests
8. «الأكثر طلبا» chips = the Menu best sellers (`isBestSeller`, not sold out, menu order), max 6, tap → item page (not saved as recent)
9. «الأقسام» circles = every category with an item, menu order, photo or placeholder
10. No results: «لم نجد X في القائمة» + «جرب كلمة أخرى أو اختر من الأكثر طلبا» + best seller cards row (`BestSellerCard` + `QuickAddButton`, all best sellers) + «عرض القائمة كاملة» → `go('/menu')`. With no best sellers: title + sub + button only
11. Menu states (V8): first load → 3 row skeletons · `offlineEmpty` / `error` → Menu copy (`OfflineFullScreen` / `ErrorFullScreen`) with the field still on top, retry = `StartMenuSync` · menu `empty` → the no results view with no best sellers. A failure after a menu was shown keeps it (offline policy, like `MenuBloc`)
12. Keyboard opens on entry (autofocus) · back pops · the query lives only while the page is open
13. A live menu update while searching re-runs the current query

## Reused code

- `MenuBloc` pattern (`emit.forEach` on `WatchMenu`, offline policy) → `lib/features/menu/presentation/bloc/menu_bloc.dart`
- `MenuItemRow` (96 px row, badge, price) + `QuickAddButton` (gate, stepper) → `lib/features/menu/presentation/widgets/`
- `BestSellerCard`, `MenuSkeleton`, `soldOutLast` (`menu_item_display.dart`), best sellers rule (`menu_sections.dart`)
- `MealDisplay` (`componentNames`, `saving`, `isOut`) → `domain/utils/meal_display.dart` · `menuMealComponentsJoin` ARB (as in `meal_card.dart`)
- `HikaSearchField` (pill, clear, `onSubmitted`) → `lib/core/widgets/hika_search_field.dart`
- `LocalStorage` (JSON + `CacheException`) → `lib/core/storage/local_storage.dart`; pattern: `app_config/data/data_sources/first_launch_local_data_source.dart`
- `OfflineFullScreen`, `ErrorFullScreen`, `EmptyState`, `HikaIllustrations.noSearchResults`
- Root pushed route with `MaterialPage` like `/item/:id` (go_router 18 known issue) → `lib/core/router/app_router.dart`

---

## 01 — Search text normalize + word match
- **Layer:** domain
- **Goal:** pure Arabic-aware normalize and word match with ranges in the original text (assumption 1, S2)
- **Touch:** `lib/features/menu/domain/utils/search_text.dart` · `test/features/menu/domain/utils/search_text_test.dart`
- **Do NOT touch:** presentation, other domain utils
- **Done when:** `normalizeSearch(String) → ({String text, List<int> toOriginal})` and `matchWords(String original, List<String> words)` → merged, sorted `TextRange`s in the original, or `null` when a word is missing, plus whether a word starts a name word (S3) · tests: each V10 rule, tashkeel index mapping, multi-word any order, overlap merge, starts-with flag
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done (2026-12-14)

## 02 — Search results + `searchMenu`
- **Layer:** domain
- **Goal:** search the `Menu` and return ordered hits with ranges (assumptions 2-4, S2 S3)
- **Touch:** `lib/features/menu/domain/entities/search_results.dart` · `lib/features/menu/domain/utils/search_menu.dart` · tests mirrored
- **Do NOT touch:** `Menu` / `MenuItem` / `Meal` entities
- **Done when:** `CategoryHit {category}`, `ItemHit {item, nameRanges}`, `MealHit {meal, nameRanges, componentRanges}` (sealed `SearchHit` for the sold-out tail) · `SearchResults {categories, items, meals, soldOut}` + `isEmpty` · `searchMenu(Menu, String query)` · tests: < 2 chars → empty, each order rule, starts-with first, sold-out tail (items + out meals), component match, category row only on category name
- **Model:** Opus
- **Owner:** Claude
- **Status:** done (2026-12-14)

## 03 — Recent searches rule + contract + use cases
- **Layer:** domain
- **Goal:** the recent list rule (V9) and its use cases
- **Touch:** `lib/features/menu/domain/utils/recent_searches.dart` (`addRecent`) · `lib/features/menu/domain/repositories/recent_searches_repository.dart` · `lib/features/menu/domain/usecases/{load,save,remove,clear}_recent_search(es).dart` · tests mirrored
- **Do NOT touch:** data layer
- **Done when:** `addRecent(list, query)` dedupes by normalized form, newest first, max 8, ignores < 2 chars · repository `load()` / `save(List<String>)` return `ApiResult` · each use case returns the new list (`ApiResult<List<String>>`, the new list kept in the failure path for assumption 7 → decide the shape in the task, state it) · tests
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done (2026-12-14)

## 04 — Recent searches data + DI
- **Layer:** data + wiring
- **Goal:** store the recent list on the device (S4)
- **Touch:** `lib/features/menu/data/data_sources/recent_searches_local_data_source.dart` · `lib/features/menu/data/repositories/recent_searches_repository_impl.dart` · `lib/core/di/` (menu registrations) · tests mirrored
- **Do NOT touch:** `LocalStorage`
- **Done when:** key `recentSearches`, JSON list of strings, bad shape → `CacheException` · repository maps to `CacheFailure` · registered as lazy singletons · tests: read, missing → `[]`, bad shape, write, plugin failure
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done

## 05 — `SearchBloc`
- **Layer:** presentation
- **Goal:** the page state from the live menu, the query and the recent list
- **Touch:** `lib/features/menu/presentation/bloc/search_{bloc,event,state}.dart` · `lib/core/di/` (factory) · tests mirrored
- **Do NOT touch:** `MenuBloc`
- **Done when:** events `SearchStarted` (menu stream + load recent), `SearchQueryChanged` (`restartable`), `SearchSubmitted`, `SearchResultOpened`, `RecentSearchRemoved`, `RecentSearchesCleared`, `SearchRetried` (`droppable`) · one `final class SearchState` with `ViewStatus` (menu), `query`, `results`, `recent`, `bestSellers` (max 6), `categories` · bloc depends only on use cases · `bloc_test` per event + offline policy (failure after content keeps it) + menu update re-runs the query + read / write failure (assumption 7)
- **Model:** Opus
- **Owner:** Claude
- **Status:** done (2026-12-14)

## 06 — Match highlight in the item row
- **Layer:** presentation
- **Goal:** brand red highlight, same weight (V7)
- **Touch:** `lib/features/menu/presentation/widgets/highlighted_text.dart` · `menu_item_row.dart` (optional `nameMatches`) · tests mirrored
- **Do NOT touch:** Menu page behavior (no ranges → same as today)
- **Done when:** `HighlightedText` builds spans from ranges with the brand red token (`#8E1B25`), same weight · `MenuItemRow` passes its name through it · widget tests: highlighted spans, no ranges = plain text, existing row tests still pass
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done (2026-12-15)

## 07 — Meal search row
- **Layer:** presentation
- **Goal:** meal as a list row (V4)
- **Touch:** `lib/features/menu/presentation/widgets/meal_search_row.dart` · ARB if a new label is needed · tests mirrored
- **Do NOT touch:** `meal_card.dart`
- **Done when:** 96 px square cover thumb (stone gradient `F4EEE6` → `DDD1C2` placeholder), name + components joined with «و», both highlighted, price / old price, «توفير», `+` → meal page (R6, «اختيار مكونات X»), sold out faded + «نفد اليوم» with no `+` · widget tests
- **Decisions (user, 2026-12-15):** thumb = core `HikaNetworkImage` `inset 0` with the core placeholder (no stone gradient: no tokens, the cover look waits for photo step 5) · sold out text = «نفدت اليوم» (`menuMealSoldOutToday`, as the Menu meal card)
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done (2026-12-15)

## 08 — Route, page frame + idle view
- **Layer:** presentation + wiring
- **Goal:** open Search from the Menu and show the before-typing view
- **Touch:** `lib/core/router/app_routes.dart` + `app_router.dart` (`/search` root, `MaterialPage`, `SearchBloc` factory) · `lib/features/menu/presentation/pages/search_page.dart` · `presentation/widgets/search_idle_view.dart` · `menu_page.dart` header (search icon → `push`) · ARB · tests mirrored · added with the user's OK (2026-12-15): `lib/core/widgets/hika_icon.dart` + `assets/icons/ic_trend.svg` / `ic_trend_fill.svg` (trend icon) · `lib/core/widgets/hika_search_field.dart` (`autofocus`)
- **Do NOT touch:** the shell tabs
- **Done when:** back + `HikaSearchField` (autofocus, controller owned and disposed by the page) · recent chips with × + «مسح الكل» (hidden when empty) · «الأكثر طلبا» chips with the trend icon → item page · «الأقسام» circles → task 10 target (a no-op callback until 10) · copy clean · widget tests
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done

## 09 — Results + no results + menu states
- **Layer:** presentation
- **Goal:** the typed view and every menu state under the field
- **Touch:** `lib/features/menu/presentation/widgets/search_results_view.dart` · `search_no_results.dart` · `search_page.dart` · ARB · tests mirrored · added with the user's OK (2026-12-15): `domain/entities/search_results.dart` + `domain/utils/search_menu.dart` (`CategoryHit.nameRanges`) · `widgets/menu_skeleton.dart` (public `MenuRowSkeleton`) · new `widgets/item_add_button.dart` + `menu_page.dart` (shared `+` rule) · bug fix found in half 2: `cart/presentation/fly_to_cart.dart` (no fly when a pushed page covers the cart tab)
- **Do NOT touch:** `QuickAddButton`, `BestSellerCard`
- **Done when:** category rows («كل أصناف X» + «N صنفا») · item rows (`QuickAddButton` for simple, sized → item page) · «الوجبات» group · sold-out tail · result open → `SearchResultOpened` · no results (assumption 10) · 3 row skeletons / offline empty / error with retry · widget tests per state
- **Decisions (user, 2026-12-15):** the category row shows the match in red → `CategoryHit` carries `nameRanges` · skeleton rows = the Menu row shape (not the design's old 88 boxed cards) · one shared `ItemAddButton` for the Menu and Search
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done

## 10 — Menu tab at a category
- **Layer:** presentation + wiring
- **Goal:** S1: open the Menu tab scrolled to a category
- **Touch:** `app_router.dart` (menu route reads `category` query) · `menu_page.dart` (`initialCategoryId`, scroll once content is laid out, reuse `_scrollToSection`) · `search_page.dart` / idle + results views (category taps save recent then `go`) · tests mirrored
- **Do NOT touch:** scroll spy rules
- **Done when:** `/menu?category=<id>` lands on that section · unknown id → top · a later live update does not jump again · widget tests
- **Model:** Opus
- **Owner:** Claude
- **Status:** done (2026-12-15)

## 11 — Device run
- **Layer:** wiring
- **Goal:** check the flow on a real device
- **Touch:** none (fixes become new tasks)
- **Do NOT touch:** —
- **Done when:** Arabic joining with the mid-word highlight (V7; broken → drop the highlight, code only) · keyboard autofocus + search key · push slide + predictive back · guest `+` gate · category jump · recent kept after restart · offline first launch
- **Result:** every case passed, no findings · the highlight stays (V7) · predictive back not checked (Android 11 phone) → Known issues
- **Model:** Opus
- **Owner:** Shared
- **Status:** done (2026-12-15)

## 12 — Review fix round
- **Layer:** —
- **Goal:** placeholder for `@code-reviewer` sonnet findings on `git diff develop...HEAD`
- **Touch:** `lib/features/menu/presentation/bloc/search_bloc.dart` · `search_event.dart` · `search_bloc_test.dart`
- **Do NOT touch:** —
- **Done when:** picked findings fixed
- **Result:** review PASS (3 minor, 5 nits) · user picked #3 only: the menu no longer waits for the recent searches read, and a search saved before that read ends no longer drops the older ones · the rest accepted as is (reasons in `docs/progress.md`)
- **Model:** Opus (user, 2026-12-15)
- **Owner:** Claude
- **Status:** done (2026-12-15)

## Verification

Per task: `dart analyze` clean · `flutter test` all pass · `/flutter-code-review`. Sub-feature: `@code-reviewer` sonnet
on `git diff develop...HEAD` · task 11 device run by the user · PR `feat/menu-search` → `develop`.
