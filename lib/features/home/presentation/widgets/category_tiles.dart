import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_network_image.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../domain/entities/home_content.dart';

/// The category grid of Home (design `M3-08`): 4 square photos in a row with
/// the name under each. Not a `GridView`: its rows have one fixed height, and
/// here they grow with the names and the font size.
class CategoryTiles extends StatelessWidget {
  const CategoryTiles({
    required this.tiles,
    required this.onOpen,
    @visibleForTesting this.cacheManager,
    super.key,
  });

  final List<HomeTile> tiles;
  final ValueChanged<HomeTile> onOpen;

  /// Null = the package's default disk cache.
  final BaseCacheManager? cacheManager;

  static const _columns = 4;

  // Off the spacing scale, from the design.
  static const _rowGap = 14.0;
  static const _columnGap = 10.0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.screenMargin),
      child: Column(
        spacing: _rowGap,
        children: [
          for (var first = 0; first < tiles.length; first += _columns)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: _columnGap,
              children: [
                for (var i = first; i < first + _columns; i++)
                  Expanded(
                    // A short last row keeps the tile size.
                    child: i < tiles.length
                        ? _Tile(
                            tile: tiles[i],
                            onTap: () => onOpen(tiles[i]),
                            cacheManager: cacheManager,
                          )
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// One tile: the square and the name, one button. Sold out today: faded, with
/// a note that is read out too; it still opens.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.tile,
    required this.onTap,
    required this.cacheManager,
  });

  final HomeTile tile;
  final VoidCallback onTap;
  final BaseCacheManager? cacheManager;

  // Off the radii and spacing scales, from the design.
  static const _radius = 16.0;
  static const _noteInset = 6.0;
  static const _menuIcon = 32.0;
  static const _soldOutOpacity = 0.45;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final (name, soldOutNote) = switch (tile) {
      MealsTile(:final soldOut) => (
        l10n.menuSectionMeals,
        soldOut ? l10n.menuMealSoldOutToday : null,
      ),
      CategoryTile(:final name, :final soldOut) => (
        name,
        soldOut ? l10n.menuSoldOutToday : null,
      ),
      AllMenuTile() => (l10n.homeAllMenu, null),
    };
    final square = switch (tile) {
      MealsTile(:final imageUrl) ||
      CategoryTile(:final imageUrl) => HikaNetworkImage.cover(
        url: imageUrl,
        name: name,
        shape: const HikaImageRounded(_radius),
        cacheManager: cacheManager,
      ),
      AllMenuTile() => DecoratedBox(
        decoration: BoxDecoration(
          color: c.surfaceMuted,
          borderRadius: BorderRadius.circular(_radius),
        ),
        child: Center(
          child: HikaIcon(
            HikaIcons.menu,
            size: _menuIcon,
            color: c.primaryDeep,
          ),
        ),
      ),
    };

    return HikaPressable(
      onTap: onTap,
      semanticLabel: [name, ?soldOutNote].join('\n'),
      builder: (context, _) => Column(
        spacing: HikaSpacing.inline,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Stack(
              children: [
                Positioned.fill(
                  // The tile owns the tap, so the failed photo's retry stays
                  // off.
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: soldOutNote == null ? 1 : _soldOutOpacity,
                      child: square,
                    ),
                  ),
                ),
                if (soldOutNote != null)
                  Positioned(
                    bottom: _noteInset,
                    left: HikaSpacing.xs,
                    right: HikaSpacing.xs,
                    child: _SoldOutNote(text: soldOutNote),
                  ),
              ],
            ),
          ),
          Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.textStyles.captionSemibold.copyWith(
              color: soldOutNote == null ? c.textPrimary : c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// «نفد اليوم» on the photo. Shrinks rather than being cut on a small tile at
/// a big font size.
class _SoldOutNote extends StatelessWidget {
  const _SoldOutNote({required this.text});

  final String text;

  // Off the spacing and radii scales, from the design.
  static const _padding = EdgeInsets.symmetric(horizontal: 6, vertical: 3);
  static const _radius = 6.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        padding: _padding,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(_radius),
        ),
        child: Text(
          text,
          style: context.textStyles.micro.copyWith(color: c.textPrimary),
        ),
      ),
    );
  }
}
