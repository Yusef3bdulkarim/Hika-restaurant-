import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/auth/presentation/widgets/session_lost_sheet.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _title = 'يلزم تسجيل الدخول مرة أخرى';
const _body = 'السلة كما هي وبعد الدخول تكمل من نفس المكان';
const _signIn = 'تسجيل الدخول';
const _later = 'لاحقا';

/// Stub for `/auth` and `/phone`: shows its location.
class _StubPage extends StatelessWidget {
  const _StubPage(this.location);

  final String location;

  @override
  Widget build(BuildContext context) => Scaffold(body: Text(location));
}

final _allStubs = find.byType(_StubPage, skipOffstage: false);

/// Pumps a guest app on a home page and opens the sheet from it.
Future<void> _pumpAndShow(WidgetTester tester) async {
  final authBloc = _MockAuthBloc();
  whenListen(
    authBloc,
    const Stream<AuthState>.empty(),
    initialState: const AuthGuest(),
  );
  late BuildContext homeContext;
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) {
          homeContext = context;
          return const Scaffold(body: SizedBox.expand());
        },
      ),
      for (final path in [AppRoutes.auth, AppRoutes.phone])
        GoRoute(
          path: path,
          builder: (_, state) => _StubPage(state.uri.toString()),
        ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    BlocProvider<AuthBloc>.value(
      value: authBloc,
      child: MaterialApp.router(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: HikaTheme.light(),
        routerConfig: router,
      ),
    ),
  );
  showSessionLostSheet(homeContext).ignore();
  await tester.pumpAndSettle();
}

void main() {
  group('showSessionLostSheet', () {
    testWidgets('should show the lock, title, body and both buttons', (
      tester,
    ) async {
      // Arrange + Act
      await _pumpAndShow(tester);

      // Assert
      final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
      expect(icon.icon, HikaIcons.lock);
      expect(find.text(_title), findsOneWidget);
      expect(find.text(_body), findsOneWidget);
      expect(find.text(_signIn), findsOneWidget);
      expect(find.text(_later), findsOneWidget);
    });

    testWidgets('should mark the title as the sheet header', (tester) async {
      // Arrange
      final handle = tester.ensureSemantics();

      // Act
      await _pumpAndShow(tester);

      // Assert
      expect(
        tester.getSemantics(find.text(_title)),
        isSemantics(label: _title, isHeader: true, namesRoute: true),
      );
      handle.dispose();
    });

    testWidgets(
      'should close the sheet and open Auth with no reason when sign in is tapped',
      (tester) async {
        // Arrange
        await _pumpAndShow(tester);

        // Act
        await tester.tap(find.text(_signIn));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text(_title), findsNothing);
        expect(find.text(AppRoutes.auth), findsOneWidget);
      },
    );

    testWidgets(
      'should close the sheet and open nothing when later is tapped',
      (tester) async {
        // Arrange
        await _pumpAndShow(tester);

        // Act
        await tester.tap(find.text(_later));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text(_title), findsNothing);
        expect(_allStubs, findsNothing);
      },
    );

    testWidgets('should close the sheet and open nothing on back', (
      tester,
    ) async {
      // Arrange
      await _pumpAndShow(tester);

      // Act
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_title), findsNothing);
      expect(_allStubs, findsNothing);
    });

    testWidgets('should not overflow when narrow with large font', (
      tester,
    ) async {
      // Arrange
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      // Act
      await _pumpAndShow(tester);

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.text(_later), findsOneWidget);
    });
  });
}
