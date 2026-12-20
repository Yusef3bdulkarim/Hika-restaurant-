import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/router/account_tab_page.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_app_bar.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_pressable.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _title = 'حسابي';
const _addresses = 'عناويني';

const _user = AppUser(uid: 'u1', hasProfile: true);
const _signedIn = AuthSignedIn(_user);

const _addressesKey = Key('the addresses');
const _gateKey = Key('sign in');

void main() {
  late _MockAuthBloc authBloc;

  Future<void> pumpTab(
    WidgetTester tester, {
    AuthState auth = _signedIn,
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    authBloc = _MockAuthBloc();
    whenListen(authBloc, const Stream<AuthState>.empty(), initialState: auth);
    Widget gate(BuildContext _, GoRouterState _) =>
        const Scaffold(key: _gateKey);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const AccountTabPage()),
        GoRoute(
          path: AppRoutes.addresses,
          builder: (_, _) => const Scaffold(key: _addressesKey),
        ),
        GoRoute(path: AppRoutes.auth, builder: gate),
        GoRoute(path: AppRoutes.phone, builder: gate),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: authBloc,
        child: MaterialApp.router(
          routerConfig: router,
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final row = find.widgetWithText(HikaPressable, _addresses);

  /// Also the pages under the top one.
  Finder all(Key key) => find.byKey(key, skipOffstage: false);

  Future<void> tapRow(WidgetTester tester) async {
    await tester.tap(row);
    await tester.pumpAndSettle();
  }

  /// Closes the page that has [key] with [result].
  Future<void> close(WidgetTester tester, Key key, [Object? result]) async {
    Navigator.of(tester.element(find.byKey(key))).pop(result);
    await tester.pumpAndSettle();
  }

  group('AccountTabPage look', () {
    testWidgets('should have the title and one row when it opens', (
      tester,
    ) async {
      // Act
      await pumpTab(tester);

      // Assert
      expect(find.widgetWithText(HikaAppBar, _title), findsOneWidget);
      expect(find.byType(HikaPressable), findsOneWidget);
      expect(row, findsOneWidget);
    });

    testWidgets('should have the pin before the text and the chevron at the '
        'left end when the app is in Arabic', (tester) async {
      // Act
      await pumpTab(tester);

      // Assert
      double x(Finder finder) => tester.getCenter(finder).dx;
      Finder icon(HikaIcons icon) => find.byWidgetPredicate(
        (widget) => widget is HikaIcon && widget.icon == icon,
      );
      final text = x(find.text(_addresses));
      expect(x(icon(HikaIcons.pin)), greaterThan(text));
      expect(x(icon(HikaIcons.seeAll)), lessThan(text));
    });

    testWidgets('should be a card 56 high with 16 around it when it opens', (
      tester,
    ) async {
      // Act
      await pumpTab(tester);

      // Assert
      expect(
        tester.getRect(row),
        const Rect.fromLTWH(16, HikaAppBar.height + 16, 360 - 32, 56),
      );
    });

    testWidgets('should be one button with its name for screen readers when '
        'it opens', (tester) async {
      // Act
      await pumpTab(tester);

      // Assert
      expect(
        tester.getSemantics(row),
        isSemantics(
          label: _addresses,
          isButton: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
    });

    testWidgets('should not overflow when the font is at 130 %', (
      tester,
    ) async {
      // Act
      await pumpTab(tester, textScale: 1.3);

      // Assert
      expect(tester.takeException(), isNull);
    });
  });

  group('AccountTabPage row', () {
    testWidgets('should open the addresses when it is tapped', (tester) async {
      // Arrange
      await pumpTab(tester);

      // Act
      await tapRow(tester);

      // Assert
      expect(find.byKey(_addressesKey), findsOneWidget);
    });

    testWidgets('should open one page when it is tapped twice', (tester) async {
      // Arrange
      await pumpTab(tester);

      // Act
      await tester.tap(row);
      await tester.tap(row);
      await tester.pumpAndSettle();

      // Assert
      expect(all(_addressesKey), findsOneWidget);
    });

    testWidgets('should open the addresses again when the first page was '
        'closed', (tester) async {
      // Arrange
      await pumpTab(tester);
      await tapRow(tester);
      await close(tester, _addressesKey);

      // Act
      await tapRow(tester);

      // Assert
      expect(find.byKey(_addressesKey), findsOneWidget);
    });

    for (final (name, auth) in <(String, AuthState)>[
      ('the session ended', const AuthGuest()),
      ('the phone is missing', const AuthNeedsPhone(_user)),
    ]) {
      testWidgets('should ask for the account first when $name', (
        tester,
      ) async {
        // Arrange
        await pumpTab(tester, auth: auth);

        // Act
        await tapRow(tester);

        // Assert
        expect(find.byKey(_gateKey), findsOneWidget);
        expect(all(_addressesKey), findsNothing);
      });
    }

    testWidgets('should open one page when a guest taps twice and signs in', (
      tester,
    ) async {
      // Arrange
      await pumpTab(tester, auth: const AuthGuest());
      await tester.tap(row);
      await tester.tap(row);
      await tester.pumpAndSettle();

      // Act
      when(() => authBloc.state).thenReturn(_signedIn);
      await close(tester, _gateKey, true);

      // Assert
      expect(all(_addressesKey), findsOneWidget);
    });

    testWidgets('should stay on the tab when the guest closed the sign in', (
      tester,
    ) async {
      // Arrange
      await pumpTab(tester, auth: const AuthGuest());
      await tapRow(tester);

      // Act
      await close(tester, _gateKey, false);

      // Assert
      expect(row, findsOneWidget);
      expect(all(_addressesKey), findsNothing);
    });
  });
}
