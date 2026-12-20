import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/features/address/presentation/widgets/field_note_line.dart';

const _text = 'الموقع بعيد عن المحطة';
const _message = 'تأكد من المنطقة أو الموقع';

void main() {
  const colors = HikaColors.light;

  Future<void> pump(WidgetTester tester, FieldNoteLine line) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Material(
              child: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(width: 328, child: line),
              ),
            ),
          ),
        ),
      );

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style?.color;

  HikaIcon icon(WidgetTester tester) =>
      tester.widget<HikaIcon>(find.byType(HikaIcon));

  group('FieldNoteLine', () {
    testWidgets('should be gray with the info icon when it is an info', (
      tester,
    ) async {
      // Act
      await pump(tester, const FieldNoteLine.info(_text));

      // Assert
      expect(icon(tester).icon, HikaIcons.info);
      expect(icon(tester).color, colors.textSecondary);
      expect(colorOf(tester, _text), colors.textSecondary);
    });

    testWidgets('should be orange with the warning icon when it is a warning', (
      tester,
    ) async {
      // Act
      await pump(tester, const FieldNoteLine.warning(_text, message: _message));

      // Assert
      expect(icon(tester).icon, HikaIcons.warning);
      expect(icon(tester).color, colors.warningIcon);
      expect(colorOf(tester, _text), colors.warningFg);
    });

    testWidgets('should show the message in gray right under the text when it '
        'is a warning', (tester) async {
      // Act
      await pump(tester, const FieldNoteLine.warning(_text, message: _message));

      // Assert
      final text = tester.getRect(find.text(_text));
      final message = tester.getRect(find.text(_message));
      expect(colorOf(tester, _message), colors.textSecondary);
      expect(message.top, text.bottom);
      expect(message.right, text.right);
    });

    testWidgets('should keep a 16 icon before the first line when the text '
        'has more than one line', (tester) async {
      // Act
      await pump(tester, FieldNoteLine.info(List.filled(6, _text).join(' ')));

      // Assert
      final line = tester.getRect(find.byType(FieldNoteLine));
      final rect = tester.getRect(find.byType(HikaIcon));
      expect(line.height, greaterThan(20));
      expect(rect.size, const Size.square(16));
      expect(rect.top, line.top + 2);
      expect(rect.right, line.right);
      expect(rect.left - tester.getRect(find.byType(Text)).right, 6);
    });

    for (final (name, line, label) in const [
      ('an info', FieldNoteLine.info(_text), _text),
      (
        'a warning',
        FieldNoteLine.warning(_text, message: _message),
        '$_text\n$_message',
      ),
    ]) {
      testWidgets('should be announced as one text when it is $name', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, line);

        // Assert
        expect(
          tester.getSemantics(find.byType(FieldNoteLine)),
          isSemantics(label: label, isLiveRegion: true),
        );
        semantics.dispose();
      });
    }
  });
}
