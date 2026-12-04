import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/offline_bar.dart';

void main() {
  const colors = HikaColors.light;
  const message = 'لا يوجد اتصال بالإنترنت هذه آخر نسخة محفوظة من القائمة';

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: SizedBox(width: 343, child: OfflineBar(message: message)),
        ),
      ),
    ),
  );

  group('OfflineBar', () {
    testWidgets('should use textPrimary bg, md radius and the offline icon', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final box = tester.widget<Container>(
        find.descendant(
          of: find.byType(OfflineBar),
          matching: find.byType(Container),
        ),
      );
      final decoration = box.decoration! as BoxDecoration;
      expect(decoration.color, colors.textPrimary);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(
        box.padding,
        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      );
      final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
      expect(icon.icon, HikaIcons.offline);
      expect(icon.size, 18);
      expect(icon.color, colors.onPrimary);
    });

    testWidgets('should show the message in 13 / 500 white', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final style = tester.widget<Text>(find.text(message)).style!;
      expect(style.fontSize, 13);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.color, colors.onPrimary);
    });

    testWidgets('should be a live region with the message', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(
        tester.getSemantics(find.text(message)),
        isSemantics(label: message, isLiveRegion: true),
      );
    });
  });
}
