import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/widgets/minute_ticker.dart';

void main() {
  /// The time the ticker reads; tests move it before a tick.
  late DateTime now;
  late List<DateTime> built;

  setUp(() {
    now = DateTime(2026, 12, 17, 2, 29);
    built = [];
  });

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    MinuteTicker(
      clock: () => now,
      builder: (context, now) {
        built.add(now);
        return const SizedBox.shrink();
      },
    ),
  );

  group('MinuteTicker', () {
    testWidgets('should build with the clock time when it appears', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(built, [DateTime(2026, 12, 17, 2, 29)]);
    });

    testWidgets('should build at the start of the next minute when it appears '
        'in the middle of one', (tester) async {
      // Arrange
      now = DateTime(2026, 12, 17, 2, 29, 40, 500);
      await pump(tester);
      built.clear();

      // Act
      now = DateTime(2026, 12, 17, 2, 30);
      await tester.pump(const Duration(seconds: 19, milliseconds: 500));

      // Assert
      expect(built, [DateTime(2026, 12, 17, 2, 30)]);
    });

    testWidgets('should not build before the minute ends', (tester) async {
      // Arrange
      now = DateTime(2026, 12, 17, 2, 29, 40);
      await pump(tester);
      built.clear();

      // Act
      await tester.pump(const Duration(seconds: 19));

      // Assert
      expect(built, isEmpty);
    });

    testWidgets('should keep building every minute when it stays on screen', (
      tester,
    ) async {
      // Arrange
      await pump(tester);
      built.clear();

      // Act
      now = DateTime(2026, 12, 17, 2, 30);
      await tester.pump(const Duration(minutes: 1));
      now = DateTime(2026, 12, 17, 2, 31);
      await tester.pump(const Duration(minutes: 1));

      // Assert
      expect(built, [
        DateTime(2026, 12, 17, 2, 30),
        DateTime(2026, 12, 17, 2, 31),
      ]);
    });

    group('return to the app', () {
      Future<void> leaveAndReturn(WidgetTester tester) async {
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
        await tester.pump();
      }

      testWidgets('should build with the new time when the user returns', (
        tester,
      ) async {
        // Arrange
        await pump(tester);
        built.clear();

        // Act: the timer did not run while the phone was asleep.
        now = DateTime(2026, 12, 17, 11, 20, 50);
        await leaveAndReturn(tester);

        // Assert
        expect(built, [DateTime(2026, 12, 17, 11, 20, 50)]);
      });

      testWidgets('should count the next minute from the return', (
        tester,
      ) async {
        // Arrange
        await pump(tester);
        now = DateTime(2026, 12, 17, 11, 20, 50);
        await leaveAndReturn(tester);
        built.clear();

        // Act: long enough for the old timer to fire too, if it was left.
        now = DateTime(2026, 12, 17, 11, 21);
        await tester.pump(const Duration(seconds: 10));
        await tester.pump(const Duration(seconds: 50));

        // Assert
        expect(built, [DateTime(2026, 12, 17, 11, 21)]);
      });
    });

    // The test binding also fails when a timer is still pending at the end.
    testWidgets('should stop when it leaves the screen', (tester) async {
      // Arrange
      await pump(tester);
      built.clear();

      // Act
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 1));

      // Assert
      expect(built, isEmpty);
    });
  });
}
