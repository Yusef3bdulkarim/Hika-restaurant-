# Design System / 07 — Navigation, media and stamp

_Status: **approved** · 2026-11-29 — 1 = custom nav (user), 2 = tokens `captionStrong` + `captionSemibold`, 3 = `HO` motion (user said «كمّل»). Branched from `feat/ds-feedback-states` (PR #13 not merged yet, merge commits keep the PR clean)_

- **Goal:** the last E1 blocks: the app bar, the bottom nav (visual), category circles, network images with every state, and the Hika stamp with its 450 ms moment.
- **Branch:** `feat/ds-nav-media-stamp` (from `develop`, after PR #13)
- **API:** none
- **Design sources:** `M1-Navigation`, `M1-Images`, `M1-Stamp`, `HO-00-Decisions` (stamp motion, nav on the confirm screen). Where they differ, `HO` wins (newer), same as 05 / 06.
- **Package:** `cached_network_image` (latest stable at add time, approved in `00-architecture.md`). Dev only: `flutter_cache_manager` (already a transitive dep) so tests can pass a fake cache manager.
- **Out of scope:**
  - Shell wiring, which screens hide the nav, tab re-tap behavior (E2).
  - Home header (greeting, open badge, bell), sticky search on scroll (E3). Menu tabs = `HikaTabs.menu` (05, done).
  - Banner circle crop (cover, scale 112 %, out of the banner top) and item / combo / cart cards (E3 / E4, breakdown decision 1 = b).
  - Item details image that turns into the app bar (`M4-12-Collapsed`, E4).
  - Loyalty card mark: it is the plain `HikaLogo` 52 `primary`, static (built in E9, nothing new here).
- **Decision points for the user:** 1-3 below, resolved.

---

## Design rules (from the pages)

| Component | Rules |
|---|---|
| App bar | 56 high, `background`, padding 0 4, gap 4. Back first (start), 48 touch, bare (no circle), arrow points right in RTL, `textPrimary`. Title `title` (16/600), one line. Actions at the end, 48 each, bare. Not above sheets (`HO`) |
| Bottom nav | 64 + bottom safe area, `surface`, top border `border`. 5 equal tabs: الرئيسية · القائمة · السلة · طلباتي · حسابي. Tab: icon 24 in a pill 56 × 32 (radius `full`), gap 4, label 13/500 `textSecondary`. Active: pill `primaryTint`, icon **fill**, label 13/600 `primary`. Confirm screen: no active tab (`HO`) |
| Cart count | on the pill, top −4, start + 6 (left in RTL). min 20, padding 0 5, `primary`, 2 border `surface`, `micro` white. Counts items (quantities), not lines. Above 99 → «99+» (LTR) |
| Orders dot | 10 × 10, `primary`, 2 border `surface` (`primaryTint` when the tab is active), top 2, start + 14. Stays until the order is delivered or cancelled |
| Category circle | 64 wide. Circle 64, `surface`, 1 border `border`, image 58 contain. Name under it, gap 6, 13/500 `textPrimary`, one line. No image: `surfaceMuted` circle with the name inside |
| Image white rule | images have a white bg → always on a `surface` box with a `border`, or circle-cropped. Never a bare white square on the warm bg |
| Image sizes | card 1:1 (156, radius `md`, contain, margin 10) · details 4:3 (radius `lg`, contain) · category 64 circle · cart 64 · banner 16:9 (E3) |
| Image loading | skeleton in the same shape (`SkeletonBox`), image fades in 200 (`base`) |
| No image | `surfaceMuted` in the same shape + small `oven` icon + item name. Big (156): icon 22, 13/400. Small (96): icon 18, 12/500. Circle: name only |
| Failed | same place, `surface` + `border`, image-off icon. Big: icon 24 + «تعذر تحميل الصورة» 13/400 `textSecondary` + «إعادة التحميل» 13/600 `primaryDeep`. Small: icon only (22 / 20). Tap reloads |
| Stamp | 168, rotated −8°, opacity 0.94. Rings in one ink color. Order: `primary`, word logo 64 × 30 + number 32/700 (LTR) + «رقم الطلب» `micro`, gap 2. Delivered: rings `positive`, content `positiveDeep`, check 36 + amount 24/700 + «أضيف إلى رصيدك» `micro`. Only 3 places in the app (loyalty card = plain logo) |
| Stamp motion | `HO`: 130 % rotate −14° → 110 % → 96 % with a haptic → 100 % rotate −8°, 450 ms (`moment`). Reduced motion: fade 200 ms |

## Assumptions (say if you disagree)
1. **`HikaAppBar` wraps Material `AppBar`** (05 rule: Material where it maps): it is a `PreferredSizeWidget` for `Scaffold`, sets the status bar style, and shows back only when the route can pop. Elevation 0, no scroll-under tint.
2. **Bare 48 icon button goes to `core`:** sheet close (06-07) + app bar back + app bar actions = 3 places → `HikaIconButton.bare` (24 icon, `textPrimary`, no circle). The sheet close switches to it (same look, same tests).
3. **Nav tabs are a fixed `enum HikaNavTab`** (icon + ARB label each): the 5 tabs never change, so callers pass `currentTab` (nullable) and `onTap(HikaNavTab)`, not lists.
4. **«99+» lives in `HikaCountBadge`** (not only the nav): one rule for every count pill (tab counts too).
5. **`HikaNetworkImage` fills the box its parent gives** (`SizedBox` / `AspectRatio` set by the card) and takes `shape` (rounded with a radius, or circle), `inset` (contain margin) and `name` (placeholder text + semantics). Big vs small placeholder by width (≥ 120 = big). Sizes per place stay with the cards (E3 / E4).
6. **Every failed image is tappable** (the design labels only the big one a button; small ones would else be a dead end). Tap = evict from cache + reload.
7. **Haptic = `HapticFeedback.mediumImpact()`** at the 96 % hit (Flutter has no "success" haptic type). It still fires with reduced motion (it is not motion).
8. **Stamp waits 400 ms before it plays** (`M1-Stamp`, lets the page transition end). `HO` says nothing about a delay.
9. **Gallery images:** one public sample image URL (dev only) for the loaded state, `null` for no image, a broken URL for failed. Offline phone = failed state, fine for a gallery.

---

## Decision 1 — bottom nav: **our own** (resolved, user)
- **Our own** (`Row` of 5 `HikaPressable` tabs): matches the design exactly (pill 56 × 32, label 13 px, badge with a 2 px ring at our spot). We write the semantics (button, selected, label with the count) ourselves. ~120 lines.
- **Material `NavigationBar`**: free semantics and keyboard, `Badge` built in. But the indicator is fixed at 64 × 32, the badge has no ring and sits at Material's spot, labels go through `labelTextStyle` states. Bending it = fighting the widget.
- _Recommend: our own_ — 05 picked Material only where it maps (Switch, TabBar); here it does not. Trade-off: we own semantics and tests.

## Decision 2 — text tokens: **2 new tokens** (resolved)
Nav labels, category names (13/500), nav active and image retry (13/600) have no token (`caption` = 13/400).
- **2 new tokens `captionStrong` (13/500) + `captionSemibold` (13/600)** — same naming as `body` / `bodyStrong` / `bodySemibold`. Stamp numbers (32/700, 24/700 Readex) stay private styles in the stamp file (stamp only, derived from `priceLarge`).
- **`caption.copyWith(fontWeight: …)`** in each widget — no token change, but the same style is spelled 4 times.
- _Recommend: 2 tokens_ (06 did the same with `bodySmall` + `labelStrong`).

## Decision 3 — stamp motion: **`HO-00-Decisions`** (resolved)
- **`HO-00-Decisions`** (130 % −14° → 110 % → 96 % + haptic → 100 % −8°): newer, has the haptic the brief asks for.
- **`M1-Stamp` CSS** (160 % −16° → 94 % → 100 %, spring curve).
- _Recommend: `HO`_ (newer wins, as in 05 / 06). Keyframes as a `TweenSequence` (weights from an even split, linear inside each step); exact timings tuned on device.

---

## 01 — Text tokens `captionStrong` + `captionSemibold`
- **Layer:** presentation (core)
- **Goal:** the two 13 px styles nav, category and image states need (decision 2).
- **Touch:** `lib/core/theme/hika_text_styles.dart` (fields, `standard`, `copyWith`, `lerp`), `TypeSection` in `token_sections.dart`, text style test.
- **Do NOT touch:** `HikaTheme` `TextTheme` slots, other styles.
- **Tests:** `should define captionStrong as 13 / 500 / 20` · `should define captionSemibold as 13 / 600 / 20` · `should lerp the new styles when lerp t is 1`
- **Done when:** analyze clean, tests pass, gallery `Type` shows both.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 02 — `HikaIconButton.bare`
- **Layer:** presentation (core)
- **Goal:** one bare 48 icon button for app bar and sheet (assumption 2).
- **Touch:** `hika_icon_button.dart` (named ctor `.bare`, `textPrimary`, icon 24, no bg / border, press scale only), `hika_bottom_sheet.dart` (close uses it), `ButtonsSection` row, `hika_icon_button_test.dart`.
- **Do NOT touch:** `.neutral` / `.tint` look and behavior.
- **Tests:** `should be 48 × 48 with no background when bare` · `should use textPrimary icon when bare` · `should call onPressed when bare is tapped` · existing sheet tests still pass.
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 03 — `HikaAppBar`
- **Layer:** presentation (core)
- **Goal:** the 56 app bar with back, title and actions (assumption 1).
- **Touch:** create `lib/core/widgets/hika_app_bar.dart` (`HikaAppBar({required title, actions = const []})`, `PreferredSizeWidget`, back = `HikaIconButton.bare(HikaIcons.back)` with «رجوع» when `ModalRoute.of(context).canPop`, review 11), ARB `appBarBack`, create `navigation_sections.dart` with `NavigationSection` (app bar with and without actions), gallery page + overflow test, `hika_app_bar_test.dart`.
- **Do NOT touch:** `HikaTheme` `appBarTheme` (style is set on the widget).
- **Tests:** `should be 56 high` · `should show back when the route can pop` · `should hide back when the route cannot pop` · `should pop when back is tapped` · `should show the title in title style on one line` · `should put actions at the end` · `should mark the title as a header`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 04 — `HikaBottomNav` tabs
- **Layer:** presentation (core)
- **Goal:** the 5 tabs with the active pill, fill icon and label colors (decision 1).
- **Touch:** create `lib/core/widgets/hika_bottom_nav.dart` (`enum HikaNavTab { home, menu, cart, orders, account }` with icon + label, `HikaBottomNav({required currentTab (nullable), required onTap})`), 5 ARB keys (`navHome`, `navMenu`, `navCart`, `navOrders`, `navAccount`), `NavigationSection` (tab picker), `hika_bottom_nav_test.dart`.
- **Do NOT touch:** router, any shell.
- **Tests:** `should be 64 high plus the bottom safe area` · `should show 5 tabs in order` · `should fill the active pill with primaryTint and use the fill icon` · `should use captionSemibold primary for the active label` · `should show no active tab when currentTab is null` · `should call onTap with the tapped tab` · `should mark the active tab as selected in semantics`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 05 — Bottom nav cart count + orders dot
- **Layer:** presentation (core)
- **Goal:** the counter and the dot, with their spoken labels.
- **Touch:** `hika_bottom_nav.dart` (`cartCount = 0`, `hasActiveOrder = false`), `hika_badge.dart` (`HikaCountBadge`: «99+» above 99, optional ring color), ARB `navCartItems` (plural, 0 = «السلة فارغة») + `navOrdersActive` («طلباتي فيه طلب جار»), `NavigationSection` (count / dot toggles), tests in `hika_bottom_nav_test.dart` + `hika_badge_test.dart`.
- **Do NOT touch:** count pill colors and size.
- **Tests:** `should show the cart count when cartCount is above 0` · `should hide the count when cartCount is 0` · `should show 99+ when count is above 99` · `should ring the count with surface` · `should show the orders dot when hasActiveOrder is true` · `should ring the dot with primaryTint when orders is active` · `should read the cart count in the cart tab label` · `should read the active order in the orders tab label`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 06 — `cached_network_image` + `HikaNetworkImage` loading and loaded
- **Layer:** presentation (core)
- **Goal:** a network image on a white box, skeleton while loading, 200 fade in (assumption 5).
- **Touch:** `pubspec.yaml` (`cached_network_image`; dev `flutter_cache_manager`), create `lib/core/widgets/hika_network_image.dart` (`HikaNetworkImage({required url (nullable), required name, shape, inset = 0, semantic})`, `sealed class HikaImageShape` rounded / circle, `@visibleForTesting cacheManager`), `HikaIcons.imageOff` + `ic_image_off(_fill).svg` (path from `M1-Images`), create `media_sections.dart` with `ImagesSection`, gallery page + overflow test, `hika_network_image_test.dart`, test fake cache manager in `test/helpers/`.
- **Do NOT touch:** `SkeletonBox` API.
- **Tests:** `should show a skeleton in the same shape while loading` · `should show the image on a surface box with a border when loaded` · `should keep the inset around the image` · `should clip to a circle when shape is circle` · `should fade the image in over base` · `should show the image at once when animations are disabled` · `should read the name when the image is loaded`
- **Done when:** analyze clean, tests pass, imageOff SVG parse test passes.
- **Model:** Opus (new package + test seam) · **Owner:** Claude · **Status:** done

## 07 — `HikaNetworkImage` no image + failed + retry
- **Layer:** presentation (core)
- **Goal:** the placeholder and the failed tile that reloads (assumption 6).
- **Touch:** `hika_network_image.dart`, ARB `imageFailed` («تعذر تحميل الصورة»), `imageRetry` («إعادة التحميل»), `imageFailedLabel` («تعذر تحميل صورة {name} اضغط لإعادة التحميل»), `ImagesSection`, `hika_network_image_test.dart`.
- **Do NOT touch:** loaded / loading behavior from 06.
- **Tests:** `should show surfaceMuted with oven icon and name when url is null` · `should show the small placeholder when width is under 120` · `should show the name only when shape is circle and url is null` · `should show the failed tile with text and retry when the load fails and width is 120 or more` · `should show the icon only when the load fails and width is under 120` · `should reload when the failed tile is tapped` · `should read the failed label as a button`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 08 — `CategoryCircle`
- **Layer:** presentation (core)
- **Goal:** the 64 category circle with its name, tappable.
- **Touch:** create `lib/core/widgets/category_circle.dart` (`CategoryCircle({required name, required imageUrl (nullable), required onTap})`, `HikaNetworkImage` circle inset 3, `captionStrong`, gap 6, one line ellipsis, `HikaPressable` button), `ImagesSection` (scroll row), `category_circle_test.dart`.
- **Do NOT touch:** `HikaNetworkImage`.
- **Tests:** `should be 64 wide with a 64 circle` · `should show the name on one line under the circle` · `should call onTap when tapped` · `should read the name as a button` · `should show the name inside the circle when imageUrl is null`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 09 — `HikaStamp` static
- **Layer:** presentation (core)
- **Goal:** the two stamp faces, still.
- **Touch:** create `lib/core/widgets/hika_stamp.dart` (`HikaStamp.order(number: int)`, `HikaStamp.delivered(amount: num)`, 168, −8°, opacity 0.94, `HikaLogo` rings + word, private number styles), ARB `stampOrderNumber` («رقم الطلب»), `stampAddedToBalance` («أضيف إلى رصيدك»), create `StampSection` in `media_sections.dart`, gallery page + overflow test, `hika_stamp_test.dart`.
- **Do NOT touch:** `HikaLogo`.
- **Tests:** `should be 168 and turned −8 degrees` · `should draw primary rings with the word, number and label when order` · `should show the number left to right` · `should draw positive rings with check and money in positiveDeep when delivered` · `should read one label with the number` · `should read one label with the amount`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 10 — `HikaStamp` motion + haptic
- **Layer:** presentation (core)
- **Goal:** the 450 ms stamp moment (decision 3), reduced motion fade, one haptic.
- **Touch:** `hika_stamp.dart` (`animate = true`, plays once after 400 ms, `TweenSequence` scale + rotation, `HapticFeedback.mediumImpact` at the 96 % step, fade `base` when `MediaQuery.disableAnimations`), `StampSection` (replay button), `hika_stamp_test.dart`.
- **Do NOT touch:** stamp faces from 09.
- **Tests:** `should start at 130 percent and −14 degrees and be hidden` · `should end at 100 percent and −8 degrees after 400 + 450 ms` · `should fire one haptic at the hit` · `should only fade over base when animations are disabled` · `should still fire the haptic when animations are disabled` · `should show the end state at once when animate is false` · `should dispose the controller`
- **Done when:** analyze clean, tests pass.
- **Model:** Opus (animation timing) · **Owner:** Claude · **Status:** done

## 11 — Review fixes
- **Layer:** presentation (core)
- **Goal:** apply `@code-reviewer` findings on `git diff develop...feat/ds-nav-media-stamp`.
- **Touch:** only files the review names.
- **Done when:** review PASS, analyze clean, tests pass, each fix has a test that fails without it.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

---

## Changes from the plan
_(filled in per task)_
- **01:** no change. Font family test extended to the 2 new styles.
- **02:** no `isLoading` on bare (no design). Added `should use a textDisabled icon when onPressed is null`. Icon 24 everywhere (design draws app bar actions and sheet close at 22).
- **03:** title starts 16 when there is no back (design shows none). Gallery shows back with a nested 2-route `Navigator` + `PopScope` (`_CanPop`). Added `should use background with no elevation`, the title-spacing test, and a 3rd gallery bar (no back).
- **04:** no change. `selected` is a `Semantics` inside the `HikaPressable` builder (no new `HikaPressable` param). Gallery: tab picker + nav with no active tab, bottom inset removed (`_NoSafeArea`).
- **05:** count at the pill **end** corner (design `left: 6` in RTL; plan text said start), «99+» at `end: 0`. Above 99 the label reads the real number (one ARB key). Badge padding stays 6. Added tests: hide dot, dot ring surface, empty cart label, 99+ position, badge LTR + ring. Old badge "comma" test replaced (counts cap at 99+). Selected-semantics test moved to the menu tab (cart now reads «السلة فارغة»).
- **06:** `flutter_cache_manager` is a regular dependency (lib names `BaseCacheManager`, not exported by `cached_network_image`), dev `file` for `MemoryFileSystem`. No `semantic` param yet (first use = 08). No photo = muted shape only, failed = empty frame only (07 finishes both). Skeleton fades out over `base` too. Added a circle skeleton test and the `imageOff` parse test. Fade tests check the duration config. macOS registrant gets `sqflite`.
- **07:** big vs small by the box's short side (plan: width). Circle no-photo name in `micro` (design 11 px has no token). Failed tile via `HikaPressable`; retry = `evictFromCache` + new key. `FakeCacheManager.failing()` with `requests` / `removedKeys`.
- **08:** no change in API. Name `textPrimary`. Gallery row of 5 (one with no photo).
- **09:** test 1 renamed to also check opacity. Order number raw (no comma). Spoken labels built from the 2 ARB keys. Number styles from `context.textStyles.priceLarge`.
- **10:** one controller over delay + motion (`Interval`, no `Timer`). Turn settles at the hit (untested). Haptic at 2/3 also with reduced motion; none with `animate: false`. 09 tests now pump to rest. Gallery replay by new keys.
- **11 (review):** `CategoryCircle` wraps the photo in `IgnorePointer` (a failed photo no longer steals the tap) + `cacheManager` pass-through (`HikaNetworkImage.cacheManager` lost `@visibleForTesting` so it can be forwarded). `HikaAppBar` back from `ModalRoute.canPop` (not `Navigator.canPop`). `assert(cartCount >= 0)`. Stamp doc: no clipping parent. Deferred: empty url → null in the E3 DTO; text scale clamp (nav overflows ≥ 150 %) in E2.

## After all tasks
- `@code-reviewer` (`sonnet`) → PR to `develop` → E1 done.
- Manual check in `DesignGalleryPage` on device: 360 / 430 width, font 130 %, TalkBack on nav (count, dot, selected), app bar back, failed image (button, retry), stamp (haptic felt, one label); reduced motion on stamp and image fade.
- Next: E2 breakdown.
