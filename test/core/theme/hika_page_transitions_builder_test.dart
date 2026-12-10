import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_motion.dart';
import 'package:hika_app/core/theme/hika_page_transitions_builder.dart';

const _pageKey = Key('pushed-page');

Future<NavigatorState> _pumpApp(
  WidgetTester tester, {
  TextDirection direction = TextDirection.rtl,
  bool reduceMotion = false,
}) async {
  final navigatorKey = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigatorKey,
      theme: ThemeData(
        platform: TargetPlatform.android,
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {TargetPlatform.android: HikaPageTransitionsBuilder()},
        ),
      ),
      builder: (context, child) => Directionality(
        textDirection: direction,
        child: MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
      ),
      home: const SizedBox.expand(),
    ),
  );
  return navigatorKey.currentState!;
}

Future<void> _pushToMiddle(
  WidgetTester tester,
  NavigatorState navigator, {
  bool fullscreenDialog = false,
}) async {
  unawaited(
    navigator.push(
      MaterialPageRoute<void>(
        fullscreenDialog: fullscreenDialog,
        builder: (_) => const SizedBox.expand(key: _pageKey),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(HikaMotion.slowIn ~/ 2);
}

double _pageX(WidgetTester tester) =>
    tester.getTopLeft(find.byKey(_pageKey)).dx;

double _pageY(WidgetTester tester) =>
    tester.getTopLeft(find.byKey(_pageKey)).dy;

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
  group('HikaPageTransitionsBuilder', () {
    test('should use slowIn and slowOut when asked for its durations', () {
      // Arrange
      const builder = HikaPageTransitionsBuilder();

      // Assert
      expect(builder.transitionDuration, HikaMotion.slowIn);
      expect(builder.reverseTransitionDuration, HikaMotion.slowOut);
    });

    testWidgets(
      'should slide the page in from the left and fade it when pushed in RTL',
      (tester) async {
        // Arrange
        final navigator = await _pumpApp(tester);

        // Act
        await _pushToMiddle(tester, navigator);

        // Assert
        expect(_pageX(tester), lessThan(0));
        expect(_pageOpacity(tester), allOf(greaterThan(0), lessThan(1)));
      },
    );

    testWidgets('should slide the page in from the right when pushed in LTR', (
      tester,
    ) async {
      // Arrange
      final navigator = await _pumpApp(tester, direction: TextDirection.ltr);

      // Act
      await _pushToMiddle(tester, navigator);

      // Assert
      expect(_pageX(tester), greaterThan(0));
    });

    testWidgets(
      'should rest the page with no offset and full opacity when the push ends',
      (tester) async {
        // Arrange
        final navigator = await _pumpApp(tester);
        await _pushToMiddle(tester, navigator);

        // Act
        await tester.pumpAndSettle();

        // Assert
        expect(_pageX(tester), 0);
        expect(_pageOpacity(tester), 1);
      },
    );

    testWidgets('should only fade the page when reduced motion is on', (
      tester,
    ) async {
      // Arrange
      final navigator = await _pumpApp(tester, reduceMotion: true);

      // Act
      await _pushToMiddle(tester, navigator);

      // Assert
      expect(_pageX(tester), 0);
      expect(_pageOpacity(tester), allOf(greaterThan(0), lessThan(1)));
    });

    group('full screen dialog', () {
      testWidgets(
        'should raise the page from the bottom and fade it when pushed',
        (tester) async {
          // Arrange
          final navigator = await _pumpApp(tester);

          // Act
          await _pushToMiddle(tester, navigator, fullscreenDialog: true);

          // Assert
          expect(_pageX(tester), 0);
          expect(_pageY(tester), greaterThan(0));
          expect(_pageOpacity(tester), allOf(greaterThan(0), lessThan(1)));
        },
      );

      testWidgets('should only fade the page when reduced motion is on', (
        tester,
      ) async {
        // Arrange
        final navigator = await _pumpApp(tester, reduceMotion: true);

        // Act
        await _pushToMiddle(tester, navigator, fullscreenDialog: true);

        // Assert
        expect(_pageX(tester), 0);
        expect(_pageY(tester), 0);
        expect(_pageOpacity(tester), allOf(greaterThan(0), lessThan(1)));
      });

      testWidgets('should move the page down and fade it out when popped', (
        tester,
      ) async {
        // Arrange
        final navigator = await _pumpApp(tester);
        await _pushToMiddle(tester, navigator, fullscreenDialog: true);
        await tester.pumpAndSettle();

        // Act
        navigator.pop();
        await tester.pump();
        await tester.pump(HikaMotion.slowOut ~/ 2);

        // Assert
        expect(_pageX(tester), 0);
        expect(_pageY(tester), greaterThan(0));
        expect(_pageOpacity(tester), allOf(greaterThan(0), lessThan(1)));
      });
    });
  });
}
