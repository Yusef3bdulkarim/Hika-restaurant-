# Menu / 04 — Item details

_Status: **approved** · 2026-12-13 · I1-I4 = recommended (user) · assumptions 1-9 confirmed (user, 2026-12-13)._

## Context

03 pushes `/item/:id` from the Menu row and the sized `+`, but the route is still a placeholder
(`app_router.dart`). This sub-feature builds the item page per `M4-12` (review Q1-Q7 + redesign + offline policy,
`00-design-review.md`) so a user can build an item (size, add-ons, flavors, note, qty) with a live total and add it
to the cart, and adds the favorite heart (`users/{uid}/favorites/{itemId}`).

- **Goal:** item page per `M4-12`: cream stage hero, live price, size / add-ons / flavors / notes, add → gate → cart
  → pop, sold out + similar items, removed, loading / offline empty / error, favorite heart.
- **Branch:** `feat/menu-item` (from `develop` at `f43a7d9`, the user creates it)
- **API:** none new for the menu (reads `WatchMenu` / `StartMenuSync`, 01). Cart via `addToCart` + `CartBloc` (02).
  New: Firestore `users/{uid}/favorites/{itemId}` direct read / create / delete (client SDK) + rules
- **Out of scope:** edit from cart «حفظ التعديل» (E5, I3) · meal page (05) · favorites screen (E10) · real photos
  (A3) · new packages (A8) · snackbar on add (03-16, I2)
- **Decision points for the user:** resolved (I1-I4)

## Decisions (user, 2026-12-13: all = recommended)

- **I1 Discount.** The percent applies to the size / fixed price only:
  `unitPrice = discountedPrice(base, percent) + Σ add-on prices`. The base is the same number the Menu card shows
- **I2 After add.** `addToCart` returns true → pop back to the caller · no snackbar (same as 03-16) · the cart tab
  badge pulses from the count · the device run (16) checks the pulse is seen after the pop
- **I3 Edit from cart** → E5. 04 only adds new lines. The domain takes a starting selection, so E5 can open the
  page with a line's choices
- **I4 Similar items** = the first 3 available items of the same category, in category order, not the item
  itself · none → the row is hidden

## Assumptions (confirmed 2026-12-13)

1. **Preselected size (Q5):** medium when the item has it and it is not sold out, else the first available size
   in small → large order. Fixed price → no size
2. **Live menu:** the page reads the in-memory menu (`WatchMenu`, D5). A menu change while open reconciles the
   selection: size gone or sold out → preselect again (A1), add-ons and flavors no longer there are dropped,
   flavor counts above the max are cut. Item gone → removed view. Item sold out → sold-out view
3. **States:** no menu yet → skeleton · failure with no menu → offline empty / error + retry (`StartMenuSync`, same
   failure mapping as `MenuBloc`, 03-18) · menu loaded but no item → removed (`ViewStatus.empty`): «هذا الصنف لم
   يعد متاحا في القائمة» + «عرض القائمة كاملة» → Menu tab
4. **Flavors:** the total must equal `count`; a flavor may repeat · `+` off at the max and a tap on it shows the
   snackbar «الحد الأقصى N نكهات» · missing → the add button stays tappable in a soft color with the missing label
   («اختيار نكهتين إضافيتين»), a tap scrolls to the flavors (`Scrollable.ensureVisible`) and flashes the red hint
   (Q6)
5. **Add-ons:** first 4 shown, the rest behind «N إضافات أخرى» that opens in place · **notes:** one row
   «ملاحظات للمطبخ» that opens the field, 140 chars with counter · **qty** 1-20 (`maxLineQty`), stepper buttons
   48 px (Q3)
6. **Favorite:** guest or phone step not done → `requireAccount(context, AuthReason.favorites)`, then toggle ·
   the heart follows a doc `snapshots()` (Firestore applies the local write at once, no fake toggle) · a failed
   write → error snackbar · doc body `{ createdAt: serverTimestamp }` · new feature folder
   `lib/features/favorites/` (the E10 screen reuses it) · heart on the stage and in the collapsed bar
7. **Similar item** tap → push another `/item/:id`
8. **Copy:** ARB keys for every new string, no tashkeel / punctuation (Q1) · size names «صغير» «متوسط» «كبير»
9. **Font 130:** each page widget test also runs at text scale 1.3 with no overflow · checked again on device (16)

## Reused code

- `discountedPrice`, `MenuItemDisplay.priceAt / badgeAt / isSoldOut / discountAt` —
  `lib/features/menu/domain/utils/menu_item_display.dart`
- `ItemLine`, `maxLineQty` — `lib/features/cart/domain/entities/cart_line.dart`
- `addToCart(context, line)` (gate + `CartLineAdded`) — `lib/features/cart/presentation/add_to_cart.dart`
- `requireAccount`, `AuthReason.favorites` — `lib/features/auth/presentation/account_gate.dart`
- `Menu.itemById`, `WatchMenu`, `StartMenuSync` — menu domain · `ViewStatus` — `lib/core/presentation/view_status.dart`
- `showHikaSnackbar`, skeleton / `HikaStatusView` — design system in `lib/core/`
- route `AppRoutes.item` (`MaterialPage` already) — `lib/core/router/app_router.dart` · rules tests —
  `functions/test/rules/firestore.rules.test.ts`
- design: `docs/brief/design/project/M4-12-Item.dc.html` (variants pizza, collapsed, flavorsmissing, flavorsmax,
  sarokh, sizeoff, soldout, removed, loading, error, guest favorite, font 130; `edit` → E5)

---

## Tasks

### 01 — Item selection
- **Layer:** domain
- **Goal:** one pure value for the user's choices and the rules that change it
- **Do:** `ItemSelection` (`equatable`): `size` (`SizeKey?`), `addonIds` (`Set<String>`), `flavorCounts`
  (`Map<String, int>`), `note` (`String`), `qty` (`int`) · `initialSelection(MenuItem)` (A1, qty 1, nothing else
  picked) · pure changes returning a new value: `withSize` (only an available size of the item) ·
  `toggleAddon` · `addFlavor` (no-op at the max) · `removeFlavor` (0 removes the key) · `withNote` (cut to 140) ·
  `withQty` (clamped 1-20) · `flavorTotal` getter
- **Touch:** `lib/features/menu/domain/entities/item_selection.dart` ·
  `test/features/menu/domain/entities/item_selection_test.dart`
- **Do NOT touch:** `menu_item.dart`, cart files
- **Tests:** preselect medium · medium sold out → small · only large → large · fixed price → null · sold-out size
  rejected · add-on on / off · flavor + at the max does nothing · flavor − to 0 drops the key · note cut at 140 ·
  qty clamps at 1 and 20
- **Done when:** analyze clean · tests green · no Flutter import
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 02 — Price and cart line
- **Layer:** domain
- **Goal:** the live total and the cart line from a selection
- **Do:** in `lib/features/menu/domain/utils/item_pricing.dart`: `unitPrice(item, selection, now)` (I1: discount
  on the base only, add-ons at full price) · `totalPrice` = unit × qty · `missingFlavors(item, selection)` (0 when
  no flavors) · `canAdd` (not sold out, size set when sized, missing 0) · `toLine(item, selection, now)` → `ItemLine`
  (name snapshot, size, add-on ids, flavor counts, note trimmed by `ItemLine`, qty, unit price) · throws
  `StateError` when `!canAdd`
- **Touch:** `item_pricing.dart` · `test/features/menu/domain/utils/item_pricing_test.dart`
- **Do NOT touch:** `cart_line.dart`, `menu_item_display.dart`
- **Tests:** fixed price · size price · add-ons summed · discount on base only, rounded down · expired discount
  ignored · total × qty · missing flavors count · `canAdd` false for each reason · line fields match the selection ·
  two equal selections → same `ItemLine.key`
- **Done when:** analyze clean · tests green · mutation check on the price math
- **Model:** Opus (money path) · **Owner:** Claude · **Status:** done

### 03 — Reconcile and similar items
- **Layer:** domain
- **Goal:** keep a selection valid after a live menu change, and pick the similar items
- **Do:** `reconcile(item, selection)` (A2) ·
  `similarItems(Menu, MenuItem)` (I4, max 3)
- **Touch:** `lib/features/menu/domain/utils/item_details_rules.dart` ·
  `test/features/menu/domain/utils/item_details_rules_test.dart`
- **Do NOT touch:** `menu_sections.dart`, `menu_item_display.dart`
- **Tests:** chosen size sold out → preselect again · size removed → preselect again · add-on removed → dropped ·
  flavor removed → dropped · count lowered → counts cut · nothing changed → same value · similar: same category,
  available only, not itself, order kept, max 3 · none → empty
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 04 — Favorites contract and data source
- **Layer:** domain + data
- **Goal:** read and change one favorite from Firestore
- **Do:** `FavoritesRepository` (`watchIsFavorite(uid, itemId)` → `Stream<ApiResult<bool>>`,
  `setFavorite(uid, itemId, {required bool on})` → `Future<ApiResult<void>>`) · use cases `WatchIsFavorite`,
  `SetFavorite` · `FavoritesRemoteDataSource` (doc `snapshots()` → `exists`, `set({createdAt: serverTimestamp})`,
  `delete()`)
- **Touch:** `lib/features/favorites/domain/repositories/favorites_repository.dart` ·
  `lib/features/favorites/domain/usecases/watch_is_favorite.dart` · `.../set_favorite.dart` ·
  `lib/features/favorites/data/data_sources/favorites_remote_data_source.dart` · tests mirrored under
  `test/features/favorites/`
- **Do NOT touch:** menu and cart features
- **Tests:** use cases pass through · data source path, body and delete (fake Firestore or mocks, as in menu 01)
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 05 — Favorites repository and DI
- **Layer:** data + wiring
- **Goal:** map Firebase errors to `Failure` and register favorites
- **Do:** `FavoritesRepositoryImpl` (`FirebaseException` → typed `Failure`, same mapping as the menu repository,
  stream errors → `ApiFailure` items) · DI in `lib/core/di/`
- **Touch:** `lib/features/favorites/data/repositories/favorites_repository_impl.dart` · DI file ·
  `test/features/favorites/data/repositories/favorites_repository_impl_test.dart`
- **Do NOT touch:** other repositories
- **Tests:** exists → true / false · stream error → failure · set / delete success · write error → failure
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 06 — Favorites rules
- **Layer:** data (Firestore rules)
- **Goal:** only the owner reads and changes their favorites
- **Do:** `match /users/{uid}/favorites/{itemId}`: `get, list` if owner · `create` if owner and
  `request.resource.data.keys().hasOnly(['createdAt'])` and `createdAt == request.time` · `delete` if owner ·
  `update` false
- **Touch:** `firestore.rules` · `functions/test/rules/firestore.rules.test.ts`
- **Do NOT touch:** other rule blocks
- **Tests:** owner get / list / create / delete ok · other user denied for each · guest denied · extra key denied ·
  client time denied · update denied
- **Done when:** rules tests green on the emulator · existing rules tests green
- **Model:** Opus (security) · **Owner:** Claude · **Status:** done

### 07 — Item details bloc: load and selection
- **Layer:** presentation
- **Goal:** one bloc that follows the live item and holds the selection
- **Do:** `ItemDetailsBloc(WatchMenu, StartMenuSync)` · events (`sealed`): `ItemDetailsStarted(itemId)`,
  `ItemSizeChosen`, `ItemAddonToggled`, `ItemFlavorAdded`, `ItemFlavorRemoved`, `ItemNoteChanged`,
  `ItemQtyChanged`, `ItemDetailsRetried` · state (`final class`): `ViewStatus`, `item?`, `selection?`,
  `similar`, `notice?` (flavor max, growing `seq`) · `emit.forEach` on `WatchMenu`: first item → `initialSelection`,
  later → `reconcile` · removed → `empty` · failure with no item → same mapping as `MenuBloc`
- **Touch:** `lib/features/menu/presentation/bloc/item_details_bloc.dart` (+ `_event`, `_state` parts) · DI
  `registerFactory` · `test/features/menu/presentation/bloc/item_details_bloc_test.dart`
- **Do NOT touch:** `MenuBloc`, router
- **Tests:** loading → success with preselection · item missing → empty · failure → error / offline empty · retry
  → `StartMenuSync` called · live sold out of the chosen size → reconciled · each selection event · flavor at
  max → notice
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 08 — Item details bloc: favorite
- **Layer:** presentation
- **Goal:** the heart state and toggle in the same bloc
- **Do:** add `WatchIsFavorite`, `SetFavorite` to the bloc · events `ItemAccountChanged(uid?)` (`restartable`:
  null → not favorite, no watch) and `ItemFavoriteToggled` (`droppable`, no-op without uid) · state `isFavorite`,
  notice favorite failed
- **Touch:** bloc files from 07 · DI · bloc test
- **Do NOT touch:** favorites data
- **Tests:** uid → watched value · uid null → false and old watch cancelled · toggle → `SetFavorite(on: !current)` ·
  write failure → notice · watch failure → false + notice
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 09 — Route and page frame
- **Layer:** wiring + presentation
- **Goal:** the real page on `/item/:id` with its frame and non-ready states
- **Do:** router `AppRoutes.item` → `BlocProvider(create: sl<ItemDetailsBloc>()..add(ItemDetailsStarted(id)))` +
  `ItemDetailsPage` (placeholder gone) · frame: cream stage hero `#F3EDE5` under the status bar (token if one
  exists, else add it to the design tokens), round back button 48 px, sheet with 20 px top corners overlapping the
  stage · collapsed bar in the stage color with thumb + name (shown past the hero, `ScrollController` in a
  `StatefulWidget`, only the bar rebuilds) · skeleton (loading) · error + retry · offline empty · removed + «عرض
  القائمة كاملة»
- **Touch:** `app_router.dart` · `lib/features/menu/presentation/pages/item_details_page.dart` ·
  `.../widgets/item_stage_hero.dart` · `.../widgets/item_collapsed_bar.dart` · `.../widgets/item_details_skeleton.dart`
  · ARB · page test
- **Do NOT touch:** meal route, menu page
- **Tests:** each status shows its view · retry sends the event · removed button goes to the Menu tab · bar hidden
  at top, shown after scroll · font 1.3 no overflow
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 10 — Info block and size picker
- **Layer:** presentation
- **Goal:** name, badge, description, price and the visual size picker
- **Do:** info: name (display font), one badge (`badgeAt`), description, price (fixed or «يبدأ من» + struck old
  price), line «الصورة للتوضيح وقد يختلف الشكل قليلا» · size picker: «الحجم» + «مطلوب», one card per size the
  item has (pizza circle that grows), name + full price, chosen state, sold out → «نفد اليوم» and disabled ·
  tap → `ItemSizeChosen`
- **Touch:** `.../widgets/item_info_block.dart` · `.../widgets/item_size_picker.dart` · page · ARB · widget tests
- **Do NOT touch:** bloc
- **Tests:** fixed price → no picker · 3 sizes → 3 cards, preselected one chosen · sold-out size disabled with
  label · missing size not shown · tap → event · discount shows old price · font 1.3
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 11 — Add-ons
- **Layer:** presentation
- **Goal:** the add-ons section with the in-place expand
- **Do:** «إضافات» + «اختياري» · checkbox rows with name and «+N ج.م» on a warm surface · first 4, then «N إضافات
  أخرى» opens the rest in place (`setState` in the section) · tap → `ItemAddonToggled` · hidden when no add-ons
- **Touch:** `.../widgets/item_addons_section.dart` · page · ARB (ICU plural for the count) · widget test
- **Do NOT touch:** bloc
- **Tests:** ≤ 4 → no expand row · 6 → 4 + «2 إضافات أخرى» → tap → 6 · checked state · tap → event · font 1.3
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 12 — Flavors
- **Layer:** presentation
- **Goal:** the flavors section with counters, hint and flash
- **Do:** «النكهات» + «اختيار N» + «مطلوب» · progress «2 من 4» · row per flavor with − count + (48 px) · `+` off at
  max, tap on it → snackbar from the bloc notice · red hint «يتبقى اختيار نكهتين» while missing · line «يمكن
  اختيار النكهة نفسها أكثر من مرة» · `flash()` reachable from the page (a `GlobalKey` on the section state or a
  `ValueNotifier` tick) runs a short highlight on the hint (reduced motion → none)
- **Touch:** `.../widgets/item_flavors_section.dart` · page (notice listener) · ARB (ICU plural) · widget test
- **Do NOT touch:** bloc
- **Tests:** counts shown · + / − send events · max → + disabled · notice → snackbar · hint text per missing count ·
  flash runs · font 1.3
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 13 — Notes, bottom bar and add
- **Layer:** presentation
- **Goal:** the notes row and the floating bar that adds and closes the page
- **Do:** notes row «ملاحظات للمطبخ» → opens a field (controller + focus node in a `State`, disposed), counter
  `n/140`, change → `ItemNoteChanged` · bottom bar on a warm surface with a soft top shadow: stepper (48 px −
  and +, «الكمية» labels for a11y) + add button («إضافة إلى السلة» at the start, total at the end) · missing
  flavors → soft color + missing label, tap → `Scrollable.ensureVisible` on the flavors + `flash()` · ready →
  `toLine` → `addToCart(context, line)` → true → `context.pop()` (I2)
- **Touch:** `.../widgets/item_notes_row.dart` · `.../widgets/item_bottom_bar.dart` · page · ARB · widget tests
- **Do NOT touch:** cart files, `addToCart`
- **Tests:** notes open, type, counter, event · stepper events and limits · total follows the state · missing →
  label + scroll + flash, no add · ready → `CartLineAdded` with the right line + pop · gate closed → no add, no pop ·
  font 1.3
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 14 — Sold out and similar items
- **Layer:** presentation
- **Goal:** the sold-out view with up to 3 similar items
- **Do:** item sold out → photo in full color, badge «نفد اليوم», line «نفد اليوم ويعود غدا», no sizes (user
  2026-12-13: as in the design, the price line says «يبدأ من»), no add-ons / flavors / notes / bottom bar ·
  «أصناف مشابهة» cards (cutout photo or placeholder, name, price) → push `/item/:id`, whole card taps, no `+`
  (user 2026-12-13) · row hidden when empty · `ItemInfoBlock(soldOut:)` → neutral «نفد اليوم» badge in place of
  its own + muted price (user 2026-12-13)
- **Touch:** `.../widgets/item_sold_out_block.dart` · `.../widgets/similar_item_card.dart` ·
  `.../widgets/item_info_block.dart` · page · ARB · tests
- **Do NOT touch:** menu widgets (copy no styles from them unless reused as is)
- **Tests:** sold out → no bottom bar, line shown · 3 cards · 0 → no row · tap → push with id · font 1.3
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 15 — Favorite heart
- **Layer:** presentation
- **Goal:** the heart on the stage and in the collapsed bar
- **Do:** round heart button 48 px (filled / outline, a11y «إضافة إلى المفضلة» / remove label) · tap → guest or
  phone step → `requireAccount(context, AuthReason.favorites)` → true → `ItemFavoriteToggled` · `BlocListener` on
  `AuthBloc` → `ItemAccountChanged(uid)` (signed in → uid, guest / needs phone → null, unknown → wait) · favorite
  failed notice → error snackbar
- **Touch:** `.../widgets/item_favorite_button.dart` · page · hero · collapsed bar · ARB · tests
- **Do NOT touch:** auth feature
- **Tests:** guest tap → gate, closed → no event · signed in tap → event · state filled / outline · auth change
  → account event · failure → snackbar
- **Done when:** analyze clean · tests green
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

### 16 — Device run
- **Layer:** manual
- **Goal:** check the page on a real phone before the review
- **Do:** `--profile` on the dev project: every variant (pizza, sizes, sizeoff, sarokh, flavors missing / max,
  notes, sold out + similar, removed by hiding an item in the console, loading on a cold start, error / offline
  empty) · font 130 · push slide + predictive back · add → pop → badge pulse seen (I2) · add offline · favorite as
  guest and signed in, then check the doc in the console · findings → fix tasks 17+
- **Touch:** none (findings into this plan + `docs/progress.md`)
- **Done when:** user ran every case, findings recorded
- **Model:** Opus · **Owner:** User + Claude · **Status:** done (2026-12-13, every case passed, no findings;
  predictive back not checked: device is Android 11)

## Review

`/flutter-code-review` per task · `@code-reviewer` **sonnet** on `git diff develop...HEAD` after 16 (06 rules
already Opus at task level) · PR `feat/menu-item` → `develop`.
