import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_system_bars.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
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
    ],
  );
}

Future<GoRouter> _pump(WidgetTester tester, _MockWelcomeBloc bloc) async {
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
    registerFallbackValue(const StartApp());
  });

  group('WelcomePage', () {
    testWidgets('should show branding text and start button', (tester) async {
      final bloc = _MockWelcomeBloc(const WelcomeInitial());
      await _pump(tester, bloc);

      expect(find.byType(HikaLogo), findsOneWidget);
      expect(find.byType(HikaButton), findsOneWidget);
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

    testWidgets('should mark first launch done when start tapped', (
      tester,
    ) async {
      final bloc = _MockWelcomeBloc(const WelcomeInitial());
      when(() => bloc.add(any())).thenReturn(null);
      await _pump(tester, bloc);

      await tester.tap(find.byType(HikaButton));
      await tester.pump();

      verify(() => bloc.add(const StartApp())).called(1);
    });
  });
}
