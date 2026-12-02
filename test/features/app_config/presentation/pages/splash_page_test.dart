import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_logo.dart';
import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
import 'package:hika_app/features/app_config/presentation/pages/splash_page.dart';
import 'package:mocktail/mocktail.dart';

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
  _MockStreamSplashBloc() : _controller = StreamController<SplashState>.broadcast();

  final StreamController<SplashState> _controller;

  @override
  SplashState get state => const SplashLoading();

  @override
  Stream<SplashState> get stream => _controller.stream;

  void emitState(SplashState state) => _controller.add(state);

  @override
  Future<void> close() async => _controller.close();
}

GoRouter _buildRouter(SplashBloc bloc) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => BlocProvider<SplashBloc>.value(
          value: bloc,
          child: const SplashPage(),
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
    ],
  );
}

Future<GoRouter> _pump(WidgetTester tester, SplashBloc bloc) async {
  final router = _buildRouter(bloc);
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

void main() {
  setUpAll(() {
    registerFallbackValue(const DismissOptionalUpdate());
  });

  group('SplashPage', () {
    testWidgets('should show HikaLogo when splash loads', (tester) async {
      final bloc = _MockSplashBloc(const SplashLoading());
      await _pump(tester, bloc);

      expect(find.byType(HikaLogo), findsOneWidget);
    });

    testWidgets('should navigate to home when SplashBloc emits home',
        (tester) async {
      final bloc = _MockSplashBloc(const SplashNavigate(SplashRoute.home));
      final router = await _pump(tester, bloc);

      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.home,
      );
    });

    testWidgets('should navigate to forceUpdate when SplashBloc emits forceUpdate',
        (tester) async {
      final bloc =
          _MockSplashBloc(const SplashNavigate(SplashRoute.forceUpdate));
      final router = await _pump(tester, bloc);

      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.forceUpdate,
      );
    });

    group('optional update dialog', () {
      testWidgets('should show dialog when optional update available',
          (tester) async {
        final bloc = _MockStreamSplashBloc();
        addTearDown(bloc.close);
        await _pump(tester, bloc);

        bloc.emitState(const SplashNavigate(SplashRoute.optionalUpdate));
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget);
      });

      testWidgets('should continue to home when dialog dismissed',
          (tester) async {
        final bloc = _MockStreamSplashBloc();
        addTearDown(bloc.close);
        when(() => bloc.add(const DismissOptionalUpdate())).thenAnswer((_) {
          bloc.emitState(const SplashNavigate(SplashRoute.home));
        });

        final router = await _pump(tester, bloc);

        bloc.emitState(const SplashNavigate(SplashRoute.optionalUpdate));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(HikaButton).last);
        await tester.pumpAndSettle();

        verify(() => bloc.add(const DismissOptionalUpdate())).called(1);
        expect(
          router.routeInformationProvider.value.uri.path,
          AppRoutes.home,
        );
      });

      testWidgets('should dispatch DismissOptionalUpdate when confirmed',
          (tester) async {
        final bloc = _MockStreamSplashBloc();
        addTearDown(bloc.close);
        when(() => bloc.add(const DismissOptionalUpdate())).thenAnswer((_) {
          bloc.emitState(const SplashNavigate(SplashRoute.home));
        });

        final router = await _pump(tester, bloc);

        bloc.emitState(const SplashNavigate(SplashRoute.optionalUpdate));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(HikaButton).first);
        await tester.pumpAndSettle();

        verify(() => bloc.add(const DismissOptionalUpdate())).called(1);
        expect(
          router.routeInformationProvider.value.uri.path,
          AppRoutes.home,
        );
      });
    });
  });
}
