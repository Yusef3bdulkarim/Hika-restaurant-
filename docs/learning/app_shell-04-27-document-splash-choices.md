# app_shell-04-27 — Document deliberate splash choices

## Problem
- Review R3: `_isFirstLaunch()` maps a read failure to `false` (skips welcome) — tested, but nothing in the code says it is on purpose
- Review R6: `SplashBloc` depends on `AppConfigBloc` + `PackageInfo`, not only use cases → looks like a rule break (Bloc depends only on use cases)
- The comment on the config-error branch said "not first launch = cached data exists" — not true when the flag read fails

## Assumptions
- Why failure → `false`: a returning user seeing welcome again (or a config error) is worse than a new user missing the optional welcome (guest browsing works without it)
- No behavior change → no new tests; existing tests already cover failure → `false`

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Document R3 / R6, no code change (user, 2026-12-03) | Wrap `PackageInfo` in a `GetAppVersion` use case · split `SplashBloc` from `AppConfigBloc` | Both are deliberate; a wrapper with no rule is an abstraction with no concrete reason | The rule exception lives in a comment, a reviewer must read it |
| Doc comment (`///`) on the class and on `_isFirstLaunch` | Note in the plan / Handoff only | The reason sits where the next reader asks the question | Comments can go stale (like the one fixed here) |
| Rewrite the stale error-branch comment | Delete it | The branch still has a non-obvious choice (home over error) | — |

## Thinking steps
1. A comment explains **why**, never **what** — the code already shows what
2. Check each claim against the code: "loads it a second time" was wrong (splash dispatches `LoadAppConfig`) → reworded
3. Link the two places with `[_isFirstLaunch]` so the reason is written once

## Files
- `lib/features/app_config/presentation/bloc/splash_bloc.dart` — 3 comments

## Principles & patterns
- **Document deliberate exceptions to a rule** — stops the next reviewer from "fixing" it — overkill for choices that follow the rule
- **Why-comments, not what-comments** — overkill when a good name already says why
- **Fail-safe default** — when unsure, pick the outcome that hurts least

## Tests
- None new (comments only) · analyze clean · 679 tests pass
- Existing: `_isFirstLaunch` failure → home / no welcome is already tested

## Quiz
1. Why is a `GetAppVersion` use case overkill here, and when would it stop being overkill?
2. What was wrong with "not first launch = cached data exists"?
3. Why does a failed first launch read go to home and not welcome?
4. Why put the reason in a `///` comment and not only in the plan?
5. Name one risk of comments that explain decisions, and how review catches it

## Diff

````diff
diff --git a/lib/features/app_config/presentation/bloc/splash_bloc.dart b/lib/features/app_config/presentation/bloc/splash_bloc.dart
index a2b6437..b8808f1 100644
--- a/lib/features/app_config/presentation/bloc/splash_bloc.dart
+++ b/lib/features/app_config/presentation/bloc/splash_bloc.dart
@@ -16,6 +16,11 @@ import 'app_config_bloc.dart';
 part 'splash_event.dart';
 part 'splash_state.dart';
 
+/// Depends on [AppConfigBloc] and [PackageInfo], not only on use cases, on
+/// purpose: the config is app-lifetime state shared with other screens, so
+/// the splash loads it through that one bloc and every screen sees the same
+/// result, and the app version is a platform fact with no business rule to
+/// wrap.
 class SplashBloc extends Bloc<SplashEvent, SplashState> {
   SplashBloc(this._appConfigBloc, this._checkFirstLaunch, this._packageInfo)
     : super(const SplashLoading()) {
@@ -94,7 +99,8 @@ class SplashBloc extends Bloc<SplashEvent, SplashState> {
       case AppConfigLoaded(:final config):
         await _routeForConfig(config, emit);
       case AppConfigError(:final failure):
-        // Not first launch = cached data exists, so home wins over the error.
+        // A returning user goes home instead of the error. This includes an
+        // unreadable first launch flag (see [_isFirstLaunch]).
         emit(
           await _isFirstLaunch()
               ? SplashProblem(_problemFor(failure))
@@ -137,6 +143,9 @@ class SplashBloc extends Bloc<SplashEvent, SplashState> {
     _ => SplashProblemKind.error,
   };
 
+  /// A failed read counts as "not first launch": skipping the optional
+  /// welcome for a new user is less harmful than showing it again to a
+  /// returning user, or showing a config error to them.
   Future<bool> _isFirstLaunch() async {
     final result = await _checkFirstLaunch(const NoParams());
     return switch (result) {
````
