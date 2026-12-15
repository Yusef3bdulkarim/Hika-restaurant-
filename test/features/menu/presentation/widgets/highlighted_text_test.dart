import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/menu/domain/utils/search_text.dart';
import 'package:hika_app/features/menu/presentation/widgets/highlighted_text.dart';

/// 14 chars: «بيتزا» 0-5, a space, «مارجريتا» 6-14.
const _text = 'بيتزا مارجريتا';
const _style = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);

void main() {
  const colors = HikaColors.light;

  Future<void> pump(
    WidgetTester tester,
    List<MatchRange> matches, {
    int? maxLines,
    TextOverflow? overflow,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      home: HighlightedText(
        _text,
        matches: matches,
        style: _style,
        maxLines: maxLines,
        overflow: overflow,
      ),
    ),
  );

  Text shown(WidgetTester tester) => tester.widget<Text>(find.byType(Text));

  List<TextSpan> spans(WidgetTester tester) =>
      (shown(tester).textSpan! as TextSpan).children!.cast<TextSpan>();

  /// Each piece with the color it sets, null when it sets none.
  List<(String?, Color?)> pieces(WidgetTester tester) => [
    for (final span in spans(tester)) (span.text, span.style?.color),
  ];

  group('HighlightedText', () {
    group('no matches', () {
      testWidgets('should show a plain text when there are no matches', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, const []);

        // Assert
        final text = shown(tester);
        expect((text.data, text.textSpan), (_text, null));
      });

      testWidgets(
        'should pass style maxLines and overflow on when there are no matches',
        (tester) async {
          // Arrange + Act
          await pump(
            tester,
            const [],
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          );

          // Assert
          final text = shown(tester);
          expect(
            (text.style, text.maxLines, text.overflow),
            (_style, 2, TextOverflow.ellipsis),
          );
        },
      );
    });

    group('matches', () {
      testWidgets('should split the text at the range when the match is in '
          'the middle', (tester) async {
        // Arrange + Act
        await pump(tester, const [(start: 6, end: 9)]);

        // Assert
        expect(pieces(tester), [
          ('بيتزا ', null),
          ('مار', colors.primary),
          ('جريتا', null),
        ]);
      });

      testWidgets('should change only the color of a match', (tester) async {
        // Arrange + Act
        await pump(tester, const [(start: 6, end: 9)]);

        // Assert: no weight or size of its own, they come from the style.
        expect(spans(tester)[1].style, TextStyle(color: colors.primary));
      });

      testWidgets('should add no piece before the match when it starts the '
          'text', (tester) async {
        // Arrange + Act
        await pump(tester, const [(start: 0, end: 3)]);

        // Assert
        expect(pieces(tester), [
          ('بيت', colors.primary),
          ('زا مارجريتا', null),
        ]);
      });

      testWidgets('should add no piece after the match when it ends the text', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, const [(start: 11, end: 14)]);

        // Assert
        expect(pieces(tester), [
          ('بيتزا مارجر', null),
          ('يتا', colors.primary),
        ]);
      });

      testWidgets('should highlight every match when there are two', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, const [(start: 0, end: 3), (start: 6, end: 9)]);

        // Assert
        expect(pieces(tester), [
          ('بيت', colors.primary),
          ('زا ', null),
          ('مار', colors.primary),
          ('جريتا', null),
        ]);
      });

      testWidgets('should show one piece when the match is the whole text', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, const [(start: 0, end: 14)]);

        // Assert
        expect(pieces(tester), [(_text, colors.primary)]);
      });

      testWidgets('should read as the same text when it has matches', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, const [(start: 0, end: 3), (start: 6, end: 9)]);

        // Assert
        expect(find.text(_text, findRichText: true), findsOneWidget);
      });

      testWidgets(
        'should pass style maxLines and overflow on when there are matches',
        (tester) async {
          // Arrange + Act
          await pump(
            tester,
            const [(start: 6, end: 9)],
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          );

          // Assert
          final text = shown(tester);
          expect(
            (text.style, text.maxLines, text.overflow),
            (_style, 2, TextOverflow.ellipsis),
          );
        },
      );
    });
  });
}
