import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_system_bars.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/app_config/presentation/pages/maintenance_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/system_bars.dart';

class _MockAppConfigBloc extends Mock implements AppConfigBloc {
  _MockAppConfigBloc(this._state);

  final AppConfigState _state;

  @override
  AppConfigState get state => _state;

  @override
  Stream<AppConfigState> get stream => Stream.value(_state);

  @override
  Future<void> close() async {}
}

AppConfig _makeConfig({
  String? maintenanceMessage,
  DateTime? maintenanceReturnTime,
}) {
  return AppConfig(
    minSupportedVersion: '1.0.0',
    latestVersion: '1.0.0',
    isUnderMaintenance: true,
    maintenanceMessage: maintenanceMessage,
    maintenanceReturnTime: maintenanceReturnTime,
  );
}

GoRouter _buildRouter(_MockAppConfigBloc bloc) {
  return GoRouter(
    initialLocation: AppRoutes.maintenance,
    routes: [
      GoRoute(
        path: AppRoutes.maintenance,
        builder: (context, state) => BlocProvider<AppConfigBloc>.value(
          value: bloc,
          child: const MaintenancePage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const Scaffold(key: Key('splash')),
      ),
    ],
  );
}

Future<GoRouter> _pump(WidgetTester tester, _MockAppConfigBloc bloc) async {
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
  group('MaintenancePage', () {
    testWidgets('should show retry button', (tester) async {
      final bloc = _MockAppConfigBloc(AppConfigLoaded(_makeConfig()));
      await _pump(tester, bloc);

      expect(find.byType(HikaButton), findsOneWidget);
    });

    testWidgets('should navigate to splash on retry', (tester) async {
      final bloc = _MockAppConfigBloc(AppConfigLoaded(_makeConfig()));
      final router = await _pump(tester, bloc);

      await tester.tap(find.byType(HikaButton));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.splash);
    });

    testWidgets('should show return time when available', (tester) async {
      final bloc = _MockAppConfigBloc(
        AppConfigLoaded(
          _makeConfig(maintenanceReturnTime: DateTime(2026, 12, 1, 21, 30)),
        ),
      );
      await _pump(tester, bloc);

      expect(find.textContaining('9:30\u00A0م'), findsOneWidget);
    });

    testWidgets('should hide return time when null', (tester) async {
      final bloc = _MockAppConfigBloc(AppConfigLoaded(_makeConfig()));
      await _pump(tester, bloc);

      expect(find.textContaining('متوقع العودة'), findsNothing);
    });

    testWidgets('should ask for dark status bar icons when shown', (
      tester,
    ) async {
      await _pump(tester, _MockAppConfigBloc(AppConfigLoaded(_makeConfig())));

      expect(systemBarStyle(tester), HikaSystemBars.onLight);
    });
  });
}
