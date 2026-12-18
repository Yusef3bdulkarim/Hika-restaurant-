import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_logo.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/home/presentation/widgets/home_points_card.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  const colors = HikaColors.light;

  /// Pumps [card] on Home at [width], with `/auth` showing its location.
  Future<void> pump(
    WidgetTester tester,
    HomePointsCard card, {
    double width = 360,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const AuthGuest(),
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(body: card),
        ),
        GoRoute(
          path: AppRoutes.auth,
          builder: (_, state) => Scaffold(body: Text(state.uri.toString())),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: authBloc,
        child: MaterialApp.router(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  HikaLogo mark(WidgetTester tester) =>
      tester.widget<HikaLogo>(find.byType(HikaLogo));

  group('HomePointsCard.guest', () {
    testWidgets('should show the full mark at 52 in primary when built', (
      tester,
    ) async {
      await pump(tester, const HomePointsCard.guest());

      final logo = mark(tester);
      expect(
        (logo.width, logo.variant, logo.color, logo.semanticLabel),
        (52.0, HikaLogoVariant.full, null, null),
      );
    });

    testWidgets('should show the account line and the button when built', (
      tester,
    ) async {
      await pump(tester, const HomePointsCard.guest());

      expect(find.text(l10n.homePointsGuest), findsOneWidget);
      final button = tester.widget<HikaButton>(find.byType(HikaButton));
      expect(
        (button.variant, button.label),
        (HikaButtonVariant.secondary, l10n.homePointsCreateAccount),
      );
    });

    testWidgets('should open the sign in for loyalty when the button is '
        'tapped', (tester) async {
      await pump(tester, const HomePointsCard.guest());

      await tester.tap(find.byType(HikaButton));
      await tester.pumpAndSettle();

      expect(find.text('${AppRoutes.auth}?reason=loyalty'), findsOneWidget);
    });

    testWidgets('should not overflow when the font is at 130 %', (
      tester,
    ) async {
      await pump(tester, const HomePointsCard.guest(), textScale: 1.3);

      expect(tester.takeException(), isNull);
    });
  });

  group('HomePointsCard.firstTime', () {
    testWidgets('should show the full mark at 52 in primary when built', (
      tester,
    ) async {
      await pump(tester, const HomePointsCard.firstTime());

      final logo = mark(tester);
      expect(
        (logo.width, logo.variant, logo.color, logo.semanticLabel),
        (52.0, HikaLogoVariant.full, null, null),
      );
    });

    testWidgets('should show zero points and the first order line when '
        'built', (tester) async {
      await pump(tester, const HomePointsCard.firstTime());

      expect(find.text(l10n.homePointsTitle), findsOneWidget);
      expect(find.text(l10n.homePointsZero), findsOneWidget);
      expect(find.text(l10n.homePointsFirstOrder), findsOneWidget);
    });

    testWidgets('should show the bronze chip in the tier colors when built', (
      tester,
    ) async {
      await pump(tester, const HomePointsCard.firstTime());

      final chip = find.text(l10n.homePointsTierBronze);
      final text = tester.widget<Text>(chip);
      final box = tester.widget<DecoratedBox>(
        find.ancestor(of: chip, matching: find.byType(DecoratedBox)).first,
      );
      expect(
        (text.style?.color, (box.decoration as BoxDecoration).color),
        (colors.tierBronze, colors.tierBronzeTint),
      );
    });

    testWidgets('should have no button and no chevron when built', (
      tester,
    ) async {
      await pump(tester, const HomePointsCard.firstTime());

      expect(find.byType(HikaButton), findsNothing);
      expect(find.byType(HikaIcon), findsNothing);
    });

    testWidgets('should read one label with no tap when built', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, const HomePointsCard.firstTime());

      final card = find.bySemanticsLabel(l10n.homePointsFirstTimeLabel);
      expect(card, findsOneWidget);
      final node = tester.getSemantics(card);
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
      expect(find.bySemanticsLabel(l10n.homePointsZero), findsNothing);
      semantics.dispose();
    });

    testWidgets('should not overflow when the font is at 130 %', (
      tester,
    ) async {
      await pump(tester, const HomePointsCard.firstTime(), textScale: 1.3);

      expect(tester.takeException(), isNull);
    });
  });
}
