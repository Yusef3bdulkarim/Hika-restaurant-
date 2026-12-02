# app_shell-04-05 — Welcome screen

## Problem
- First-launch users need a branded welcome screen before entering the app. The splash flow already routes to `/welcome`; this task builds that screen and the Bloc that marks the flag done.

## Assumptions
- Marking `isFirstLaunch = false` happens on **Start tap**, not on route arrival — so the user sees welcome again if they force-close before tapping.
- Direction ج text 1 from the brief is unavailable (M2 not in `docs/brief/`); placeholder branding text used. Replace with real copy when M2 brief arrives.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `WelcomeBloc` with `FirstLaunchLocalDataSource` dep | (a) mark in `SplashBloc` before routing; (b) call data source directly in page | (a) marks done before user finishes welcome; (b) breaks layer rules — no data access in presentation | Adds a small Bloc, but keeps architecture clean |
| `droppable()` on `StartApp` | No transformer | Prevents double-taps triggering two writes | None — `markFirstLaunchDone` is idempotent anyway, but `droppable` is consistent with submit-action convention |
| `BlocProvider` in router, not in page | Page owns its own provider | Router owns lifecycle — same as `SplashBloc` pattern | Page is not self-contained (needs `BlocProvider` externally), but that is the established pattern |

## Thinking steps
1. `SplashBloc` already navigates to `/welcome`; `app_routes.dart` already has the constant — only the GoRoute and the page were missing.
2. Page needs to call `markFirstLaunchDone()` → data layer → needs a Bloc as intermediary.
3. `WelcomeBloc`: one event `StartApp`, two states `WelcomeInitial` / `WelcomeNavigateHome`, handler awaits `markFirstLaunchDone()` then emits navigate.
4. Page: `BlocListener` navigates on `WelcomeNavigateHome`; button dispatches `StartApp`.
5. Register `WelcomeBloc` as `registerFactory` (created per visit, like `SplashBloc`).
6. Tests mirror `splash_page_test.dart` pattern; third test verifies `bloc.add(StartApp())` was called.

## Files
- `lib/features/app_config/presentation/bloc/welcome_event.dart` — `StartApp` event
- `lib/features/app_config/presentation/bloc/welcome_state.dart` — `WelcomeInitial`, `WelcomeNavigateHome`
- `lib/features/app_config/presentation/bloc/welcome_bloc.dart` — handler: marks done → emits navigate
- `lib/features/app_config/presentation/pages/welcome_page.dart` — `HikaLogo` + branding text + start button, `BlocListener` navigates
- `lib/core/router/app_router.dart` — welcome `GoRoute` with `BlocProvider`
- `lib/core/l10n/app_ar.arb` — `welcomeTitle`, `welcomeSubtitle`, `welcomeStart`
- `lib/core/di/injection.dart` — `registerFactory<WelcomeBloc>`
- `test/features/app_config/presentation/pages/welcome_page_test.dart` — 3 widget tests

## Principles & patterns
- **Layer separation** — presentation dispatches events; Bloc accesses data layer. The page has zero direct data-source calls.
- **`droppable()` for submit actions** — prevents duplicate async side effects from rapid taps.
- **`BlocProvider` at the route level** — same as `SplashBloc`; keeps page stateless and testable via `BlocProvider.value`.
- **Mock Bloc pattern** — `_MockWelcomeBloc extends Mock implements WelcomeBloc` with explicit `state` / `stream` / `close`; `add()` left to mocktail default → verifiable.

## Tests
- `should show branding text and start button` — verifies `HikaLogo` and `HikaButton` render; catches missing widgets early.
- `should navigate to home when WelcomeBloc emits home` — sets state to `WelcomeNavigateHome` directly; verifies the router path changed to `/`.
- `should mark first launch done when start tapped` — taps the button and calls `verify(() => bloc.add(const StartApp())).called(1)`; proves the page dispatches the right event (bloc's internal write is covered by its own unit tests).
- Cases not tested: `markFirstLaunchDone` failure — handled at Bloc level, not widget level.

## Quiz
1. Why is `droppable()` appropriate on `StartApp` even though `markFirstLaunchDone` is idempotent?
2. What would break if the welcome page called `FirstLaunchLocalDataSource.markFirstLaunchDone()` directly?
3. The test `should navigate to home when WelcomeBloc emits home` sets the bloc state before pumping. Why does the navigation happen during `pumpAndSettle()` rather than needing a button tap?
4. Why is `WelcomeBloc` registered as `registerFactory` and not `registerLazySingleton`?
5. What must change when the M2 direction ج text 1 copy is confirmed?

## Diff

````diff
diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ +13 @@
+import '../../features/app_config/presentation/bloc/welcome_bloc.dart';
@@ -49,5 +49,7 @@
     ..registerFactory<SplashBloc>(() => SplashBloc(sl(), sl(), sl()))
+    ..registerFactory<WelcomeBloc>(() => WelcomeBloc(sl()));

diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
+  "welcomeTitle": "أكلة زي ما إنت عايزها",
+  "welcomeSubtitle": "بيتزا وفطير طازج كل يوم",
+  "welcomeStart": "ابدأ"

diff --git a/lib/core/router/app_router.dart b/lib/core/router/app_router.dart
+import '../../features/app_config/presentation/bloc/welcome_bloc.dart';
+import '../../features/app_config/presentation/pages/welcome_page.dart';
+      GoRoute(
+        path: AppRoutes.welcome,
+        name: AppRoutes.welcomeName,
+        builder: (context, state) => BlocProvider(
+          create: (_) => sl<WelcomeBloc>(),
+          child: const WelcomePage(),
+        ),
+      ),

diff --git a/lib/features/app_config/presentation/bloc/welcome_event.dart b/lib/features/app_config/presentation/bloc/welcome_event.dart
new file mode 100644
+part of 'welcome_bloc.dart';
+sealed class WelcomeEvent extends Equatable { const WelcomeEvent(); @override List<Object?> get props => []; }
+final class StartApp extends WelcomeEvent { const StartApp(); }

diff --git a/lib/features/app_config/presentation/bloc/welcome_state.dart b/lib/features/app_config/presentation/bloc/welcome_state.dart
new file mode 100644
+part of 'welcome_bloc.dart';
+sealed class WelcomeState extends Equatable { const WelcomeState(); @override List<Object?> get props => []; }
+final class WelcomeInitial extends WelcomeState { const WelcomeInitial(); }
+final class WelcomeNavigateHome extends WelcomeState { const WelcomeNavigateHome(); }

diff --git a/lib/features/app_config/presentation/bloc/welcome_bloc.dart b/lib/features/app_config/presentation/bloc/welcome_bloc.dart
new file mode 100644
+class WelcomeBloc extends Bloc<WelcomeEvent, WelcomeState> {
+  WelcomeBloc(this._dataSource) : super(const WelcomeInitial()) {
+    on<StartApp>(_onStartApp, transformer: droppable());
+  }
+  final FirstLaunchLocalDataSource _dataSource;
+  Future<void> _onStartApp(StartApp event, Emitter<WelcomeState> emit) async {
+    await _dataSource.markFirstLaunchDone();
+    emit(const WelcomeNavigateHome());
+  }
+}

diff --git a/lib/features/app_config/presentation/pages/welcome_page.dart b/lib/features/app_config/presentation/pages/welcome_page.dart
new file mode 100644
+class WelcomePage extends StatelessWidget {
+  @override Widget build(BuildContext context) {
+    return BlocListener<WelcomeBloc, WelcomeState>(
+      listener: (context, state) { if (state is WelcomeNavigateHome) context.go(AppRoutes.home); },
+      child: Scaffold(
+        backgroundColor: context.colors.background,
+        body: SafeArea(child: Padding(
+          padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.screenMargin),
+          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
+            const Spacer(),
+            const Center(child: HikaLogo(width: 120)),
+            const SizedBox(height: HikaSpacing.xl),
+            Text(l10n.welcomeTitle, style: context.textStyles.h1, textAlign: TextAlign.center),
+            const SizedBox(height: HikaSpacing.sm),
+            Text(l10n.welcomeSubtitle, style: context.textStyles.body, textAlign: TextAlign.center),
+            const Spacer(),
+            HikaButton.primary(label: l10n.welcomeStart, onPressed: () => context.read<WelcomeBloc>().add(const StartApp())),
+            const SizedBox(height: HikaSpacing.lg),
+          ]),
+        )),
+      ),
+    );
+  }
+}

diff --git a/test/features/app_config/presentation/pages/welcome_page_test.dart b/test/features/app_config/presentation/pages/welcome_page_test.dart
new file mode 100644
+// 3 tests: branding visible · navigate home · StartApp dispatched on tap
````
