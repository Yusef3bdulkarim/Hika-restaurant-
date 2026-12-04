import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_link_button.dart';
import 'package:hika_app/core/widgets/inline_error_block.dart';

void main() {
  const colors = HikaColors.light;
  const message = 'تعذر تحميل العروض';
  const retry = 'إعادة المحاولة';

  Future<void> pump(
    WidgetTester tester, {
    VoidCallback? onRetry,
    double width = 343,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (outer) => MediaQuery(
          data: MediaQuery.of(outer)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: Center(
            child: SizedBox(
              width: width,
              child: InlineErrorBlock(
                message: message,
                onRetry: onRetry ?? () {},
              ),
            ),
          ),
        ),
      ),
    ),
  );

  group('InlineErrorBlock', () {
    testWidgets('should show error icon, message and retry link', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
      expect(icon.icon, HikaIcons.error);
      expect(icon.size, 22);
      expect(icon.color, colors.errorFg);
      final text = tester.widget<Text>(find.text(message));
      expect(text.style!.fontSize, 14);
      expect(text.style!.fontWeight, FontWeight.w400);
      expect(text.style!.color, colors.textPrimary);
      final link = tester.widget<HikaLinkButton>(find.byType(HikaLinkButton));
      expect(link.label, retry);
      expect(link.onDark, isFalse);
    });

    testWidgets('should use surface bg, border and md radius', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final box = tester.widget<Container>(
        find.descendant(
          of: find.byType(InlineErrorBlock),
          matching: find.byType(Container),
        ),
      );
      final decoration = box.decoration! as BoxDecoration;
      expect(decoration.color, colors.surface);
      expect(decoration.border, Border.all(color: colors.border));
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(box.padding, const EdgeInsets.all(16));
    });

    testWidgets('should put retry beside the message when both fit', (
      tester,
    ) async {
      // Arrange + Act: the test font draws each glyph 14 wide, so shrink it.
      await pump(tester, textScale: 0.5);

      // Assert
      final messageBox = tester.getRect(find.text(message));
      final linkBox = tester.getRect(find.text(retry));
      expect(linkBox.center.dy, closeTo(messageBox.center.dy, 0.5));
      expect(linkBox.right, lessThan(messageBox.left)); // RTL: link at the end
      // The link touches the end padding (left in RTL): border 1 + padding 16.
      final block = tester.getRect(find.byType(InlineErrorBlock));
      expect(tester.getRect(find.byType(HikaLinkButton)).left, block.left + 17);
    });

    testWidgets('should put retry under the message when both do not fit', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, width: 300, textScale: 1.3);

      // Assert
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.text(retry)).top,
        greaterThanOrEqualTo(tester.getRect(find.text(message)).bottom),
      );
    });

    testWidgets('should call onRetry when retry is tapped', (tester) async {
      // Arrange
      var taps = 0;
      await pump(tester, onRetry: () => taps++);

      // Act
      await tester.tap(find.text(retry));

      // Assert
      expect(taps, 1);
    });
  });
}
