import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_system_bars.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/features/app_config/presentation/pages/force_update_page.dart';

import '../../../../helpers/system_bars.dart';

GoRouter _buildRouter() {
  return GoRouter(
    initialLocation: AppRoutes.forceUpdate,
    routes: [
      GoRoute(
        path: AppRoutes.forceUpdate,
        builder: (context, state) => const ForceUpdatePage(),
      ),
    ],
  );
}

Future<void> _pump(WidgetTester tester) async {
  final router = _buildRouter();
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
}

void main() {
  group('ForceUpdatePage', () {
    testWidgets('should show update button', (tester) async {
      await _pump(tester);

      expect(find.byType(HikaButton), findsOneWidget);
    });

    testWidgets('should not have back navigation', (tester) async {
      await _pump(tester);

      final popScope = tester.widget<PopScope>(find.byType(PopScope));
      expect(popScope.canPop, isFalse);
    });

    testWidgets('should ask for dark status bar icons when shown', (
      tester,
    ) async {
      await _pump(tester);

      expect(systemBarStyle(tester), HikaSystemBars.onLight);
    });
  });
}
