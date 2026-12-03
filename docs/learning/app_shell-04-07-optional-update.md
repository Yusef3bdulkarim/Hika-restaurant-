# app_shell-04-07 — Optional update dialog + full wiring

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- When app version is below `latestVersion` but above `minSupportedVersion`, the user should see a dismissable dialog suggesting an update — not a blocking screen
- After dismissal, the splash flow must continue checking remaining gates (maintenance, first launch)

## Assumptions
- Confirm button (open store) is a placeholder — actual store URL integration is deferred to when backend provides it
- `showHikaDialog` returns `true` for confirm, `false` for cancel — matches the existing widget contract

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Separate `DismissOptionalUpdate` event instead of handling post-dialog logic in the page | Page could call `context.go()` directly after dialog | Keeps gate-checking logic in the Bloc where it belongs; page stays a thin shell | Extra event class, but maintains layer separation |
| `unawaited()` for showing dialog | `await` the dialog in the listener | BlocListener callbacks should not be async — `unawaited` makes the fire-and-forget explicit and avoids lint warnings | Dialog result handling must check `context.mounted` |
| `_MockStreamSplashBloc` with `StreamController` for widget tests | Using the existing `_MockSplashBloc` with a fixed state | Dialog tests need to emit state mid-test after the widget is pumped; `StreamController.broadcast()` enables this | More test infrastructure, but makes dialog interaction testable |

## Thinking steps
1. Dialog needs to appear during splash — so `SplashRoute.optionalUpdate` triggers `showHikaDialog` in `_navigate`
2. Dialog is async — BlocListener shouldn't await, so wrap in `unawaited()`
3. On dismiss (cancel), need to continue gate checks — create `DismissOptionalUpdate` event
4. `_onDismissOptionalUpdate` re-runs remaining gates: maintenance check → first launch check → home
5. On confirm, placeholder for store link — dialog closes, page stays on splash (no navigation)
6. Widget tests need state emitted after pump — `_MockStreamSplashBloc` with `StreamController`
7. Smoke test in `app_test.dart` verifies full flow: splash → `SplashNavigate(home)` → `ShellPage`

## Files
- `splash_page.dart` — shows `showHikaDialog` on `optionalUpdate` route, dispatches `DismissOptionalUpdate` on cancel
- `splash_bloc.dart` — adds `DismissOptionalUpdate` handler that continues gate checks past version gate
- `splash_event.dart` — adds `DismissOptionalUpdate` sealed event
- `app_ar.arb` — 4 l10n keys: `optionalUpdateTitle`, `optionalUpdateMessage`, `optionalUpdateButton`, `optionalUpdateLater`
- `splash_page_test.dart` — 3 dialog tests with `_MockStreamSplashBloc`
- `splash_bloc_test.dart` — 3 `DismissOptionalUpdate` tests covering home/maintenance/welcome paths
- `app_test.dart` — 1 smoke test: splash → home when no gates

## Principles & patterns
- **Separation of concerns** — dialog display in presentation, gate logic in Bloc — overkill if the dialog had no post-dismiss logic
- **Fire-and-forget with `unawaited`** — explicit intent that BlocListener doesn't await the dialog future — overkill for synchronous callbacks
- **Gate chain pattern** — `DismissOptionalUpdate` re-checks remaining gates in priority order (maintenance > first launch > home) — same pattern as `StartSplash` but starting after the version gate

## Tests
- `should show dialog when optional update available` — verifies dialog widget appears when `optionalUpdate` state emits
- `should continue to home when dialog dismissed` — verifies cancel dispatches `DismissOptionalUpdate` and navigates to home
- `should dismiss dialog without navigating when confirmed` — verifies confirm closes dialog but stays on splash (store placeholder)
- `should navigate to home when no gates after optional update dismissed` — Bloc continues to home after dismissal
- `should navigate to maintenance when dismissed and config has maintenance` — maintenance gate still checked after dismissal
- `should navigate to welcome when dismissed and first launch` — first launch gate still checked after dismissal
- `should navigate from splash to home when no gates and not first launch` — full-flow smoke test
- Not tested: actual store URL opening — deferred until backend provides the URL

## Quiz
1. Why does `_onDismissOptionalUpdate` skip the force-update check but re-check maintenance? What would happen if it re-checked all gates?
2. Why use `unawaited()` instead of `await` in the BlocListener? What problem would `await` cause?
3. The `_MockStreamSplashBloc` uses `StreamController.broadcast()` — why broadcast instead of a regular `StreamController`? What breaks if you use a single-subscription controller?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Same as the task commit.
     Before commit: git diff HEAD -- lib test ':!lib/core/l10n/generated'  (new files: `git add -N` first) -->

````diff
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 27bfb66..2f299ee 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -267,5 +267,21 @@
         "example": "9:30 م"
       }
     }
+  },
+  "optionalUpdateTitle": "يوجد تحديث جديد",
+  "@optionalUpdateTitle": {
+    "description": "Title of the optional update dialog."
+  },
+  "optionalUpdateMessage": "يوجد اصدار احدث من التطبيق يمكنك تحميله الان",
+  "@optionalUpdateMessage": {
+    "description": "Body message of the optional update dialog."
+  },
+  "optionalUpdateButton": "تحديث",
+  "@optionalUpdateButton": {
+    "description": "Confirm button in the optional update dialog that opens the store."
+  },
+  "optionalUpdateLater": "لاحقا",
+  "@optionalUpdateLater": {
+    "description": "Cancel button in the optional update dialog to skip the update."
   }
 }
diff --git a/lib/features/app_config/presentation/bloc/splash_bloc.dart b/lib/features/app_config/presentation/bloc/splash_bloc.dart
new file mode 100644
index 0000000..b12bcc9
--- /dev/null
+++ b/lib/features/app_config/presentation/bloc/splash_bloc.dart
@@ -0,0 +1,84 @@
+import 'package:bloc_concurrency/bloc_concurrency.dart';
+import 'package:equatable/equatable.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
+import 'package:package_info_plus/package_info_plus.dart';
+
+import '../../data/data_sources/first_launch_local_data_source.dart';
+import '../../domain/utils/version_compare.dart';
+import 'app_config_bloc.dart';
+
+part 'splash_event.dart';
+part 'splash_state.dart';
+
+class SplashBloc extends Bloc<SplashEvent, SplashState> {
+  SplashBloc(
+    this._appConfigBloc,
+    this._firstLaunchDataSource,
+    this._packageInfo,
+  ) : super(const SplashLoading()) {
+    on<StartSplash>(_onStartSplash, transformer: droppable());
+    on<DismissOptionalUpdate>(_onDismissOptionalUpdate, transformer: droppable());
+  }
+
+  final AppConfigBloc _appConfigBloc;
+  final FirstLaunchLocalDataSource _firstLaunchDataSource;
+  final PackageInfo _packageInfo;
+
+  Future<void> _onDismissOptionalUpdate(
+    DismissOptionalUpdate event,
+    Emitter<SplashState> emit,
+  ) async {
+    final configState = _appConfigBloc.state;
+    if (configState is! AppConfigLoaded) {
+      emit(const SplashNavigate(SplashRoute.home));
+      return;
+    }
+    final config = configState.config;
+    if (config.isUnderMaintenance) {
+      emit(const SplashNavigate(SplashRoute.maintenance));
+      return;
+    }
+    final isFirst = await _firstLaunchDataSource.isFirstLaunch();
+    emit(SplashNavigate(isFirst ? SplashRoute.welcome : SplashRoute.home));
+  }
+
+  Future<void> _onStartSplash(
+    StartSplash event,
+    Emitter<SplashState> emit,
+  ) async {
+    if (_appConfigBloc.state is! AppConfigLoaded) {
+      _appConfigBloc.add(const LoadAppConfig());
+      await emit.forEach<AppConfigState>(
+        _appConfigBloc.stream
+            .where((s) => s is AppConfigLoaded || s is AppConfigError)
+            .take(1),
+        onData: (_) => const SplashLoading(),
+      );
+    }
+
+    final configState = _appConfigBloc.state;
+    if (configState is! AppConfigLoaded) {
+      emit(const SplashNavigate(SplashRoute.home));
+      return;
+    }
+
+    final config = configState.config;
+    final appVersion = _packageInfo.version;
+
+    if (compareVersions(appVersion, config.minSupportedVersion) < 0) {
+      emit(const SplashNavigate(SplashRoute.forceUpdate));
+      return;
+    }
+    if (compareVersions(appVersion, config.latestVersion) < 0) {
+      emit(const SplashNavigate(SplashRoute.optionalUpdate));
+      return;
+    }
+    if (config.isUnderMaintenance) {
+      emit(const SplashNavigate(SplashRoute.maintenance));
+      return;
+    }
+
+    final isFirst = await _firstLaunchDataSource.isFirstLaunch();
+    emit(SplashNavigate(isFirst ? SplashRoute.welcome : SplashRoute.home));
+  }
+}
diff --git a/lib/features/app_config/presentation/bloc/splash_event.dart b/lib/features/app_config/presentation/bloc/splash_event.dart
new file mode 100644
index 0000000..9d0eb40
--- /dev/null
+++ b/lib/features/app_config/presentation/bloc/splash_event.dart
@@ -0,0 +1,16 @@
+part of 'splash_bloc.dart';
+
+sealed class SplashEvent extends Equatable {
+  const SplashEvent();
+
+  @override
+  List<Object?> get props => [];
+}
+
+final class StartSplash extends SplashEvent {
+  const StartSplash();
+}
+
+final class DismissOptionalUpdate extends SplashEvent {
+  const DismissOptionalUpdate();
+}
diff --git a/lib/features/app_config/presentation/pages/splash_page.dart b/lib/features/app_config/presentation/pages/splash_page.dart
index 6e58381..8c418ad 100644
--- a/lib/features/app_config/presentation/pages/splash_page.dart
+++ b/lib/features/app_config/presentation/pages/splash_page.dart
@@ -1,9 +1,13 @@
+import 'dart:async' show unawaited;
+
 import 'package:flutter/material.dart';
 import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:go_router/go_router.dart';
 
+import '../../../../core/l10n/generated/app_localizations.dart';
 import '../../../../core/router/app_routes.dart';
 import '../../../../core/theme/theme_context.dart';
+import '../../../../core/widgets/hika_dialog.dart';
 import '../../../../core/widgets/hika_logo.dart';
 import '../bloc/splash_bloc.dart';
 
@@ -49,8 +53,22 @@ class _SplashPageState extends State<SplashPage> {
       case SplashRoute.maintenance:
         context.go(AppRoutes.maintenance);
       case SplashRoute.optionalUpdate:
-        // Task 07: show optional update dialog.
-        break;
+        unawaited(_showOptionalUpdateDialog(context));
+    }
+  }
+
+  Future<void> _showOptionalUpdateDialog(BuildContext context) async {
+    final l10n = AppLocalizations.of(context);
+    final confirmed = await showHikaDialog(
+      context,
+      title: l10n.optionalUpdateTitle,
+      message: l10n.optionalUpdateMessage,
+      actionLabel: l10n.optionalUpdateButton,
+      cancelLabel: l10n.optionalUpdateLater,
+    );
+    if (!context.mounted) return;
+    if (!confirmed) {
+      context.read<SplashBloc>().add(const DismissOptionalUpdate());
     }
   }
 }
diff --git a/test/app_test.dart b/test/app_test.dart
index 0f4e324..3f77f90 100644
--- a/test/app_test.dart
+++ b/test/app_test.dart
@@ -7,6 +7,7 @@ import 'package:hika_app/core/di/injection.dart';
 import 'package:hika_app/core/router/shell_page.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
+import 'package:hika_app/features/app_config/presentation/pages/splash_page.dart';
 import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
 import 'package:mocktail/mocktail.dart';
 
@@ -121,5 +122,18 @@ void main() {
         expect(scaler, const TextScaler.linear(1.3));
       },
     );
+
+    testWidgets(
+      'should navigate from splash to home when no gates and not first launch',
+      (tester) async {
+        // MockSplashBloc emits SplashNavigate(home) immediately via stream.
+        // SplashPage listener fires, navigates to ShellPage at home route.
+        await tester.pumpWidget(const App(flavor: Flavor.prod));
+        await tester.pumpAndSettle();
+
+        expect(find.byType(ShellPage), findsOneWidget);
+        expect(find.byType(SplashPage), findsNothing);
+      },
+    );
   });
 }
diff --git a/test/features/app_config/presentation/bloc/splash_bloc_test.dart b/test/features/app_config/presentation/bloc/splash_bloc_test.dart
new file mode 100644
index 0000000..8c0900a
--- /dev/null
+++ b/test/features/app_config/presentation/bloc/splash_bloc_test.dart
@@ -0,0 +1,146 @@
+import 'package:bloc_test/bloc_test.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/features/app_config/data/data_sources/first_launch_local_data_source.dart';
+import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
+import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
+import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
+import 'package:mocktail/mocktail.dart';
+import 'package:package_info_plus/package_info_plus.dart';
+
+class MockAppConfigBloc extends MockBloc<AppConfigEvent, AppConfigState>
+    implements AppConfigBloc {}
+
+class MockFirstLaunchLocalDataSource extends Mock
+    implements FirstLaunchLocalDataSource {}
+
+void main() {
+  late MockAppConfigBloc mockAppConfigBloc;
+  late MockFirstLaunchLocalDataSource mockFirstLaunchDataSource;
+
+  AppConfig makeConfig({
+    String min = '1.0.0',
+    String latest = '3.0.0',
+    bool maintenance = false,
+  }) =>
+      AppConfig(
+        minSupportedVersion: min,
+        latestVersion: latest,
+        isUnderMaintenance: maintenance,
+      );
+
+  PackageInfo makePackageInfo(String version) => PackageInfo(
+        appName: 'hika',
+        packageName: 'com.hika.app.dev',
+        version: version,
+        buildNumber: '1',
+      );
+
+  SplashBloc buildBloc(String version) => SplashBloc(
+        mockAppConfigBloc,
+        mockFirstLaunchDataSource,
+        makePackageInfo(version),
+      );
+
+  setUp(() {
+    mockAppConfigBloc = MockAppConfigBloc();
+    mockFirstLaunchDataSource = MockFirstLaunchLocalDataSource();
+    when(() => mockAppConfigBloc.state).thenReturn(
+      AppConfigLoaded(makeConfig()),
+    );
+    when(() => mockFirstLaunchDataSource.isFirstLaunch())
+        .thenAnswer((_) async => false);
+  });
+
+  group('SplashBloc', () {
+    test('initial state is SplashLoading', () {
+      expect(buildBloc('3.0.0').state, const SplashLoading());
+    });
+
+    group('StartSplash', () {
+      blocTest<SplashBloc, SplashState>(
+        'should navigate to forceUpdate when app version below min',
+        setUp: () => when(() => mockAppConfigBloc.state).thenReturn(
+          AppConfigLoaded(makeConfig()),
+        ),
+        build: () => buildBloc('0.9.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => [const SplashNavigate(SplashRoute.forceUpdate)],
+      );
+
+      blocTest<SplashBloc, SplashState>(
+        'should navigate to optionalUpdate when app version below latest but above min',
+        setUp: () => when(() => mockAppConfigBloc.state).thenReturn(
+          AppConfigLoaded(makeConfig()),
+        ),
+        build: () => buildBloc('2.0.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => [const SplashNavigate(SplashRoute.optionalUpdate)],
+      );
+
+      blocTest<SplashBloc, SplashState>(
+        'should navigate to maintenance when isUnderMaintenance is true',
+        setUp: () => when(() => mockAppConfigBloc.state).thenReturn(
+          AppConfigLoaded(makeConfig(maintenance: true)),
+        ),
+        build: () => buildBloc('3.0.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => [const SplashNavigate(SplashRoute.maintenance)],
+      );
+
+      blocTest<SplashBloc, SplashState>(
+        'should navigate to welcome when first launch',
+        setUp: () => when(() => mockFirstLaunchDataSource.isFirstLaunch())
+            .thenAnswer((_) async => true),
+        build: () => buildBloc('3.0.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => [const SplashNavigate(SplashRoute.welcome)],
+      );
+
+      blocTest<SplashBloc, SplashState>(
+        'should navigate to home when not first launch and no gates',
+        build: () => buildBloc('3.0.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => [const SplashNavigate(SplashRoute.home)],
+      );
+
+      blocTest<SplashBloc, SplashState>(
+        'should navigate to forceUpdate before checking maintenance',
+        setUp: () => when(() => mockAppConfigBloc.state).thenReturn(
+          AppConfigLoaded(makeConfig(maintenance: true)),
+        ),
+        build: () => buildBloc('0.9.0'),
+        act: (bloc) => bloc.add(const StartSplash()),
+        expect: () => [const SplashNavigate(SplashRoute.forceUpdate)],
+      );
+    });
+
+    group('DismissOptionalUpdate', () {
+      blocTest<SplashBloc, SplashState>(
+        'should navigate to home when no gates after optional update dismissed',
+        build: () => buildBloc('2.0.0'),
+        act: (bloc) => bloc.add(const DismissOptionalUpdate()),
+        expect: () => [const SplashNavigate(SplashRoute.home)],
+      );
+
+      blocTest<SplashBloc, SplashState>(
+        'should navigate to maintenance when dismissed and config has maintenance',
+        setUp: () => when(() => mockAppConfigBloc.state).thenReturn(
+          AppConfigLoaded(makeConfig(maintenance: true)),
+        ),
+        build: () => buildBloc('2.0.0'),
+        act: (bloc) => bloc.add(const DismissOptionalUpdate()),
+        expect: () => [const SplashNavigate(SplashRoute.maintenance)],
+      );
+
+      blocTest<SplashBloc, SplashState>(
+        'should navigate to welcome when dismissed and first launch',
+        setUp: () => when(
+          () => mockFirstLaunchDataSource.isFirstLaunch(),
+        ).thenAnswer((_) async => true),
+        build: () => buildBloc('2.0.0'),
+        act: (bloc) => bloc.add(const DismissOptionalUpdate()),
+        expect: () => [const SplashNavigate(SplashRoute.welcome)],
+      );
+    });
+  });
+}
diff --git a/test/features/app_config/presentation/pages/splash_page_test.dart b/test/features/app_config/presentation/pages/splash_page_test.dart
index a0a582b..13cca91 100644
--- a/test/features/app_config/presentation/pages/splash_page_test.dart
+++ b/test/features/app_config/presentation/pages/splash_page_test.dart
@@ -1,3 +1,5 @@
+import 'dart:async';
+
 import 'package:flutter/material.dart';
 import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:flutter_test/flutter_test.dart';
@@ -5,6 +7,7 @@ import 'package:go_router/go_router.dart';
 import 'package:hika_app/core/l10n/generated/app_localizations.dart';
 import 'package:hika_app/core/router/app_routes.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/widgets/hika_button.dart';
 import 'package:hika_app/core/widgets/hika_logo.dart';
 import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
 import 'package:hika_app/features/app_config/presentation/pages/splash_page.dart';
@@ -25,7 +28,24 @@ class _MockSplashBloc extends Mock implements SplashBloc {
   Future<void> close() async {}
 }
 
-GoRouter _buildRouter(_MockSplashBloc bloc) {
+class _MockStreamSplashBloc extends Mock implements SplashBloc {
+  _MockStreamSplashBloc() : _controller = StreamController<SplashState>.broadcast();
+
+  final StreamController<SplashState> _controller;
+
+  @override
+  SplashState get state => const SplashLoading();
+
+  @override
+  Stream<SplashState> get stream => _controller.stream;
+
+  void emitState(SplashState state) => _controller.add(state);
+
+  @override
+  Future<void> close() async => _controller.close();
+}
+
+GoRouter _buildRouter(SplashBloc bloc) {
   return GoRouter(
     initialLocation: AppRoutes.splash,
     routes: [
@@ -56,7 +76,7 @@ GoRouter _buildRouter(_MockSplashBloc bloc) {
   );
 }
 
-Future<GoRouter> _pump(WidgetTester tester, _MockSplashBloc bloc) async {
+Future<GoRouter> _pump(WidgetTester tester, SplashBloc bloc) async {
   final router = _buildRouter(bloc);
   addTearDown(router.dispose);
   await tester.pumpWidget(
@@ -73,6 +93,10 @@ Future<GoRouter> _pump(WidgetTester tester, _MockSplashBloc bloc) async {
 }
 
 void main() {
+  setUpAll(() {
+    registerFallbackValue(const DismissOptionalUpdate());
+  });
+
   group('SplashPage', () {
     testWidgets('should show HikaLogo when splash loads', (tester) async {
       final bloc = _MockSplashBloc(const SplashLoading());
@@ -103,5 +127,61 @@ void main() {
         AppRoutes.forceUpdate,
       );
     });
+
+    group('optional update dialog', () {
+      testWidgets('should show dialog when optional update available',
+          (tester) async {
+        final bloc = _MockStreamSplashBloc();
+        addTearDown(bloc.close);
+        await _pump(tester, bloc);
+
+        bloc.emitState(const SplashNavigate(SplashRoute.optionalUpdate));
+        await tester.pumpAndSettle();
+
+        expect(find.byType(Dialog), findsOneWidget);
+      });
+
+      testWidgets('should continue to home when dialog dismissed',
+          (tester) async {
+        final bloc = _MockStreamSplashBloc();
+        addTearDown(bloc.close);
+        when(() => bloc.add(const DismissOptionalUpdate())).thenAnswer((_) {
+          bloc.emitState(const SplashNavigate(SplashRoute.home));
+        });
+
+        final router = await _pump(tester, bloc);
+
+        bloc.emitState(const SplashNavigate(SplashRoute.optionalUpdate));
+        await tester.pumpAndSettle();
+
+        await tester.tap(find.byType(HikaButton).last);
+        await tester.pumpAndSettle();
+
+        verify(() => bloc.add(const DismissOptionalUpdate())).called(1);
+        expect(
+          router.routeInformationProvider.value.uri.path,
+          AppRoutes.home,
+        );
+      });
+
+      testWidgets('should dismiss dialog without navigating when confirmed',
+          (tester) async {
+        final bloc = _MockStreamSplashBloc();
+        addTearDown(bloc.close);
+        final router = await _pump(tester, bloc);
+
+        bloc.emitState(const SplashNavigate(SplashRoute.optionalUpdate));
+        await tester.pumpAndSettle();
+
+        await tester.tap(find.byType(HikaButton).first);
+        await tester.pumpAndSettle();
+
+        expect(find.byType(Dialog), findsNothing);
+        expect(
+          router.routeInformationProvider.value.uri.path,
+          AppRoutes.splash,
+        );
+      });
+    });
   });
 }
````
