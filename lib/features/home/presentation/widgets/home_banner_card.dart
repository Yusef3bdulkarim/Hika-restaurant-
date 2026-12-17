import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_badge.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../menu/domain/utils/menu_item_display.dart';
import '../../../menu/presentation/widgets/item_badge_labels.dart';
import '../../domain/entities/home_content.dart';

/// One Home banner (design `M3-08`): the photo in the end half, and the badge,
/// the title, the big price and the red button in the start half. Fills the
/// width its parent gives and is at least [minHeight] high, more when its text
/// needs it.
///
/// The whole card is one button, read out as [semanticName], the badge and the
/// prices. Only a photo that failed keeps its own tap, to load it again.
class HomeBannerCard extends StatelessWidget {
  const HomeBannerCard({
    required this.banner,
    required this.semanticName,
    required this.onTap,
    this.cacheManager,
    super.key,
  });

  final ShownBanner banner;

  /// The title, with the place in the row when there are more banners.
  final String semanticName;
  final VoidCallback onTap;

  /// Null = the package's default disk cache. Tests pass a fake one.
  final BaseCacheManager? cacheManager;

  static const minHeight = 200.0;

  /// The text half.
  static const _textWidth = 0.5;

  /// The photo starts a little inside the text half, and the fade over that
  /// part hides its edge. The photos keep an empty margin of 7 % or more
  /// around the food, so the food starts where the fade ends.
  static const _photoWidth = 0.55;

  static const _textPadding = EdgeInsetsDirectional.fromSTEB(
    HikaSpacing.lg,
    HikaSpacing.lg,
    HikaSpacing.xs,
    HikaSpacing.lg,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final badge = banner.badge;
    final price = banner.price;
    final oldPrice = price?.oldPrice;

    return HikaPressable(
      onTap: onTap,
      semanticLabel: [
        semanticName,
        if (badge != null) itemBadgeLabel(l10n, badge),
        if (price != null)
          price.startsFrom
              ? l10n.menuStartsFrom(l10n.money(price.price))
              : l10n.money(price.price),
        if (oldPrice != null) l10n.menuOldPriceLabel(l10n.money(oldPrice)),
      ].join('\n'),
      builder: (context, pressed) => ClipRRect(
        borderRadius: BorderRadius.circular(HikaRadii.lg),
        child: ColoredBox(
          color: c.surfaceMuted,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: double.infinity,
              minHeight: minHeight,
            ),
            child: Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [
                Positioned.fill(
                  child: FractionallySizedBox(
                    alignment: AlignmentDirectional.centerEnd,
                    widthFactor: _photoWidth,
                    child: HikaNetworkImage.cover(
                      url: banner.imageUrl,
                      name: banner.title,
                      shape: const HikaImageRounded(0),
                      // Keeps the photo's empty margin under the fade.
                      alignment: AlignmentDirectional.centerStart,
                      cacheManager: cacheManager,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: AlignmentDirectional.centerStart,
                          end: AlignmentDirectional.centerEnd,
                          colors: [
                            c.surfaceMuted,
                            c.surfaceMuted.withValues(alpha: 0),
                          ],
                          stops: const [1 - _photoWidth, _textWidth],
                        ),
                      ),
                    ),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: _textWidth,
                  child: Padding(
                    padding: _textPadding,
                    child: _Details(banner: banner, pressed: pressed),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.banner, required this.pressed});

  final ShownBanner banner;
  final bool pressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final badge = banner.badge;
    final price = banner.price;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: HikaSpacing.inline,
      children: [
        if (badge != null)
          HikaBadge(
            label: itemBadgeLabel(l10n, badge),
            tone: itemBadgeTone(badge),
          ),
        Text(
          banner.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: t.h2.copyWith(color: c.textPrimary),
        ),
        if (price != null) _Price(price: price),
        _OrderPill(pressed: pressed),
      ],
    );
  }
}

/// The price as the biggest thing on the card, the old one struck under it.
class _Price extends StatelessWidget {
  const _Price({required this.price});

  final PriceTag price;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final oldPrice = price.oldPrice;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: HikaSpacing.inline,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (price.startsFrom)
              Text(
                l10n.homeBannerStartsFrom,
                style: t.captionSemibold.copyWith(color: c.textSecondary),
              ),
            // A long amount shrinks instead of breaking.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                l10n.money(price.price),
                maxLines: 1,
                style: t.display.copyWith(color: c.positiveDeep),
              ),
            ),
          ],
        ),
        if (oldPrice != null)
          Text(
            l10n.money(oldPrice),
            style: t.bodySmall.copyWith(
              color: c.textSecondary,
              decoration: TextDecoration.lineThrough,
            ),
          ),
      ],
    );
  }
}

/// «اطلب الآن». Only the look of a button: the card takes the tap.
class _OrderPill extends StatelessWidget {
  const _OrderPill({required this.pressed});

  final bool pressed;

  // Off the spacing scale, from the design.
  static const _minHeight = 42.0;
  static const _sidePadding = 20.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: _sidePadding,
        vertical: HikaSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: pressed ? c.primaryPressed : c.primary,
        borderRadius: BorderRadius.circular(HikaRadii.full),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          AppLocalizations.of(context).homeBannerOrder,
          textAlign: TextAlign.center,
          style: context.textStyles.bodySemibold.copyWith(color: c.onPrimary),
        ),
      ),
    );
  }
}
