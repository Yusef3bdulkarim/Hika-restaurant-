import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/utils/menu_item_display.dart';

/// One item in the Menu «الأكثر طلبا» row (design `M4-11`): a 132 photo with
/// [trailing] (the `+`) on its bottom end corner, the name and the price at
/// [now] (or «يبدأ من»). The row holds available items only, so there is no
/// sold out look.
///
/// Screen readers hear the card as one label; [trailing] stays its own node.
/// [onTap] (open the item page) takes taps on the whole card but [trailing].
class BestSellerCard extends StatelessWidget {
  const BestSellerCard({
    required this.item,
    required this.now,
    this.trailing,
    this.onTap,
    super.key,
  });

  final MenuItem item;

  /// Decides the discounted price.
  final DateTime now;
  final Widget? trailing;
  final VoidCallback? onTap;

  static const size = 132.0;
  static const _photoInset = 8.0;
  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final price = item.priceAt(now);
    final money = l10n.money(price.price);
    final priceText = price.startsFrom ? l10n.menuStartsFrom(money) : money;
    final trailing = this.trailing;

    return Semantics(
      container: true,
      // Keeps [trailing] out of the label, as its own node.
      explicitChildNodes: true,
      label: [item.name, priceText].join('\n'),
      button: onTap != null,
      onTap: onTap,
      child: GestureDetector(
        // The tap action comes from the Semantics above.
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: size,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: _gap,
            children: [
              SizedBox.square(
                dimension: size,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ExcludeSemantics(
                        child: HikaNetworkImage(
                          url: item.imageUrl,
                          name: item.name,
                          inset: _photoInset,
                        ),
                      ),
                    ),
                    if (trailing != null)
                      PositionedDirectional(bottom: 0, end: 0, child: trailing),
                  ],
                ),
              ),
              ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: _gap,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySemibold.copyWith(color: c.textPrimary),
                    ),
                    Text(
                      priceText,
                      style: t.price.copyWith(color: c.textPrimary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
