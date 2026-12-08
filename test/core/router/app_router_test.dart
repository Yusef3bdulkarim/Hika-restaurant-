import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/config/flavor.dart';
import 'package:hika_app/core/dev/design_gallery/design_gallery_page.dart';
import 'package:hika_app/core/di/injection.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/launcher/url_launcher_service.dart';
import 'package:hika_app/core/router/app_router.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/router/not_found_page.dart';
import 'package:hika_app/core/router/placeholder_tab_page.dart';
import 'package:hika_app/core/router/shell_page.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/auth/presentation/bloc/signup_bloc.dart';
import 'package:hika_app/features/auth/presentation/pages/signup_page.dart';
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockConnectivityBloc extends Mock implements ConnectivityBloc {
  @override
  ConnectivityState get state => const ConnectivityInitial();

  @override
  Stream<ConnectivityState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

class _MockSignupBloc extends MockBloc<SignupEvent, SignupState>
    implements SignupBloc {
  _MockSignupBloc() {
    when(() => state).thenReturn(const SignupState());
  }
}

class _MockAppConfigBloc extends MockBloc<AppConfigEvent, AppConfigState>
    implements AppConfigBloc {
  _MockAppConfigBloc() {
    when(() => state).thenReturn(const AppConfigInitial());
  }
}

class _MockUrlLauncherService extends Mock implements UrlLauncherService {}

void main() {
  Future<GoRouter> pumpRouter(WidgetTester tester, Flavor flavor) async {
    final router = createRouter(
      flavor: flavor,
      overrideInitialLocation: AppRoutes.home,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ConnectivityBloc>(
            create: (_) => _MockConnectivityBloc(),
          ),
          BlocProvider<AppConfigBloc>(create: (_) => _MockAppConfigBloc()),
        ],
        child: MaterialApp.router(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: HikaTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  group('createRouter', () {
    testWidgets('should show home tab when navigating to /', (tester) async {
      await pumpRouter(tester, Flavor.prod);

      expect(find.byType(ShellPage), findsOneWidget);
      expect(find.byType(PlaceholderTabPage), findsOneWidget);
      expect(find.text('الرئيسية'), findsWidgets);
    });

    testWidgets('should show menu tab when navigating to /menu', (
      tester,
    ) async {
      final router = await pumpRouter(tester, Flavor.prod);

      router.go(AppRoutes.menu);
      await tester.pumpAndSettle();

      expect(find.text('القائمة'), findsWidgets);
    });

    testWidgets('should keep home state when switching to menu and back', (
      tester,
    ) async {
      final router = await pumpRouter(tester, Flavor.prod);

      router.go(AppRoutes.menu);
      await tester.pumpAndSettle();
      router.go(AppRoutes.home);
      await tester.pumpAndSettle();

      expect(find.text('الرئيسية'), findsWidgets);
    });

    testWidgets('should show dev gallery in dev flavor', (tester) async {
      final router = await pumpRouter(tester, Flavor.dev);

      router.go(AppRoutes.devGallery);
      await tester.pumpAndSettle();

      expect(find.byType(DesignGalleryPage), findsOneWidget);
    });

    testWidgets('should show not-found page when path is invalid', (
      tester,
    ) async {
      final router = await pumpRouter(tester, Flavor.prod);

      router.go('/nope');
      await tester.pumpAndSettle();

      expect(find.byType(NotFoundPage), findsOneWidget);
    });

    testWidgets(
      'should show not-found page when gallery path is opened in prod',
      (tester) async {
        final router = await pumpRouter(tester, Flavor.prod);

        router.go(AppRoutes.devGallery);
        await tester.pumpAndSettle();

        expect(find.byType(NotFoundPage), findsOneWidget);
        expect(find.byType(DesignGalleryPage), findsNothing);
      },
    );

    testWidgets('should show back button when page is pushed', (tester) async {
      final router = await pumpRouter(tester, Flavor.prod);

      unawaited(router.push('/detail'));
      await tester.pumpAndSettle();

      // HikaAppBar shows the back button when ModalRoute.canPop is true.
      expect(find.bySemanticsLabel('رجوع'), findsOneWidget);
    });

    testWidgets('should pop pushed page when back is tapped', (tester) async {
      final router = await pumpRouter(tester, Flavor.prod);

      unawaited(router.push('/detail'));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('رجوع'));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
      expect(find.bySemanticsLabel('رجوع'), findsNothing);
    });

    testWidgets('should show signup page when register is pushed', (
      tester,
    ) async {
      sl
        ..registerFactory<SignupBloc>(_MockSignupBloc.new)
        ..registerLazySingleton<UrlLauncherService>(
          _MockUrlLauncherService.new,
        );
      addTearDown(sl.reset);
      final router = await pumpRouter(tester, Flavor.prod);

      unawaited(router.push(AppRoutes.register));
      await tester.pumpAndSettle();

      expect(find.byType(SignupPage), findsOneWidget);
      expect(find.text('قريبا'), findsNothing);
    });

    testWidgets('should show coming soon page when login is pushed', (
      tester,
    ) async {
      final router = await pumpRouter(tester, Flavor.prod);

      unawaited(router.push(AppRoutes.login));
      await tester.pumpAndSettle();

      expect(find.text('تسجيل الدخول'), findsOneWidget);
      expect(find.text('قريبا'), findsOneWidget);
    });
  });
}
