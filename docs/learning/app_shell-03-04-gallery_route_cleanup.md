# app_shell-03-04 — Gallery route + router cleanup

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Confirm the design gallery route still works outside the shell in dev, and that prod hides it — plus verify `DesignGalleryPage` renders correctly with the new router.

## Assumptions
- None — all required code was already in place from task 03-02.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| No new code written | Add a 2nd set of tests with the plan's exact names | Existing tests in 03-02 cover the same behaviour; duplication adds noise with zero gain | Handoff diff is empty; that is the correct outcome for a "verify" task |

## Thinking steps
1. Read the plan: needed (a) gallery outside the shell, (b) two router tests, (c) gallery page test still passing.
2. Checked `app_router.dart` — gallery is already a top-level `GoRoute` after the shell (`if (isDev)`), not inside any branch.
3. Checked `app_router_test.dart` — `should show dev gallery in dev flavor` and `should show not-found page when gallery path is opened in prod` already exist from 03-02.
4. Checked `design_gallery_page_test.dart` — pumps `DesignGalleryPage` directly inside `MaterialApp`, no router dependency, unaffected by any shell change.
5. Ran `dart analyze` → no issues. Ran `flutter test` → 546 passed.
6. Conclusion: nothing to change; task is complete as a verification pass.

## Files
- `lib/core/router/app_router.dart` — gallery route sits after the shell block, guarded by `if (isDev)` — read-only this task
- `test/core/router/app_router_test.dart` — dev/prod gallery coverage already present — read-only this task
- `test/core/dev/design_gallery/design_gallery_page_test.dart` — overflow test at 360/430 px, 130 % font — read-only this task

## Principles & patterns
- **YAGNI / "smallest change"** — when a task is a verification step and all conditions already hold, the right output is an empty diff, not invented code — over-applying it would mean writing duplicate tests just to say you "did something"
- **Outside-the-shell route pattern** — `if (isDev) GoRoute(...)` placed after the `StatefulShellRoute` block; routes outside the shell render without `ShellPage` and have no bottom nav — appropriate for a dev-only utility page

## Tests
- `should show dev gallery in dev flavor` — proves `DesignGalleryPage` is reachable at `/dev-gallery` when `Flavor.dev`
- `should show not-found page when gallery path is opened in prod` — proves the route does not exist in prod (security: no dev UI leaks into release builds)
- `should render every section without overflow when width is 360/430 and font scale is 130%` — proves gallery still renders cleanly under the new router; no layout regressions

## Quiz
1. Why is the gallery `GoRoute` placed *after* the `StatefulShellRoute` block rather than inside one of its branches?
2. What would happen if you put the gallery route inside `StatefulShellBranch` for home? How would `ShellPage` behave?
3. The gallery test pumps `DesignGalleryPage` inside a plain `MaterialApp`, not through `createRouter`. What is the advantage of this approach? What would it miss?
4. `should show not-found page when gallery path is opened in prod` navigates to `AppRoutes.devGallery` in a prod router. What does `go_router` do when no route matches?
5. If you wanted to add a second dev-only route (e.g. `/dev-tokens`) tomorrow, where would it go and what would you need to guard?

## Diff

````diff
(no changes — verification task only)
````
