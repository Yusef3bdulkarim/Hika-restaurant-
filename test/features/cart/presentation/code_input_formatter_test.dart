import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/presentation/code_input_formatter.dart';

void main() {
  const full = 'ABCDEFGHIJ0123456789';

  TextEditingValue value(
    String text, {
    int? cursor,
    TextRange composing = TextRange.empty,
  }) => TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: cursor ?? text.length),
    composing: composing,
  );

  TextEditingValue format(TextEditingValue next, {String from = ''}) =>
      const CodeInputFormatter().formatEditUpdate(value(from), next);

  group('CodeInputFormatter', () {
    for (final (what, input, expected) in const [
      ('small letters', 'hika', 'HIKA'),
      ('a pasted code with a space', 'hika 20', 'HIKA20'),
      ('signs', 'hi-ka_20!', 'HIKA20'),
      ('Arabic letters', 'خصم20', '20'),
      ('Arabic-Indic digits', 'HIKA٢٠', 'HIKA'),
      ('accented letters', 'éa', 'A'),
      ('emoji', 'A😀B', 'AB'),
      ('nothing allowed', 'خصم', ''),
    ]) {
      test('should give "$expected" when given $what', () {
        // Act
        final result = format(value(input));

        // Assert
        expect(result.text, expected);
      });
    }

    group('length', () {
      test('should keep 20 characters when a longer text is pasted', () {
        // Act
        final result = format(value('${full}XYZ'));

        // Assert
        expect(result.text, full);
      });

      test('should not count dropped characters when a text is pasted', () {
        // Act
        final result = format(value('ABCDE FGHIJ 01234 56789'));

        // Assert
        expect(result.text, full);
      });

      test('should change nothing when a 21st is typed in the middle', () {
        // Act
        final result = format(value('ABX${full.substring(2)}'), from: full);

        // Assert
        expect(result.text, full);
      });

      test('should keep 20 when the keyboard composes on iOS', () {
        // Arrange
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);

        // Act
        final result = format(
          value('${full}X', composing: const TextRange(start: 0, end: 21)),
        );

        // Assert
        expect(result.text, full);
      });
    });

    group('cursor', () {
      test('should stay after the typed letter when typing in the middle', () {
        // Act
        final result = format(value('HxIKA', cursor: 2), from: 'HIKA');

        // Assert
        expect(result.selection, const TextSelection.collapsed(offset: 2));
      });

      test('should step back over what is dropped when pasting', () {
        // Act
        final result = format(value('hi ka', cursor: 4));

        // Assert
        expect(result.selection, const TextSelection.collapsed(offset: 3));
      });

      test('should be at the end when the pasted text is cut', () {
        // Act
        final result = format(value('${full}XYZ'));

        // Assert
        expect(result.selection, const TextSelection.collapsed(offset: 20));
      });
    });

    group('composing', () {
      test('should keep the range when the keyboard composes letters', () {
        // Act
        final result = format(
          value('hik', composing: const TextRange(start: 0, end: 3)),
        );

        // Assert
        expect(result.composing, const TextRange(start: 0, end: 3));
      });

      test('should leave no range when the composed letters are dropped', () {
        // Act
        final result = format(
          value('HIKAخص', composing: const TextRange(start: 4, end: 6)),
          from: 'HIKA',
        );

        // Assert
        expect(result.composing, TextRange.empty);
      });
    });
  });
}
