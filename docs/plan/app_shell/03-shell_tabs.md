# App Shell / 03 — Shell Tabs

- **Goal:** rewrite the router with `StatefulShellRoute` for 5 tabs, `ShellPage` wiring `HikaBottomNav` + `OfflineBar`, global text scale clamp, and navigation pattern (`go` in shell / `push` for details).
- **Branch:** `feat/shell-tabs` (from `develop`, after 01 and 02 merged)
- **API:** none
- **Out of scope:** tab content beyond placeholders · splash/gates (04) · deep links (E11) · per-screen `ViewStatus`.
- **Decision points for the user:** all resolved — D2 (a) global clamp 1.3, D4 (a) OfflineBar at shell level.
- **Assumptions:**
  1. `StatefulShellRoute` keeps each tab's `Navigator` alive — switching tabs preserves scroll position and state.
  2. `ShellPage` is the `builder` of `StatefulShellRoute`. It holds `HikaBottomNav` + `OfflineBar` (from `ConnectivityBloc`). The body is the tab's `Navigator` from `StatefulNavigationShell.currentChild`.
  3. Placeholder pages per tab: `Scaffold` with `HikaAppBar(title: tabName)` and centered tab name. These are replaced by real features (E3+).
  4. Dev gallery route: kept as a top-level `GoRoute` outside the shell, accessed only in dev.
  5. `NotFoundPage` gets a "go home" button that calls `context.go(AppRoutes.home)`.
  6. Text scale clamp: `MediaQuery` override in `App.build()` — `textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3)`.

---

## 01 — Text scale clamp

- **Layer:** wiring
- **Goal:** cap the app-wide text scale factor at 1.3 to prevent overflow in all E1 widgets.
- **Touch:**
  - `lib/app.dart`: in `build()`, read `MediaQuery.textScalerOf(context)`, clamp to `maxScaleFactor: 1.3`, wrap `MaterialApp.router` in a `MediaQuery` override (or use `builder:` on `MaterialApp.router` to inject the clamped `MediaQuery`)
  - `test/app_test.dart`: add test
- **Do NOT touch:** theme, router, any widget.
- **Tests:** `should clamp text scale to 1.3 when system scale is 2.0` (pump with `MediaQuery` data having `textScaler: TextScaler.linear(2.0)`, read back from a widget inside the app — verify it sees 1.3).
- **Done when:** analyze clean, tests pass. Known issue "HikaBottomNav overflows at >=150%" can be marked resolved in progress.md.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

## 02 — StatefulShellRoute + ShellPage

- **Layer:** presentation + wiring
- **Goal:** 5-tab shell with `HikaBottomNav` + `OfflineBar`, placeholders, dev gallery kept.
- **Touch:**
  - `lib/core/router/app_routes.dart`: add route paths/names for `menu`, `cart`, `orders`, `account`, `splash`, `welcome`, `forceUpdate`, `maintenance`
  - `lib/core/router/app_router.dart`: rewrite `createRouter` — `StatefulShellRoute.indexedStack` with 5 `StatefulShellBranch`es (home, menu, cart, orders, account), each with a placeholder `GoRoute`; `ShellPage` as the shell builder; dev gallery as top-level `GoRoute`; `initialLocation` stays `/` (splash will override in 04)
  - create `lib/core/router/shell_page.dart`: `ShellPage` — `Scaffold` with `body: Column([Expanded(child), BlocBuilder<ConnectivityBloc> → OfflineBar, HikaBottomNav])`. The `OfflineBar` sits between content and nav. `HikaBottomNav.currentTab` derived from `StatefulNavigationShell.currentIndex` → `HikaNavTab.values[index]`
  - create `lib/core/router/placeholder_tab_page.dart`: simple `Scaffold(appBar: HikaAppBar(title:), body: Center(Text(tabName)))` used by all 5 tabs temporarily
  - `lib/core/router/not_found_page.dart`: add "go home" `HikaButton.secondary` that calls `context.go(AppRoutes.home)`; add `notFoundGoHome` ARB key
  - `lib/core/l10n/app_ar.arb`: add `notFoundGoHome` key
  - tests
- **Do NOT touch:** theme, `app.dart` (clamp already added in 01), DI (Blocs already registered), existing E1 widgets.
- **Tests:**
  - `test/core/router/app_router_test.dart`: rewrite — `should show home tab when navigating to /` · `should show menu tab when navigating to /menu` · `should keep home state when switching to menu and back` · `should show dev gallery in dev flavor` · `should show not-found when path is invalid`
  - `test/core/router/shell_page_test.dart`: `should show OfflineBar when ConnectivityBloc is offline` · `should hide OfflineBar when ConnectivityBloc is online` · `should highlight correct tab when switching tabs`
  - `test/core/router/not_found_page_test.dart`: `should navigate home when go-home button tapped`
- **Done when:** analyze clean, all tests pass, 5 tabs navigate and preserve state, OfflineBar shows/hides.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

## 03 — Navigation pattern + NotFoundPage back

- **Layer:** wiring (documentation + minor code)
- **Goal:** establish and document the routing convention: `context.go` for in-shell navigation (tabs), `context.push` for detail pages (so the back button works). Fix the remaining known issue.
- **Touch:**
  - `lib/core/router/app_router.dart`: add a comment block at the top documenting the pattern (3 lines max: go = shell tabs, push = detail pages, goNamed for named routes)
  - Verify `HikaAppBar` back button works with `context.push` (it uses `Navigator.of(context).maybePop()` which pops the pushed page)
  - `test/core/router/app_router_test.dart`: `should show back button when page is pushed` · `should pop pushed page when back is tapped`
- **Do NOT touch:** `HikaAppBar` (already correct — uses `ModalRoute.canPop`).
- **Tests:** as listed above.
- **Done when:** analyze clean, all tests pass, known issue "context.go pages have no back" marked resolved.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

## 04 — Gallery route + router cleanup

- **Layer:** wiring
- **Goal:** ensure the design gallery is still reachable in dev, and clean up any stale E1 router tests.
- **Touch:**
  - `lib/core/router/app_router.dart`: verify dev gallery route works outside the shell
  - `test/core/router/app_router_test.dart`: `should open design gallery in dev` · `should not have gallery route in prod`
  - `test/core/dev/design_gallery/design_gallery_page_test.dart`: verify existing test still passes with new router
- **Do NOT touch:** gallery page content, theme.
- **Tests:** as listed above.
- **Done when:** analyze clean, all tests pass, gallery works on device in dev.
- **Model:** Sonnet · **Owner:** Claude · **Status:** todo

---

## After all tasks
- `@code-reviewer` (`sonnet`) on `git diff develop...HEAD` → manual check: 5 tabs, offline bar, back button, gallery, not-found, font 130% → PR to `develop`.
- Next: `04-splash_welcome_gates`.
