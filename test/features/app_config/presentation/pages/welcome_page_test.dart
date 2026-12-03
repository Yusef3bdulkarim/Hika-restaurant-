import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_system_bars.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_logo.dart';
import 'package:hika_app/features/app_config/presentation/bloc/welcome_bloc.dart';
import 'package:hika_app/features/app_config/presentation/pages/welcome_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/system_bars.dart';

class _MockWelcomeBloc extends Mock implements WelcomeBloc {
  _MockWelcomeBloc(this._state);

  final WelcomeState _state;

  @override
  WelcomeState get state => _state;

  @override
  Stream<WelcomeState> get stream => Stream.value(_state);

  @override
  Future<void> close() async {}
}

const _headline = 'ساخن\nسريع\nهيكا';
const _createAccount = 'إنشاء حساب';
const _login = 'تسجيل الدخول';
const _guest = 'المتابعة دون حساب';

GoRouter _buildRouter(_MockWelcomeBloc bloc) {
  return GoRouter(
    initialLocation: AppRoutes.welcome,
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => BlocProvider<WelcomeBloc>.value(
          value: bloc,
          child: const WelcomePage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const Scaffold(key: Key('home')),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const Scaffold(key: Key('register')),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const Scaffold(key: Key('login')),
      ),
    ],
  );
}

Future<GoRouter> _pump(
  WidgetTester tester,
  _MockWelcomeBloc bloc, {
  double textScale = 1,
}) async {
  final router = _buildRouter(bloc);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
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
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  setUpAll(() {
    registerFallbackValue(const StartApp());
  });

  group('WelcomePage', () {
    testWidgets('should show logo headline line and three buttons', (
      tester,
    ) async {
      await _pump(tester, _MockWelcomeBloc(const WelcomeInitial()));

      expect(find.byType(HikaLogoBadge), findsOneWidget);
      expect(find.text(_headline), findsOneWidget);
      expect(
        find.text('بيتزا وفطير حتى باب البيت ونقاط مع كل طلب'),
        findsOneWidget,
      );
      expect(find.text(_createAccount), findsOneWidget);
      expect(find.text(_login), findsOneWidget);
      expect(find.text(_guest), findsOneWidget);
    });

    testWidgets('should mark headline as a header for screen readers', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, _MockWelcomeBloc(const WelcomeInitial()));

      expect(
        tester.getSemantics(find.text(_headline)),
        matchesSemantics(label: _headline, isHeader: true),
      );
      handle.dispose();
    });

    testWidgets('should ask for dark status bar icons when shown', (
      tester,
    ) async {
      await _pump(tester, _MockWelcomeBloc(const WelcomeInitial()));

      expect(systemBarStyle(tester), HikaSystemBars.onLight);
    });

    testWidgets('should navigate to home when WelcomeBloc emits home', (
      tester,
    ) async {
      final bloc = _MockWelcomeBloc(const WelcomeNavigateHome());
      final router = await _pump(tester, bloc);

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
    });

    testWidgets('should mark first launch done when guest is tapped', (
      tester,
    ) async {
      final bloc = _MockWelcomeBloc(const WelcomeInitial());
      when(() => bloc.add(any())).thenReturn(null);
      await _pump(tester, bloc);

      await tester.tap(find.text(_guest));
      await tester.pump();

      verify(() => bloc.add(const StartApp())).called(1);
    });

    testWidgets('should push register page when create account is tapped', (
      tester,
    ) async {
      final bloc = _MockWelcomeBloc(const WelcomeInitial());
      await _pump(tester, bloc);

      await tester.tap(find.text(_createAccount));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('register')), findsOneWidget);
      verifyNever(() => bloc.add(any()));
    });

    testWidgets('should push login page when login is tapped', (tester) async {
      final bloc = _MockWelcomeBloc(const WelcomeInitial());
      await _pump(tester, bloc);

      await tester.tap(find.text(_login));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('login')), findsOneWidget);
      verifyNever(() => bloc.add(any()));
    });

    for (final width in [360.0, 430.0]) {
      testWidgets(
        'should not overflow and reach guest button at $width px and 130 % font',
        (tester) async {
          tester.view.physicalSize = Size(width, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          final bloc = _MockWelcomeBloc(const WelcomeInitial());
          when(() => bloc.add(any())).thenReturn(null);
          await _pump(tester, bloc, textScale: 1.3);

          await tester.ensureVisible(find.text(_guest));
          await tester.pumpAndSettle();
          await tester.tap(find.text(_guest));
          await tester.pump();

          expect(tester.takeException(), isNull);
          verify(() => bloc.add(const StartApp())).called(1);
        },
      );
    }
  });
}
