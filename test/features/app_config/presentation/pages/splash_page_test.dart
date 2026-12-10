import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/launcher/url_launcher_service.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_system_bars.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_illustration.dart';
import 'package:hika_app/core/widgets/hika_logo.dart';
import 'package:hika_app/core/widgets/hika_spinner.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
import 'package:hika_app/features/app_config/presentation/pages/splash_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/system_bars.dart';

class _MockSplashBloc extends Mock implements SplashBloc {
  _MockSplashBloc(this._state);

  final SplashState _state;

  @override
  SplashState get state => _state;

  @override
  Stream<SplashState> get stream => Stream.value(_state);

  @override
  Future<void> close() async {}
}

class _MockStreamSplashBloc extends Mock implements SplashBloc {
  _MockStreamSplashBloc()
    : _controller = StreamController<SplashState>.broadcast();

  final StreamController<SplashState> _controller;

  @override
  SplashState get state => const SplashLoading();

  @override
  Stream<SplashState> get stream => _controller.stream;

  void emitState(SplashState state) => _controller.add(state);

  @override
  Future<void> close() async => _controller.close();
}

class _MockAppConfigBloc extends Mock implements AppConfigBloc {
  @override
  AppConfigState get state => _loaded;

  @override
  Stream<AppConfigState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

class _MockUrlLauncherService extends Mock implements UrlLauncherService {}

const _androidUrl =
    'https://play.google.com/store/apps/details?id=com.hika.app';
const _iosUrl = 'https://apps.apple.com/app/id1';

const _loaded = AppConfigLoaded(
  AppConfig(
    minSupportedVersion: '1.0.0',
    latestVersion: '2.0.0',
    isUnderMaintenance: false,
    androidStoreUrl: _androidUrl,
    iosStoreUrl: _iosUrl,
  ),
);

void _stubOpenStore(_MockUrlLauncherService launcher, ApiResult<void> result) {
  when(
    () => launcher.openStore(
      androidUrl: any(named: 'androidUrl'),
      iosUrl: any(named: 'iosUrl'),
    ),
  ).thenAnswer((_) async => result);
}

GoRouter _buildRouter(SplashBloc bloc, UrlLauncherService launcher) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => BlocProvider<SplashBloc>.value(
          value: bloc,
          child: SplashPage(launcher: launcher),
        ),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const Scaffold(key: Key('home')),
      ),
      GoRoute(
        path: AppRoutes.forceUpdate,
        builder: (context, state) => const Scaffold(key: Key('forceUpdate')),
      ),
      GoRoute(
        path: AppRoutes.maintenance,
        builder: (context, state) => const Scaffold(key: Key('maintenance')),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const Scaffold(key: Key('welcome')),
      ),
      GoRoute(
        path: AppRoutes.phone,
        builder: (context, state) => const Scaffold(key: Key('phone')),
      ),
    ],
  );
}

/// [settle] is false for the slow state: its spinner never settles.
Future<GoRouter> _pump(
  WidgetTester tester,
  SplashBloc bloc, {
  bool settle = true,
  double textScale = 1,
  UrlLauncherService? launcher,
}) async {
  final router = _buildRouter(bloc, launcher ?? _MockUrlLauncherService());
  addTearDown(router.dispose);
  // Above the router like in `App`: the sheet route reads it.
  await tester.pumpWidget(
    BlocProvider<AppConfigBloc>.value(
      value: _MockAppConfigBloc(),
      child: MaterialApp.router(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: HikaTheme.light(),
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return router;
}

Color? _scaffoldColor(WidgetTester tester) =>
    tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor;

void main() {
  setUpAll(() {
    registerFallbackValue(const DismissOptionalUpdate());
  });

  group('SplashPage', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));

    testWidgets('should show HikaLogo when splash loads', (tester) async {
      final bloc = _MockSplashBloc(const SplashLoading());
      await _pump(tester, bloc);

      expect(find.byType(HikaLogo), findsOneWidget);
    });

    group('brand look', () {
      testWidgets('should show white logo 148 on primary when loading', (
        tester,
      ) async {
        await _pump(tester, _MockSplashBloc(const SplashLoading()));

        final logo = tester.widget<HikaLogo>(find.byType(HikaLogo));
        expect(_scaffoldColor(tester), HikaColors.light.primary);
        expect(logo.width, 148);
        expect(logo.color, HikaColors.light.onPrimary);
        expect(logo.semanticLabel, l10n.appTitle);
      });

      testWidgets(
        'should center the logo on the screen when brand look is shown',
        (tester) async {
          await _pump(tester, _MockSplashBloc(const SplashLoading()));

          final screenCenter = tester.getCenter(find.byType(Scaffold));
          expect(tester.getCenter(find.byType(HikaLogo)), screenCenter);
        },
      );

      testWidgets('should hide slow line when loading is not slow', (
        tester,
      ) async {
        await _pump(tester, _MockSplashBloc(const SplashLoading()));

        expect(find.text(l10n.splashSlow), findsNothing);
        expect(find.byType(HikaSpinner), findsNothing);
      });

      testWidgets('should show spinner and slow line when loading is slow', (
        tester,
      ) async {
        await _pump(
          tester,
          _MockSplashBloc(const SplashLoading(isSlow: true)),
          settle: false,
        );

        expect(find.text(l10n.splashSlow), findsOneWidget);
        expect(find.byType(HikaSpinner), findsOneWidget);
      });

      testWidgets('should ask for light status bar icons when loading', (
        tester,
      ) async {
        await _pump(tester, _MockSplashBloc(const SplashLoading()));

        expect(systemBarStyle(tester), HikaSystemBars.onPrimary);
      });
    });

    group('problem states', () {
      testWidgets('should show offline copy on background when offline', (
        tester,
      ) async {
        await _pump(
          tester,
          _MockSplashBloc(const SplashProblem(SplashProblemKind.offline)),
        );

        final illustration = tester.widget<HikaIllustration>(
          find.byType(HikaIllustration),
        );
        expect(_scaffoldColor(tester), HikaColors.light.background);
        expect(find.byType(HikaLogoBadge), findsOneWidget);
        expect(illustration.illustration, HikaIllustrations.offline);
        expect(find.text(l10n.offlineTitle), findsOneWidget);
        expect(find.text(l10n.splashOfflineMessage), findsOneWidget);
        expect(find.text(l10n.retry), findsOneWidget);
      });

      testWidgets('should show error copy when problem is error', (
        tester,
      ) async {
        await _pump(
          tester,
          _MockSplashBloc(const SplashProblem(SplashProblemKind.error)),
        );

        final illustration = tester.widget<HikaIllustration>(
          find.byType(HikaIllustration),
        );
        expect(illustration.illustration, HikaIllustrations.serverError);
        expect(find.text(l10n.splashErrorTitle), findsOneWidget);
        expect(find.text(l10n.errorScreenMessage), findsOneWidget);
        expect(find.text(l10n.retry), findsOneWidget);
      });

      testWidgets('should add RetrySplash when retry is tapped', (
        tester,
      ) async {
        final bloc = _MockSplashBloc(
          const SplashProblem(SplashProblemKind.offline),
        );
        await _pump(tester, bloc);

        await tester.tap(find.text(l10n.retry));
        await tester.pump();

        verify(() => bloc.add(const RetrySplash())).called(1);
      });

      testWidgets('should ask for dark status bar icons when problem shows', (
        tester,
      ) async {
        await _pump(
          tester,
          _MockSplashBloc(const SplashProblem(SplashProblemKind.offline)),
        );

        expect(systemBarStyle(tester), HikaSystemBars.onLight);
      });
    });

    group('layout', () {
      const states = <String, SplashState>{
        'slow': SplashLoading(isSlow: true),
        'offline': SplashProblem(SplashProblemKind.offline),
        'error': SplashProblem(SplashProblemKind.error),
      };
      for (final width in [360.0, 430.0]) {
        for (final MapEntry(key: name, value: state) in states.entries) {
          testWidgets(
            'should not overflow when $name at $width px and 130 % font',
            (tester) async {
              tester.view.physicalSize = Size(width, 640);
              tester.view.devicePixelRatio = 1;
              addTearDown(tester.view.reset);

              await _pump(
                tester,
                _MockSplashBloc(state),
                settle: false,
                textScale: 1.3,
              );

              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    });

    testWidgets('should navigate to home when SplashBloc emits home', (
      tester,
    ) async {
      final bloc = _MockSplashBloc(const SplashNavigate(SplashRoute.home));
      final router = await _pump(tester, bloc);

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
    });

    testWidgets('should navigate to phone when SplashBloc emits phone', (
      tester,
    ) async {
      final bloc = _MockSplashBloc(const SplashNavigate(SplashRoute.phone));
      final router = await _pump(tester, bloc);

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.phone);
    });

    testWidgets(
      'should navigate to forceUpdate when SplashBloc emits forceUpdate',
      (tester) async {
        final bloc = _MockSplashBloc(
          const SplashNavigate(SplashRoute.forceUpdate),
        );
        final router = await _pump(tester, bloc);

        expect(
          router.routeInformationProvider.value.uri.path,
          AppRoutes.forceUpdate,
        );
      },
    );

    group('optional update sheet', () {
      late _MockUrlLauncherService launcher;

      setUp(() {
        launcher = _MockUrlLauncherService();
      });

      /// Pumps the splash, opens the sheet, and makes a dismiss go home.
      Future<(_MockStreamSplashBloc, GoRouter)> openSheet(
        WidgetTester tester, {
        double textScale = 1,
      }) async {
        final bloc = _MockStreamSplashBloc();
        addTearDown(bloc.close);
        when(() => bloc.add(const DismissOptionalUpdate())).thenAnswer((_) {
          bloc.emitState(const SplashNavigate(SplashRoute.home));
        });
        final router = await _pump(
          tester,
          bloc,
          launcher: launcher,
          textScale: textScale,
        );
        bloc.emitState(const SplashNavigate(SplashRoute.optionalUpdate));
        await tester.pumpAndSettle();
        return (bloc, router);
      }

      testWidgets('should show sheet copy when optional update is available', (
        tester,
      ) async {
        await openSheet(tester);

        final illustration = tester.widget<HikaIllustration>(
          find.byType(HikaIllustration),
        );
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(illustration.illustration, HikaIllustrations.appUpdate);
        expect(illustration.size, HikaIllustrationSize.sheet);
        expect(find.text(l10n.optionalUpdateTitle), findsOneWidget);
        expect(find.text(l10n.optionalUpdateMessage), findsOneWidget);
        expect(find.text(l10n.optionalUpdateButton), findsOneWidget);
        expect(find.text(l10n.optionalUpdateLater), findsOneWidget);
        expect(find.text(l10n.storeOpenFailed), findsNothing);
      });

      testWidgets('should continue to home when later is tapped', (
        tester,
      ) async {
        final (bloc, router) = await openSheet(tester);

        await tester.tap(find.text(l10n.optionalUpdateLater));
        await tester.pumpAndSettle();

        verify(() => bloc.add(const DismissOptionalUpdate())).called(1);
        expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
      });

      testWidgets('should continue to home when back is pressed', (
        tester,
      ) async {
        final (bloc, router) = await openSheet(tester);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        verify(() => bloc.add(const DismissOptionalUpdate())).called(1);
        expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
      });

      testWidgets(
        'should open store with config links and keep sheet open when update is tapped',
        (tester) async {
          _stubOpenStore(launcher, const ApiSuccess(null));
          final (bloc, _) = await openSheet(tester);

          await tester.tap(find.text(l10n.optionalUpdateButton));
          await tester.pumpAndSettle();

          verify(
            () => launcher.openStore(androidUrl: _androidUrl, iosUrl: _iosUrl),
          ).called(1);
          verifyNever(() => bloc.add(const DismissOptionalUpdate()));
          expect(find.byType(BottomSheet), findsOneWidget);
          expect(find.text(l10n.storeOpenFailed), findsNothing);
        },
      );

      testWidgets('should show store error line when store cannot open', (
        tester,
      ) async {
        _stubOpenStore(launcher, const ApiFailure(LaunchFailure()));
        await openSheet(tester);

        await tester.tap(find.text(l10n.optionalUpdateButton));
        await tester.pumpAndSettle();

        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.text(l10n.storeOpenFailed), findsOneWidget);
      });

      testWidgets(
        'should not overflow when sheet shows with error at 360 px and 130 % font',
        (tester) async {
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          _stubOpenStore(launcher, const ApiFailure(LaunchFailure()));
          await openSheet(tester, textScale: 1.3);

          await tester.tap(find.text(l10n.optionalUpdateButton));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
        },
      );
    });
  });
}
