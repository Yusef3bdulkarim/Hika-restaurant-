import 'package:flutter/material.dart';

import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_link_button.dart';

/// The title over a section of the cart (design `M5-15-Cart`), with the space
/// around it. [link] goes at the other end of the line.
class CartSectionTitle extends StatelessWidget {
  const CartSectionTitle(
    this.title, {
    this.topPadding = gap,
    this.link,
    super.key,
  });

  final String title;

  /// Less than [gap] when what is above already keeps some space under it.
  final double topPadding;
  final ({String label, VoidCallback onTap})? link;

  // Design values, off the 4 scale.
  static const gap = 20.0;
  static const _bottomPadding = 10.0;

  /// The touch target of the link reaches this much into the space above.
  static const _linkReach = 10.0;

  @override
  Widget build(BuildContext context) {
    final text = Padding(
      padding: EdgeInsets.fromLTRB(
        HikaSpacing.screenMargin,
        topPadding,
        HikaSpacing.screenMargin,
        _bottomPadding,
      ),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: context.textStyles.title.copyWith(
            color: context.colors.textPrimary,
          ),
        ),
      ),
    );
    return switch (link) {
      null => text,
      (:final label, :final onTap) => Row(
        children: [
          Expanded(child: text),
          Padding(
            // With the padding of the link, its text ends at the margin.
            padding: EdgeInsetsDirectional.only(
              top: topPadding - _linkReach,
              end: HikaSpacing.xs,
            ),
            child: HikaLinkButton(label: label, onPressed: onTap),
          ),
        ],
      ),
    };
  }
}
