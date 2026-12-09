# E3 Auth / 04 — Welcome

_Status: **approved** · 2026-12-09 (D1-D3 = (a), A1-A6 not objected)_

- **Goal:** first-launch welcome per `M2-02-Welcome-F` (+ `-Font130`): red page, rings, staggered headline,
  one white pill button «يلا نطلب» pinned at the bottom → home as guest
- **Branch:** `feat/auth-welcome` (from `develop` at `0adb75d`)
- **API:** none (`WelcomeBloc` → `MarkFirstLaunchDone` stays as is)
- **Out of scope:** `WelcomeBloc` / splash routing changes · Auth screen backdrop (06 has its own circles) ·
  navigation bar color · deleting the old `M2-02-Welcome*` design pages
- **Decision points for the user:** D1-D3 below

## Design → code (`M2-02-Welcome-F`, 360 × 800)

| Part | Design | Code |
|---|---|---|
| Page | bg `#8E1B25`, status bar light icons | `colors.primary` · `HikaSystemBars.onPrimary` |
| Rings | center (180, 372) = middle, 46.5 % of the height · r 206 fill `#74161E` · r 262 + 318 stroke 1.5 `rgba(250,246,240,.12 / .07)` | `CustomPaint` behind everything · `primaryPressed` · `background` at 12 % / 7 % (local consts) |
| Content | scroll area above the button · padding 48 / 24 / 24 · spacers flex, min 16 | `SliverFillRemaining` + `Spacer` + `SizedBox(16)` (same idea as today) |
| Logo | 56 circle, ring 4 `#74161E`, start aligned | `HikaLogoBadge` wrapped in a 4 dp `primaryPressed` circle (local) |
| Headline | Baloo 700 · «ساخن» 96 / 104 start · «سريع» 96 / 104 center · «هيكا» 120 / 128 end · `#F7E9EA` ×2, `#FFFFFF` · one header label «ساخن سريع هيكا» · **not scaled at 130 %** | `textStyles.display` + sizes kept local (as today) · `primaryTint` / `onPrimary` · D3 |
| Line | 6 dp bar `#F7E9EA` full height + gap 14 · Readex 500 17 / 28 `#E8E0D6` | `primaryTint` bar · text color D2 |
| Button | pinned · padding 12 / 24 / 24 · full width · 52 · pill · bg `#FFFFFF` · text `#8E1B25` | `HikaButton.inverse` large (D1) |

## Decisions (user)

- **D1 White button.** (a) New `HikaButton.inverse` variant in core (`surface` bg, `primary` text, pressed
  `primaryTint`, full width like `primary`) — same press scale, semantics, 48 min, spinner as every button;
  a white button on a red / dark page will come back (Auth and Phone are dark) · (b) local widget in the
  welcome page on top of `HikaPressable` — no core change, but copies the button body
- **D2 Muted line color `#E8E0D6`.** (a) New token `onPrimaryMuted` = `#E8E0D6` (text on `primary` /
  `primaryDeep`) — Auth (06) and Phone (07) use the same color for their texts · (b) reuse `colors.border`
  (same hex, but it is a border token)
- **D3 Headline at large font.** (a) Fixed size like `-Font130` (`TextScaler.noScaling`) + each line shrinks
  to fit (`FittedBox(scaleDown)`) on phones narrower than 360 · (b) scales with the font — «هيكا» at 120 × 1.3
  overflows 312 dp and needs the same shrink anyway

## Assumptions (say if any is wrong)

- A1 ARB key `welcomeGuest` kept, value → «يلا نطلب» (no new key)
- A2 Button label uses the `HikaButton` style (600), not the design's 700 — same weight as every button
- A3 Rings keep fixed radii on every screen size (center = middle, 46.5 % of the page height incl. status bar)
- A4 Pressed color of the white button = `primaryTint` (not in the design; press scale also plays)
- A5 Body line and button scale with the font (`-Font130`: 22 / 36 · 19.5); the scroll area grows, the button
  stays pinned
- A6 `HikaLogoBadge` gallery section (open since E2 04-15) is **not** added here — not touched in core

---

## 01 — Core: `onPrimaryMuted` token + `HikaButton.inverse`
- **Layer:** presentation (core design system)
- **Goal:** the two core pieces the new welcome needs (D1 a, D2 a)
- **Touch:**
  - `lib/core/theme/hika_colors.dart` — `onPrimaryMuted` (`0xFFE8E0D6`): field, ctor, light value, `copyWith`, `lerp`
  - `lib/core/widgets/hika_button.dart` — `HikaButtonVariant.inverse` + `HikaButton.inverse` ctor (fills width,
    `size` like `primary`) + `_ButtonStyle` rows (enabled · pressed `primaryTint` · disabled = `primary` disabled) + doc lines
  - `lib/core/dev/design_gallery/design_gallery_page.dart` — inverse buttons on a `primary` box (enabled, disabled, loading)
  - `test/core/theme/hika_colors_test.dart` — new field value + `copyWith` / `lerp`
  - `test/core/widgets/hika_button_test.dart` — inverse: colors, pressed color, disabled, fills width, 52 large
  - `test/core/dev/design_gallery/design_gallery_page_test.dart` — section list
- **Do NOT touch:** welcome page · other variants' colors · `HikaLogoBadge`
- **Done when:** analyze clean · all tests pass · gallery overflow test passes (360 / 430, 130 %) · one mutation
  (pressed color) kills a test
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done 2026-12-09 — gallery rows went to `control_sections.dart` (buttons) + `token_sections.dart`
  (swatch), not `design_gallery_page.dart`; no new section, so its test is unchanged. `inverse` has no
  `disabledReason` (reason text is `textSecondary`, unreadable on `primary`)

## 02 — Welcome: backdrop + intro per design
- **Layer:** presentation
- **Goal:** red page with rings, logo ring, staggered headline and the line with its bar (D2, D3)
- **Touch:**
  - `lib/features/app_config/presentation/pages/welcome_page.dart` — `primary` bg + `HikaSystemBars.onPrimary` ·
    `_Backdrop` (`CustomPaint`, 3 circles, `ExcludeSemantics`) · logo ring · headline = 3 lines (start / center /
    end, `noScaling`, `FittedBox(scaleDown)` each, one `Semantics(header, label)` with the 3 words, texts excluded) ·
    line row (`IntrinsicHeight`, 6 dp `primaryTint` bar, gap 14, `body` 17 / 28 w500 in `onPrimaryMuted`) ·
    padding 48 / 24 / 24, flex spacers min 16 · old 48 × 4 bar + `textPrimary` headline color gone
  - `test/features/app_config/presentation/pages/welcome_page_test.dart`
- **Do NOT touch:** `_Actions` (task 03) · `WelcomeBloc` · ARB
- **Done when:** tests: `primary` bg · status bar `onPrimary` · header semantics label = «ساخن سريع هيكا» and the
  3 words not read twice · headline size equal at 100 % and 130 % font · line text color `onPrimaryMuted` ·
  no overflow at 360 × 800 and 430 × 932, 100 % + 130 % · analyze clean · all pass
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done 2026-12-09

## 03 — Welcome: pinned «يلا نطلب» button
- **Layer:** presentation
- **Goal:** one white pill button pinned under the scroll area, tap → home as guest (D1)
- **Touch:**
  - `lib/features/app_config/presentation/pages/welcome_page.dart` — body = `Column[Expanded(scroll), _Actions]` ·
    `_Actions` = `HikaButton.inverse` large, padding 12 / 24 / 24 (`SafeArea` bottom kept)
  - `lib/core/l10n/app_ar.arb` — `welcomeGuest` value → «يلا نطلب» + `flutter gen-l10n`
  - `test/features/app_config/presentation/pages/welcome_page_test.dart`
- **Do NOT touch:** `WelcomeBloc` · intro / backdrop from 02 · other ARB keys
- **Done when:** tests: one button «يلا نطلب» · tap → `StartApp` · `WelcomeNavigateHome` → home (kept) · at 360 ×
  800 + 130 % the page scrolls and the button stays on screen (same position before / after a scroll) · analyze
  clean · all pass · device check (RMX2001, Hika Dev, fresh install): welcome looks like the design, «يلا نطلب» →
  home, relaunch → home
- **Model:** Sonnet
- **Owner:** Claude + User (device check)
- **Status:** code done 2026-12-09 (review PASS) · device check pending. Scroll + pinned test runs at 640 high, not 800: at 360 × 800 + 130 % the intro fits, nothing scrolls (800 no-overflow tests kept)

---

## Sub-feature done when
Tasks 01-03 done · `@code-reviewer` **opus** on `git diff develop...HEAD` (E3 rule) · user ran the flow on the
phone · PR to `develop`
