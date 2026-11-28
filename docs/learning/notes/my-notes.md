### foundation-05-01 — 2026-11-28
- Learned:
  - Using `createRouter()` factory instead of a global variable isolates navigation state per test and allows `App` to manage its lifecycle and call `dispose()`.
  - Navigating with `goNamed` decouples callers from URL path changes (e.g. changing `/menu` to `/menu/:id` in one place).
  - `errorBuilder` catches broken deep links to show a localized Arabic `NotFoundPage` instead of `go_router`'s default English technical error screen.
  - `StatefulShellRoute` preserves separate navigation stacks and state per tab, and `redirect` acts as a route guard for guest/session checks.
- Weak points:
  - Remembering that `GoRouter` extends `ChangeNotifier` (requiring `dispose()` to prevent memory leaks).
  - Distinguishing the two restrictions of `abstract final class` (`abstract` = no instantiation, `final` = no inheritance/extending).
- Review later:
  - `goNamed` vs `go('/path')` trade-offs, `ChangeNotifier` lifecycle disposal, and Dart class modifiers (`abstract final`).




  \\\\\\\\\\\\\\\\\\\\\\\\
  ### foundation-05-02 — 2026-11-28
- Learned:
  - Calling `createRouter()` inside `build()` creates a new router on every rebuild, resetting navigation state.
  - Using `late final _router = createRouter()` lazily initializes the router once on first access (first `build`) without needing `initState`, and `final` prevents reassignment.
  - `MaterialApp.router(routerConfig:)` bundles `routeInformationParser`, `routerDelegate`, and `routeInformationProvider` into a single object.
  - The widget that owns a `ChangeNotifier` (`GoRouter`) must call `_router.dispose()` in `dispose()` to release listeners and avoid memory leaks.
- Weak points:
  - Specifying that `GoRouter` itself (as a `ChangeNotifier` holding listeners) is what stays in memory if not disposed, rather than the screen widget.
- Review later:
  - `late final` lazy initialization vs `initState`, and `MaterialApp.router` architecture components.