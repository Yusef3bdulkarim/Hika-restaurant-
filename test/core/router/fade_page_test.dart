import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/router/fade_page.dart';
import 'package:hika_app/core/theme/hika_motion.dart';

const _pageKey = Key('next-page');

/// Starts on `/`, then `go('/next')` and stops halfway through the fade.
Future<void> _goToMiddle(
  WidgetTester tester, {
  required TargetPlatform platform,
}) async {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SizedBox.expand()),
      GoRoute(
        path: '/next',
        pageBuilder: (_, state) =>
            fadePage(state, const SizedBox.expand(key: _pageKey)),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router,
      theme: ThemeData(platform: platform),
      builder: (_, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
    ),
  );
  router.go('/next');
  await tester.pump();
  await tester.pump(HikaMotion.slowIn ~/ 2);
}

double _pageOpacity(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find
          .ancestor(
            of: find.byKey(_pageKey),
            matching: find.byType(FadeTransition),
          )
          .first,
    )
    .opacity
    .value;

void main() {
  group('fadePage', () {
    testWidgets('should use the state page key when built', (tester) async {
      // Arrange
      late GoRouterState routeState;
      late Page<void> page;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (_, state) {
              routeState = state;
              return page = fadePage(state, const SizedBox());
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      // Act
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));

      // Assert
      expect(page.key, routeState.pageKey);
    });

    testWidgets('should use slowIn and slowOut when asked for its durations', (
      tester,
    ) async {
      // Arrange
      late CustomTransitionPage<void> page;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (_, state) => page = fadePage(state, const SizedBox()),
          ),
        ],
      );
      addTearDown(router.dispose);

      // Act
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));

      // Assert
      expect(page.transitionDuration, HikaMotion.slowIn);
      expect(page.reverseTransitionDuration, HikaMotion.slowOut);
    });

    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      testWidgets(
        'should fade with no slide when going to it on ${platform.name}',
        (tester) async {
          // Arrange
          final size = tester.view.physicalSize / tester.view.devicePixelRatio;

          // Act
          await _goToMiddle(tester, platform: platform);

          // Assert
          expect(tester.getTopLeft(find.byKey(_pageKey)), Offset.zero);
          expect(tester.getSize(find.byKey(_pageKey)), size);
          expect(_pageOpacity(tester), inExclusiveRange(0, 1));
        },
      );
    }

    testWidgets('should be fully shown when the fade ends', (tester) async {
      // Arrange
      await _goToMiddle(tester, platform: TargetPlatform.android);

      // Act
      await tester.pumpAndSettle();

      // Assert
      expect(tester.getTopLeft(find.byKey(_pageKey)), Offset.zero);
      expect(_pageOpacity(tester), 1);
    });
  });
}
