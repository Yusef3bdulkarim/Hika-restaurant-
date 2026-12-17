import 'package:flutter/widgets.dart';

import '../theme/hika_spacing.dart';

/// A side-scrolling row of cards under a section header, with the screen
/// margins at its ends. All the cards are built at once: keep it short.
class CardRow extends StatelessWidget {
  const CardRow({required this.children, this.equalHeight = false, super.key});

  final List<Widget> children;

  /// Makes every card as high as the tallest one. Each card needs a fixed
  /// width and no `LayoutBuilder` that sets its height.
  final bool equalHeight;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      crossAxisAlignment: equalHeight
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.start,
      spacing: HikaSpacing.md,
      children: children,
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsetsDirectional.fromSTEB(
        HikaSpacing.screenMargin,
        0,
        HikaSpacing.screenMargin,
        HikaSpacing.sm,
      ),
      child: equalHeight ? IntrinsicHeight(child: row) : row,
    );
  }
}
