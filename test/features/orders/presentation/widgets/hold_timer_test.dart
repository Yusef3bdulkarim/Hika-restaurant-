import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/features/orders/presentation/widgets/hold_timer.dart';

/// When the hold ends: 10:05 م.
final _end = DateTime(2026, 12, 23, 22, 5);

void main() {
  /// The time the timer reads; tests move it with the fake time.
  late DateTime now;
  late List<Duration?> built;

  setUp(() {
    built = [];
  });

  /// Sets the clock to [left] before [_end].
  void leave(Duration left) => now = _end.subtract(left);

  /// Moves the clock and the timers by [time].
  Future<void> wait(WidgetTester tester, Duration time) {
    now = now.add(time);
    return tester.pump(time);
  }

  Future<void> pump(WidgetTester tester, {DateTime? end}) => tester.pumpWidget(
    HoldTimer(
      end: end ?? _end,
      clock: () => now,
      builder: (context, left) {
        built.add(left);
        return const SizedBox.shrink();
      },
    ),
  );

  group('HoldTimer', () {
    testWidgets('should build with null when more than 10 minutes are left', (
      tester,
    ) async {
      // Arrange
      leave(const Duration(minutes: 10, seconds: 1));

      // Act
      await pump(tester);

      // Assert
      expect(built, [null]);
    });

    testWidgets('should not build on each second when more than 10 minutes '
        'are left', (tester) async {
      // Arrange
      leave(const Duration(minutes: 11));
      await pump(tester);
      built.clear();

      // Act
      for (var i = 0; i < 59; i++) {
        await wait(tester, const Duration(seconds: 1));
      }

      // Assert
      expect(built, isEmpty);
    });

    testWidgets('should build once with 10:00 when the last 10 minutes start', (
      tester,
    ) async {
      // Arrange
      leave(const Duration(minutes: 10, seconds: 1));
      await pump(tester);
      built.clear();

      // Act
      await wait(tester, const Duration(seconds: 1));

      // Assert
      expect(built, [const Duration(minutes: 10)]);
    });

    testWidgets('should build with the time left when 04:12 are left', (
      tester,
    ) async {
      // Arrange
      leave(const Duration(minutes: 4, seconds: 12));

      // Act
      await pump(tester);

      // Assert
      expect(built, [const Duration(minutes: 4, seconds: 12)]);
    });

    testWidgets('should build again on every second in the last 10 minutes', (
      tester,
    ) async {
      // Arrange
      leave(const Duration(minutes: 4, seconds: 12));
      await pump(tester);
      built.clear();

      // Act
      await wait(tester, const Duration(seconds: 1));
      await wait(tester, const Duration(seconds: 1));

      // Assert
      expect(built, [
        const Duration(minutes: 4, seconds: 11),
        const Duration(minutes: 4, seconds: 10),
      ]);
    });

    testWidgets('should round up to the second when a part of one is left', (
      tester,
    ) async {
      // Arrange
      leave(const Duration(minutes: 4, seconds: 12, milliseconds: 500));

      // Act
      await pump(tester);

      // Assert
      expect(built, [const Duration(minutes: 4, seconds: 13)]);
    });

    testWidgets('should change at the end of the part of a second', (
      tester,
    ) async {
      // Arrange
      leave(const Duration(minutes: 4, seconds: 12, milliseconds: 500));
      await pump(tester);
      built.clear();

      // Act
      await wait(tester, const Duration(milliseconds: 500));

      // Assert
      expect(built, [const Duration(minutes: 4, seconds: 12)]);
    });

    testWidgets('should build with zero when the end is reached', (
      tester,
    ) async {
      // Arrange
      leave(const Duration(seconds: 1));
      await pump(tester);
      built.clear();

      // Act
      await wait(tester, const Duration(seconds: 1));

      // Assert
      expect(built, [Duration.zero]);
    });

    // X2: the server ends the hold, so the timer stops at zero.
    testWidgets('should not build again when it is at zero', (tester) async {
      // Arrange
      leave(Duration.zero);
      await pump(tester);
      built.clear();

      // Act
      await wait(tester, const Duration(minutes: 1));

      // Assert
      expect(built, isEmpty);
    });

    testWidgets('should build with zero when the end has passed', (
      tester,
    ) async {
      // Arrange
      leave(const Duration(seconds: -30));

      // Act
      await pump(tester);

      // Assert
      expect(built, [Duration.zero]);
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

      testWidgets('should build with the new time left when the user returns', (
        tester,
      ) async {
        // Arrange
        leave(const Duration(minutes: 4, seconds: 12));
        await pump(tester);
        built.clear();

        // Act: the timer did not run while the phone was asleep.
        leave(const Duration(minutes: 2, seconds: 30));
        await leaveAndReturn(tester);

        // Assert
        expect(built, [const Duration(minutes: 2, seconds: 30)]);
      });

      testWidgets('should start the countdown when the user returns in the '
          'last 10 minutes', (tester) async {
        // Arrange
        leave(const Duration(minutes: 20));
        await pump(tester);
        built.clear();

        // Act
        leave(const Duration(minutes: 3));
        await leaveAndReturn(tester);

        // Assert
        expect(built, [const Duration(minutes: 3)]);
      });

      testWidgets('should count the next second from the return', (
        tester,
      ) async {
        // Arrange
        leave(const Duration(minutes: 4, seconds: 12));
        await pump(tester);
        leave(const Duration(minutes: 2, seconds: 30, milliseconds: 400));
        await leaveAndReturn(tester);
        built.clear();

        // Act: long enough for the old timer to fire too, if it was left.
        await wait(tester, const Duration(milliseconds: 400));
        await wait(tester, const Duration(milliseconds: 600));

        // Assert
        expect(built, [const Duration(minutes: 2, seconds: 30)]);
      });
    });

    group('a new end', () {
      testWidgets('should build with the new time left when the end changes', (
        tester,
      ) async {
        // Arrange
        leave(const Duration(minutes: 4, seconds: 12));
        await pump(tester);
        built.clear();

        // Act
        await pump(tester, end: _end.add(const Duration(minutes: 15)));

        // Assert
        expect(built, [null]);
      });

      testWidgets('should drop the timer of the old end when the end changes', (
        tester,
      ) async {
        // Arrange
        leave(const Duration(minutes: 4, seconds: 12));
        await pump(tester);
        await pump(tester, end: _end.add(const Duration(minutes: 15)));
        built.clear();

        // Act
        await wait(tester, const Duration(seconds: 1));

        // Assert
        expect(built, isEmpty);
      });
    });

    // The test binding also fails when a timer is still pending at the end.
    testWidgets('should stop when it leaves the screen', (tester) async {
      // Arrange
      leave(const Duration(minutes: 4, seconds: 12));
      await pump(tester);
      built.clear();

      // Act
      await tester.pumpWidget(const SizedBox.shrink());
      await wait(tester, const Duration(minutes: 5));

      // Assert
      expect(built, isEmpty);
    });
  });

  group('HoldCountdown', () {
    Future<void> pumpCountdown(WidgetTester tester, Duration left) =>
        tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: HoldCountdown(left: left, style: const TextStyle()),
            ),
          ),
        );

    testWidgets('should show minutes and seconds when time is left', (
      tester,
    ) async {
      // Act
      await pumpCountdown(tester, const Duration(minutes: 4, seconds: 12));

      // Assert
      expect(find.text('04:12'), findsOneWidget);
    });

    testWidgets('should show 00:00 when the time is under zero', (
      tester,
    ) async {
      // Act
      await pumpCountdown(tester, const Duration(seconds: -3));

      // Assert
      expect(find.text('00:00'), findsOneWidget);
    });

    for (final (left, label) in [
      (const Duration(minutes: 4, seconds: 12), 'باقي 4 دقائق و12 ثانية'),
      (const Duration(minutes: 1, seconds: 1), 'باقي دقيقة واحدة وثانية واحدة'),
      (const Duration(minutes: 2, seconds: 2), 'باقي دقيقتان وثانيتان'),
      (const Duration(minutes: 3, seconds: 5), 'باقي 3 دقائق و5 ثوان'),
      (const Duration(seconds: 12), 'باقي 12 ثانية'),
      (const Duration(minutes: 10), 'باقي 10 دقائق'),
      (Duration.zero, 'باقي 0 ثانية'),
    ]) {
      testWidgets('should be read as $label when ${left.inSeconds} seconds '
          'are left', (tester) async {
        // Arrange
        final handle = tester.ensureSemantics();

        // Act
        await pumpCountdown(tester, left);

        // Assert
        expect(
          tester.getSemantics(find.byType(HoldCountdown)),
          isSemantics(label: label),
        );
        handle.dispose();
      });
    }

    testWidgets('should not be a live region when a reader is on', (
      tester,
    ) async {
      // Arrange
      final handle = tester.ensureSemantics();

      // Act
      await pumpCountdown(tester, const Duration(minutes: 4, seconds: 12));

      // Assert
      expect(
        tester.getSemantics(find.byType(HoldCountdown)),
        isSemantics(isLiveRegion: false),
      );
      handle.dispose();
    });
  });
}
