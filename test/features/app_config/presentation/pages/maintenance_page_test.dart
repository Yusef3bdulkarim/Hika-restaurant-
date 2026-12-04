import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/launcher/url_launcher_service.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_system_bars.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/app_config/presentation/pages/maintenance_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/system_bars.dart';

class _MockAppConfigBloc extends Mock implements AppConfigBloc {
  _MockAppConfigBloc(this._state);

  final AppConfigState _state;

  @override
  AppConfigState get state => _state;

  @override
  Stream<AppConfigState> get stream => Stream.value(_state);

  @override
  Future<void> close() async {}
}

class _MockUrlLauncherService extends Mock implements UrlLauncherService {}

const _phone = '+201000000000';
const _title = 'نعمل على تحسين التطبيق';
const _call = 'الاتصال بالمطعم';
const _callFailed = 'تعذر فتح الاتصال';

AppConfigLoaded _loaded({
  String? maintenanceMessage,
  DateTime? maintenanceReturnTime,
  String? restaurantPhone = _phone,
}) {
  return AppConfigLoaded(
    AppConfig(
      minSupportedVersion: '1.0.0',
      latestVersion: '1.0.0',
      isUnderMaintenance: true,
      maintenanceMessage: maintenanceMessage,
      maintenanceReturnTime: maintenanceReturnTime,
      restaurantPhone: restaurantPhone,
    ),
  );
}

Future<GoRouter> _pump(
  WidgetTester tester, {
  required UrlLauncherService launcher,
  AppConfigState? state,
}) async {
  final bloc = _MockAppConfigBloc(state ?? _loaded());
  final router = GoRouter(
    initialLocation: AppRoutes.maintenance,
    routes: [
      GoRoute(
        path: AppRoutes.maintenance,
        builder: (context, _) => BlocProvider<AppConfigBloc>.value(
          value: bloc,
          child: MaintenancePage(launcher: launcher),
        ),
      ),
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, _) => const Scaffold(key: Key('splash')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: HikaTheme.light(),
      routerConfig: router,
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void _stubDial(_MockUrlLauncherService launcher, ApiResult<void> result) {
  when(() => launcher.dial(any())).thenAnswer((_) async => result);
}

void main() {
  late _MockUrlLauncherService launcher;

  setUp(() => launcher = _MockUrlLauncherService());

  group('MaintenancePage', () {
    testWidgets('should show design copy when shown', (tester) async {
      await _pump(tester, launcher: launcher);

      expect(find.text(_title), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
      expect(find.text(_call), findsOneWidget);
    });

    testWidgets('should show admin message when available', (tester) async {
      await _pump(
        tester,
        launcher: launcher,
        state: _loaded(maintenanceMessage: 'نحدث نظام الطلبات'),
      );

      expect(find.text('نحدث نظام الطلبات'), findsOneWidget);
    });

    testWidgets('should navigate to splash when retry is tapped', (
      tester,
    ) async {
      final router = await _pump(tester, launcher: launcher);

      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.splash);
    });

    testWidgets('should show formatted return time when available', (
      tester,
    ) async {
      await _pump(
        tester,
        launcher: launcher,
        state: _loaded(maintenanceReturnTime: DateTime(2026, 12, 1, 21, 30)),
      );

      expect(find.text('موعد العودة حوالي 9:30 م'), findsOneWidget);
    });

    testWidgets('should hide return time when null', (tester) async {
      await _pump(tester, launcher: launcher);

      expect(find.textContaining('موعد العودة'), findsNothing);
    });

    testWidgets('should dial restaurant phone when call is tapped', (
      tester,
    ) async {
      _stubDial(launcher, const ApiSuccess(null));
      await _pump(tester, launcher: launcher);

      await tester.tap(find.text(_call));
      await tester.pumpAndSettle();

      verify(() => launcher.dial(_phone)).called(1);
      expect(find.text(_callFailed), findsNothing);
    });

    testWidgets('should show snackbar when dialer cannot be opened', (
      tester,
    ) async {
      _stubDial(launcher, const ApiFailure(LaunchFailure()));
      await _pump(tester, launcher: launcher);

      await tester.tap(find.text(_call));
      await tester.pumpAndSettle();

      expect(find.text(_callFailed), findsOneWidget);
    });

    testWidgets('should hide call button when phone is null', (tester) async {
      await _pump(
        tester,
        launcher: launcher,
        state: _loaded(restaurantPhone: null),
      );

      expect(find.text(_call), findsNothing);
    });

    testWidgets('should hide call button when config is not loaded', (
      tester,
    ) async {
      await _pump(tester, launcher: launcher, state: const AppConfigLoading());

      expect(find.text(_title), findsOneWidget);
      expect(find.text(_call), findsNothing);
    });

    testWidgets('should ask for dark status bar icons when shown', (
      tester,
    ) async {
      await _pump(tester, launcher: launcher);

      expect(systemBarStyle(tester), HikaSystemBars.onLight);
    });

    testWidgets('should not overflow when narrow with large font', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _pump(
        tester,
        launcher: launcher,
        state: _loaded(
          maintenanceMessage: 'نحدث نظام الطلبات لتجربة أسرع',
          maintenanceReturnTime: DateTime(2026, 12, 1, 21, 30),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
