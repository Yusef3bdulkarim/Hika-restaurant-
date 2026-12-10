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
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/auth/presentation/bloc/phone_bloc.dart';
import 'package:hika_app/features/auth/presentation/bloc/sign_in_bloc.dart';
import 'package:hika_app/features/auth/presentation/pages/auth_page.dart';
import 'package:hika_app/features/auth/presentation/pages/phone_page.dart';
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

class _MockSignInBloc extends MockBloc<SignInEvent, SignInState>
    implements SignInBloc {}

class _MockPhoneBloc extends MockBloc<PhoneEvent, PhoneState>
    implements PhoneBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

/// App-wide in the app (`App`); the auth and phone pages need it above them.
_MockAuthBloc _guestAuthBloc() {
  final bloc = _MockAuthBloc();
  whenListen(
    bloc,
    const Stream<AuthState>.empty(),
    initialState: const AuthGuest(),
  );
  return bloc;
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
          BlocProvider<AuthBloc>.value(value: _guestAuthBloc()),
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
  });

  group('createRouter auth', () {
    const general = 'سجل دخولك عشان تستمتع بكل مميزات هيكا';
    const orders = 'سجل دخولك عشان تتابع طلباتك';

    setUp(() {
      sl
        ..registerFactory<SignInBloc>(() {
          final bloc = _MockSignInBloc();
          whenListen(
            bloc,
            const Stream<SignInState>.empty(),
            initialState: const SignInIdle(),
          );
          return bloc;
        })
        ..registerLazySingleton<UrlLauncherService>(
          _MockUrlLauncherService.new,
        );
    });

    tearDown(() => sl.reset());

    testWidgets('should show the orders subtitle when the reason is orders', (
      tester,
    ) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(router.push('${AppRoutes.auth}?reason=orders'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AuthPage), findsOneWidget);
      expect(find.text(orders), findsOneWidget);
    });

    testWidgets('should show the general subtitle when the reason is unknown', (
      tester,
    ) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(router.push('${AppRoutes.auth}?reason=bad'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AuthPage), findsOneWidget);
      expect(find.text(general), findsOneWidget);
      expect(find.text(orders), findsNothing);
    });
  });

  group('createRouter phone', () {
    setUp(() {
      sl.registerFactory<PhoneBloc>(() {
        final bloc = _MockPhoneBloc();
        whenListen(
          bloc,
          const Stream<PhoneState>.empty(),
          initialState: const PhoneIdle(),
        );
        return bloc;
      });
    });

    tearDown(() => sl.reset());

    testWidgets('should show the phone page when /phone is pushed', (
      tester,
    ) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(router.push(AppRoutes.phone));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(PhonePage), findsOneWidget);
    });
  });
}
