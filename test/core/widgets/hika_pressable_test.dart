import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_motion.dart';
import 'package:hika_app/core/widgets/hika_pressable.dart';

void main() {
  const boxKey = Key('box');

  Widget app(HikaPressable pressable, {bool disableAnimations = false}) =>
      MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Center(child: pressable),
        ),
      );

  HikaPressable pressable({
    VoidCallback? onTap,
    void Function(bool pressed)? onBuild,
    String? semanticLabel,
    bool? checked,
    bool inMutuallyExclusiveGroup = false,
  }) => HikaPressable(
    onTap: onTap,
    semanticLabel: semanticLabel,
    checked: checked,
    inMutuallyExclusiveGroup: inMutuallyExclusiveGroup,
    builder: (context, pressed) {
      onBuild?.call(pressed);
      return const SizedBox(
        key: boxKey,
        width: 100,
        height: 48,
        child: Text('تأكيد'),
      );
    },
  );

  double scaleOf(WidgetTester tester) =>
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

  group('HikaPressable', () {
    testWidgets('should call onTap when tapped', (tester) async {
      // Arrange
      var taps = 0;
      await tester.pumpWidget(app(pressable(onTap: () => taps++)));

      // Act
      await tester.tap(find.byKey(boxKey));

      // Assert
      expect(taps, 1);
    });

    testWidgets('should not report pressed when onTap is null', (tester) async {
      // Arrange
      final pressedValues = <bool>[];
      await tester.pumpWidget(app(pressable(onBuild: pressedValues.add)));

      // Act
      await tester.startGesture(tester.getCenter(find.byKey(boxKey)));
      await tester.pump();

      // Assert
      expect(pressedValues, everyElement(isFalse));
    });

    testWidgets('should pass pressed true to builder when pointer is down', (
      tester,
    ) async {
      // Arrange
      var lastPressed = false;
      await tester.pumpWidget(
        app(pressable(onTap: () {}, onBuild: (p) => lastPressed = p)),
      );

      // Act
      await tester.startGesture(tester.getCenter(find.byKey(boxKey)));
      await tester.pump();

      // Assert
      expect(lastPressed, isTrue);
    });

    testWidgets('should pass pressed false to builder when pointer is up', (
      tester,
    ) async {
      // Arrange
      var lastPressed = true;
      await tester.pumpWidget(
        app(pressable(onTap: () {}, onBuild: (p) => lastPressed = p)),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(boxKey)),
      );
      await tester.pump();

      // Act
      await gesture.up();
      await tester.pump();

      // Assert
      expect(lastPressed, isFalse);
    });

    testWidgets('should scale to pressedScale when pressed', (tester) async {
      // Arrange
      await tester.pumpWidget(app(pressable(onTap: () {})));

      // Act
      await tester.startGesture(tester.getCenter(find.byKey(boxKey)));
      await tester.pump();

      // Assert
      expect(scaleOf(tester), HikaMotion.pressedScale);
    });

    testWidgets('should not scale when animations are disabled', (
      tester,
    ) async {
      // Arrange
      await tester.pumpWidget(
        app(pressable(onTap: () {}), disableAnimations: true),
      );

      // Act
      await tester.startGesture(tester.getCenter(find.byKey(boxKey)));
      await tester.pump();

      // Assert
      expect(scaleOf(tester), 1.0);
    });

    testWidgets('should reset pressed when onTap becomes null while pressed', (
      tester,
    ) async {
      // Arrange
      var lastPressed = false;
      await tester.pumpWidget(
        app(pressable(onTap: () {}, onBuild: (p) => lastPressed = p)),
      );
      await tester.startGesture(tester.getCenter(find.byKey(boxKey)));
      await tester.pump();

      // Act
      await tester.pumpWidget(app(pressable(onBuild: (p) => lastPressed = p)));

      // Assert
      expect(lastPressed, isFalse);
    });

    testWidgets(
      'should expose an enabled button with tap action when onTap is set',
      (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await tester.pumpWidget(app(pressable(onTap: () {})));

        // Assert
        expect(
          tester.getSemantics(find.byType(HikaPressable)),
          matchesSemantics(
            label: 'تأكيد',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        semantics.dispose();
      },
    );

    testWidgets('should expose a disabled button when onTap is null', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await tester.pumpWidget(app(pressable()));

      // Assert
      expect(
        tester.getSemantics(find.byType(HikaPressable)),
        matchesSemantics(label: 'تأكيد', isButton: true, hasEnabledState: true),
      );
      semantics.dispose();
    });

    testWidgets('should replace child semantics when semanticLabel is given', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await tester.pumpWidget(
        app(pressable(onTap: () {}, semanticLabel: 'رجوع')),
      );

      // Assert
      final node = tester.getSemantics(find.byType(HikaPressable));
      expect(node.label, 'رجوع');
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      semantics.dispose();
    });

    testWidgets('should expose checked semantics when checked is true', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await tester.pumpWidget(app(pressable(onTap: () {}, checked: true)));

      // Assert
      expect(
        tester.getSemantics(find.byType(HikaPressable)),
        isSemantics(hasCheckedState: true, isChecked: true),
      );
      semantics.dispose();
    });

    testWidgets(
      'should expose mutually exclusive semantics when inMutuallyExclusiveGroup is true',
      (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await tester.pumpWidget(
          app(
            pressable(
              onTap: () {},
              checked: false,
              inMutuallyExclusiveGroup: true,
            ),
          ),
        );

        // Assert
        expect(
          tester.getSemantics(find.byType(HikaPressable)),
          isSemantics(
            hasCheckedState: true,
            isChecked: false,
            isInMutuallyExclusiveGroup: true,
          ),
        );
        semantics.dispose();
      },
    );
  });
}
