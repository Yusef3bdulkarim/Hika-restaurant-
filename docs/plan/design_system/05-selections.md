# Design System / 05 — Selections

_Status: **approved** · 2026-11-28 — decision 1 = Material for Switch + Tabs, text token = add `bodySemibold`, tab count badge = 06_

- **Goal:** every "pick one / pick many / how many / on-off / rate / switch view" control in E2+ comes from token-only widgets.
- **Branch:** `feat/ds-selections` (from `develop`)
- **API:** none
- **Design sources:** `M1-Selections`, `HO-C-Controls` (48 touch rule). Where sizes differ, `HO-C` wins: star 40, segmented icons, slot 52 with a caption.
- **Out of scope:**
  - `TimeSlotGrid` layout + morning / evening headers: E7 builds it from `HikaChoiceChip`.
  - Menu-row floating stepper (108×40 + `elevation1` on the image corner): E4 item card.
  - Balance texts («سيُخصم 17 ج.م…»): E7 passes them as the switch row subtitle.
  - Tab count badge («الحالية 1»): added in 06 together with `HikaBadge`.
  - Syncing menu tabs with the menu scroll: E4 (uses the `TabController`).
  - Haptics: the design doesn't ask for them.
- **Decision points for the user:** decision 1 below, resolved: Material for both.

---

## Design rules (from the pages)

**Selected** = `primaryTint` bg + 1.5 `primary` border + a **shape** mark (thicker line, check, or dot). Never color only.

| Component | Rules |
|---|---|
| Choice chip (tile: size, time slot) | radius `md`. Normal: 1 `borderStrong`, bg `surface`, label 15/500 `textPrimary`, caption 13 `textSecondary`. Selected: 1.5 `primary`, bg `primaryTint`, text `primaryDeep` 600 (caption 500). Unavailable: 1 **dashed** `border`, bg `background`, label `textDisabled`, caption `textSecondary` («غير متاح» / «مكتمل»). 48 high on one line, 64 with a caption |
| Toggle chip (multi) | pill, min 48, padding 0 14, 14/500 `textPrimary`, 1 `borderStrong`. Selected: `check` 16 + gap 6, 1.5 `primary`, bg `primaryTint`, `primaryDeep` 600 |
| Check row (add-ons) | min 56, padding 0 12, radius `md`, gap 12, whole row tappable. Box 24, radius 6: checked = `primary` + white check 16; unchecked = 1.5 `borderInput` on `surface`; unavailable = 1.5 `border` on `surfaceMuted`. Pressed row bg `surfaceMuted`. Title 15/400 (500 when checked). Trailing price 15 `textSecondary` (`textPrimary` 500 when checked). Unavailable: title + price `textDisabled`, reason caption under the title |
| Radio card (payment) | padding 14 16, radius `md`, bg `surface`. Selected 1.5 `primary`, else 1 `borderStrong`. Radio 22: 2 `primary` ring + 10 dot, or 2 `borderInput` ring. Optional icon 22 in a 40 `surfaceMuted` circle. Title 15/600, subtitle caption `textSecondary` |
| Qty stepper | pill, 1 `borderStrong`, bg `surface`. `[+] count [−]`: + on the start (right in RTL). Compact: 40 visual / 48 touch, buttons 40 wide, icon 18, count 16/600 (`title`) min 24. Large (next to the fixed button): 52, buttons 44, icon 20. At 1: trash in `errorFg` («حذف من السلة») when removable, else − in `textDisabled`. Count is a live region |
| Segmented (delivery / pickup) | track `surfaceMuted`, padding 4, radius `full`, equal columns. Selected thumb `surface` + 1 `borderStrong`, 44 high, 15/600 `textPrimary`. Others 15/500 `textSecondary`. Optional icon 20 + gap 6. Thumb slides in `base` (200 ms) |
| Switch | 52×32. On: track `primary` (`positive` for balance only), white thumb 24 at the end. Off: `surfaceMuted` + 1.5 `borderStrong`, thumb `textSecondary`. Disabled off: 1.5 `border`, thumb `borderStrong`. Row: min 56, title 15/500, subtitle caption, whole row tappable |
| Star rating | 5 × 48 touch, star 40, gap 4, centered. Filled `star`, empty outline `borderStrong`. Star 1 on the start (fills from the right in RTL). Labels «1 من 5، سيئ جداً» … «5 من 5، ممتاز» |
| Tabs | 48 high, 1 `border` line under, indicator 3 `primary` with top corners 3. Inactive 15/500 `textSecondary`. Menu: scrollable, padding 0 12, indicator under the label, active `primaryDeep` 600. Page: equal width, indicator under the whole tab, active `textPrimary` 600 |

## Assumptions (say if you disagree)
1. **Check mark:** not in the icon set (`صح` in `M1-Icons` is `success`, a circle). The same path (`m5.5 12.5 4 4 9-9`) is drawn in 8 design pages, so it becomes `HikaIcons.check` (`ic_check.svg` + `ic_check_fill.svg`, same path, stroke 2.25). The checkbox draws it at 2.5 on 16 px; we accept 2.25.
2. **Semantics:** `HikaPressable` gets two optional params, `checked` and `inMutuallyExclusiveGroup`, so a chip / row / radio / star / segment is one node that says «محدد». No behavior change.
3. **Callbacks:** null = unavailable / disabled (same as 04). The widgets hold no selection state: the caller (later a Bloc) owns it. Prices and times come in already formatted (`l10n.money`, `l10n.time`).
4. **Dashed border:** only the choice chip uses it → a private painter in the chip file. It moves to `core/` on a 2nd use.
5. **Radio card** has no disabled state (not in the design).
6. **Names** follow the breakdown: `HikaChoiceChip`, `HikaToggleChip`, `HikaCheckRow`, `HikaRadioCard`, `QtyStepper`, `HikaSegmented<T>`, `HikaSwitch` + `HikaSwitchRow`, `StarRating`, `HikaTabs`.
7. **New ARB keys:** `qtyIncrease` («زيادة الكمية»), `qtyDecrease` («تقليل الكمية»), `qtyRemove` («حذف من السلة»), `qtyValue` («الكمية {count}»), `ratingStar1` … `ratingStar5` («n من 5، …»). Gallery sample texts stay plain strings (dev-only page).
8. **Text token:** `HikaTextStyles.bodySemibold` (15/600). It replaces the button's local `copyWith` (04 assumption 2: a 2nd use makes it a token).

## Decision 1 — Material or custom for Switch and Tabs (learning mode: answer first)
- (a) Material for both · (b) custom for both · (c) mix.

**Resolved 2026-11-28: (a) Material for both** (user's answer). Comparison:
- **Tabs — same as the recommendation.** `TabBar` gives scroll-to-active for the long menu list, swipe with `TabBarView`, «tab 1 of 10» semantics, and a `TabController` that E4 can sync with the menu scroll. Our look fits its params (indicator, label styles, padding, divider, no splash).
- **Switch — works, with one gap.** Gains: drag, `toggled` semantics, 48 touch, animation for free. Gap: Material 3 sizes are fixed in the SDK — the off thumb is **16** (design 20), the pressed thumb grows to 28, and it ignores reduced motion. The other way is a custom switch (~70 lines). We accept the 16 px thumb; if the manual check shows it too small, we swap the inside of `HikaSwitch` and keep its public API.
- **The rest stays custom:** Material `Checkbox` (18) and `Radio` (20) don't match 24 / 22 and the whole-row / chip shapes. These reuse `HikaPressable` (press scale, colors, semantics), like the buttons in 04.

---

Every component task adds its gallery section to `lib/core/dev/design_gallery/selection_sections.dart`, to `design_gallery_page.dart`, and its title to the section list in `test/core/dev/design_gallery/design_gallery_page_test.dart` (360 / 430 px, 130 % font).

## 01 — `bodySemibold` text token
- **Layer:** presentation (core)
- **Goal:** one 15/600 style for button labels, selected chips, radio titles, segmented and tabs.
- **Touch:** `lib/core/theme/hika_text_styles.dart` (field, `standard`, `copyWith`, `lerp`), `TypeSection` in `token_sections.dart`, `lib/core/widgets/hika_button.dart` (use the token, same look), text style test.
- **Do NOT touch:** other button behavior, `HikaTheme` `TextTheme` slots.
- **Tests:**
  - `should be 15 / 600 when bodySemibold`
  - all existing button tests still pass
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 02 — Check icon
- **Layer:** presentation (core)
- **Goal:** `HikaIcons.check` for the checkbox and the toggle chip.
- **Touch:** create `assets/icons/ic_check.svg` + `ic_check_fill.svg`, add `check` to `HikaIcons` in `hika_icon.dart`, `hika_icon_test.dart` (update any icon count).
- **Do NOT touch:** other icons.
- **Tests:**
  - the existing "every icon has both files" test covers the files
  - `should load the check icon`
- **Done when:** analyze clean, tests pass, gallery `Icons` shows it.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 03 — `HikaChoiceChip` (+ `HikaPressable` semantics)
- **Layer:** presentation (core)
- **Goal:** the tile chip for sizes and time slots: label, optional caption, selected, unavailable (dashed).
- **Touch:** `hika_pressable.dart` (`checked`, `inMutuallyExclusiveGroup`), create `lib/core/widgets/hika_choice_chip.dart`, create `selection_sections.dart` with `ChipsSection`, gallery page + overflow test, tests `hika_pressable_test.dart` + `hika_choice_chip_test.dart`.
- **Do NOT touch:** `HikaPressable` press behavior.
- **Tests:**
  - `should expose checked semantics when checked is true` (pressable)
  - `should use tint bg and 1.5 primary border when selected`
  - `should use dashed border and disabled label when onTap is null`
  - `should not call onTap when unavailable`
  - `should be 48 high without caption` / `64 high with caption`
  - `should read label and caption as one node`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 04 — `HikaToggleChip`
- **Layer:** presentation (core)
- **Goal:** the multi-select pill chip with a check mark.
- **Touch:** create `lib/core/widgets/hika_toggle_chip.dart`, `ChipsSection`, test.
- **Do NOT touch:** `HikaChoiceChip`.
- **Tests:**
  - `should show check icon only when selected`
  - `should be 48 high`
  - `should call onTap when tapped`
  - `should expose checked semantics when selected`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 05 — `HikaCheckRow`
- **Layer:** presentation (core)
- **Goal:** add-on row: checkbox, title, trailing price, whole row tappable, unavailable reason.
- **Touch:** create `lib/core/widgets/hika_check_row.dart` (`title`, `trailing?`, `value`, `onChanged?`, `unavailableReason?`), new `ChecksSection`, gallery page + overflow test, test.
- **Do NOT touch:** chips.
- **Tests:**
  - `should call onChanged with the opposite value when the row is tapped anywhere`
  - `should show check in a primary box when checked`
  - `should use pressed bg when pointer is down`
  - `should show reason and disabled colors when onChanged is null`
  - `should be at least 56 high`
  - `should expose checked semantics with title and price`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 06 — `HikaRadioCard`
- **Layer:** presentation (core)
- **Goal:** payment-method card: radio, optional icon circle, title, subtitle.
- **Touch:** create `lib/core/widgets/hika_radio_card.dart` (`title`, `subtitle?`, `icon?`, `selected`, `onTap`), `ChecksSection`, test.
- **Do NOT touch:** `HikaCheckRow`.
- **Tests:**
  - `should show ring and dot when selected`
  - `should use 1.5 primary border when selected`
  - `should show icon in a 40 circle when icon is given`
  - `should expose checked and mutually exclusive semantics`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 07 — `QtyStepper`
- **Layer:** presentation (core)
- **Goal:** `[+] count [−]` stepper, compact (40 / 48) and large (52), trash at 1 when removable.
- **Touch:** create `lib/core/widgets/qty_stepper.dart` (`quantity`, `onIncrement?`, `onDecrement?`, `onRemove?`, `.compact` / `.large`), `app_ar.arb` (`qtyIncrease`, `qtyDecrease`, `qtyRemove`, `qtyValue`) + `flutter gen-l10n`, new `QuantitySection`, gallery page + overflow test, test.
- **Do NOT touch:** `HikaIconButton` (different look).
- **Tests:**
  - `should show trash in errorFg and call onRemove when quantity is 1 and removable`
  - `should disable minus when quantity is 1 and not removable`
  - `should call onDecrement when quantity is above 1`
  - `should disable plus when onIncrement is null`
  - `should give each button a 48 touch area while the pill is 40`
  - `should be 52 high when large`
  - `should mark count as live region with «الكمية n»`
  - `should put plus on the right in RTL`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 08 — `HikaSegmented<T>`
- **Layer:** presentation (core)
- **Goal:** two-or-more option segmented control with a sliding white thumb.
- **Touch:** create `lib/core/widgets/hika_segmented.dart` (`segments: List<HikaSegment<T>>` with `label` + `icon?`, `selected`, `onChanged`), new `SegmentedSection`, gallery page + overflow test, test.
- **Do NOT touch:** other widgets.
- **Tests:**
  - `should call onChanged with the tapped value`
  - `should not call onChanged when the selected segment is tapped`
  - `should move thumb to the selected segment`
  - `should not animate when animations are disabled`
  - `should give each segment equal width and at least 48 touch`
  - `should expose checked semantics on the selected segment`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 09 — `HikaSwitch` + `HikaSwitchRow` (Material `Switch`)
- **Layer:** presentation (core)
- **Goal:** themed Material switch (primary / positive) and a whole-row tappable switch row.
- **Touch:** create `lib/core/widgets/hika_switch.dart` (`HikaSwitch` / `HikaSwitch.positive`; `HikaSwitchRow` with `title`, `subtitle?`, `value`, `onChanged?`, `positive`), `SegmentedSection` renamed to `Segmented and switch` (+ overflow test title), test.
- **Do NOT touch:** `hika_theme.dart` (styles stay in the widget, same as 04).
- **Tests:**
  - `should use primary track when on`
  - `should use positive track when positive and on`
  - `should use 1.5 borderStrong outline when off`
  - `should toggle when the row is tapped anywhere`
  - `should not toggle when onChanged is null`
  - `should color subtitle positiveDeep when positive and on`
  - `should expose toggled semantics with title`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 10 — `StarRating`
- **Layer:** presentation (core)
- **Goal:** 5 stars, 48 touch each, filled from the start (right in RTL), labelled per star.
- **Touch:** create `lib/core/widgets/star_rating.dart` (`value` 0–5, `onChanged?`), `app_ar.arb` (`ratingStar1` … `ratingStar5`) + `flutter gen-l10n`, new `RatingSection`, gallery page + overflow test, test.
- **Do NOT touch:** `HikaIcon` (reuse `HikaIcons.star` regular / fill).
- **Tests:**
  - `should fill stars up to value`
  - `should call onChanged with n when star n is tapped`
  - `should give each star a 48 touch area`
  - `should put star 1 on the right in RTL`
  - `should label each star «n من 5، …»`
  - `should ignore taps when onChanged is null`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 11 — `HikaTabs` (Material `TabBar`)
- **Layer:** presentation (core)
- **Goal:** menu tabs (scrollable) and page tabs (equal width), caller owns the `TabController`.
- **Touch:** create `lib/core/widgets/hika_tabs.dart` (`HikaTabs.menu` / `.page`, `controller`, `labels`; `PreferredSizeWidget`, 48), new `TabsSection` (uses `DefaultTabController`), gallery page + overflow test, test.
- **Do NOT touch:** `hika_theme.dart`.
- **Tests:**
  - `should be 48 high`
  - `should scroll when menu`
  - `should give equal width when page`
  - `should use primaryDeep label when menu tab is active` / `textPrimary when page`
  - `should change controller index when a tab is tapped`
  - `should show no splash`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

---

## Changes from the plan
_(filled in per task)_
- **03:** test `should not call onTap when unavailable` → `should be disabled with no tap action when unavailable` (with `onTap: null` the old test could never fail). Added: pressable `mutually exclusive` test, chip normal-state + tap tests. Gallery overflow test now scrolls the page list by name (text fields add their own `Scrollable`). Chip keeps 48 / 64; the HO-C 52 px time slot is left to E7.
- **04:** `onTap` required (design has no disabled toggle chip). Check test split in two (shown / not shown); added a selected-style test.
- **05:** tap test split in two (true / false, one tapped at the edge). Added `should show empty outlined box when unchecked` and `should hide reason when onChanged is given`. Idle row bg transparent; reason shown only when unavailable; semantics `checked = value && available`.
- **06:** `onTap` required (no disabled card). Added tests for the not-selected ring, the not-selected border, no icon, and tap. Vertical padding 14 kept local (toggle chip also has 14; token not added).
- **07:** added `should call onIncrement when plus is tapped`. Large count min width 28 (HO-C). `assert(quantity >= 1)`. Pill drawn behind 48-high buttons (`Stack`).
- **08:** `HikaSegment` also has `value`. Added `should put the first segment on the right in RTL`. Min height 52 (labels wrap at 130 %), curve `easeInOut`, gallery section tappable (local `setState`).
- **09:** added disabled colors, toggle-once-on-switch, subtitle `textSecondary` (positive off, not positive on) and 56 high tests. Row uses `GestureDetector` + `MergeSemantics` (not `HikaPressable`: no «button»). Tests need a `Scaffold` (Material ancestor).
- **10:** labels from `HO-C` (newer than `M1`). Only star `value` is checked (radio). Added `should fill no star when value is 0`. Read-only = 5 disabled radios (E8 may want one label).
- **11:** `controller` optional (null = `DefaultTabController`). Test names: `textPrimary label when page tab is active`; added indicator test. No background painted (E4 header owns it).
- **12 (review fixes):** `@code-reviewer` PASS, 5 should-fix + 5 nits applied (chip checked when unavailable, disabled + on switch thumb `textDisabled`, segmented 3-segment + icon tests and `throw` on unknown `selected`, radio card `Column` min, `StarRating.maxStars`, test names). User kept stepper buttons 40 × 48 (design).

## After all tasks
- `@code-reviewer` (`sonnet`) on `git diff develop...feat/ds-selections` → PR to `develop`.
- Manual check in `DesignGalleryPage` on device: 360 / 430 width, font 130 %, TalkBack on chips, stepper and stars; check the 16 px switch thumb (decision 1).
- Next: `06-feedback_states` (adds the tab count badge with `HikaBadge`).
