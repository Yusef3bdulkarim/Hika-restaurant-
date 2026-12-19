import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/domain/utils/menu_item_display.dart';
import '../../../menu/presentation/widgets/quick_add_button.dart';

/// One extra in the cart row «أضف إلى طلبك» (design `M5-15-Cart`): the photo
/// with the quick add on its bottom end corner, the name and the price at
/// [now]. Meant for an item with one fixed price and nothing to choose.
///
/// Screen readers hear the card as one label; the button stays its own node.
/// [onTap] takes taps on the whole card but the button.
class CrossSellCard extends StatelessWidget {
  const CrossSellCard({
    required this.item,
    required this.now,
    required this.onTap,
    this.cacheManager,
    super.key,
  });

  final MenuItem item;

  /// Decides the discounted price.
  final DateTime now;
  final VoidCallback onTap;

  /// See [HikaNetworkImage.cacheManager].
  final BaseCacheManager? cacheManager;

  static const _width = 120.0;
  static const _photoHeight = 88.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final price = AppLocalizations.of(context).money(item.priceAt(now).price);

    return Semantics(
      container: true,
      // Keeps the button out of the label, as its own node.
      explicitChildNodes: true,
      label: '${item.name}\n$price',
      button: true,
      onTap: onTap,
      child: GestureDetector(
        // The tap action comes from the Semantics above.
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: _width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: HikaSpacing.xs,
            children: [
              SizedBox(
                width: _width,
                height: _photoHeight,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ExcludeSemantics(
                        child: HikaNetworkImage.cover(
                          url: item.imageUrl,
                          name: item.name,
                          cacheManager: cacheManager,
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      bottom: 0,
                      end: 0,
                      // Takes the taps its buttons leave (the count, a `+`
                      // that is off), so they do not open the item.
                      child: GestureDetector(
                        excludeFromSemantics: true,
                        behavior: HitTestBehavior.opaque,
                        onTap: () {},
                        child: QuickAddButton(
                          item: item,
                          now: now,
                          flies: false,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ExcludeSemantics(
                child: Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.captionSemibold.copyWith(color: c.textPrimary),
                ),
              ),
              ExcludeSemantics(
                child: Text(
                  price,
                  style: t.caption.copyWith(
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
