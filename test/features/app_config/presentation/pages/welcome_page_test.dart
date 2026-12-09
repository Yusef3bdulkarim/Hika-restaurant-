import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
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

const _hot = 'ساخن';
const _fast = 'سريع';
const _hika = 'هيكا';
const _headlineLabel = 'ساخن سريع هيكا';
const _line = 'بيتزا وفطير حتى باب البيت ونقاط مع كل طلب';
const _createAccount = 'إنشاء حساب';
const _login = 'تسجيل الدخول';
const _guest = 'يلا نطلب';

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

void _setScreen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(() {
    registerFallbackValue(const StartApp());
  });

  group('WelcomePage', () {
    testWidgets('should show logo headline line and only the guest button', (
      tester,
    ) async {
      await _pump(tester, _MockWelcomeBloc(const WelcomeInitial()));

      expect(find.byType(HikaLogoBadge), findsOneWidget);
      expect(find.text(_hot), findsOneWidget);
      expect(find.text(_fast), findsOneWidget);
      expect(find.text(_hika), findsOneWidget);
      expect(find.text(_line), findsOneWidget);
      expect(find.text(_guest), findsOneWidget);
      expect(find.text(_createAccount), findsNothing);
      expect(find.text(_login), findsNothing);
    });

    testWidgets('should paint the page primary when shown', (tester) async {
      await _pump(tester, _MockWelcomeBloc(const WelcomeInitial()));

      final scaffold = tester.widget<Scaffold>(
        find.descendant(
          of: find.byType(WelcomePage),
          matching: find.byType(Scaffold),
        ),
      );
      expect(scaffold.backgroundColor, HikaColors.light.primary);
    });

    testWidgets('should ask for light status bar icons when shown', (
      tester,
    ) async {
      await _pump(tester, _MockWelcomeBloc(const WelcomeInitial()));

      expect(systemBarStyle(tester), HikaSystemBars.onPrimary);
    });

    testWidgets('should read the headline once as one header', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, _MockWelcomeBloc(const WelcomeInitial()));

      expect(
        tester.getSemantics(find.bySemanticsLabel(_headlineLabel)),
        matchesSemantics(label: _headlineLabel, isHeader: true),
      );
      expect(find.bySemanticsLabel(_hot), findsNothing);
      expect(find.bySemanticsLabel(_fast), findsNothing);
      expect(find.bySemanticsLabel(_hika), findsNothing);
      handle.dispose();
    });

    testWidgets('should keep the headline size when the font is 130 %', (
      tester,
    ) async {
      await _pump(tester, _MockWelcomeBloc(const WelcomeInitial()));
      final normal = [
        for (final word in [_hot, _fast, _hika])
          tester.getSize(find.text(word)),
      ];

      await _pump(
        tester,
        _MockWelcomeBloc(const WelcomeInitial()),
        textScale: 1.3,
      );
      final large = [
        for (final word in [_hot, _fast, _hika])
          tester.getSize(find.text(word)),
      ];

      expect(large, normal);
    });

    testWidgets('should color the line onPrimaryMuted when shown', (
      tester,
    ) async {
      await _pump(tester, _MockWelcomeBloc(const WelcomeInitial()));

      final text = tester.widget<Text>(find.text(_line));
      expect(text.style?.color, HikaColors.light.onPrimaryMuted);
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

    for (final size in const [Size(360, 800), Size(430, 932)]) {
      for (final scale in const [1.0, 1.3]) {
        testWidgets(
          'should not overflow when the screen is '
          '${size.width.toInt()} x ${size.height.toInt()} at ${(scale * 100).round()} % font',
          (tester) async {
            _setScreen(tester, size);

            await _pump(
              tester,
              _MockWelcomeBloc(const WelcomeInitial()),
              textScale: scale,
            );

            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('should show one large inverse guest button when shown', (
      tester,
    ) async {
      await _pump(tester, _MockWelcomeBloc(const WelcomeInitial()));

      final button = tester.widget<HikaButton>(find.byType(HikaButton));
      expect(button.label, _guest);
      expect(button.variant, HikaButtonVariant.inverse);
      expect(button.size, HikaButtonSize.large);
    });

    for (final width in [360.0, 430.0]) {
      testWidgets(
        'should keep the guest button pinned when the intro scrolls at '
        '$width px and 130 % font',
        (tester) async {
          _setScreen(tester, Size(width, 640));
          final bloc = _MockWelcomeBloc(const WelcomeInitial());
          when(() => bloc.add(any())).thenReturn(null);
          await _pump(tester, bloc, textScale: 1.3);
          final scrollable = find.byType(Scrollable);
          final before = tester.getRect(find.byType(HikaButton));

          await tester.drag(scrollable, const Offset(0, -300));
          await tester.pumpAndSettle();
          await tester.tap(find.text(_guest));
          await tester.pump();

          expect(tester.takeException(), isNull);
          expect(
            tester.state<ScrollableState>(scrollable).position.pixels,
            greaterThan(0),
          );
          expect(tester.getRect(find.byType(HikaButton)), before);
          verify(() => bloc.add(const StartApp())).called(1);
        },
      );
    }
  });
}
