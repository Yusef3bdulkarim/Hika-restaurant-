import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/utils/menu_item_display.dart';

/// One item in the «أصناف مشابهة» row of a sold out item (design `M4-12`):
/// the photo on a warm box, the name and the price at [now] (or «يبدأ من»),
/// green while a discount runs. The whole card is one button: [onTap].
/// Fills the width its parent gives.
class SimilarItemCard extends StatelessWidget {
  const SimilarItemCard({
    required this.item,
    required this.now,
    required this.onTap,
    super.key,
  });

  final MenuItem item;

  /// Decides the discounted price.
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final price = item.priceAt(now);
    final money = l10n.money(price.price);
    return SimilarCardFrame(
      name: item.name,
      imageUrl: item.imageUrl,
      priceText: price.startsFrom ? l10n.menuStartsFrom(money) : money,
      highlightPrice: price.oldPrice != null,
      onTap: onTap,
    );
  }
}

/// The frame of a card in a «أصناف مشابهة» or «وجبات أخرى» row: the photo
/// on a warm box, [name] and [priceText], green when [highlightPrice]. The
/// whole card is one button: [onTap]. Fills the width its parent gives.
class SimilarCardFrame extends StatelessWidget {
  const SimilarCardFrame({
    required this.name,
    required this.imageUrl,
    required this.priceText,
    required this.highlightPrice,
    required this.onTap,
    super.key,
  });

  final String name;
  final String? imageUrl;
  final String priceText;

  /// A saving runs: the price is green.
  final bool highlightPrice;
  final VoidCallback onTap;

  // Off the spacing scale, from the design.
  static const _boxHeight = 104.0;
  static const _photoSize = 88.0;
  static const _photoTop = 8.0;
  static const _gap = 4.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;

    return HikaPressable(
      onTap: onTap,
      semanticLabel: '$name\n$priceText',
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _gap,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.surfaceMuted,
              borderRadius: BorderRadius.circular(HikaRadii.lg),
            ),
            child: SizedBox(
              height: _boxHeight,
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.only(top: _photoTop),
                  child: SizedBox.square(
                    dimension: _photoSize,
                    child: HikaNetworkImage(url: imageUrl, name: name),
                  ),
                ),
              ),
            ),
          ),
          Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.labelStrong.copyWith(color: c.textPrimary),
          ),
          Text(
            priceText,
            style: t.caption.copyWith(
              fontWeight: FontWeight.w700,
              color: highlightPrice ? c.positiveDeep : c.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
