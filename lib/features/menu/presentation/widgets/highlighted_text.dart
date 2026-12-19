import 'package:flutter/material.dart';

import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/search_text.dart';

/// [text] with its search [matches] in the brand red, at the same weight
/// (design `M3-09`, review V7). With no matches it is a plain [Text].
///
/// [matches] are ranges in [text], sorted and not overlapping, as
/// `matchWords` returns them for the same text.
class HighlightedText extends StatelessWidget {
  const HighlightedText(
    this.text, {
    required this.matches,
    required this.style,
    this.maxLines,
    this.overflow,
    super.key,
  });

  final String text;
  final List<MatchRange> matches;

  /// The style of the whole text; a match changes only its color.
  final TextStyle style;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    if (matches.isEmpty) {
      return Text(text, maxLines: maxLines, overflow: overflow, style: style);
    }

    final highlight = TextStyle(color: context.colors.primary);
    final spans = <TextSpan>[];
    var at = 0;
    for (final match in matches) {
      if (match.start > at) {
        spans.add(TextSpan(text: text.substring(at, match.start)));
      }
      spans.add(
        TextSpan(
          text: text.substring(match.start, match.end),
          style: highlight,
        ),
      );
      at = match.end;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));

    return Text.rich(
      TextSpan(children: spans),
      maxLines: maxLines,
      overflow: overflow,
      style: style,
    );
  }
}
