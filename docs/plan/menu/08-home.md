# Menu / 08 — Home (v1)

_Status: **approved** · 2026-12-17 · K1, K2 = (a) · assumptions 1-20 approved with the plan (user, 2026-12-17)._

## Context

Home is the first tab and still a placeholder. This sub-feature builds version 1 per `M3-08` (full redesign,
direction A). Decided before and not repeated here: N1-N6, H8-H13, X1-X5 and «Notes for plan 08», all in
`00-design-review.md`.

- **Goal:** red header, one alert, banners, category tiles, best sellers, meals and offers, live from the saved data
- **Branch:** `feat/menu-home` (from `develop`, after PR #35 is merged with the design commit `8fe95b4` in it)
- **API:** Firestore read `banners` (new) · `config/app`: `openingHours.lastOrder`, `kitchenBusy` (new fields) · `WatchMenu` (01) · `WatchPromoCodes` (07)
- **Out of scope:** bell (E11) · active and previous order (E8) · points line (E9) · admin editing of banners · photo export sizes (photo identity, step 4) · deploy to prod
- **Decision points for the user:** resolved (K1, K2)
- **Size:** 18 tasks. The breakdown said ~7, before the redesign and before the banners data, last call, config re-read and name were added

## Decisions (user, 2026-12-17)

| # | Question | Options | Decision |
|---|---|---|---|
| K1 | Where does the greeting get the name? The design notes say `users/{uid}`, but the app reads that doc from the server only, so there is no name offline, and none right after the phone step without a second read | (a) the Google account name Firebase Auth keeps on the device: works offline and right after sign-in, no extra read · (b) `users/{uid}`: one more read path, with a cached copy for offline | **(a)**. Both hold the same name until «edit profile» exists. E10 then moves the greeting to the saved name |
| K2 | The config is now read again while the app is open. What if that read says maintenance, or a newer minimum version? | (a) only the alerts and the delivery line change, the gate stays at app start as today · (b) send the customer to the maintenance / update page at once | **(a)**. Nothing can be ordered yet. E7 checks it again at checkout |

## Assumptions (approved 2026-12-17)

**Hours and config**
1. `openingHours.lastOrder` is optional `HH:mm`, strictly between `opens` and `closes` (past midnight included). A bad value fails the whole config, like `opens` and `closes`
2. Last call = the 60 minutes before `lastOrder`, never before `opens`. From `lastOrder` on, the app counts as closed (H11). The Menu tab shows the closed banner only, no last call alert
3. `kitchenBusy` bool, missing = off. Order of alerts: closed (by hand or by hours) → last call → busy
4. The config is read again on pull to refresh and on return to the app. A failed read keeps the old config. It is skipped while the splash is loading it
5. Closed by hand: the chip says «مغلق الآن» with no hour, as the Menu banner

**Banners**
6. Schema `banners/{id}`: `title` string · `target` map `{type: item | meal | category | offers, id}` (no `id` for `offers`) · `order` int · `active` bool · `imageUrl?`. A bad doc is left out, the rest shows
7. Price, old price and badge come from the live menu, never from the banner doc, so they cannot disagree with the item page. Badge: «خصم» or «جديد» on items only. `category` and `offers` banners have no price
8. Hidden when its target is missing, sold out, a category with nothing available, or `offers` with no running offer. The first 5 that are left show
9. Photo: the banner's own, else the target's, else the placeholder. One button label «اطلب الآن» for every type
10. Banners that fail to load hide the block with no message (design `BlockFail`). Pull to refresh tries again

**Content**
11. The page waits for the first answer of the menu and the banners, so nothing jumps at the top. Offers are far down and may come later
12. The menu decides the page state: no menu → offline / error / empty with the same texts as the Menu tab. A failed offers source only shortens or hides that row
13. Tiles: «الوجبات», then the first 6 categories that have items, then «كل القائمة». No meals → that tile is left out and 7 categories show
14. «الوجبات» tile photo = the first available meal. It opens the Menu tab at the top, where the meals are. «كل القائمة» opens the Menu tab where the customer left it, like the bottom nav. A sold out tile still opens its category
15. Best sellers: same list and order as the Menu. Sold-out items and meals are left out of Home
16. Offers: soonest end first, at most 5, no sold out. With none, the block is hidden
17. Home stays alive behind the other tabs, so discounts and offers are worked out again on new data, on pull to refresh and on return to the app, not by a timer

**Header**
18. First name only. A name that starts with «عبد» or «أبو» (or `Abd`, `Abdel`, `Abdul`, `Abu`) keeps its second word, so nobody reads «مساء الخير عبد». Added by the user (2026-12-17): «ابو» with no hamza counts too, and `El` / `Al` written alone keeps the word after it (`Abd El Rahman`)
19. Pull to refresh uses the built `HikaRefresh` circle over the header. The header does not grow as it does in the design frame. The circle stays 5 seconds at most
20. New feature folder `lib/features/home/` (uses `menu`, `offers`, `app_config`, `auth`) · no new package

## Reused code

- `menuSections` (best sellers), `priceAt` / `badgeAt` / `isSoldOut`, `isOut`, `buildOffers` → `menu/domain/utils/`, `offers/domain/utils/`
- `MealCard`, `ItemAddButton`, `CodeTicket`, `ItemTicket`, `InlineAlert`, `HikaRefresh`, `OfflineFullScreen`, `ErrorFullScreen`, `EmptyState`, `Skeleton`
- `SharedLiveResult` for the banners listener · `_Source` in `offers_bloc.dart` moves to `core/` on this 2nd use
- `_CardRow` in `menu_page.dart` moves out on this 2nd use
- Texts already in the ARB: `searchInMenu`, `offersFreeDelivery`, `menuClosed*`, `menuSection*`, `menuSoldOutToday`, `menuError*`, `menuOfflineMessage`, `menuEmpty*`, `offersTitle`

---

## 01 — Last order and kitchen busy
- **Layer:** domain (`app_config`)
- **Goal:** one pure answer to «what is the restaurant's state now» (assumptions 1-3)
- **Touch:** `lib/features/app_config/domain/entities/{opening_hours,app_config}.dart` · `domain/utils/service_status.dart` · tests mirrored
- **Do NOT touch:** `AppConfigBloc`, `ClosedBanner`
- **Done when:** sealed `ServiceStatus` = `ServiceClosed(opensAt?)` | `ServiceLastCall(lastOrder)` | `ServiceBusy` | `ServiceOpen` · `serviceStatusAt(config, now)` · tests: each edge minute, hours that cross midnight, `lastOrder` after midnight, no `lastOrder`, no hours, closed by hand wins, bad `lastOrder` fails the config
- **Model:** Opus
- **Owner:** Claude
- **Status:** done

## 02 — Read the config again
- **Layer:** presentation + wiring (`app_config`)
- **Goal:** fresh config with no loading state on screen (assumption 4, K2)
- **Touch:** `lib/features/app_config/presentation/bloc/app_config_{bloc,event}.dart` · `lib/app.dart` (return to the app) · tests mirrored
- **Do NOT touch:** `LoadAppConfig`, `SplashBloc`
- **Done when:** `AppConfigRefreshed` never emits `AppConfigLoading` · failure keeps the old config · after an `AppConfigError` a good read gives `AppConfigLoaded` · ignored in `Initial` / `Loading` · the caller can wait for its end, also when the config did not change · splash tests pass as they are
- **Model:** Opus
- **Owner:** Claude
- **Status:** done

## 03 — Status on screen: Menu banner and Home alert
- **Layer:** presentation
- **Goal:** both screens follow `serviceStatusAt`
- **Touch:** `lib/core/widgets/minute_ticker.dart` (the timer inside `ClosedBanner`, 2nd use) · `lib/features/menu/presentation/widgets/closed_banner.dart` · `lib/features/home/presentation/widgets/home_alert.dart` · ARB · tests mirrored
- **Do NOT touch:** the look of `ClosedBanner`, `InlineAlert`
- **Done when:** Menu banner shows after `lastOrder`, and nothing on last call or busy · Home alert: closed «يمكن الطلب لوقت لاحق», last call «آخر طلب اليوم الساعة 2:30 ص», busy text per the design, one at a time, nothing when open · both change by themselves when the minute comes
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done

## 04 — Customer name
- **Layer:** domain + data (`auth`)
- **Goal:** `AppUser.name` from the Google account name on the device (K1)
- **Touch:** `lib/features/auth/domain/entities/app_user.dart` · `domain/repositories/auth_repository.dart` · `domain/usecases/watch_session.dart` · `data/repositories/auth_repository_impl.dart` · `presentation/bloc/auth_bloc.dart` · tests mirrored
- **Do NOT touch:** sign-in, the lost session logic, `ProfileRepository`
- **Done when:** `String? name`, blank = null · kept when the phone step completes · never logged · tests: name, no name, blank, name kept after `AuthProfileCompleted`
- **Model:** Opus 5.5
- **Owner:** Claude
- **Status:** done

## 05 — Banner entity, contract, use cases
- **Layer:** domain (`home`)
- **Goal:** what a banner is and how to follow the live list
- **Touch:** `lib/features/home/domain/entities/home_banner.dart` · `domain/repositories/banners_repository.dart` · `domain/usecases/{start_banners_sync,watch_banners}.dart` · tests mirrored
- **Do NOT touch:** —
- **Done when:** `HomeBanner {id, title, target, imageUrl?}` with sealed `BannerTarget` = item | meal | category | offers · use cases in the `StartPromoCodesSync` / `WatchPromoCodes` shape
- **Model:** Opus 5.5
- **Owner:** Claude
- **Status:** done

## 06 — Banners data
- **Layer:** data (`home`)
- **Goal:** live active banners from Firestore (assumption 6)
- **Touch:** `lib/features/home/data/{models/home_banner_model,data_sources/banners_remote_data_source,repositories/banners_repository_impl}.dart` · tests mirrored
- **Do NOT touch:** `SharedLiveResult`
- **Done when:** query `active == true` with metadata changes · sorted by `order`, then id · blank title, unknown `type`, missing or blank `id`, fractional `order` → that doc is left out · empty from the cache → `NetworkFailure` · Firebase errors mapped
- **Model:** Opus 5.5
- **Owner:** Claude
- **Status:** done

## 07 — Rules + seed
- **Layer:** backend
- **Goal:** open banners for reading and have test data
- **Touch:** `firestore.rules` · `functions/test/rules/firestore.rules.test.ts` · `functions/seed/{banners-data,seed-banners,seed-config}.ts` · `functions/package.json` (`seed:banners`)
- **Do NOT touch:** `functions/src`, the menu and offers seeds
- **Done when:** rules tests for guest and signed in: get and list ✓, create / update / delete ✗ · `seed:banners` (Emulator, or `--dev` with the same guard as `seed:offers`): the 3 design samples, one category, one `offers`, one with a sold out target · `seed-config`: `lastOrder: '02:30'`, `kitchenBusy: false`
- **Model:** Opus 5.5
- **Owner:** Claude
- **Status:** done

## 08 — Build the Home content: banners and tiles
- **Layer:** domain (`home`)
- **Goal:** pure rules for the top of the page (assumptions 7-9, 13, 14)
- **Touch:** `lib/features/home/domain/entities/home_content.dart` · `domain/utils/{build_banners,build_tiles}.dart` · tests mirrored
- **Do NOT touch:** menu and offers domain
- **Done when:** a shown banner has title, photo, badge, price, target · sealed tile = meals | category | all menu, with `soldOut` · tests: each hidden case, the 5 limit counts after hiding, each photo fallback, discount ended, no meals, fewer than 6 categories, category with no items
- **Model:** Opus 5.5
- **Owner:** Claude
- **Status:** done

## 09 — Build the Home content: rows and greeting
- **Layer:** domain (`home`)
- **Goal:** pure rules for the rows and the name (assumptions 15, 16, 18)
- **Touch:** `lib/features/home/domain/utils/{build_home,greeting}.dart` · `lib/features/menu/domain/utils/menu_sections.dart` (best sellers become a function of their own) · tests mirrored
- **Do NOT touch:** `menuSections` result, `buildOffers`
- **Done when:** `buildHome(menu, banners, codes, now) → HomeContent` · morning 5:00-11:59, else evening · `firstName` per assumption 18 · tests: empty rows, sold out left out, 5 offers with a tie, 4:59 / 5:00 / 11:59 / 12:00, name cases
- **Model:** Opus 5.5
- **Owner:** Claude
- **Status:** done

## 10 — Live source in core
- **Layer:** core + presentation (`offers`)
- **Goal:** one class for «last good value, failure, still waiting»
- **Touch:** `lib/core/result/live_source.dart` · `lib/features/offers/presentation/bloc/offers_bloc.dart` · tests mirrored
- **Do NOT touch:** `offers_bloc_test.dart` (it must pass as it is)
- **Done when:** `_Source` moved with no behavior change · its own tests
- **Model:** Opus 5.5
- **Owner:** Claude
- **Status:** done

## 11 — `HomeBloc` + wiring
- **Layer:** presentation + wiring
- **Goal:** one page state from the menu, the banners and the codes (assumptions 11, 12, 17)
- **Touch:** `lib/features/home/presentation/bloc/home_{bloc,event,state}.dart` · `lib/core/di/injection.dart` · `lib/bootstrap.dart` · tests mirrored
- **Do NOT touch:** `MenuBloc`, `OffersBloc`
- **Done when:** events `HomeStarted`, `HomeRetried` (`droppable`, back to loading), `HomeRefreshed` (no loading, same content worked out again, failed listeners restarted) · `HomeState {status, content, builtAt, failure}` · injected clock · banners sync starts in the bootstrap, not awaited · `bloc_test` for each state and for each source failing alone
- **Model:** Opus 5.5
- **Owner:** Claude
- **Status:** done

## 12 — Full photo and item card
- **Layer:** presentation
- **Goal:** edge-to-edge photos and the 156 card
- **Touch:** `lib/core/widgets/hika_network_image.dart` (`cover` look: no white box, border or inset) · `lib/features/home/presentation/widgets/home_item_card.dart` · tests mirrored
- **Do NOT touch:** today's look of `HikaNetworkImage`, `BestSellerCard`
- **Done when:** square photo radius 16, badge «خصم» or «جديد» and never «الأكثر طلبا», `+` on the photo corner, old price struck and read as the old price · placeholder and failed photo still work · one label for screen readers, `+` its own node · no overflow at 130 % with the stepper open
- **Model:** Opus 5.5
- **Owner:** Claude
- **Status:** done

## 13 — Category tiles
- **Layer:** presentation
- **Goal:** the 4 × 2 grid
- **Touch:** `lib/features/home/presentation/widgets/category_tiles.dart` · ARB · tests mirrored
- **Do NOT touch:** `CategoryCircle` (Search uses it)
- **Done when:** photo, name under it in up to 2 lines, rows grow with the font · «كل القائمة» with the menu icon on `surfaceMuted` · sold out: faded, «نفد اليوم» (meals «نفدت اليوم»), read out, still opens · a failed photo does not steal the tap
- **Model:** Opus 5.5
- **Owner:** Claude
- **Status:** done

## 14 — Banners
- **Layer:** presentation
- **Goal:** the hero row
- **Touch:** `lib/features/home/presentation/widgets/{home_banner_card,home_banners}.dart` · ARB · tests mirrored
- **Do NOT touch:** —
- **Done when:** 320 wide on a 375 screen with the next one visible, one banner full width with no dots · photo in the end half, the fade ends before the food · title 2 lines, big price, old price on its own line, red button · by hand only, snaps, dots follow · «كومبو السهرة 1 من 3» for screen readers · height grows at 130 % with nothing cut · RTL test
- **Model:** Opus 5.5
- **Owner:** Claude
- **Status:** done

## 15 — Red header
- **Layer:** presentation
- **Goal:** greeting header that shrinks to the search pill
- **Touch:** `lib/features/home/presentation/widgets/home_header.dart` · `lib/features/menu/presentation/pages/menu_page.dart` (dark status bar icons: it sets none today, so Home's light icons would stay on it) · ARB · tests mirrored
- **Do NOT touch:** the header of the other tabs, `HikaSearchField` (the pill is a button, not a field)
- **Done when:** a red strip stays behind the status bar, the greeting row scrolls away, the search pill is a `PinnedHeaderSliver` (no fixed heights, so any font size works) · guest «أهلا بك», no name → greeting alone · delivery line only when open and the offer is on, closed chip otherwise · no bell · pill → `/search` · status bar icons light on Home, dark on every other tab
- **Model:** Opus 5.5
- **Owner:** Claude
- **Status:** done

## 16 — Page and route
- **Layer:** presentation + wiring
- **Goal:** the page in its normal state, in place of the placeholder
- **Touch:** `lib/features/home/presentation/pages/home_page.dart` · `presentation/widgets/home_rows.dart` · `lib/core/widgets/card_row.dart` + `menu_page.dart` (uses it) · `lib/core/router/app_router.dart` · `placeholder_tab_page.dart` (its `action` goes) · ARB · tests mirrored
- **Do NOT touch:** `OffersPage`, tickets' look
- **Done when:** blocks in the design order, an empty block leaves no gap · tickets 300 wide and equal in height, «عرض الكل» → `/offers` · every banner, tile and card opens the right place · «إضافة» on a ticket flies to the cart tab · the dev «العروض» button is gone in both flavors
- **Model:** Opus 5.5
- **Owner:** Claude
- **Status:** todo

## 17 — Page states and refresh
- **Layer:** presentation
- **Goal:** every state that is not the normal page
- **Touch:** `lib/features/home/presentation/pages/home_page.dart` · `presentation/widgets/home_skeleton.dart` · ARB · tests mirrored
- **Do NOT touch:** `lib/core/widgets/state_views.dart`
- **Done when:** skeleton in the page's shape with the red header already there · offline, error and empty under the header, with retry · no alert in these states (design) · pull to refresh reads the config and works the content out again, ends in 5 seconds at most · return to the app does the same
- **Model:** Opus 5.5
- **Owner:** Claude
- **Status:** todo

## 18 — Ops dev, device run, review fixes
- **Layer:** wiring
- **Goal:** rules and data on `hika-dev`, then the flow on a real phone
- **Touch:** none in the repo (each fix becomes a new task)
- **Do NOT touch:** prod
- **Done when:** rules deployed with `-P dev`, `seed:banners --dev`, `lastOrder` + `kitchenBusy` added to the dev `config/app` with the other fields unchanged · on the phone: page against the design, scroll and header, status bar icons on each tab, banners, tiles, add and fly, sign in and the name, guest, each alert by changing the config, pull and return to the app, offline with saved data and after clearing the app data, 130 % font, screen reader · `@code-reviewer` findings fixed
- **Model:** Opus 5.5
- **Owner:** Shared (the user does the Google login and the phone)
- **Status:** todo

## Verification

Per task: `dart analyze` clean · `flutter test` all pass · `/flutter-code-review`. Task 07 also: `npm run test:rules` + lint.
Sub-feature: `@code-reviewer` **opus** on `git diff develop...HEAD` (rules + auth change; the breakdown said sonnet) ·
task 18 · PR `feat/menu-home` → `develop`.

**Release:** Home does not go to customers before the real photos (N6). Merging to `develop` is fine, `main` waits.

## Doc updates on approval (✓ done 2026-12-17)

`00-breakdown.md` row 08 (18 tasks, opus review) · `00-architecture.md` §3 (config re-read) · `00-roadmap.md` E7 (K2) and E10 (K1) · `docs/progress.md`
