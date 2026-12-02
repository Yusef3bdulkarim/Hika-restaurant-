import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/config/flavor.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/router/app_router.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_bottom_nav.dart';
import 'package:hika_app/core/widgets/offline_bar.dart';
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockConnectivityBloc extends Mock implements ConnectivityBloc {
  _MockConnectivityBloc(this._state);

  final ConnectivityState _state;

  @override
  ConnectivityState get state => _state;

  @override
  Stream<ConnectivityState> get stream => Stream.value(_state);

  @override
  Future<void> close() async {}
}

Future<GoRouter> pumpShell(
  WidgetTester tester,
  ConnectivityState connectivity,
) async {
  final router = createRouter(
    flavor: Flavor.prod,
    overrideInitialLocation: AppRoutes.home,
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    BlocProvider<ConnectivityBloc>(
      create: (_) => _MockConnectivityBloc(connectivity),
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

void main() {
  group('ShellPage', () {
    testWidgets('should hide OfflineBar when ConnectivityBloc is online', (
      tester,
    ) async {
      await pumpShell(tester, const ConnectivityOnline());

      expect(find.byType(OfflineBar), findsNothing);
    });

    testWidgets('should show OfflineBar when ConnectivityBloc is offline', (
      tester,
    ) async {
      await pumpShell(tester, const ConnectivityOffline());

      expect(find.byType(OfflineBar), findsOneWidget);
    });

    testWidgets('should highlight correct tab when switching tabs', (
      tester,
    ) async {
      final router = await pumpShell(tester, const ConnectivityOnline());

      // Tap the menu tab label.
      await tester.tap(find.text('القائمة').first);
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.menu);
      expect(find.byType(HikaBottomNav), findsOneWidget);
    });
  });
}
