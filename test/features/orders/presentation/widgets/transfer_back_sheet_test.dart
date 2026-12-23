import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/features/orders/presentation/widgets/transfer_back_sheet.dart';

const _openText = 'فتح';
const _later = 'يمكن رفع الإيصال لاحقا من الرئيسية';
const _sendLater = 'يمكن إرسال الإيصال لاحقا من الرئيسية';
const _continue = 'متابعة الدفع';
const _home = 'العودة إلى الرئيسية';

/// When the hold ends: 10:05 م.
final _holdUntil = DateTime(2026, 12, 23, 22, 5);

void main() {
  final title = 'الطلب محجوز حتى 10:05${String.fromCharCode(0xA0)}م';

  /// What each call of the sheet returned.
  late List<bool> results;

  setUp(() => results = []);

  /// Opens the sheet from a page pushed over another one: a second pop would
  /// close that page.
  Future<void> open(
    WidgetTester tester, {
    bool isUploadingOrUploaded = false,
    Size size = const Size(400, 900),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(),
      ),
    );
    unawaited(
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async => results.add(
                  await showTransferBackSheet(
                    context,
                    holdUntil: _holdUntil,
                    isUploadingOrUploaded: isUploadingOrUploaded,
                  ),
                ),
                child: const Text(_openText),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(_openText));
    await tester.pumpAndSettle();
  }

  group('showTransferBackSheet', () {
    testWidgets('should show the held until title and the upload line when '
        'no picture is uploading or uploaded', (tester) async {
      // Arrange & Act
      await open(tester);

      // Assert
      expect(find.text(title), findsOneWidget);
      expect(find.text(_later), findsOneWidget);
      expect(find.text(_sendLater), findsNothing);
    });

    testWidgets('should show the send line when the picture is uploading or '
        'uploaded', (tester) async {
      // Arrange & Act
      await open(tester, isUploadingOrUploaded: true);

      // Assert
      expect(find.text(_sendLater), findsOneWidget);
      expect(find.text(_later), findsNothing);
    });

    testWidgets('should read the title as the header of the sheet', (
      tester,
    ) async {
      // Arrange
      final handle = tester.ensureSemantics();
      await open(tester);

      // Act
      final node = tester.getSemantics(find.text(title));

      // Assert
      expect(
        node,
        matchesSemantics(label: title, isHeader: true, namesRoute: true),
      );
      handle.dispose();
    });

    testWidgets('should close and stay on the page when continue is tapped', (
      tester,
    ) async {
      // Arrange
      await open(tester);

      // Act
      await tester.tap(find.widgetWithText(HikaButton, _continue));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(title), findsNothing);
      expect(find.text(_openText), findsOneWidget);
      expect(results, [false]);
    });

    testWidgets('should return home when the home button is tapped', (
      tester,
    ) async {
      // Arrange
      await open(tester);

      // Act
      await tester.tap(find.widgetWithText(HikaButton, _home));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(title), findsNothing);
      expect(results, [true]);
    });

    testWidgets('should pop only the sheet when continue is tapped twice '
        'quickly', (tester) async {
      // Arrange
      await open(tester);
      final button = find.widgetWithText(HikaButton, _continue);

      // Act
      await tester.tap(button);
      await tester.pump();
      await tester.tap(button, warnIfMissed: false);
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_openText), findsOneWidget);
      expect(results, [false]);
    });

    testWidgets('should stay on the page when the sheet is dragged down', (
      tester,
    ) async {
      // Arrange
      await open(tester);

      // Act
      await tester.drag(find.text(title), const Offset(0, 400));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(title), findsNothing);
      expect(find.text(_openText), findsOneWidget);
      expect(results, [false]);
    });

    testWidgets('should stay on the page when back is pressed', (tester) async {
      // Arrange
      await open(tester);

      // Act
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(title), findsNothing);
      expect(find.text(_openText), findsOneWidget);
      expect(results, [false]);
    });

    testWidgets('should fit 360 x 640 at 130 % font with no overflow', (
      tester,
    ) async {
      // Arrange & Act
      await open(
        tester,
        isUploadingOrUploaded: true,
        size: const Size(360, 640),
        textScale: 1.3,
      );

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.text(_home).hitTestable(), findsOneWidget);
    });
  });
}
