import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/app.dart';
import 'package:hika_app/core/config/flavor.dart';
import 'package:hika_app/core/di/injection.dart';
import 'package:hika_app/core/launcher/url_launcher_service.dart';
import 'package:hika_app/core/router/shell_page.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
import 'package:hika_app/features/app_config/presentation/pages/splash_page.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockAppConfigBloc extends Mock implements AppConfigBloc {
  @override
  AppConfigState get state => const AppConfigInitial();

  @override
  Stream<AppConfigState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

class _MockConnectivityBloc extends Mock implements ConnectivityBloc {
  @override
  ConnectivityState get state => const ConnectivityInitial();

  @override
  Stream<ConnectivityState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

class _MockAuthBloc extends Mock implements AuthBloc {
  @override
  AuthState get state => const AuthUnknown();

  @override
  Stream<AuthState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

class _MockUrlLauncherService extends Mock implements UrlLauncherService {}

class _MockSplashBloc extends Mock implements SplashBloc {
  @override
  SplashState get state => const SplashNavigate(SplashRoute.home);

  @override
  Stream<SplashState> get stream =>
      Stream.value(const SplashNavigate(SplashRoute.home));

  @override
  Future<void> close() async {}
}

void main() {
  group('App', () {
    late _MockConnectivityBloc mockConnectivityBloc;
    late _MockAuthBloc mockAuthBloc;

    setUp(() {
      mockConnectivityBloc = _MockConnectivityBloc();
      mockAuthBloc = _MockAuthBloc();
      sl
        ..registerLazySingleton<AuthBloc>(() => mockAuthBloc)
        ..registerLazySingleton<AppConfigBloc>(_MockAppConfigBloc.new)
        ..registerLazySingleton<ConnectivityBloc>(() => mockConnectivityBloc)
        ..registerFactory<SplashBloc>(_MockSplashBloc.new)
        ..registerLazySingleton<UrlLauncherService>(
          _MockUrlLauncherService.new,
        );
    });

    tearDown(() => sl.reset());

    testWidgets('should start on shell page when app starts', (tester) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      expect(find.byType(ShellPage), findsOneWidget);
    });

    testWidgets('should show home tab on start', (tester) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      expect(find.text('الرئيسية'), findsWidgets);
    });

    testWidgets('should lay out right-to-left when app starts', (tester) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(Scaffold).first);
      expect(Directionality.of(context), TextDirection.rtl);
    });

    testWidgets(
      'should provide AppConfigBloc and ConnectivityBloc when app starts',
      (tester) async {
        await tester.pumpWidget(const App(flavor: Flavor.prod));
        await tester.pumpAndSettle();

        final context = tester.element(find.byType(ShellPage));
        expect(context.read<AppConfigBloc>(), isA<AppConfigBloc>());
        expect(context.read<ConnectivityBloc>(), isA<ConnectivityBloc>());
      },
    );

    testWidgets(
      'should dispatch StartListening to ConnectivityBloc on start',
      (tester) async {
        await tester.pumpWidget(const App(flavor: Flavor.prod));
        await tester.pumpAndSettle();

        verify(() => mockConnectivityBloc.add(const StartListening()))
            .called(1);
      },
    );

    testWidgets('should provide AuthBloc when app starts', (tester) async {
      await tester.pumpWidget(const App(flavor: Flavor.prod));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(ShellPage));
      expect(context.read<AuthBloc>(), isA<AuthBloc>());
    });

    testWidgets(
      'should dispatch AuthStarted to AuthBloc on start',
      (tester) async {
        await tester.pumpWidget(const App(flavor: Flavor.prod));
        await tester.pumpAndSettle();

        verify(() => mockAuthBloc.add(const AuthStarted())).called(1);
      },
    );

    testWidgets(
      'should clamp text scale to 1.3 when system scale is 2.0',
      (tester) async {
        await tester.pumpWidget(
          const MediaQuery(
            data: MediaQueryData(
              textScaler: TextScaler.linear(2.0),
            ),
            child: App(flavor: Flavor.prod),
          ),
        );
        await tester.pumpAndSettle();

        final context = tester.element(find.byType(Scaffold).first);
        final scaler = MediaQuery.textScalerOf(context);
        expect(scaler, const TextScaler.linear(1.3));
      },
    );

    testWidgets(
      'should navigate from splash to home when no gates and not first launch',
      (tester) async {
        // MockSplashBloc emits SplashNavigate(home) immediately via stream.
        // SplashPage listener fires, navigates to ShellPage at home route.
        await tester.pumpWidget(const App(flavor: Flavor.prod));
        await tester.pumpAndSettle();

        expect(find.byType(ShellPage), findsOneWidget);
        expect(find.byType(SplashPage), findsNothing);
      },
    );
  });
}
