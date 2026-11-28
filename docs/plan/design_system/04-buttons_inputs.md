# Design System / 04 — Buttons and inputs

_Status: **done** · 2026-11-28 — decision 1 = (c), all 7 tasks + review fixes done_

- **Goal:** every tap target and text field in E2+ comes from one set of token-only widgets: `HikaButton`, `HikaIconButton`, and five field types.
- **Branch:** `feat/ds-buttons-inputs` (from `develop`)
- **API:** none
- **Design sources:** `M1-Buttons`, `M1-Inputs`, `HO-C-Controls` (48 touch target rule).
- **Out of scope:**
  - Email typo suggestion («هل المقصود ahmed@gmail.com؟»): needs domain logic, so it goes in E3 auth, built from `HikaButton.text`.
  - The picker that `HikaDropdownField` opens: the bottom sheet comes in 06. The field only shows the value and calls `onTap`.
  - Validation rules and messages (phone 11 digits, required…): each feature passes `errorText`.
  - Haptics on press: the design doesn't ask for them.
  - Selections, steppers, switches: these are in 05.
- **Decision points for the user:** decision 1 below, resolved: (c).

---

## Design rules (from the pages)

**Buttons:** radius `full`, label 15/600, pressed = scale 97 % + a darker or tinted background.

| Variant | Size | Normal | Pressed | Disabled |
|---|---|---|---|---|
| primary | 52 / 48 | bg `primary`, text `onPrimary` | bg `primaryPressed` | bg `surfaceMuted`, text `textDisabled` |
| secondary | 52 / 48 | bg `surface`, 1 px `borderStrong`, text `textPrimary` | bg `surfaceMuted` | 1 px `border`, text `textDisabled` |
| text | 48, padding 0 16 | no bg, text `primaryDeep` | bg `primaryTint` | text `textDisabled` |
| danger | 48, padding 0 16, optional leading icon 20 + gap 6 | no bg, text `errorFg` | bg `errorBg` | text `textDisabled` |

- **Loading:** spinner 22 (52) / 20 (48), track at 30 % (primary) or 20 % (others). The width stays the same as with the label. Semantics: «{label}، جارٍ التحميل».
- **Disabled + reason:** caption 13 `textSecondary` under the button, gap 6. Centered for primary and secondary, start-aligned with padding 16 for text and danger.
- **Price button:** «إضافة إلى السلة · 220 ج.م». The price changes with a `base` (200 ms) transition.
- **Icon button:** 40 circle inside a 48 touch area, icon 20, spinner 18. Required semantic label. Two looks:
  - neutral: `surface` + 1 px `border`, icon `textPrimary`. Pressed: `surfaceMuted`.
  - tint: `primaryTint`, icon `primaryDeep`. Pressed: `primary`, icon `onPrimary`.
  - disabled: `surfaceMuted`, icon `textDisabled`.

**Fields:** label 14/500 (`label`) always on top, gap 6. Placeholder in `textSecondary` is a real example. Text 15 (`body`).

| State | Look |
|---|---|
| normal | 52 high, radius `md`, padding 0 16, 1 px `borderInput`, bg `surface` |
| focused | 1.5 px `primary`, cursor `primary` |
| error | 1.5 px `errorFg` + line under it: `error` icon 16 + caption `errorFg`, gap 6, announced (live region) |
| disabled | bg `surfaceMuted`, 1 px `border`, text `textDisabled`, leading `lock` icon 18, label `textSecondary` |
| helper | caption `textSecondary` under the field (hidden while an error shows) |

- **LTR fields** (email, phone, numbers): text direction LTR inside the RTL layout.
- **Password:** eye toggle (48 touch, icon 22) on the end side. Semantics «إظهار كلمة المرور» / «إخفاء كلمة المرور». Icon `textSecondary` while hidden, `textPrimary` while shown.
- **Multiline:** min 80, padding 14 16 8, counter `0/150` (`micro`-sized 12, LTR) at the start-bottom.
- **Dropdown:** the field look + `chevronDown` 20 `textSecondary` at the end. The whole field is one button.
- **Search:** 48, radius `full`, bg `surfaceMuted`, no border (1.5 `primary` when focused). `search` icon 22 at the start. A clear button (40, `clear` icon 20, «مسح البحث») shows while there is text. Disabled shows a reason text in `textDisabled` instead of the placeholder.

## Assumptions (say if you disagree)
1. **Width:** primary and secondary fill the width they get (the design always shows them full width). Text and danger hug their content.
2. **Button label style** = `bodyStrong.copyWith(fontWeight: w600)` inside the button file. 15/600 is only used here, so there's no new token. If a 2nd place needs it, it becomes a `HikaTextStyles` token.
3. **Fields don't own controllers.** The caller passes a `TextEditingController` and owns its lifecycle. `HikaPasswordField` keeps only its show / hide flag (`setState`, local UI state).
4. **Reduced motion** (`MediaQuery.disableAnimations`): no scale and no price transition. Colors still change on press.
5. **Loading = not tappable.** It is announced as busy. A disabled button with a reason gets the reason as its semantics hint, so a screen reader says why.
6. **New ARB keys:** `buttonLoading` («{label}، جارٍ التحميل»), `buttonWithPrice` («{label} · {price}»), `passwordShow`, `passwordHide`, `searchClear`, `fieldCounter` («{count}/{max}»). Gallery sample texts (the design's Arabic examples) stay plain strings, like in 01-06, because the gallery is dev-only.

## Decision 1 — build on Material or from scratch? (learning mode: answer first)
Think about it before reading the recommendation. How would you build `HikaButton` and `HikaTextField`?
- (a) **Material for both:** `FilledButton` / `OutlinedButton` / `TextButton` with a `ButtonStyle`, and `TextField` with an `InputDecoration`.
- (b) **Custom for both:** a `HikaPressable` (GestureDetector + Semantics + AnimatedScale), and fields drawn by hand around an `EditableText`.
- (c) **Mix:** custom `HikaPressable` for buttons, Material `TextField` + `InputDecoration` for fields.

_Recommend (c):_
- **Buttons:** the design has no ripple, a 97 % scale, a fixed-width loading state and a reason line. With Material you fight `ButtonStyle` (remove the splash, add the scale on the outside, plus a `WidgetStateProperty` for each color). A small `HikaPressable` is ~60 lines, testable, and reused by `HikaIconButton`, chips and steppers in 05.
- **Fields:** text editing (selection, IME, Arabic shaping, copy/paste, autofill) is huge and risky to rewrite. `InputDecoration` already covers borders per state, the counter and the suffix icon.
- **Trade-off:** buttons lose Material's free keyboard focus ring. Mobile only, so we accept it. `Semantics(button: true)` keeps screen readers working.

**Resolved 2026-11-28: (c).** User's why: buttons are custom because of the scale and the loading state. That matches the recommendation. The part the answer didn't cover: fields stay on Material because rewriting text editing (IME, Arabic shaping, selection, autofill) costs a lot and adds risk, and `InputDecoration` already covers our states.

---

## 01 — HikaPressable (shared press behavior)
- **Layer:** presentation (core)
- **Goal:** one widget for the press look: scale 97 % over `fast`, a pressed flag for colors, no scale under reduced motion.
- **Touch:**
  - create `lib/core/widgets/hika_pressable.dart`. `HikaPressable({required onTap /* null = disabled */, required Widget Function(BuildContext, bool pressed) builder, String? semanticLabel, String? semanticHint})`. Uses `GestureDetector`, `AnimatedScale`, and `Semantics(button, enabled)`.
  - test: `test/core/widgets/hika_pressable_test.dart`.
- **Do NOT touch:** theme, gallery (nothing visible on its own).
- **Tests:**
  - `should call onTap when tapped`
  - `should not call onTap when onTap is null`
  - `should pass pressed true to builder when pointer is down`
  - `should scale to 0.97 when pressed`
  - `should not scale when animations are disabled`
  - `should expose button semantics with enabled false when onTap is null`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 02 — HikaButton: variants, sizes, disabled reason
- **Layer:** presentation (core)
- **Goal:** `HikaButton.primary / .secondary / .text / .danger`, `size: large | medium`, pressed colors, disabled + `disabledReason`.
- **Touch:**
  - create `lib/core/widgets/hika_button.dart` (built on `HikaPressable`).
  - create `lib/core/dev/design_gallery/control_sections.dart` with a `ButtonsSection`. Add it to `design_gallery_page.dart` and to the overflow test list.
  - test: `test/core/widgets/hika_button_test.dart`.
- **Do NOT touch:** `HikaPressable` behavior (fix a bug only).
- **Tests:**
  - `should be 52 high when size is large` / `48 when medium`
  - `should use primary background when variant is primary` (one test per variant: background + text color)
  - `should use pressed background when pointer is down`
  - `should use disabled colors when onPressed is null`
  - `should show reason under the button when disabled with a reason`
  - `should expose the reason as semantics hint when disabled`
  - `should fill the width when variant is primary` / `should hug content when variant is text`
  - `should show leading icon when danger has an icon`
- **Done when:** analyze clean, tests pass, gallery shows every variant × size × state.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 03 — HikaButton: loading + price
- **Layer:** presentation (core)
- **Goal:** `isLoading` (spinner, same width, not tappable, busy semantics) and `price` (label · price, animated with `base`).
- **Touch:** `hika_button.dart`, `app_ar.arb` (`buttonLoading`, `buttonWithPrice`) + `flutter gen-l10n`, `control_sections.dart`, button test.
- **Do NOT touch:** variant colors from 02.
- **Tests:**
  - `should show spinner and hide label when loading`
  - `should keep the same width when loading` (compare sizes)
  - `should not call onPressed when loading`
  - `should announce label and loading when loading`
  - `should show label and price joined when price is given`
  - `should switch price without animation when animations are disabled`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 04 — HikaIconButton
- **Layer:** presentation (core)
- **Goal:** 40 circle / 48 touch, `neutral` and `tint` looks, loading, disabled, required `semanticLabel`.
- **Touch:** create `lib/core/widgets/hika_icon_button.dart`, add to `ButtonsSection`, test `test/core/widgets/hika_icon_button_test.dart`.
- **Do NOT touch:** `HikaButton`.
- **Tests:**
  - `should have a 48 touch area and a 40 circle`
  - `should use primary background when tint is pressed`
  - `should use disabled colors when onPressed is null`
  - `should show spinner when loading`
  - `should expose semanticLabel`
  - `should mirror directional icon when direction is LTR` (relies on `HikaIcon`, 1 smoke check)
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 05 — HikaTextField
- **Layer:** presentation (core)
- **Goal:** label on top, placeholder, helper, error (icon + live region), disabled (lock), focus border, `ltr` mode, keyboard type / input action / autofill hints passed through.
- **Touch:** create `lib/core/widgets/hika_text_field.dart` (Material `TextField` + `InputDecoration`, per decision 1). Create `lib/core/dev/design_gallery/input_sections.dart` with an `InputsSection`, and add it to the gallery + overflow test. Test `test/core/widgets/hika_text_field_test.dart`.
- **Do NOT touch:** `hika_theme.dart` (styles stay inside the widget).
- **Tests:**
  - `should show label above the field`
  - `should show error text with error border when errorText is given`
  - `should hide helper when error is shown`
  - `should mark error as live region`
  - `should show lock icon and block input when disabled`
  - `should use LTR text direction when ltr is true`
  - `should be 52 high`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 06 — HikaPasswordField + HikaMultilineField
- **Layer:** presentation (core)
- **Goal:** password with an eye toggle. Multiline with min 80 and a live `n/max` counter.
- **Touch:** create `hika_password_field.dart` and `hika_multiline_field.dart` (both reuse the 05 decoration). `app_ar.arb` (`passwordShow`, `passwordHide`, `fieldCounter`). Gallery, tests.
- **Do NOT touch:** `HikaTextField` public API (an internal shared decoration helper is fine).
- **Tests:**
  - `should obscure text by default`
  - `should show text and switch label to hide when toggle is tapped`
  - `should give the toggle a 48 touch area`
  - `should update counter when text changes`
  - `should stop input at max length`
  - `should be at least 80 high`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

## 07 — HikaDropdownField + HikaSearchField
- **Layer:** presentation (core)
- **Goal:** a dropdown that shows a value or placeholder and calls `onTap`. A search field (48, full radius, clear button, disabled reason).
- **Touch:** create `hika_dropdown_field.dart` and `hika_search_field.dart`. `app_ar.arb` (`searchClear`). Gallery, tests.
- **Do NOT touch:** other fields.
- **Tests:**
  - `should call onTap when dropdown is tapped`
  - `should show placeholder when value is null`
  - `should expose dropdown as one button with label and value`
  - `should show clear button only when text is not empty`
  - `should empty the text when clear is tapped`
  - `should show disabled reason and block input when disabled`
  - `should be 48 high with full radius`
- **Done when:** analyze clean, tests pass.
- **Model:** Sonnet · **Owner:** Claude · **Status:** done

---

## Changes from the plan
- **01:**
  - `should not call onTap when onTap is null` became `should not report pressed when onTap is null`, because there is no callback to observe.
  - Added 3 tests:
    - pressed resets on pointer up.
    - pressed resets when the widget is disabled mid-press (a real bug: the gesture is dropped without an up).
    - `semanticLabel` replaces the child's semantics and keeps the tap action.
- **02:**
  - Text and danger have no `size` param (always 48). Only danger takes an `icon`.
  - Extra tests:
    - pressed tint for the text variant.
    - the disabled secondary border.
    - the reason is hidden while enabled.
    - the reason is read once.
    - tap calls `onPressed`.
  - The gap of 6 is a private const. There's no spacing token for it, so watch whether 05 needs it too.
- **03:**
  - `price` is only on `.primary`.
  - Loading keeps the enabled colors and hides the disabled reason.
  - Extra tests:
    - the spinner is 22 on large.
    - the enabled colors are kept while loading.
    - the reason is hidden while loading.
    - the fade shows both texts mid-way.
  - The gallery test also got the l10n delegates, because the button now reads `AppLocalizations`.
- **04:**
  - The spinner moved to `lib/core/widgets/hika_spinner.dart` (2nd use, per the `core/` rule), so `hika_button.dart` now uses it. That file was on the "don't touch" list, but its behavior is unchanged and all button tests still pass.
  - No `disabledReason` on the icon button: the design puts the reason in the label.
  - Extra tests:
    - a tap on the edge of the 48 area.
    - the neutral look when pressed.
    - the loading announcement.
- **05:**
  - Added `onChanged` (every Bloc form needs it).
  - The label is our own `Text`, linked to the field with `MergeSemantics`. The error line is drawn by us (icon + `liveRegion`), not by `InputDecoration.errorText`.
  - The height comes from vertical padding only. A mutation showed that `minHeight` duplicated it, so `minHeight` was removed.
  - Extra tests: each border state, helper shown, label read with the field, typing reaches the controller.
  - The gap of 6 is used again (label ↔ field, icon ↔ error). This is the 2nd component that needs it.
- **Spacing token (between 05 and 06):** the user chose (a). Added `HikaSpacing.inline = 6`, used in button + field (refactor commit `c4cd5b1`).
- **06:**
  - The shared parts went into `hika_field_parts.dart` (frame, decoration, text style, the 14 vertical padding), and `HikaTextField` is now built from them. Its public API is unchanged and all 17 tests pass.
  - The multiline counter sits in a `Stack` inside the border. The text is aligned to the top (a test caught it sliding into the counter).
  - Multiline grows to 5 lines max. The password field has no disabled state.
  - Extra tests:
    - the toggle both ways.
    - the icon switch.
    - LTR + no suggestions.
    - the counter updates from code.
    - the counter is inside the border and below the text.
- **07:**
  - Dropdown: `onTap: null` = disabled (field look + lock). Takes `errorText`, no `helperText`. Built from `InputDecorator` + `hikaFieldDecoration`.
  - Search: a non-null `disabledReason` disables it. Required `semanticLabel` (no visible label). Clear calls `onChanged('')`. No clear button while disabled.
  - Both stay in the `Inputs` gallery section (no new section).
  - Extra tests: value shown, chevron position, disabled look, error border, focus border, clear 40 square, clear calls `onChanged`, field name, no clear while disabled.

- **Review fixes (04-08, after `@code-reviewer` PASS with nits):**
  - Multiline counter wrapped in `IgnorePointer` (it ate taps on the field).
  - Search: a disabled field shows the reason instead of typed text (user choice a; the text stays in the controller). Added `onSubmitted`. Clear touch area 40 → 48 (same look).
  - 6 button tests for missing design-table rows (text / danger disabled, reason alignment, track opacity).
  - Left for later: field error re-read on focus (TalkBack check), counter over max from code, multiline error border test.

## After all tasks
- `@code-reviewer` (`sonnet`) on `git diff develop...feat/ds-buttons-inputs` → PR to `develop`.
- Manual check in `DesignGalleryPage` on device: 360 / 430 width, font 130 %, TalkBack on the loading / disabled buttons and on the field errors.
- Next: `05-selections`.
