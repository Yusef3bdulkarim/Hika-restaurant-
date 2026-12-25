import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/orders/presentation/widgets/copy_button.dart';

const _copy = 'نسخ';
const _copied = 'تم النسخ';
const _label = 'نسخ المبلغ';

void main() {
  /// What the button put on the clipboard, in order.
  late List<String> clipboard;

  /// Pumps the button and catches what it copies.
  Future<void> pump(WidgetTester tester) {
    clipboard = [];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    return tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Material(
          child: Center(
            child: CopyButton(text: '403', semanticLabel: _label),
          ),
        ),
      ),
    );
  }

  /// Taps the button and lets the copy finish.
  Future<void> tapCopy(WidgetTester tester) async {
    await tester.tap(find.byType(CopyButton));
    await tester.pump();
  }

  group('CopyButton', () {
    testWidgets('should say «نسخ» when nothing was copied', (tester) async {
      // Act
      await pump(tester);

      // Assert
      expect(find.text(_copy), findsOneWidget);
      expect(find.text(_copied), findsNothing);
    });

    testWidgets('should put its text on the clipboard when tapped', (
      tester,
    ) async {
      // Arrange
      await pump(tester);

      // Act
      await tapCopy(tester);

      // Assert
      expect(clipboard, ['403']);
    });

    testWidgets('should say «تم النسخ» when it copied', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      await tapCopy(tester);

      // Assert
      expect(find.text(_copied), findsOneWidget);
      expect(find.text(_copy), findsNothing);
    });

    testWidgets('should keep «تم النسخ» when 2 seconds have not passed', (
      tester,
    ) async {
      // Arrange
      await pump(tester);
      await tapCopy(tester);

      // Act
      await tester.pump(const Duration(milliseconds: 1999));

      // Assert
      expect(find.text(_copied), findsOneWidget);
    });

    testWidgets('should say «نسخ» again when 2 seconds passed', (tester) async {
      // Arrange
      await pump(tester);
      await tapCopy(tester);

      // Act
      await tester.pump(CopyButton.copiedFor);

      // Assert
      expect(find.text(_copy), findsOneWidget);
      expect(find.text(_copied), findsNothing);
    });

    testWidgets(
      'should keep «تم النسخ» 2 seconds from the last tap when tapped twice',
      (tester) async {
        // Arrange
        await pump(tester);
        await tapCopy(tester);
        await tester.pump(const Duration(milliseconds: 1500));

        // Act
        await tapCopy(tester);
        await tester.pump(const Duration(milliseconds: 1999));

        // Assert
        expect(find.text(_copied), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 1));
        expect(find.text(_copy), findsOneWidget);
      },
    );

    testWidgets('should copy again when tapped twice', (tester) async {
      // Arrange
      await pump(tester);
      await tapCopy(tester);

      // Act
      await tapCopy(tester);

      // Assert
      expect(clipboard, ['403', '403']);
    });

    testWidgets('should be read as its label when nothing was copied', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester);

      // Assert
      expect(
        tester.getSemantics(find.byType(CopyButton)),
        isSemantics(
          label: _label,
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should announce «تم النسخ» when it copied', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      await pump(tester);

      // Act
      await tapCopy(tester);

      // Assert
      expect(
        tester.getSemantics(find.byType(CopyButton)),
        isSemantics(label: _copied, isButton: true, isLiveRegion: true),
      );
      semantics.dispose();
    });

    testWidgets('should be read as «تم النسخ» when a screen reader copied', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      await pump(tester);

      // Act
      tester.semantics.tap(find.semantics.byLabel(_label));
      await tester.pump();

      // Assert
      expect(clipboard, ['403']);
      expect(
        tester.getSemantics(find.byType(CopyButton)),
        isSemantics(label: _copied, isButton: true, isLiveRegion: true),
      );
      semantics.dispose();
    });

    testWidgets('should not be a live region when nothing was copied', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester);

      // Assert
      expect(
        tester.getSemantics(find.byType(CopyButton)),
        isSemantics(isLiveRegion: false),
      );
      semantics.dispose();
    });

    testWidgets('should leave no timer when it is removed while copied', (
      tester,
    ) async {
      // Arrange
      await pump(tester);
      await tapCopy(tester);

      // Act
      await tester.pumpWidget(const SizedBox());

      // Assert
      expect(find.byType(CopyButton), findsNothing);
      // The test fails by itself when a timer is still pending here.
    });
  });
}
