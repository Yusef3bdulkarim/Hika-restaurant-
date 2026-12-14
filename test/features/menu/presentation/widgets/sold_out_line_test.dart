import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/features/menu/presentation/widgets/sold_out_line.dart';

const _text = 'نفدت اليوم وتعود غدا';

void main() {
  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      home: const Align(
        alignment: Alignment.topCenter,
        child: SizedBox(width: 320, child: SoldOutLine(text: _text)),
      ),
    ),
  );

  group('SoldOutLine', () {
    testWidgets('should show the text with a clock when built', (tester) async {
      // Act
      await pump(tester);

      // Assert
      expect(find.text(_text), findsOneWidget);
      expect(
        tester.widget<HikaIcon>(find.byType(HikaIcon)).icon,
        HikaIcons.clock,
      );
    });

    testWidgets('should be 52 high at least when the text is short', (
      tester,
    ) async {
      // Act
      await pump(tester);

      // Assert
      expect(
        tester.getSize(find.byType(SoldOutLine)).height,
        greaterThanOrEqualTo(52),
      );
    });

    testWidgets('should read the text as a live region when built', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester);

      // Assert
      expect(
        tester.getSemantics(find.text(_text)),
        isSemantics(label: _text, isLiveRegion: true),
      );
      semantics.dispose();
    });
  });
}
