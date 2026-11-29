# Design System / 06 — Feedback and states

_Status: **approved** · 2026-11-29 — decision 1 = enum `ViewStatus` (user) + A1 rule note approved, 2 = tokens `bodySmall` + `labelStrong`, 3 = `HikaButton.dangerTonal`_

- **Goal:** every "what is happening" moment in E2+ (badge, alert, snackbar, dialog, sheet, loading, empty, offline, error, refresh) comes from token-only widgets, and screens switch between them with one `ViewStatus`.
- **Branch:** `feat/ds-feedback-states` (from `develop`, after PR #12)
- **API:** none
- **Design sources:** `M1-Feedback`, `HO-C-Feedback`, `HO-C-Overlays`, `HO-C-Controls` (tab count). Where they differ, `HO-C` wins (newer), same as 05.
- **Out of scope:**
  - Card-shaped skeletons (vertical / horizontal item card, menu row, category circles, banner): built in E3/E4 from `SkeletonBox`, with the cards they copy (breakdown decision 1 = b).
  - Bottom nav cart counter: 07 (may reuse `HikaCountBadge`).
  - Connectivity detection (`ConnectivityCubit` in the brief = a Bloc in E2), real screen texts, maintenance / force update screens (E2 / M8).
  - "Login required" guest sheet content (E2) — it is built from `HikaBottomSheet`.
- **Decision points for the user:** 1-3 below, resolved. One rule note under decision 1 needs a yes.

---

## Design rules (from the pages)

| Component | Rules |
|---|---|
| Badge | min 24 high, padding 0 8, radius `sm`, `micro` (12/500). Tones: positive (`positiveTint` / `positiveDeep`, «توفير 20 ج.م»), brand (`primaryTint` / `primaryDeep`, «الأكثر طلباً»), neutral (`surfaceMuted` / `textPrimary`, «جديد»), inverse (`textPrimary` / `onPrimary`, «نفد اليوم» = a state, not a promo) |
| Count badge | min 20 × 20, padding 0 6, radius `full`, `primary` / `onPrimary`, `micro`. In a page tab: after the label, gap 6 |
| Inline alert | padding 12 × 14, radius `md`, icon 20, gap 12, start-aligned. Title `labelStrong` (14/600), message `bodySmall` (14/400). Title alone = `label` (14/500). Optional action: link 14/600 `primaryDeep`, min 48 touch, under the text. Tones: success (`successBg` / `successFg`, `success` icon), info (`infoBg` / `infoFg`, `info`), warning (`warningBg` / `warningFg`, `warning` icon in `warningIcon`), error (`errorBg` / `errorFg`, `error`), neutral (`surfaceMuted` / `textPrimary`, `info` in `textSecondary`). Icon can be swapped (`moon` for "closed") |
| Snackbar | floating, 16 from the sides, 8 above the bottom nav / fixed button. min 56, padding 8, start 16, end 4, radius `md`, bg `textPrimary`, `elevation1`. Text `label` white. Action link 14/600 `primaryTint`, 48 touch. Tones: plain, success (icon `success` 22 in `successBg`), error (icon `error` 22 in `errorBg`). 4 s; with «تراجع» 6 s. In `slowIn`, out `slowOut` |
| Dialog | irreversible actions only. Side margin 24, padding 24, radius `lg`, `surface`, `elevation2`, scrim. Title `h2`, message `body` `textSecondary`, gap 8, then 20 to the buttons. Buttons stacked, 52, full width, gap 8: action on top (`dangerTonal` when destructive, else `primary`), «رجوع»-style `secondary` under it. Labels are verbs, never «نعم / لا». Not closed by tapping the scrim |
| Bottom sheet | radius `lg` on top, `surface`, `elevation2`, scrim. Handle 36 × 4 `borderStrong` radius `full`, 8 from the top. Header: title `h2` + close 48 (icon `close` 24, label «إغلاق»), padding 8 4 4 16. Max 90 % of the screen, content scrolls, optional fixed bottom button, bottom safe area. In 300 ms, out 200 ms. Closes by drag down or scrim tap |
| Skeleton | `surfaceMuted` shapes with the real sizes and radii. Shine: `background` highlight sweeps every 1.2 s, linear. Reduced motion: no shine. Read as «جارٍ التحميل» |
| Empty state | illustration 120, title `h2`, one line `bodySmall` `textSecondary`, gap 8, primary button for the first step (hugs its label) |
| Error / offline full screen | illustration 140, title `h1`, message `body` `textSecondary`, gap 16, padding 32 24, centered, «إعادة المحاولة» primary button |
| Inline error block | `surface`, 1 `border`, radius `md`, padding 16, gap 12: `error` icon 22 `errorFg`, text `bodySmall`, «إعادة المحاولة» link `primaryDeep` |
| Offline bar | bg `textPrimary`, radius `md`, padding 8 × 14, `offline` icon 18 + gap 8, text 13/500 white. Under the app bar, above the content |
| Pull to refresh | 40 white circle, `primary` arc, shadow; old content stays visible |

## Assumptions (say if you disagree)
1. **Overlays use Material:** snackbar = `ScaffoldMessenger` + `SnackBar` (transparent, elevation 0, our own box inside); dialog = `showDialog` + `Dialog`; sheet = `showModalBottomSheet`. Gains: position above the bottom nav, swipe / back to close, screen-reader announce and focus, route semantics. Each one is opened by one helper: `showHikaSnackbar`, `showHikaDialog`, `showHikaBottomSheet`.
2. **Snackbar:** `persist: false` (Material keeps a snackbar with an action open forever by default). A new one replaces the current one. Fixed bottom bars in E2+ go in `Scaffold.bottomNavigationBar`, so the snackbar sits above them.
3. **Reduced motion:** sheet / dialog / snackbar get `AnimationStyle.noAnimation`; shimmer stops.
4. **Dialog** returns `Future<bool>`: `true` only when the action is tapped (back / «رجوع» = `false`).
5. **Sheet handle** is drawn by us (decorative); drag-to-close comes from `enableDrag`, and the close button is the screen-reader way out. Material's handle area is 48 high and breaks the 8 px layout.
6. **Pull to refresh** = themed Material `RefreshIndicator` (white 40 circle, `primary` arc). It shows an arc while dragging, not the design's arrow.
7. **`HikaLinkButton`** (new, in `core/widgets`): label `labelStrong`, min 48, on `HikaPressable`, color `primaryDeep` or `primaryTint` (`onDark`). Used by the alert, the error block and the snackbar (3 uses). `HikaButton.text` is 15/600 with 16 padding, so it doesn't line up with the alert text.
8. **Off-scale numbers** from the design stay local consts with a comment: padding 14 (alert, offline bar — 14 is already local in the radio card and toggle chip), shimmer 1.2 s, offline bar text 13/500 (`caption` + w500, one use). If the review wants a 14 spacing token, it is one small task.
9. **Texts:** default screen texts are ARB keys (below); screen-specific texts (offline message, empty state, alert, dialog) come from the caller. Gallery sample texts stay plain strings.
10. **New ARB keys:** `retry` («إعادة المحاولة»), `loadingLabel` («جار التحميل»), `sheetClose` («إغلاق»), `snackbarUndo` («تراجع»), `errorScreenTitle` («حدثت مشكلة من جهتنا»), `errorScreenMessage` («المشكلة من جهتنا وغالبا تحل بإعادة المحاولة بعد دقيقة»), `offlineTitle` («لا يوجد اتصال بالإنترنت»). Values follow the app-text rule (CLAUDE.md, 2026-11-29): no tashkeel, no punctuation.
11. **Live regions:** inline alert and offline bar are live regions (design `role=status` / `alert`); the snackbar is announced by Material.

## Decision 1 — `ViewStatus` shape (learning mode: answered first)
**Your answer: `enum ViewStatus` + nullable data in the Bloc state.** Comparison with the other two:

- **enum (your pick) — I agree, for data screens.** The state is one class `{status, data?, failure?}`. Big gain: data survives status changes for free (`copyWith(status: refreshing)` keeps the old list on screen; `offlineCached` keeps the saved menu). One `HikaStatusView` widget can switch on it. Cost: the type allows nonsense (`success` with `data == null`). Guard: the Bloc tests check `data != null` for `success` / `refreshing` / `offlineCached`, and `HikaStatusView` never touches the data (the screen's `builder` does).
- **sealed `ViewState<T>`:** no nonsense states, the compiler forces every case. But every transition re-wraps the data (`Refreshing(current.data)`), and a screen with several parts (home blocks) needs several of them. More code for the same screens.
- **defer to the first Bloc:** least guessing, but the brief asks for one shared API now, and E2 would start with this design work.

**Rule note (approved 2026-11-29, applied in task 11):** `CLAUDE.md` A1 says "states are `sealed class`es". With this enum, a data screen's state is one `final class` with a `ViewStatus`. Proposed wording: _"Events are `sealed class`es. States are `sealed class`es, or one `final class` with a `ViewStatus` for data screens (list / details)."_ Flows like login / checkout keep sealed states.

## Decision 2 — text tokens: **2 new tokens** (resolved)
`bodySmall` 14/400/22 (alert message, empty line, error block) and `labelStrong` 14/600/20 (alert title, links). Same reason as `bodySemibold` in 05: 3+ uses each.

## Decision 3 — dialog danger button: **`HikaButton.dangerTonal`** (resolved)
`errorBg` + `errorFg`, fills the width, 52 / 48, same press scale, loading and disabled as the others. The existing `HikaButton.danger` (transparent) stays as is.

---

Every component task adds its gallery section to `lib/core/dev/design_gallery/feedback_sections.dart` (new in 02), to `design_gallery_page.dart`, and its title to the section list in `test/core/dev/design_gallery/design_gallery_page_test.dart` (360 / 430 px, 130 % font).

## 01 — Text tokens `bodySmall` + `labelStrong`
- **Layer:** presentation (core)
- **Goal:** the two 14 px styles the feedback widgets need.
- **Touch:** `lib/core/theme/hika_text_styles.dart` (fields, `standard`, `copyWith`, `lerp`), `TypeSection` in `token_sections.dart`, text style test.
- **Do NOT touch:** `HikaTheme` `TextTheme` slots, other styles.
- **Tests:**
  - `should be 14 / 400 / 22 when bodySmall`
  - `should be 14 / 600 / 20 when labelStrong`
  - `should lerp the new styles`
- **Done when:** analyze clean, tests pass, gallery `Type` shows both.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 02 — `HikaBadge` + `HikaCountBadge` + tab count
- **Layer:** presentation (core)
- **Goal:** the 4 label badges, the number pill, and the count in page tabs («الحالية 1», left from 05).
- **Touch:** create `lib/core/widgets/hika_badge.dart` (`HikaBadge(label, tone)`, `HikaBadgeTone { positive, brand, neutral, inverse }`, `HikaCountBadge(count)`), `hika_tabs.dart` (optional `counts: List<int?>?`, same length as `labels`), create `feedback_sections.dart` with `BadgesSection`, `TabsSection` (one tab with a count), gallery page + overflow test, tests `hika_badge_test.dart` + `hika_tabs_test.dart`.
- **Do NOT touch:** other `HikaTabs` behavior.
- **Tests:**
  - `should use tint bg and deep text for each tone` (one test per tone)
  - `should be at least 24 high with sm radius`
  - `should be at least 20 × 20 when count is one digit`
  - `should show count with English digits`
  - `should show count badge after the label when count is above 0`
  - `should show no badge when count is null or 0`
  - `should assert when counts length differs from labels`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 03 — `InlineAlert` + `HikaLinkButton`
- **Layer:** presentation (core)
- **Goal:** the in-page alert in 5 tones, with optional message, action and icon swap.
- **Touch:** create `lib/core/widgets/hika_link_button.dart` (`label`, `onPressed`, `onDark`), create `lib/core/widgets/inline_alert.dart` (`InlineAlert(tone, title, message?, actionLabel?, onAction?, icon?)`, `InlineAlertTone { success, info, warning, error, neutral }`), new `AlertsSection`, gallery page + overflow test, tests.
- **Do NOT touch:** `HikaButton`.
- **Tests:**
  - link: `should be at least 48 high` · `should use primaryTint when onDark` · `should be disabled when onPressed is null`
  - `should use tone bg, text and icon color` (one per tone; warning icon `warningIcon`)
  - `should use labelStrong title when message is given` / `label when alone`
  - `should show action and call onAction when tapped`
  - `should show the given icon instead of the tone icon`
  - `should be a live region`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 04 — `showHikaSnackbar`
- **Layer:** presentation (core)
- **Goal:** one call shows a themed floating snackbar (plain / success / error, optional action or undo).
- **Touch:** create `lib/core/widgets/hika_snackbar.dart` (`showHikaSnackbar(context, message, {tone, actionLabel, onAction})`, `showHikaUndoSnackbar(context, message, onUndo)`), `app_ar.arb` (`snackbarUndo`) + `flutter gen-l10n`, new `SnackbarSection` (buttons that open each kind), gallery page + overflow test, test.
- **Do NOT touch:** `hika_theme.dart` (styles stay in the widget, same as 04 / 05).
- **Tests:**
  - `should show message on textPrimary with md radius`
  - `should show success / error icon only for that tone`
  - `should call onAction and hide when the action is tapped`
  - `should hide after 4 s` · `should stay 6 s when undo`
  - `should hide after 4 s even with an action` (`persist: false`)
  - `should replace the current snackbar`
  - `should give the action a 48 touch area`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 05 — `HikaButton.dangerTonal`
- **Layer:** presentation (core)
- **Goal:** filled danger button for dialogs (decision 3).
- **Touch:** `lib/core/widgets/hika_button.dart` (variant, named ctor, style row, fills width), `ButtonsSection`, `hika_button_test.dart`.
- **Do NOT touch:** the other 4 variants.
- **Tests:**
  - `should use errorBg and errorFg when dangerTonal`
  - `should fill the width when dangerTonal`
  - `should use disabled colors when onPressed is null`
  - all existing button tests still pass
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 05b — Clean app strings (no tashkeel, no punctuation)
- **Why:** user rule 2026-11-29 (CLAUDE.md «App text»). Exceptions: `ج.م`, number / time formatting.
- **Layer:** presentation (core) + l10n
- **Touch:** `lib/core/l10n/app_ar.arb` (+ `flutter gen-l10n`), Arabic samples in `lib/core/dev/design_gallery/*.dart`, Arabic strings in `test/**` that must match them. Find: harakat `U+064B-U+0652`, `U+0670` and `، ؛ ؟ ! . : « » ( ) [ ] ·` inside Arabic string literals.
- **Do NOT touch:** formatters (`ج.م`, `25,000`, `9:30`), `docs/brief/`, comments that quote the design.
- **Tests:** new `test/core/l10n/app_ar_text_test.dart` → `should have no tashkeel or punctuation when reading every ARB value` (allows `ج.م` and `{placeholders}`).
- **Done when:** analyze clean, all tests pass, the new test fails on a value with tashkeel (mutation).
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 06 — `showHikaDialog`
- **Layer:** presentation (core)
- **Goal:** the confirm dialog for irreversible actions; returns `true` only on the action.
- **Touch:** create `lib/core/widgets/hika_dialog.dart` (`showHikaDialog(context, {title, message, actionLabel, cancelLabel, destructive = false})` → `Future<bool>`), new `OverlaysSection`, gallery page + overflow test, test.
- **Do NOT touch:** `HikaButton`.
- **Tests:**
  - `should return true when the action is tapped`
  - `should return false when cancel is tapped` · `when back is pressed`
  - `should not close when the scrim is tapped`
  - `should use dangerTonal when destructive` / `primary when not`
  - `should put the action above cancel`
  - `should name the route with the title` (semantics)
  - `should not animate when animations are disabled`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 07 — `showHikaBottomSheet`
- **Layer:** presentation (core)
- **Goal:** the modal sheet with handle, title, close, scrolling body and optional fixed bottom button.
- **Touch:** create `lib/core/widgets/hika_bottom_sheet.dart` (`showHikaBottomSheet<T>(context, {title, child, bottom?})`), `app_ar.arb` (`sheetClose`) + `flutter gen-l10n`, `OverlaysSection`, test.
- **Do NOT touch:** `hika_dialog.dart`.
- **Tests:**
  - `should show handle 36 × 4, title and a 48 close button labelled «إغلاق»`
  - `should close when close is tapped` · `when the scrim is tapped`
  - `should be at most 90 % of the screen high and scroll its body`
  - `should keep the bottom widget visible while the body scrolls`
  - `should use 300 ms in / 200 ms out` · `no animation when animations are disabled`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 08 — `HikaShimmer` + `SkeletonBox`
- **Layer:** presentation (core)
- **Goal:** skeleton shapes that shine together, read as one «جارٍ التحميل».
- **Touch:** create `lib/core/widgets/skeleton.dart` (`HikaShimmer(child)` owns one controller; `SkeletonBox(width?, height, radius = sm)`, `SkeletonBox.circle(size)`), `app_ar.arb` (`loadingLabel`) + `flutter gen-l10n`, new `SkeletonSection` (a text block, a 96 image, a 64 circle), gallery page + overflow test, test.
- **Do NOT touch:** card widgets (out of scope).
- **Tests:**
  - `should paint surfaceMuted with the given size and radius`
  - `should be a circle when SkeletonBox.circle`
  - `should repeat the shine every 1.2 s`
  - `should not animate when animations are disabled`
  - `should read as one «جارٍ التحميل» node and hide children`
  - `should dispose its controller` (no ticker leak)
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 09 — `EmptyState` + `ErrorFullScreen` + `OfflineFullScreen`
- **Layer:** presentation (core)
- **Goal:** the three big state layouts (one private layout, two sizes).
- **Touch:** create `lib/core/widgets/state_views.dart` (`EmptyState(illustration, title, message, actionLabel?, onAction?)`, `ErrorFullScreen(onRetry, title?, message?)`, `OfflineFullScreen(message, onRetry)`), `app_ar.arb` (`retry`, `errorScreenTitle`, `errorScreenMessage`, `offlineTitle`) + `flutter gen-l10n`, new `StatesSection`, gallery page + overflow test, test.
- **Do NOT touch:** `HikaIllustration`.
- **Tests:**
  - `should show 120 illustration, h2 title and message when EmptyState`
  - `should hide the button when EmptyState has no action`
  - `should show 140 server error illustration and default texts when ErrorFullScreen`
  - `should call onRetry when retry is tapped` (error + offline)
  - `should show offline illustration, title and the given message`
  - `should mark the title as a header`
  - `should scroll instead of overflow at 130 % font on 360 × 640`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 10 — `InlineErrorBlock` + `OfflineBar` + `HikaRefresh`
- **Layer:** presentation (core)
- **Goal:** the small states that sit inside a working screen.
- **Touch:** create `lib/core/widgets/inline_error_block.dart` (`message`, `onRetry`), `lib/core/widgets/offline_bar.dart` (`message`), `lib/core/widgets/hika_refresh.dart` (`onRefresh`, `child`), `StatesSection`, tests.
- **Do NOT touch:** `state_views.dart`.
- **Tests:**
  - error block: `should show error icon, message and retry link` · `should call onRetry`
  - offline bar: `should use textPrimary bg, md radius and the offline icon` · `should be a live region`
  - refresh: `should use primary arc on a surface circle` · `should call onRefresh when pulled`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 11 — `ViewStatus` + `HikaStatusView`
- **Layer:** presentation (core)
- **Goal:** the shared 8-value status (decision 1) and one widget that picks the right state widget for it.
- **Touch:** create `lib/core/presentation/view_status.dart` (`enum ViewStatus { initial, loading, success, refreshing, empty, offlineCached, offlineEmpty, error }` + `hasContent` getter), create `lib/core/widgets/hika_status_view.dart` (`status`, `builder`, `skeleton`, `empty`, `onRetry`, `offlineMessage`, `offlineCachedMessage`), new `StatusViewSection` (segmented picker, local `setState`), gallery page + overflow test, tests. If the rule note is approved: `CLAUDE.md` A1 wording.
- **Do NOT touch:** the state widgets themselves.
- **Tests:**
  - `should be true for success, refreshing and offlineCached when hasContent` / `false for the rest`
  - `should show skeleton when initial or loading`
  - `should show builder content when success or refreshing`
  - `should show offline bar above content when offlineCached`
  - `should show empty widget when empty`
  - `should show OfflineFullScreen when offlineEmpty` · `ErrorFullScreen when error`
  - `should call onRetry from the error and offline screens`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 12 — Review fixes (`@code-reviewer` PASS, 2026-11-29)
- **Layer:** presentation (core)
- **Fix:**
  1. Snackbar action fires twice on a double tap during the hide animation (bug) → fire once
  2. Sheet title does not name the route (dialog does) → `namesRoute` on the title
  3. `HikaStatusView` changes tree shape between `success` and `offlineCached` → content State (scroll) resets when the connection flips → same `Column` always
  4. No test for reduced motion turned on / off while the shimmer runs → add it
- **Not fixed:** sheet 90 % cap from open time (already in known issues, with keyboard insets); shimmer `RepaintBoundary` (optional, no measured cost)
- **Touch:** `hika_snackbar.dart`, `hika_bottom_sheet.dart`, `hika_status_view.dart` + their tests, `skeleton_test.dart`
- **Tests:**
  - `should call onAction once when the action is tapped twice` (fails before the fix)
  - `should name the route with the title` (sheet)
  - `should keep the content state when status goes from success to offlineCached`
  - `should stop and resume the shine when reduced motion changes`
- **Done when:** analyze clean, tests pass, each new test fails without its fix.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

---

## Changes from the plan
_(filled in per task)_
- **01:** test name `should lerp the new styles when lerp t is 1` (adds the condition). No other change.
- **02:** `counts` on `HikaTabs.page` only (design has no menu counts). Private `_Pill` (hugs its text; `Container(alignment:)` filled the width). Added `should hug its label when the parent is wider`; count test split in size (text at 0.5 scale: the test font draws digits 12 wide) + colors. Tone test is one per tone. ~190 code lines (over the ~150 target, mostly the badge file).
- **03:** `HikaLinkButton` got a `padding` param (default 12; alert passes 0 to line up with the text). Icon gap 12 (`md`) instead of `HO-C`'s 10. `assert` on `actionLabel` + `onAction` (+ test). Added link tap + 48 tests, `should show no action when actionLabel is null`. Live region checked with `isSemantics` (`containsSemantics` deprecated).
- **04:** no `persist: false` (default is `action != null`; our action is in `content`, so it is already false; mutation proved the line dead). Tests split per tone (plain / success / error); added `should use primaryTint for the action`, `should not animate when animations are disabled`, `should call onUndo when «تراجع» is tapped`.
- **05:** pressed keeps `errorBg` (no design value; press scale only); no `icon` / `price`. Added tests `should keep errorBg when dangerTonal is pressed`, `should be 52 high when dangerTonal size is large`.
- **05b:** `buttonWithPrice` lost its `·` too (user: «{label} {price}»); `{count}/{max}` kept (number format). Guard test split in 2 (tashkeel / punctuation). Test names left as is (not app text). `hika_switch.dart` doc comment example cleaned too.
- **06:** `cancelLabel` and `message` required (no ARB default). Added `SingleChildScrollView` (overflow at 360 × 400, font 200 %) + test, `should show a surface box with lg radius over the scrim`, `should use a large secondary button for cancel`. `SemanticsRole.alertDialog`. Default Material dialog motion (design gives none).
- **07:** `bottom` sits in the `M1-Buttons` fixed bar (72, 16 sides, top border). Tests split (handle, header, close; open 300, close 200); added `should close when dragged down`, `should keep the bottom widget above the bottom safe area`. Keyboard insets not handled (no sheet with a field yet, in known issues).
- **08:** ARB value «جار التحميل» (no tashkeel rule). Shine follows the design CSS (left to right, off the block half the cycle), one sweep for the whole block. Added `should use the sm radius when none is given`, `should fill the width when width is null`.
- **09:** one `_StateLayout` + `_FullScreenLayout`; button hugs via `IntrinsicWidth`; full screens keep the design 8 extra above the button. Needs a bounded height (doc). Added `should call onAction when the button is tapped`, `should hug the button label when there is room`, `should use h1 title and body message`.
- **10:** error block lays out message + link with `OverflowBar` (one line when it fits, link under the message when not; a `Row` overflowed at 360 / 130 %). Offline bar has no outer margin (the screen places it). Added `should use surface bg, border and md radius`, `should put retry beside / under the message`, `should show the message in 13 / 500 white`.
- **11:** gallery picker = choice chips in a `Wrap` (8 values do not fit `HikaSegmented`). All `HikaStatusView` params required (no default texts). Offline bar margin 4 / 8 / 16 in `HikaStatusView` (+ test). Gallery overflow test jumps the page instead of dragging (a drag on the nested refresh / status lists moved them, not the page). `CLAUDE.md` A1 updated.
- **12:** shimmer test split in 2 (stop / resume); status view test checks the scroll position (the user-visible State).

## After all tasks
- `@code-reviewer` (`sonnet`) on `git diff develop...feat/ds-feedback-states` → PR to `develop`.
- Manual check in `DesignGalleryPage` on device: 360 / 430 width, font 130 %, TalkBack on alerts, snackbar (announce + action), dialog (focus, back), sheet (close), skeleton (one «جارٍ التحميل»); reduced motion on sheet / snackbar / shimmer.
- Next: `07-navigation_media_stamp`.
