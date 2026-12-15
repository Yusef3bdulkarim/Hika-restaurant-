import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_motion.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/features/cart/presentation/fly_to_cart.dart';

const _fromKey = Key('from');

void main() {
  /// Pumps a 48 box to fly from at the top start, and the cart tab (holding
  /// [cartTabKey]) at the bottom when [withCartTab]. Animations are off when
  /// [disableAnimations]. A tap on the box calls [onFromTap].
  Future<void> pump(
    WidgetTester tester, {
    bool withCartTab = true,
    bool disableAnimations = false,
    VoidCallback? onFromTap,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: disableAnimations),
          child: Scaffold(
            body: Align(
              alignment: AlignmentDirectional.topStart,
              child: GestureDetector(
                onTap: onFromTap,
                child: const ColoredBox(
                  color: Colors.transparent,
                  child: SizedBox.square(key: _fromKey, dimension: 48),
                ),
              ),
            ),
            bottomNavigationBar: withCartTab
                ? Center(
                    heightFactor: 1,
                    child: SizedBox(key: cartTabKey, width: 64, height: 32),
                  )
                : null,
          ),
        ),
      ),
    ),
  );

  /// Flies an item with no photo from the `from` box.
  Future<void> fly(WidgetTester tester) async {
    flyToCart(tester.element(find.byKey(_fromKey)), imageUrl: null, name: 'x');
    await tester.pump();
  }

  /// The flier with no photo: the oven icon in the muted circle.
  Finder flier() =>
      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == HikaIcons.oven);

  group('flyToCart', () {
    testWidgets('should show the flier when it starts', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      await fly(tester);

      // Assert
      expect(flier(), findsOneWidget);
    });

    testWidgets('should remove the flier when HikaMotion.moment ends', (
      tester,
    ) async {
      // Arrange
      await pump(tester);
      await fly(tester);

      // Act: the controller is done only past its duration.
      await tester.pump(HikaMotion.moment + const Duration(milliseconds: 1));

      // Assert
      expect(flier(), findsNothing);
    });

    testWidgets('should start on the center of from', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      await fly(tester);

      // Assert
      expect(tester.getCenter(flier()), tester.getCenter(find.byKey(_fromKey)));
    });

    testWidgets('should be over the cart tab center just before it lands', (
      tester,
    ) async {
      // Arrange
      await pump(tester);
      await fly(tester);

      // Act
      await tester.pump(HikaMotion.moment - const Duration(milliseconds: 1));

      // Assert
      final at = tester.getCenter(flier());
      final end = tester.getCenter(find.byKey(cartTabKey));
      expect((at - end).distance, lessThan(1));
    });

    testWidgets('should show no flier when animations are disabled', (
      tester,
    ) async {
      // Arrange
      await pump(tester, disableAnimations: true);

      // Act
      await fly(tester);

      // Assert
      expect(flier(), findsNothing);
    });

    testWidgets('should show no flier when the cart tab is not on screen', (
      tester,
    ) async {
      // Arrange
      await pump(tester, withCartTab: false);

      // Act
      await fly(tester);

      // Assert
      expect(flier(), findsNothing);
    });

    testWidgets('should show no flier when a pushed page covers the cart '
        'tab', (tester) async {
      // Arrange: the page under it stays mounted, with its cart tab.
      await pump(tester);
      const coverKey = Key('cover');
      unawaited(
        tester
            .state<NavigatorState>(find.byType(Navigator))
            .push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    const Center(child: SizedBox.square(key: coverKey)),
              ),
            ),
      );
      await tester.pumpAndSettle();

      // Act
      flyToCart(
        tester.element(find.byKey(coverKey)),
        imageUrl: null,
        name: 'x',
      );
      await tester.pump();

      // Assert
      expect(cartTabKey.currentContext, isNotNull);
      expect(flier(), findsNothing);
    });

    testWidgets('should let a tap through to what is under it', (tester) async {
      // Arrange
      var taps = 0;
      await pump(tester, onFromTap: () => taps++);
      await fly(tester);

      // Act
      await tester.tapAt(tester.getCenter(flier()));

      // Assert
      expect(taps, 1);
    });
  });
}
