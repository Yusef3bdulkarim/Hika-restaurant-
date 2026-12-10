# E1 Design system / 08 — Page transitions

_Status: **approved** 2026-12-10 · D1 = (a), D2 = (a) picked by the user_

- **Goal:** one page motion for the whole app on Android, built from the motion tokens. Pushed pages slide a short
  distance + fade, Auth / Phone come up from the bottom, top-level `go` (splash → welcome → home) fades.
  iOS keeps the Cupertino slide + swipe back
- **Branch:** `feat/page-transitions` (from `develop` at `26dfeda`, PR #26 merged)
- **API:** none. Flutter only (`PageTransitionsBuilder`, go_router `CustomTransitionPage`). **No new package**
- **Out of scope:** tab switches (stay instant, `StatefulShellRoute.indexedStack`) · sheets, dialogs, snackbar
  (own motion already) · hero / shared element · `NotFoundPage` and the dev gallery route (stay as they are) ·
  iOS changes (see D2 for top-level `go` only)
- **Decision points for the user:** D1 = (a) from the left in RTL · D2 = (a) fade on both platforms

## How it works

```
HikaTheme.light().pageTransitionsTheme
   android → HikaPageTransitionsBuilder      (every MaterialPage / MaterialPageRoute)
   iOS     → CupertinoPageTransitionsBuilder (unchanged: slide + swipe back)

HikaPageTransitionsBuilder.buildTransitions(route, …)
   reduced motion (MediaQuery.disableAnimationsOf) → fade only
   route.fullscreenDialog (Auth, Phone)            → up from the bottom + fade
   else (push, e.g. /home/detail)                  → slide 10 % of the width (RTL: in from the left) + fade
   transitionDuration = HikaMotion.slowIn (300) · reverseTransitionDuration = HikaMotion.slowOut (200)
   curve = Curves.easeOutCubic (pop plays it backwards → slow start, fast end)
   the page below stays still (secondaryAnimation not used)

fadePage(state, child) → CustomTransitionPage, fade only, slowIn / slowOut
   used by: splash · welcome · force update · maintenance · the shell (StatefulShellRoute pageBuilder)
```

Flutter 3.47 `MaterialRouteTransitionMixin` reads `transitionDuration` / `reverseTransitionDuration` from the
theme builder (checked in `material/page.dart`), so the tokens drive the route timing with no custom route.

## Decisions

- **D1 — push direction in RTL**
  - (a) **Recommended:** the new page comes in from the **left** (the end side in RTL). It mirrors LTR apps, the
    back arrow points right, and iOS in RTL does the same. The builder reads `Directionality`, so LTR would
    come from the right
  - (b) from the **right** (the start side), as written in the 2026-12-10 note
- **D2 — top-level `go` fade on iOS**
  - (a) **Recommended:** fade on both platforms. `go` replaces the stack, so there is nothing to swipe back to
    and a Cupertino slide from splash to home looks like a push
  - (b) iOS keeps the default slide for these routes too (fade on Android only)

## Assumptions

- A1 Distance 10 % of the width (36 dp on a 360 wide phone) — «a short distance» in the note
- A2 Curve `Curves.easeOutCubic` — the design has durations only (`M1-Type`), no easing
- A3 Reduced motion keeps the same durations (fade only), matching the `HikaMotion` doc line
- A4 `/phone` reached by `go` from the splash still uses its `MaterialPage(fullscreenDialog: true)` → comes up

---

## 01 — Builder: push + reduced motion
- **Layer:** presentation (core theme)
- **Goal:** `HikaPageTransitionsBuilder` with the push motion, fade only under reduced motion, token durations
- **Touch:** new `lib/core/theme/hika_page_transitions_builder.dart` · new
  `test/core/theme/hika_page_transitions_builder_test.dart`
- **Do NOT touch:** `hika_theme.dart`, router
- **Done when:** tests (own `MaterialApp` with the builder for android, RTL): durations 300 / 200 · mid push →
  page comes in from the left (RTL) + opacity between 0 and 1 · LTR → other side · end → offset 0, opacity 1 ·
  reduced motion → no offset, fade only · analyze clean · mutations (wrong direction, no reduced check) killed
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done

## 02 — Builder: full screen dialog
- **Layer:** presentation (core theme)
- **Goal:** `fullscreenDialog` routes come up from the bottom + fade
- **Touch:** `lib/core/theme/hika_page_transitions_builder.dart` · its test
- **Do NOT touch:** router (Auth / Phone already set `fullscreenDialog: true`)
- **Done when:** tests: mid push → vertical offset only, no horizontal · reduced motion → fade only · pop reverses ·
  mutation (dialog check removed) killed
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done

## 03 — Theme wiring
- **Layer:** wiring
- **Goal:** `HikaTheme.light()` sets `pageTransitionsTheme` (android → Hika, iOS → Cupertino)
- **Touch:** `lib/core/theme/hika_theme.dart` · `test/core/theme/hika_theme_test.dart`
- **Do NOT touch:** other theme slots
- **Done when:** tests: android builder is `HikaPageTransitionsBuilder` · iOS builder is
  `CupertinoPageTransitionsBuilder` · full suite passes (existing route tests may need `pumpAndSettle`)
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done

## 04 — Fade page
- **Layer:** presentation (core router)
- **Goal:** `fadePage(state, child)` → `CustomTransitionPage` (key `state.pageKey`, fade, slowIn / slowOut)
- **Touch:** new `lib/core/router/fade_page.dart` · new `test/core/router/fade_page_test.dart`
- **Do NOT touch:** `app_router.dart`
- **Done when:** tests: page key = `state.pageKey` · durations 300 / 200 · transition is a fade with no slide ·
  same on Android and iOS (D2)
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done

## 05 — Router wiring
- **Layer:** wiring
- **Goal:** splash, welcome, force update, maintenance and the shell use `fadePage`
- **Touch:** `lib/core/router/app_router.dart` · `test/core/router/app_router_test.dart`
- **Do NOT touch:** Auth / Phone routes (theme builder handles them), branch routes, `errorBuilder`, dev gallery
- **Done when:** tests: `go` splash → welcome and welcome → home show a fade with no slide · `push` `/home/detail`
  slides (theme builder) · Auth still comes up from the bottom · full suite passes · mutation (one route back to
  `builder`) killed
- **Model:** Sonnet
- **Owner:** Claude
- **Status:** done · also touched the `/home/detail` branch route (user approved): go_router 18 makes every
  `builder:` route a `NoTransitionPage` (it looks for `material_ui`'s `MaterialApp`), so detail → `MaterialPage`

## 06 — Device check + design page
- **Layer:** —
- **Goal:** see the motion on a real Android phone; add it to the design `Motion` section
- **Touch:** `docs/progress.md` only
- **Done when:** user checks on RMX2001 (Hika Dev): splash → welcome → home fade · guest → account tab → Auth up
  from the bottom, close goes down · Phone up from the bottom · Android «Remove animations» on → fade only ·
  the push slide has no screen that reaches it yet (first detail page in E4) → covered by tests, recheck in E4 ·
  user pastes the Claude Design prompt into the design project
- **Model:** Sonnet
- **Owner:** Shared
- **Status:** done · all checks pass on RMX2001 · push slide recheck in E4 · design prompt pasted
