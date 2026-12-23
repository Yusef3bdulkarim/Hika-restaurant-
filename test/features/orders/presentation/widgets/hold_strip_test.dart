import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/orders/presentation/widgets/hold_strip.dart';
import 'package:hika_app/features/orders/presentation/widgets/hold_timer.dart';

/// When the hold ends: 10:05 م.
final _holdUntil = DateTime(2026, 12, 23, 22, 5);

/// 20 minutes left: blue.
final _early = DateTime(2026, 12, 23, 21, 45);

/// 04:12 left: amber.
final _soon = DateTime(2026, 12, 23, 22, 0, 48);

const _order = 'طلب #1024';
const _extended = 'جار رفع الإيصال ويبقى الطلب محجوزا حتى ينتهي الرفع';
const _colors = HikaColors.light;

void main() {
  final heldUntil = 'محجوز حتى 10:05${String.fromCharCode(0xA0)}م';

  /// The time the strip reads; tests move it with the fake time.
  late DateTime now;

  /// Pumps the strip on a 360 wide screen with the side margins of the page.
  Future<void> pump(
    WidgetTester tester, {
    bool uploadsInExtendedHold = false,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Material(
          child: Center(
            child: SizedBox(
              width: 360,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: HoldStrip(
                  orderNumber: 1024,
                  holdUntil: _holdUntil,
                  uploadsInExtendedHold: uploadsInExtendedHold,
                  clock: () => now,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// The color of the strip.
  Color? background(WidgetTester tester) {
    final box = tester.widget<Container>(
      find.descendant(
        of: find.byType(HoldStrip),
        matching: find.byType(Container),
      ),
    );
    return (box.decoration! as BoxDecoration).color;
  }

  group('HoldStrip', () {
    group('more than 10 minutes left', () {
      setUp(() => now = _early);

      testWidgets('should show the order and the end of the hold', (
        tester,
      ) async {
        // Act
        await pump(tester);

        // Assert
        expect(find.text(_order), findsOneWidget);
        expect(find.text(heldUntil), findsOneWidget);
      });

      testWidgets('should be blue with no countdown', (tester) async {
        // Act
        await pump(tester);

        // Assert
        expect(background(tester), _colors.infoBg);
        expect(find.byType(HoldCountdown), findsNothing);
      });

      testWidgets('should be read when it appears or changes', (tester) async {
        // Arrange
        final handle = tester.ensureSemantics();

        // Act
        await pump(tester);

        // Assert
        expect(
          tester.getSemantics(find.text(_order)),
          isSemantics(label: '$_order\n$heldUntil', isLiveRegion: true),
        );
        handle.dispose();
      });
    });

    group('last 10 minutes', () {
      setUp(() => now = _soon);

      testWidgets('should be amber with the countdown', (tester) async {
        // Act
        await pump(tester);

        // Assert
        expect(background(tester), _colors.warningBg);
        expect(find.text('04:12'), findsOneWidget);
      });

      testWidgets('should keep the order and the end of the hold', (
        tester,
      ) async {
        // Act
        await pump(tester);

        // Assert
        expect(find.text(_order), findsOneWidget);
        expect(find.text(heldUntil), findsOneWidget);
      });

      testWidgets('should count down when a second goes by', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        now = now.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));

        // Assert
        expect(find.text('04:11'), findsOneWidget);
      });

      testWidgets('should turn amber when the last 10 minutes start', (
        tester,
      ) async {
        // Arrange
        now = _holdUntil.subtract(const Duration(minutes: 10, seconds: 1));
        await pump(tester);

        // Act
        now = now.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));

        // Assert
        expect(background(tester), _colors.warningBg);
        expect(find.text('10:00'), findsOneWidget);
      });

      testWidgets('should read the countdown in words when a reader is on', (
        tester,
      ) async {
        // Arrange
        final handle = tester.ensureSemantics();

        // Act
        await pump(tester);

        // Assert
        expect(
          tester.getSemantics(find.text(_order)),
          isSemantics(label: '$_order\n$heldUntil\nباقي 4 دقائق و12 ثانية'),
        );
        handle.dispose();
      });

      testWidgets('should not be a live region so seconds are not announced', (
        tester,
      ) async {
        // Arrange
        final handle = tester.ensureSemantics();

        // Act
        await pump(tester);

        // Assert
        expect(
          tester.getSemantics(find.text(_order)),
          isSemantics(isLiveRegion: false),
        );
        handle.dispose();
      });
    });

    group('upload in an extended hold', () {
      setUp(() => now = _soon);

      testWidgets('should show only the line of the extended hold', (
        tester,
      ) async {
        // Act
        await pump(tester, uploadsInExtendedHold: true);

        // Assert
        expect(find.text(_extended), findsOneWidget);
        expect(find.text(_order), findsNothing);
        expect(find.text(heldUntil), findsNothing);
        expect(find.byType(HoldCountdown), findsNothing);
      });

      testWidgets('should be blue when the last 10 minutes have started', (
        tester,
      ) async {
        // Act
        await pump(tester, uploadsInExtendedHold: true);

        // Assert
        expect(background(tester), _colors.infoBg);
      });
    });

    for (final (name, start, extended) in [
      ('blue', _early, false),
      ('amber', _soon, false),
      ('extended', _soon, true),
    ]) {
      testWidgets('should not overflow when $name is at 130 % on 360 wide', (
        tester,
      ) async {
        // Arrange
        now = start;

        // Act
        await pump(tester, uploadsInExtendedHold: extended, textScale: 1.3);

        // Assert
        expect(tester.takeException(), isNull);
      });
    }
  });
}
