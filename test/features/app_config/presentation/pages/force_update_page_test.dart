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
import 'package:hika_app/features/app_config/presentation/pages/force_update_page.dart';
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

const _androidUrl =
    'https://play.google.com/store/apps/details?id=com.hika.app';
const _iosUrl = 'https://apps.apple.com/app/id1';

const _loaded = AppConfigLoaded(
  AppConfig(
    minSupportedVersion: '2.0.0',
    latestVersion: '2.0.0',
    isUnderMaintenance: false,
    androidStoreUrl: _androidUrl,
    iosStoreUrl: _iosUrl,
  ),
);

Future<void> _pump(
  WidgetTester tester, {
  required UrlLauncherService launcher,
  AppConfigState state = _loaded,
}) async {
  final router = GoRouter(
    initialLocation: AppRoutes.forceUpdate,
    routes: [
      GoRoute(
        path: AppRoutes.forceUpdate,
        builder: (context, _) => BlocProvider<AppConfigBloc>.value(
          value: _MockAppConfigBloc(state),
          child: ForceUpdatePage(launcher: launcher),
        ),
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
}

void _stubOpenStore(_MockUrlLauncherService launcher, ApiResult<void> result) {
  when(
    () => launcher.openStore(
      androidUrl: any(named: 'androidUrl'),
      iosUrl: any(named: 'iosUrl'),
    ),
  ).thenAnswer((_) async => result);
}

void main() {
  late _MockUrlLauncherService launcher;

  setUp(() {
    launcher = _MockUrlLauncherService();
  });

  group('ForceUpdatePage', () {
    testWidgets('should show design copy when shown', (tester) async {
      await _pump(tester, launcher: launcher);

      expect(find.text('إصدار جديد من هيكا'), findsOneWidget);
      expect(
        find.text('هذا الإصدار لم يعد مدعوما ويستغرق التحديث دقيقة واحدة'),
        findsOneWidget,
      );
      expect(find.text('تحديث التطبيق'), findsOneWidget);
    });

    testWidgets('should open store with config links when update is tapped', (
      tester,
    ) async {
      _stubOpenStore(launcher, const ApiSuccess(null));
      await _pump(tester, launcher: launcher);

      await tester.tap(find.text('تحديث التطبيق'));
      await tester.pumpAndSettle();

      verify(() => launcher.openStore(androidUrl: _androidUrl, iosUrl: _iosUrl))
          .called(1);
      expect(find.text('تعذر فتح المتجر'), findsNothing);
    });

    testWidgets('should show snackbar when store cannot be opened', (
      tester,
    ) async {
      _stubOpenStore(launcher, const ApiFailure(LaunchFailure()));
      await _pump(tester, launcher: launcher);

      await tester.tap(find.text('تحديث التطبيق'));
      await tester.pumpAndSettle();

      expect(find.text('تعذر فتح المتجر'), findsOneWidget);
    });

    testWidgets('should pass no links when config is not loaded', (
      tester,
    ) async {
      _stubOpenStore(launcher, const ApiFailure(LaunchFailure()));
      await _pump(tester, launcher: launcher, state: const AppConfigLoading());

      await tester.tap(find.text('تحديث التطبيق'));
      await tester.pumpAndSettle();

      verify(() => launcher.openStore(androidUrl: null, iosUrl: null))
          .called(1);
      expect(find.text('تعذر فتح المتجر'), findsOneWidget);
    });

    testWidgets('should not have back navigation', (tester) async {
      await _pump(tester, launcher: launcher);

      final popScope = tester.widget<PopScope>(find.byType(PopScope));
      expect(popScope.canPop, isFalse);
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

      await _pump(tester, launcher: launcher);

      expect(tester.takeException(), isNull);
    });
  });
}
